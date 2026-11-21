extends SceneTree
## godot --headless --path . --fixed-fps 60 -s res://tools/tests/wheelball_tricks_test.gd
## Rauel's Wheel-Ball update of Nov 20 (design/wheelball-tricks-nov20.md):
##   buttons: Select / R the ball cam (no respawn), Y / G not the cam, the
##     HUD names the button, Practice's kickoff restart in the pause menu
##   tricks: Y in the air, 20% each (+5% chained), banked on landing and
##     held, a sloppy landing loses the jump's, a dodge / the ball cancels
##     (no penalty), none tackled or carrying, no boost; full: charged;
##     drifting on top then stopping drains it all; a kickoff clears it
##   the kickoff launch: charged (gas at "3" held), perfect (just before
##     GO), too early nothing; boost stays 33; smaller than Racing's; it gets
##     there first by a few tenths; bots charge by skill
##   bots trick, only far from the ball, and it fills their meters
## A 1v1 at Trinity Stadium. Prints WHEELBALL TRICKS: <n> failed.

var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var enemy: RCCar
var ball: SocBall
var fails := 0


func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 1
	SocManager.skill = 0.6
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	var n := int(s * 60.0)
	for i in n:
		await physics_frame
		if Time.get_ticks_msec() > end + 60000:
			return


func _run() -> void:
	await _frames(20)
	mgr = main.get_node("SocManager")
	car = mgr.human
	rig = mgr.rigs[car]
	ball = mgr.ball
	for c in mgr.cars:
		if c != car:
			enemy = c
	await _launch_checks()
	await _fireworks_check()
	await _carry_cam_check()
	_bot_share_check()
	_quiet_enemy()
	await _button_checks()
	await _trick_checks()
	await _bot_trick_check()
	# (Nov 21) An opponent's goal: their victory line; story opponents who
	# aren't drivers speak as "wb_<name>".
	_ok(not DriverVoice.lines_of(enemy.driver_id, "win").is_empty() or enemy.driver_id == "", "the opponent has victory lines to say (%s)" % enemy.driver_id)
	var was_id := enemy.driver_id
	var was_nm = enemy.get_meta("driver_name", "")
	enemy.driver_id = ""
	enemy.set_meta("driver_name", "Mr. Scrumbles")
	_ok(SocManager.voice_id(enemy) == "wb_mr_scrumbles", "a story opponent's voice id (%s)" % SocManager.voice_id(enemy))
	enemy.driver_id = was_id
	enemy.set_meta("driver_name", was_nm)
	print("WHEELBALL TRICKS: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _quiet_enemy() -> void:
	var ai := enemy.get_node_or_null("SocAI")
	if ai:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.bot_input = {}
	enemy.visible = false
	enemy.freeze()
	enemy.global_position = Vector3(60, -200, 0)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED


# ------------------------------------------------------------ the launch
func _wait_count(at: float) -> void:
	for i in 600:
		if mgr.state == "countdown" and mgr._t <= at and mgr._t < 900.0:
			return
		await physics_frame


func _until_play() -> void:
	for i in 600:
		if mgr.state == "play":
			return
		await physics_frame


func _launch_of(c: RCCar) -> String:
	for l in mgr.launches:
		if l[0] == c:
			return str(l[1])
	return ""


## (Nov 21) Carrying the ball: the camera shakes a little and widens.
func _carry_cam_check() -> void:
	var cam: SocCamera = null
	for c in mgr.cameras:
		if c.car == car:
			cam = c
	if cam == null:
		_ok(false, "the player's camera")
		return
	var f0 := cam.fov
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		rig.carrying = true
		ball.carrier = car
		ball.global_position = car.global_transform * SocBall.CARRY
		await process_frame
	_ok(cam._carry_k > 0.9 and cam.fov > f0 + 3.0, "carrying: the fish-eye comes in (%.0f -> %.0f) and the shake is on (%.2f)" % [f0, cam.fov, cam._carry_k])
	rig.carrying = false
	ball.release(false)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
	_ok(cam._carry_k < 0.01, "...and it eases off when the ball's gone")


## (Nov 21) The goal fireworks play on the HUD (they go with the match) and
## fade out with the picture, not 26.8 s on the Music autoload.
func _fireworks_check() -> void:
	var mu := root.get_node_or_null("Music")
	var before := mu.get_child_count() if mu else 0
	mgr.hud.celebrate("amelia", 1.0)
	await _frames(2)
	var fw := mgr.hud.get_node_or_null("Fireworks") as AudioStreamPlayer
	_ok(fw != null and fw.playing, "goal fireworks play on the HUD")
	_ok(mu == null or mu.get_child_count() == before, "nothing new on the Music autoload")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3500:
		await process_frame
	_ok(fw != null and not fw.playing, "they fade out and stop after the celebration")


func _launch_checks() -> void:
	var ip := car.input_prefix + "accelerate"
	# The first kickoff: gas down at "3", held.
	await _wait_count(2.8)
	Input.action_press(ip)
	await _frames(20)
	_ok(car.launch_charge > 0.1, "gas at \"3\" and held: the car charges (%.2f)" % car.launch_charge)
	# (Nov 21) BattlesVille's rev-up shake, a little softer.
	var lfx: LaunchFx = car.launch_fx
	_ok(lfx != null and lfx.cam_k == SocManager.REV_CAM_SHAKE and lfx.tilt_deg == SocManager.REV_TILT and lfx.intensity == SocManager.REV_SHAKE, "the rev-up shakes and tilts")
	_ok(SocManager.REV_CAM_SHAKE < BattleManager.REV_CAM_SHAKE , "softer than BattlesVille's")
	await _until_play()
	await _frames(2)
	_ok(_launch_of(car) == "charged", "held to GO: a charged launch (%s)" % _launch_of(car))
	_ok(absf(car.boost - 33.0) < 1.5, "the boost stays at the kickoff's 33 (%.1f)" % car.boost)
	_ok(car.speed > SocRig.DRIVE_SPEED * 0.4 and car.speed < SocRig.DRIVE_SPEED * 0.75, "a speed burst, smaller than Racing's 85%% (%.1f of %.0f)" % [car.speed, SocRig.DRIVE_SPEED])
	Input.action_release(ip)
	# A perfect start: pressed 0.2 s before GO.
	mgr._kickoff()
	await _wait_count(0.2)
	Input.action_press(ip)
	await _until_play()
	await _frames(2)
	_ok(_launch_of(car) == "perfect", "pressed just before GO: a perfect start (%s)" % _launch_of(car))
	_ok(absf(car.boost - 33.0) < 1.5, "...the boost still 33 (%.1f)" % car.boost)
	Input.action_release(ip)
	# Too early: pressed at "2" and held.
	mgr._kickoff()
	await _wait_count(1.6)
	Input.action_press(ip)
	await _until_play()
	await _frames(2)
	_ok(_launch_of(car) == "", "pressed at \"2\": no launch, no penalty (%s, %.1f m/s)" % [_launch_of(car), car.speed])
	Input.action_release(ip)
	# It gets there first, by a few tenths: the time to the ball, boosting
	# straight at it, with and without the charged launch.
	var plain := await _run_to_ball(false)
	var fast := await _run_to_ball(true)
	_ok(fast < plain - 0.08 and fast > plain - 0.6, "the charged launch wins the kickoff by a few tenths (%.2f s against %.2f s)" % [fast, plain])


func _run_to_ball(charged: bool) -> float:
	_quiet_enemy()
	mgr._kickoff()
	# (Without: gas down at "2", held, which gets nothing; pressing at GO
	# would be a perfect start.)
	await _wait_count(2.9 if charged else 1.6)
	var ip := car.input_prefix + "accelerate"
	Input.action_press(ip)
	await _until_play()
	Input.action_press(car.input_prefix + "boost")
	var t := 0.0
	for i in 300:
		await physics_frame
		t += 1.0 / 60.0
		if mgr._kickoff_touched:
			break
	Input.action_release(ip)
	Input.action_release(car.input_prefix + "boost")
	return t


func _bot_share_check() -> void:
	var easy := 0
	var hard := 0
	var ai: SocAI = null
	for a in mgr.ais:
		if a.car == enemy:
			ai = a
	if ai == null:
		_ok(false, "the bot's brain")
		return
	var was := ai.skill
	for k in 200:
		ai.skill = 0.3
		mgr._launch_setup()
		easy += 1 if str(mgr._bot_start[enemy][0]) == "charge" else 0
		ai.skill = 0.8
		mgr._launch_setup()
		hard += 1 if str(mgr._bot_start[enemy][0]) == "charge" else 0
	ai.skill = was
	_ok(easy < 50 and hard > 140, "bots charge by skill: easy %d%%, hard %d%%" % [easy / 2, hard / 2])


# ------------------------------------------------------------ buttons
func _button_checks() -> void:
	mgr._kickoff()
	await _until_play()
	car.bot = false
	var cam := rig.ball_cam
	var at := car.global_position
	car.set_respawn_point(Transform3D(Basis(), Vector3(0, 0.5, 30)))
	Input.action_press(car.input_prefix + "reset")
	await _frames(2)
	Input.action_release(car.input_prefix + "reset")
	await _frames(2)
	_ok(rig.ball_cam != cam, "Select / R switches the ball cam")
	_ok(car.global_position.distance_to(Vector3(0, 0.5, 30)) > 5.0, "...and doesn't respawn the car (%.0f m from the spawn)" % car.global_position.distance_to(Vector3(0, 0.5, 30)))
	cam = rig.ball_cam
	Input.action_press(car.input_prefix + "stunt_lock")
	await _frames(2)
	Input.action_release(car.input_prefix + "stunt_lock")
	await _frames(2)
	_ok(rig.ball_cam == cam, "Y / G no longer switches it")
	var hud = mgr.hud
	var P := root.get_node_or_null("Players")
	if P:
		P.last_device = -1
	await _frames(2)
	var lbl: String = hud._cam.text
	_ok(lbl.ends_with("(R)"), "the HUD names R on the keyboard (%s)" % lbl)
	if P:
		P.last_device = 0
	await _frames(2)
	lbl = hud._cam.text
	_ok(lbl.ends_with("(SELECT)"), "...and SELECT on a controller (%s)" % lbl)
	# Practice's pause menu: the kickoff restart.
	SocManager.practice = true
	mgr.practice = true
	mgr._pause_menu()
	await _frames(2)
	var found := false
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text.strip_edges() == "RESTART THE KICKOFF":
			found = true
	_ok(found, "Practice's pause menu has \"Restart the kickoff\"")
	if mgr._overlay:
		var m := mgr._overlay.get_parent()
		if m and m.has_method("close"):
			m.call("close")
	paused = false
	SocManager.practice = false
	mgr.practice = false
	car.bot = true
	await _frames(2)


# ------------------------------------------------------------ tricks
## Up into the air off a still car on the floor (a jump), mid-field.
func _hop(height := 10.5) -> void:
	car.bot_input = {}
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	car.global_transform = Transform3D(Basis(), Vector3(0, 0.6, 25))
	car.reset_physics_interpolation()
	await _frames(20)
	car.bot_input = {"jump": 1.0}
	for i in 30:
		await physics_frame
		if not car.is_on_floor():
			break
	car.bot_input = {}
	await _frames(2)
	car.velocity.y = height


func _tap_y() -> void:
	car.bot_input = {"stunt_lock": 1.0}
	await physics_frame
	car.bot_input = {}
	await physics_frame


func _land() -> void:
	for i in 240:
		await physics_frame
		if car.is_on_floor() and rig._was_on:
			break
	await _frames(3)


func _fresh() -> void:
	rig.lose_charge(false)
	rig.tricks_banked = 0
	if rig.is_tackled():
		rig._end_tackle(true)
	await _frames(2)


func _trick_checks() -> void:
	ball.reset_to(Vector3(-40, SocBall.RADIUS + 0.1, -30))
	car.bot = true
	car.controls_enabled = true
	await _fresh()
	# One trick.
	car._set_boost(10.0)
	var b0 := car.boost
	await _hop(14.0)
	await _tap_y()
	_ok(car.air_trick != "", "Y in the air starts a trick (%s)" % car.air_trick)
	await _land()
	_ok(rig.tricks_banked == 1 and absf(rig.static_charge - 0.20) < 0.01, "a finished trick fills 20%% on landing (%d, %.2f)" % [rig.tricks_banked, rig.static_charge])
	_ok(absf(car.boost - (b0 + SocRig.TRICK_BOOST)) < 1.0, "...and %.2f boost on landing (Nov 21: %.1f -> %.1f)" % [SocRig.TRICK_BOOST, b0, car.boost])
	await _secs(3.0)
	_ok(absf(rig.static_charge - 0.20) < 0.01, "...and stays there (no drain, 3 s later: %.2f)" % rig.static_charge)
	# A chain of two in one jump: +20% then +25%.
	await _hop(22.0)
	await _tap_y()
	await _frames(int(RCCar.AIR_TRICK_TIME * 60.0) + 3)
	await _tap_y()
	await _land()
	_ok(absf(rig.static_charge - 0.65) < 0.01, "two in a jump add 20 + 25%% (now %.2f)" % rig.static_charge)
	# A sloppy landing: that jump's are lost, the banked part stays.
	await _hop(14.0)
	await _tap_y()
	await _frames(int(RCCar.AIR_TRICK_TIME * 60.0) + 3)
	await _tap_y()   # (the second one can't finish before the floor)
	await _land()
	_ok(absf(rig.static_charge - 0.65) < 0.01, "landing mid-trick loses that jump's tricks, keeps the banked (%.2f)" % rig.static_charge)
	# A dodge cancels the trick, no penalty.
	await _fresh()
	await _hop(14.0)
	await _tap_y()
	car.bot_input = {"jump": 1.0, "pitch_down": 1.0}
	await _frames(2)
	car.bot_input = {}
	_ok(car.air_trick == "" and rig.in_dodge(), "an A dodge stops the trick (the dodge happens)")
	await _land()
	_ok(rig.static_charge < 0.01 and rig.trick_pending == 0.0, "...no charge from it, no penalty (%.2f)" % rig.static_charge)
	# Touching the ball cancels it.
	await _hop(14.0)
	await _tap_y()
	mgr._on_touched(car)
	_ok(car.air_trick == "", "touching the ball cancels the trick")
	await _land()
	# Tackled: no tricks.
	await _fresh()
	rig.tackle()
	await _hop(14.0)
	await _tap_y()
	_ok(car.air_trick == "", "no tricks while tackled")
	await _land()
	rig._end_tackle(true)
	# Carrying: no tricks.
	rig.carrying = true
	await _hop(14.0)
	await _tap_y()
	_ok(car.air_trick == "", "no tricks while carrying the ball")
	await _land()
	rig.carrying = false
	# Full from tricks: charged.
	await _fresh()
	rig.static_charge = 0.85
	rig._trick_hold = true
	await _hop(14.0)
	await _tap_y()
	await _land()
	_ok(rig.is_charged(), "tricks filling it to full: the static charge is on (%.1f s)" % rig.static_left)
	# Drift on top, then stop: the whole meter drains.
	await _fresh()
	await _hop(14.0)
	await _tap_y()
	await _land()
	var banked := rig.static_charge
	car._set_boost(100.0)
	car.bot_input = {"accelerate": 0.6, "drift": 1.0, "steer_left": 1.0}
	for i in 40:
		car._set_boost(100.0)
		await physics_frame
	var topped := rig.static_charge
	car.bot_input = {"brake": 1.0}
	await _secs(3.0)
	car.bot_input = {}
	_ok(topped > banked + 0.05 and rig.static_charge < 0.01, "drifting on top (%.2f -> %.2f), then stopping drains it all (%.2f)" % [banked, topped, rig.static_charge])
	# A kickoff clears the banked charge.
	await _hop(14.0)
	await _tap_y()
	await _land()
	var had := rig.static_charge
	mgr._kickoff()
	await _frames(3)
	_ok(had > 0.1 and rig.static_charge < 0.01, "the next kickoff clears it (%.2f -> %.2f)" % [had, rig.static_charge])
	await _until_play()


# ------------------------------------------------------------ bots
func _bot_trick_check() -> void:
	# Turn the enemy back on; let the two bots play a while.
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.visible = true
	var ai := enemy.get_node_or_null("SocAI")
	if ai:
		ai.process_mode = Node.PROCESS_MODE_INHERIT
	for a in mgr.ais:
		a.skill = 0.8
	var near := 0
	var started := 0
	var er := mgr.rigs[enemy] as SocRig
	er.tricks_banked = 0
	rig.tricks_banked = 0
	mgr._kickoff()
	await _until_play()
	var hops := 0
	# (Up to 90 s: how often a bot gets far from the ball varies a lot.)
	var side := 1.0
	for i in 60 * 90:
		if started >= 2 and i > 60 * 30:
			break
		# The ball moved to the far end now and then, so the bot has long
		# runs well away from it (where it tricks).
		if i % 240 == 0 and mgr.state == "play":
			side = -side
			ball.reset_to(Vector3(0, SocBall.RADIUS + 0.1, side * 40.0))
		await physics_frame
		for c in [car, enemy]:
			if (c as RCCar).air_trick != "" and (c as RCCar)._trick_t < 0.02:
				started += 1
				if (c as RCCar).global_position.distance_to(ball.global_position) < SocAI.TRICK_FAR - 3.0:
					near += 1
		if mgr.state != "play":
			await _until_play()
	for a in mgr.ais:
		hops += a.trick_hops
	var banked := er.tricks_banked + rig.tricks_banked
	# (Banking itself is the same code as yours, checked above; a bot's
	# trick can also end sloppy, so only that they trick is asked here.)
	_ok(started > 0, "bots do tricks (%d started, %d banked, %d hops)" % [started, banked, hops])
	_ok(near == 0, "...only far from the ball (%d started near it)" % near)
