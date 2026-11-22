class_name TourBoss
extends Node
## A Connecticut Tour boss on its car (child of the RCCar; the TourDirector
## adds it). Until their own models exist (Rauel, Oct 14) Eliza drives a
## solid-black Bungler (Noah's car) and Shen a solid-black Sneak Trick
## (Snakes' car), a size up. The boss is tougher by its armor (a 300 HP
## boss takes a third of each hit, so the health bar still runs 100 to 0) and
## drives with the Battlesville AI; this adds its phases and attacks
## (the doc's, simplified for the stand-ins):
##   Eliza Viento, Mr. Lumpy (300 HP; the doc's 2,000):
##     The Cookout     Grill Seeker: two homing rockets; Hot Coals behind her
##     Turn Up the Heat (65%) Flame Feast: a cone of fire ahead; more coals
##     It's Coffee Time (30%) faster; Family Recipe: a ring of boiling coffee
##       spreading out from her (jump it); after each one her engine's open
##       for 3 s (double damage)
##   Shen Viento, Blood Hornet (was the Overlord; 540 HP; the doc's 3,600):
##     The Welcome Committee  Executive Order: six homing rockets
##     70%  Royal Decree: a heavy shell; Power Grab: drains your special
##     45%  Hostile Environment: live floor patches round you
##     20%  Checkmate: shielded for 4 s while a barrage comes down
## Its own special meter stays empty (the stand-ins' specials aren't its).


## Their lines (Rauel's recordings, Oct 15; TourVoice), [voice id, text]:
## the phase changes (and Eliza's last stand) show in the panel; the barks
## (hurt, taunt, attacks, grunts) are voice only, now and then.
const LINES := {
	"eliza": {
		"phases": [["eliza_phase_01", "Oh, you like it hot? Let's turn up the heat!"],
			["eliza_phase_02", "That's it. It's coffee time. Hope you take it black!"]],
		"low": ["eliza_low_01", "Shen! You said this would be easy!"],
		"hurt": [["eliza_hurt_01", "Hey! That's my good bumper!"],
			["eliza_hurt_02", "You scratched Mr. Lumpy? Oh, you're gonna pay for that."],
			["eliza_hurt_03", "You fight like my ex-husband!"]],
		"taunt": [["eliza_taunt_01", "Order up!"], ["eliza_taunt_02", "Too hot to handle, hon?"], ["eliza_taunt_03", "Extra cream!"]],
		"grunt": [["eliza_fx_hit_01", ""], ["eliza_fx_hit_02", ""]],
		"seeker": [["eliza_attack_seeker_01", "Here, have a taste!"]],
		"coals": [["eliza_attack_coals_01", "Watch your step, sweetie. The coals are hot."]],
		"flame": [["eliza_attack_flame_01", "Come and get it!"]],
		"recipe": [["eliza_attack_recipe_01", "Family recipe! Grandma Viento's finest!"]]},
	"shen": {
		"phases": [["shen_boss_phase_01", "You've scratched the paint. Lord Shen is done playing nice."],
			["shen_boss_phase_02", "Do you know how long it took me to build this? Stop. Breaking. It."],
			["shen_boss_phase_03", "Checkmate. Well... nearly. Do hold still."]],
		"hurt": [["shen_boss_hurt_01", "That's coming out of your first paycheck."],
			["shen_boss_hurt_02", "Do you have any idea what this paint cost?"],
			["shen_boss_hurt_03", "Oh, you're enjoying this. How sweet."]],
		"taunt": [["shen_boss_taunt_01", "Too slow."], ["shen_boss_taunt_02", "Did that sting? It was meant to."], ["shen_boss_taunt_03", "Tsk. Sloppy."]],
		"grunt": [["shen_fx_hit_01", ""], ["shen_fx_hit_02", ""], ["shen_fx_hit_03", ""]],
		"big": [["shen_fx_hit_big_01", ""]],
		"order": [["shen_boss_order_01", "By executive order: sit down."]],
		"grab": [["shen_boss_grab_01", "Lord's privilege. Lord Shen will be taking that special."]]},
}
## A hurt line for this much damage in a moment (out of 100), a grunt for a
## hit of GRUNT_HIT; a taunt when they hit you for TAUNT_HIT. Hurt and taunt
## lines at least TALK_GAP apart.
const HURT_DAMAGE := 6.0
const GRUNT_HIT := 2.5
const BIG_HIT := 12.0
const TAUNT_HIT := 5.0
const TALK_GAP := 6.0
const LOW := 0.15
## (Oct 29, Rauel) A boss's car is bigger than normal (their own car,
## normal size, everywhere else).
const SIZE := 3.0   # (Nov 20, Rauel: 3x, was 2x: more intimidating, easier to hit)
## (Nov 22, Rauel) Top speed against a normal car's; the engine's pitch.
const SPEED_MUL := 0.9
const ENGINE_PITCH := 0.7
## Barely moving this long while driving (wedged at 3x): put back at a safe
## spot, no damage.
const STUCK_TIME := 4.0
const STUCK_MOVE := 2.0   # (metres across the ground in STUCK_TIME: barely moving)
const BLACK := Color(0.03, 0.03, 0.035)

var kind := "eliza"
var director: TourDirector
var car: RCCar
var rig: BattleRig
var phase := 0
var _base_armor := 1.0
var _t := {}
var _open_left := 0.0
var _info: Dictionary
var _lines: Dictionary
var _now := 0.0
var _hurt_acc := 0.0
var _last_talk := -INF
var _low_said := false


func _ready() -> void:
	car = get_parent() as RCCar
	rig = car.battle as BattleRig
	_info = CTTour.BOSSES[kind]
	car.set_meta("boss", true)
	var diff: Array = CTTour.DIFF[CTTour.difficulty()]
	rig.armor = 100.0 / float(_info.hp) * float(diff[1])
	_base_armor = rig.armor
	rig.base_size = SIZE
	rig.set_size(SIZE)
	# (Nov 22, Rauel: "Eliza is supposed to be 3x her size, but is her normal
	# size") Placing a car (and every put-back) runs RCCar.respawn(), which
	# sets the body's scale back to 1.0: the rig said 3x (hit size, mass),
	# the car was drawn normal. The boss puts its size back at once, the
	# whole fight (Noah's GIANT special is left as it is).
	car.respawned.connect(_keep_size)
	_raise_tags.call_deferred()
	_route_round_low.call_deferred()
	# (Oct 29: their own cars in their own colours; the stand-ins were black.)
	# (Nov 22, Rauel: 10% under a normal car's top speed at 3x; was 5% over.)
	car.set_meta("normal_max_speed", car.max_speed)
	car.max_speed *= SPEED_MUL
	var audio := car.get_node_or_null("CarAudio")
	if audio and "pitch_mul" in audio:
		audio.set("pitch_mul", ENGINE_PITCH)   # (a deeper engine, engine only)
	_lines = LINES.get(kind, {})
	rig.damaged.connect(_on_hurt)
	if director and director.mgr.player:
		(director.mgr.player.battle as BattleRig).damaged.connect(_on_player_hit)
	_t = {"seeker": 6.0, "coals": 4.0, "feast": 8.0, "recipe": 5.0, "order": 5.0, "decree": 7.0, "grab": 12.0, "env": 6.0, "mate": 1.0, "ammo": 0.0}
	if director:
		director.boss_phase(str(_info.first_phase))


## Solid black, every part (Rauel, Oct 14, for the stand-in cars; unused
## since the bosses have their own cars).
func _blacken(n: Node) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = BLACK
	m.metallic = 0.5
	m.roughness = 0.32
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if (mi as Node).name.begins_with("Tag"):
			continue
		(mi as MeshInstance3D).material_override = m


## The 3x body, back after anything set it to 1.0.
func _keep_size() -> void:
	if rig == null:
		return
	_tag_t -= get_physics_process_delta_time()
	if _tag_t <= 0.0:
		_tag_t = 1.0
		_raise_tags()
	if not is_equal_approx(rig.size_scale, SIZE):
		rig.set_size(SIZE)
	var body := car.get_node_or_null("Body") as Node3D
	if body and not body.scale.is_equal_approx(Vector3.ONE * SIZE):
		body.scale = Vector3.ONE * SIZE


## The name tag and health bar just above the 3x roof (they sit at 2.4 m
## over a normal car).
func _raise_tags() -> void:
	var body := car.get_node_or_null("Body") as Node3D
	if body == null:
		return
	var box := AABB()
	var first := true
	var inv := car.global_transform.affine_inverse()
	for m in body.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := inv * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	for ch in car.get_children():
		if ch is Label3D or ch is Sprite3D:
			var y := (ch as Node3D).position.y
			if is_equal_approx(y, 2.4) or ch.has_meta("boss_tag"):
				ch.set_meta("boss_tag", true)
				(ch as Node3D).position.y = box.end.y + TAG_ABOVE


## The boss's AI leaves out routes too low for the 3x car.
func _route_round_low() -> void:
	var ai := car.get_node_or_null("BattleAI")
	var col := car.get_node_or_null("Collision") as CollisionShape3D
	if ai and ai.has_method("set_clear_height") and col and col.shape is CapsuleShape3D:
		ai.call("set_clear_height", col.position.y + (col.shape as CapsuleShape3D).height * 0.5 + 0.3)


const TAG_ABOVE := 0.5
var _tag_t := 0.0
var _stuck_t := 0.0
var _stuck_from := Vector3.ZERO


## Wedged somewhere at 3x: back to a safe spot after STUCK_TIME.
func _watch_stuck(delta: float) -> void:
	if rig.stun_kind != "" or _drone_busy():
		_stuck_t = 0.0
		return
	if _stuck_t == 0.0:
		_stuck_from = car.global_position
	_stuck_t += delta
	var moved := car.global_position - _stuck_from
	if Vector2(moved.x, moved.z).length() > STUCK_MOVE:   # (across the ground: a wedged car bobs)
		_stuck_t = 0.0
	elif _stuck_t >= STUCK_TIME:
		_stuck_t = 0.0
		_unwedge()


## Wedged: down at the nearest open route point 8-40 m away (one its 3x
## size fits), facing on along the route; else the latest safe spot.
var unwedged := 0


func _unwedge() -> void:
	unwedged += 1
	var ai := car.get_node_or_null("BattleAI")
	var pos := car.global_position
	var best := -1
	var bd := INF
	if ai:
		var nav: Array = ai.get("_nav")
		for i in nav.size():
			if ai.call("_is_blocked", i):
				continue
			var d := (nav[i] as Vector3).distance_to(pos)
			if d >= 8.0 and d <= 40.0 and d < bd:
				bd = d
				best = i
	if best < 0:
		rig.put_back()
		return
	var nav2: Array = ai.get("_nav")
	var links: Array = ai.get("_links")
	var at: Vector3 = nav2[best]
	var to := at + (at - pos).normalized() * 5.0
	if not (links[best] as Array).is_empty():
		to = nav2[(links[best] as Array)[0]]
	var fwd := to - at
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = Vector3.FORWARD
	rig.put_back_to(Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), at))


func _drone_busy() -> bool:
	return car.has_meta("rescue_drone")


func _physics_process(delta: float) -> void:
	if rig == null or rig.wrecked or not car.controls_enabled:
		return
	_keep_size()
	_watch_stuck(delta)
	rig.special = 0.0
	_now += delta
	_hurt_acc = maxf(_hurt_acc - delta * 2.0, 0.0)
	# Plenty of rockets for the AI's own weapon use.
	_t.ammo -= delta
	if _t.ammo <= 0.0:
		_t.ammo = 12.0
		rig.give_ammo("missile", 2)
		rig.give_ammo("homing", 1)
	_check_phase()
	for k in _t:
		_t[k] -= delta
	if _open_left > 0.0:
		_open_left -= delta
		rig.armor = _base_armor * 2.0
		if _open_left <= 0.0:
			rig.armor = _base_armor
	var foe := _target()
	if foe == null:
		return
	match kind:
		"eliza":
			_eliza(foe)
		"shen":
			_shen(foe)


func _check_phase() -> void:
	var phases: Array = _info.phases
	var frac := rig.health / 100.0
	while phase < phases.size() and frac <= float(phases[phase][0]):
		director.boss_phase(str(phases[phase][1]))
		phase += 1
		var pl: Array = _lines.get("phases", [])
		if phase - 1 < pl.size():
			director.boss_speech([pl[phase - 1]])
		if kind == "eliza" and phase == 2:
			car.max_speed *= 1.15
			car.boost_speed *= 1.15
	if _lines.has("low") and not _low_said and frac <= LOW and frac > 0.0:
		_low_said = true
		director.boss_speech([_lines.low])


# ------------------------------------------------------------ their voices
## A bark from LINES[kind][what] (voice only).
func _bark(what: String, cooldown: float, prio := 1) -> bool:
	if director == null or not _lines.has(what):
		return false
	var ids: Array = []
	for l in _lines[what]:
		ids.append(str(l[0]))
	return director.boss_bark(what, ids, cooldown, prio)


## A hit on the boss: a grunt, or now and then a line.
func _on_hurt(amount: float, _by: Node) -> void:
	if rig.wrecked or director == null:
		return
	_hurt_acc += amount
	if amount >= BIG_HIT and _bark("big", 8.0, 2):
		return
	if _hurt_acc >= HURT_DAMAGE and _now - _last_talk >= TALK_GAP:
		_hurt_acc = 0.0
		if _bark("hurt", TALK_GAP):
			_last_talk = _now
			return
	if amount >= GRUNT_HIT:
		_bark("grunt", 4.0, 0)


## The boss hitting you: now and then a taunt.
func _on_player_hit(amount: float, by: Node) -> void:
	if by != car or rig.wrecked or amount < TAUNT_HIT or _now - _last_talk < TALK_GAP:
		return
	if _bark("taunt", TALK_GAP):
		_last_talk = _now


func _target() -> RCCar:
	var p := director.mgr.player
	if p and not (p.battle as BattleRig).wrecked:
		return p
	return null


# ------------------------------------------------------------ Eliza
func _eliza(foe: RCCar) -> void:
	var d := car.global_position.distance_to(foe.global_position)
	if _t.seeker <= 0.0 and d < 110.0:
		_t.seeker = 9.0 if phase == 0 else 7.0
		_rockets(foe, 2, "homing")
		_bark("seeker", 35.0)
	if _t.coals <= 0.0:
		_t.coals = 7.0 if phase == 0 else 4.0
		_hot_coals()
		_bark("coals", 40.0)
	if phase >= 1 and _t.feast <= 0.0 and d < 16.0:
		_t.feast = 8.0
		_flame_feast()
		_bark("flame", 30.0)
	if phase >= 2 and _t.recipe <= 0.0 and d < 40.0:
		_t.recipe = 10.0
		var r := CoffeeRing.new()
		r.owner_car = car
		car.get_parent().add_child(r)
		r.global_position = car.global_position
		_bark("recipe", 30.0)
		get_tree().create_timer(1.8, false).timeout.connect(func():
			if is_instance_valid(car) and not rig.wrecked:
				_open_left = 3.0
				director.toast("HER ENGINE'S OPEN!", "hit her now: double damage", 2.5))


func _hot_coals() -> void:
	var h := BattleHazard.new()
	h.kind = "damage"
	h.extent = Vector3(2.4, 1.0, 2.4)
	h.dps = 16.0
	h.fx = "smoke"
	car.get_parent().add_child(h)
	h.global_position = car.global_position - (-car.global_basis.z) * 3.0 + Vector3.UP * 0.6
	var glow := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.4
	cm.bottom_radius = 2.4
	cm.height = 0.08
	glow.mesh = cm
	glow.material_override = Weapons.lit(Color(1.0, 0.35, 0.08), 0.6, 2.4)
	h.add_child(glow)
	glow.position.y = -0.55
	get_tree().create_timer(6.0, false).timeout.connect(h.queue_free)


func _flame_feast() -> void:
	var fwd := -car.global_basis.z
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not BattleFX.is_alive(o):
			continue
		var to := o.global_position - car.global_position
		if to.length() < 16.0 and fwd.dot(to.normalized()) > 0.7:
			BattleFX.hurt(o, 16.0, car, (to.normalized() + Vector3.UP * 0.5) * 8.0, "boss")
	var fire := Weapons.puffs(Color(1.0, 0.45, 0.1, 0.8), 60, 0.6, 0.9)
	fire.direction = fwd
	fire.spread = 22.0
	fire.initial_velocity_min = 18.0
	fire.initial_velocity_max = 26.0
	fire.gravity = Vector3(0, 2, 0)
	fire.one_shot = true
	fire.explosiveness = 0.6
	car.get_parent().add_child(fire)
	fire.global_position = car.global_position + Vector3.UP * 1.0 + fwd * 2.0
	fire.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(fire.queue_free)
	Weapons.play_at(car.get_parent(), car.global_position, "surge_start", 0.0)


# ------------------------------------------------------------ Shen
func _shen(foe: RCCar) -> void:
	var d := car.global_position.distance_to(foe.global_position)
	if phase >= 3:
		if _t.mate <= 0.0:
			_t.mate = 16.0
			_checkmate(foe)
	if _t.order <= 0.0 and d < 130.0:
		_t.order = 10.0 if phase < 2 else 8.0
		director.mgr.hud.feed("SHEN: EXECUTIVE ORDER", Color(0.85, 0.6, 1.0))
		_rockets(foe, 6, "homing")
		_bark("order", 45.0)
	if phase >= 1 and _t.decree <= 0.0 and d < 90.0:
		_t.decree = 8.0
		var fwd := (foe.global_position - car.global_position).normalized()
		var s := BattleShot.fire(car, "shell", car.global_position + Vector3.UP * 1.4 + fwd * 2.5, fwd + Vector3.UP * 0.05, 60.0)
		s.target = foe
		s.turn_rate = 0.8
	if phase >= 1 and _t.grab <= 0.0:
		_t.grab = 15.0
		var fr := foe.battle as BattleRig
		fr.special = maxf(fr.special - 35.0, 0.0)
		director.toast("POWER GRAB", "Shen drained your special", 2.0)
		_bark("grab", 50.0)
	if phase >= 2 and _t.env <= 0.0:
		_t.env = 14.0
		for k in 3:
			var h := BattleHazard.new()
			h.kind = "damage"
			h.extent = Vector3(3.0, 1.0, 3.0)
			h.dps = 20.0
			h.fx = "sparks"
			car.get_parent().add_child(h)
			var a := randf() * TAU
			h.global_position = foe.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 12.0) + Vector3.UP * 0.6
			get_tree().create_timer(5.0, false).timeout.connect(h.queue_free)
		director.toast("HOSTILE ENVIRONMENT", "live floor round you", 2.0)


func _checkmate(foe: RCCar) -> void:
	rig.make_invincible(4.0)
	director.mgr.hud.message("CHECKMATE", "", Color(0.85, 0.5, 1.0), 1.6)
	for k in 4:
		get_tree().create_timer(0.8 * k, false).timeout.connect(func():
			if is_instance_valid(car) and not rig.wrecked and is_instance_valid(foe):
				_rockets(foe, 3, "homing")
				BattleSpecials._ring_wave(car, 14.0, 10.0, 10.0, Color(0.7, 0.4, 1.0), "boss"))


func _rockets(foe: Node3D, n: int, kind_: String) -> void:
	var up := car.global_basis.y
	for k in n:
		var side := car.global_basis.x * (float(k) - (n - 1) * 0.5) * 0.9
		var dir := (-car.global_basis.z + up * 0.5 + side * 0.2).normalized()
		var s := BattleShot.fire(car, kind_, car.global_position + up * 1.6 + side, dir, 40.0)
		s.target = foe
	Weapons.play_at(car.get_parent(), car.global_position, "dart_fire", -4.0)


## Family Recipe: a ring of boiling coffee that spreads out from where she
## was. It hits each car once as it passes, unless that car's in the air.
class CoffeeRing extends Node3D:
	var owner_car: Node3D
	var radius := 2.0
	const MAX_R := 30.0
	const SPEED := 16.0
	const DAMAGE := 22.0
	var _hit := {}
	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 64
		_mesh.mesh = tm
		_mat = Weapons.lit(Color(0.45, 0.25, 0.1), 0.4, 1.4)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mesh.material_override = _mat
		add_child(_mesh)
		var steam := Weapons.puffs(Color(0.9, 0.85, 0.8, 0.5), 30, 0.8, 0.7)
		steam.direction = Vector3.UP
		add_child(steam)
		steam.emitting = true

	func _physics_process(delta: float) -> void:
		radius += SPEED * delta
		_mesh.scale = Vector3(radius, 3.0, radius)
		_mat.albedo_color.a = clampf(1.0 - radius / MAX_R, 0.2, 0.9)
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var car := c as RCCar
			if car == owner_car or _hit.has(car) or not BattleFX.is_alive(car):
				continue
			var rel := car.global_position - global_position
			var d := Vector2(rel.x, rel.z).length()
			if absf(d - radius) < 1.6 and absf(rel.y) < 2.5:
				_hit[car] = true
				if car.is_on_floor():
					var away := Vector3(rel.x, 0, rel.z).normalized()
					BattleFX.hurt(car, DAMAGE, owner_car, (away + Vector3.UP * 0.6) * 10.0, "boss")
		if radius >= MAX_R:
			queue_free()
