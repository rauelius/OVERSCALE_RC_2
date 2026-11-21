extends SceneTree
## (Nov 20, Rauel: design/basher-big-combo-nov20.md) Basher Park round 2:
##   combs:  rows of honeycombs laid in the park; one fills the gauge like
##           racing's and adds +10 to a running combo
##   trick:  Y in the air with no rail in reach: racing's air trick, scored
##           into the combo with its name; brighter look (1.5x)
##   sloppy: landing while it's still turning loses the combo
##   show:   a combo past 25,000: Grey watches, ring on the ground; banked:
##           Grey cheers, fireworks; a bail: Grey leaves, ring fades
## Run: godot --headless --fixed-fps 60 -s tools/tests/basher_big_combo_test.gd
const SCENE := "res://scenes/basher/airport.tscn"
var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "combs"
var fails := 0
var checks := 0
var mark := 0
var seen := {}


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	main = load(SCENE).instantiate()
	root.add_child(main)


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 60:
		_ok(false, "phase %s timed out" % phase)
		return _end()
	if mgr == null:
		var found := main.find_children("*", "StuntManager", true, false)
		if found.is_empty():
			return false
		mgr = found[0] as StuntManager
		return false
	car = mgr.car
	rig = mgr.rig
	if car == null or rig == null or not mgr.running:
		return false
	match phase:
		"combs":
			# (Nov 21) The portrait: a pose (happy / laughing until the pose
			# art is in) on a clean landing, worried on a sloppy one.
			mgr.hud.face_pose()
			var k1: String = mgr.hud.face._custom
			mgr.hud.face_pose()
			var k2: String = mgr.hud.face._custom
			_ok(mgr.hud.face.visible and k1 != "" and k2 != "" and k1 != k2, "a clean landing shows a pose, a different one each time (%s, %s)" % [k1, k2])
			mgr.hud.face_lost("SLOPPY LANDING")
			_ok(mgr.hud.face._custom == "worried", "a sloppy landing: worried")
			var holder := main.get_node_or_null("BasherCombs")
			var n := holder.get_child_count() if holder else 0
			_ok(n >= 20 and n <= 40, "honeycombs laid in rows: %d" % n)
			if n > 0:
				var comb := holder.get_child(0) as Honeycomb
				_ok(comb.respawn_time == 20.0 and not comb.speed_combs, "they grow back after 20 s and don't add top speed")
				car.boost = 0.0
				rig._add_trick("test", "TEST", 100.0)
				var base := rig.combo_base
				comb._on_body_entered(car)
				_ok(car.boost >= RCCar.COMB_METER - 0.1, "a comb fills the gauge like racing (%.0f)" % car.boost)
				_ok(is_equal_approx(rig.combo_base, base + 10.0), "a comb adds +10 to the running combo")
				_ok(car.combs == 0, "no top-speed combs in Basher Park")
				rig._clear_combo()
			phase = "lift"
		"lift":
			car.global_position += Vector3.UP * 16.0
			car.velocity = Vector3.ZERO
			mark = t
			phase = "trick"
		"trick":
			if not seen.has("press"):
				if not rig._air:
					return false
				seen["press"] = t
				_ok(not car.air_trick_blocked, "high in the air: no rail in reach, Y is a trick")
				Input.action_press(car.input_prefix + "stunt_lock")
				return false
			if t - int(seen.press) == 2:
				Input.action_release(car.input_prefix + "stunt_lock")
			if t - int(seen.press) == 40:
				_ok(rig.combo_names.size() >= 1, "the air trick went into the combo: %s" % str(rig.combo_names))
				_ok(rig.combo_base >= StuntRig.FLIP_POINTS, "worth a flip's points (%.0f)" % rig.combo_base)
				_ok(car._fx.trick_gain >= 1.5, "brighter look in Basher Park (x%.1f)" % car._fx.trick_gain)
				phase = "sloppy_lift"
		"sloppy_lift":
			if rig._air:
				return false   # (wait until it's down)
			rig._clear_combo()
			car.global_position += Vector3.UP * 16.0
			car.velocity = Vector3.ZERO
			seen.erase("press")
			phase = "sloppy"
		"sloppy":
			if not seen.has("press"):
				if not rig._air:
					return false
				seen["press"] = t
				rig._add_trick("keep", "KEEP", 100.0)   # (a combo to lose)
				Input.action_press(car.input_prefix + "stunt_lock")
				return false
			if t - int(seen.press) == 2:
				Input.action_release(car.input_prefix + "stunt_lock")
			if t - int(seen.press) == 6:
				_ok(car.air_trick != "", "a second trick is turning")
				# Straight down onto the ground below while it turns.
				var space := car.get_world_3d().direct_space_state
				var q := PhysicsRayQueryParameters3D.create(car.global_position, car.global_position + Vector3.DOWN * 60.0)
				q.exclude = [car.get_rid()]
				var hit := space.intersect_ray(q)
				if hit:
					car.global_position = (hit.position as Vector3) + Vector3.UP * 0.5
				car.velocity = Vector3.DOWN * 8.0
			if t - int(seen.press) > 6 and not rig._air and not seen.has("landed"):
				seen["landed"] = t
				_ok(not rig.in_combo(), "landing early in a trick lost the combo (sloppy)")
				_ok(is_equal_approx(car.air_trick_time, 0.45) and is_equal_approx(car.air_trick_land_ok, 0.6), "(Nov 21) Basher's tricks take 0.45 s; 60% round counts")
				phase = "late_lift"
		# (Nov 21, Rauel: landings too strict) Down with the trick 70% round:
		# it counts (full points) and the combo stays.
		"late_lift":
			if rig._air:
				return false
			rig._clear_combo()
			car.global_position += Vector3.UP * 16.0
			car.velocity = Vector3.ZERO
			seen.erase("press")
			seen.erase("landed")
			phase = "late"
		"late":
			if not seen.has("press"):
				if not rig._air:
					return false
				seen["press"] = t
				rig._add_trick("keep", "KEEP", 100.0)
				Input.action_press(car.input_prefix + "stunt_lock")
				return false
			if t - int(seen.press) == 2:
				Input.action_release(car.input_prefix + "stunt_lock")
			if t - int(seen.press) == 6:
				_ok(car.air_trick != "", "a trick is turning")
				car._trick_t = car.air_trick_time * 0.7
				var space := car.get_world_3d().direct_space_state
				var q := PhysicsRayQueryParameters3D.create(car.global_position, car.global_position + Vector3.DOWN * 60.0)
				q.exclude = [car.get_rid()]
				var hit := space.intersect_ray(q)
				if hit:
					car.global_position = (hit.position as Vector3) + Vector3.UP * 0.5
				car.velocity = Vector3.DOWN * 8.0
			if t - int(seen.press) > 6 and not rig._air and not seen.has("landed"):
				seen["landed"] = t
				_ok(rig.combo_names.size() >= 2, "landing 70%% round: the trick counts and the combo stays (%s)" % str(rig.combo_names))
				phase = "show"
		"show":
			if not seen.has("arm"):
				seen["arm"] = t
				rig._add_trick("big", "BIG", 26000.0)
				return false
			if t - int(seen.arm) == 30:
				var d: Variant = car.get_meta("race_drone") if car.has_meta("race_drone") else null
				_ok(mgr._show.armed, "past 25,000: the show is ready")
				_ok(d != null and is_instance_valid(d) and str(d.get("_mode")) == "watch", "Grey flew in to watch")
				_ok(mgr._show._ring.visible, "the ring glows on the ground")
				rig._bank()
				seen["bank"] = t
			if seen.has("bank") and t - int(seen.bank) == 90:
				var bursts := mgr._show.find_children("*", "CPUParticles3D", true, false).size()
				_ok(not mgr._show.armed, "banked: the show played")
				var dc: Variant = car.get_meta("race_drone") if car.has_meta("race_drone") else null
				_ok(dc != null and is_instance_valid(dc) and str(dc.get("_mode")) == "cheer", "Grey came down to cheer")
				_ok(bursts >= 1, "fireworks went off (%d bursts so far)" % bursts)
				rig._add_trick("big2", "BIG", 26000.0)
				_ok(mgr._show.armed, "a second 25,000 combo: armed again")
				rig._lose("BAIL")
				seen["bail"] = t
			if seen.has("bail") and t - int(seen.bail) == 60:
				_ok(not mgr._show.armed and not mgr._show._ring.visible, "a bail: the ring fizzled out")
				var d2: Variant = car.get_meta("race_drone") if car.has_meta("race_drone") else null
				_ok(d2 == null or not is_instance_valid(d2) or int(d2.get("_phase")) == 2, "and Grey flew off (%s)" % ("gone" if d2 == null or not is_instance_valid(d2) else "mode %s phase %s" % [d2.get("_mode"), d2.get("_phase")]))
				return _end()
	return false


func _end() -> bool:
	Input.action_release(car.input_prefix + "stunt_lock") if car else null
	print("%s: %d checks, %d failed" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(1 if fails else 0)
	return true
