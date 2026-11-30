extends Node
## Connecticut Tour, Level 7: the Meriden Daffodil Festival, "Field of
## Screams" (scene scenes/battle/tour/daffodil.tscn, built by
## tools/build_tour_daffodil.gd). Nine enemy cars, four at a time (Oct 23;
## they used to start all at once; the TourDirector does that from CTTour's
## counts). The level's secrets and
## events; the director calls setup / on_start / checklist / on_won /
## on_enemy_out.
##   The Grand Finale: open the three electrical control boxes (break the
##     cover, drive up to the switch), then shoot the switch at the
##     fireworks control station behind the midway: 25 s of fireworks from
##     the six marked launch points (and falling ones everywhere), three
##     stalls burst (weapons), two tents go up, the midway barricades go,
##     burning debris blocks three lanes. Achievements: Festival Disaster
##     (trigger it), Flowerworks (three enemies out during one).
##   The Ferris Wheel of Misfortune: break the four support fixtures round
##     its feet and the wheel tips over south onto the hay pyramid: anything
##     under it takes a crushing hit (Wheel of Unfortune: two enemies out by
##     it), it's a ring barricade from then on, and the sealed tunnel in its
##     deck is open (a full-health kit, a weapon crate; the AI's routes go
##     through). The fireworks set off a weakened wheel (one support down or
##     damaged) by themselves.
##   Around and Around: break the control booth's loose panel (the deck's
##     north-east corner), throw the maintenance switch: the wheel winds an
##     empty car down to the deck; drive on and the ride starts again; at
##     the top drive off north onto the maintenance platform behind the
##     WELCOME banner: plate 7/8 and three missiles. (Simplified: the car's
##     an open lift that stops at the top; no jump needed.)
##   Flower Power: break the five golden flowers in the order on the
##     gardening sign behind the bandshell (by colour); a wrong one and they
##     grow back. The irrigation vault comes up: the Pollen Apocalypse.
##   Pop Goes the Weasel: the popcorn machine marked S.V. in the food
##     court: break its three electrical connections, then shoot its switch:
##     it erupts (kernels everywhere): the Kernel Panic inside.
##   Best in Show: three golden ribbons (behind the bandshell, in a craft
##     case in the craft fair, under the miniature train's station) to the
##     Best in Show booth (the parking's south-east corner): Myra Rackham's
##     Bloom & Doom, hers once you win.
##   The level weapons (one use each): D-pad up (X on the keyboard)
##     releases one: the Pollen Apocalypse (15 s: a yellow haze, the
##     enemies take damage, aim worse and their homing loses its lock) and
##     the Kernel Panic (12 s of exploding popcorn falling on them).
##   Chaos Pressure: the enemy AI's skill goes up as they're thinned out
##     (7+ left: as set, 4-6: +0.06, 3 or fewer: +0.12).
## Also: the breakables (cars running into them break the light ones):
## speaker cabinets throw a shockwave, tent supports bring their canopy
## down (pinning cars under it), lemonade dispensers spill (skids),
## balloon stands let loose prize balls, ride panels set rides off (the
## teacups spin up, the train runs wild, the wheel lurches), the bandshell's
## main support brings its canopy down on the stage; the miniature train
## knocks cars aside.

const ID := "daffodil"
## (The builder's numbers: tools/build_tour_daffodil.gd.)
const PIVOT := Vector3(3, 4, -24.6)
const AXLE_L := Vector3(0, 20, -4.4)
const WHEEL_R := 14.0
const LIFT_HANG := 3.6
const LIFT_LOW := 5.95            # the lift's floor on the deck at the bottom
const MAINT := Rect2(0.4, -40.0, 5.2, 9.25)
const MAINT_Y := 34.4
const WRECK_C := Vector3(3, 0, -6)
const TRAIN_C := Vector2(0, -4)
const TRAIN_R := Vector2(17, 14.5)
const SHOW_DROP := Vector3(-30, 0, 80.8)
const STAGE := Rect2(-126, 54, 40, 20)
const SPIN_RUN := 0.12            # the wheel, radians a second
const SPIN_RIDE := 0.35
const FINALE_TIME := 25.0
const POLLEN_TIME := 15.0
const KERNEL_TIME := 12.0
const WEAPON_NAMES := {"pollen": "POLLEN APOCALYPSE", "kernel": "KERNEL PANIC"}

var director: TourDirector
var mgr: BattleManager
var world: Node

# the Ferris wheel
var rig: Node3D
var spin_node: Node3D
var gondolas: Array[Node3D] = []
var lift: AnimatableBody3D
var lift_angle := -PI * 0.5
var spin := 0.0
var hang := LIFT_HANG
var ride := "run"                 # run stopping lowering boarding raising up top down
var ride_t := 0.0
var _ride_to := 0.0
var lurch_t := 0.0
var booth_open := false
var supports_left := 4
var wheel_state := ""             # "" tilting falling down
var _wheel_by: Node
var wheel_kills := 0
# the Grand Finale
var covers_off := {}
var boxes_on := {}
var armed := false
var finale_left := 0.0
var finale_done := false
var finale_kills := 0
var _launch: Array = []
var _fall_t := 0.0
var _stray_done := false
var _siren: AudioStreamPlayer3D
# the secrets
var links_left := 3
var popcorn_open := false
var next_flower := 1
var flowers_done := false
var ribbons := 0
var show_open := false
var plate_now := false
var held: Array[String] = []
var pollen_left := 0.0
var kernel_left := 0.0
var _kernel_t := 0.0
var _pollen_tick := 0.0
var _pollen_fx: Array[Node] = []
var _fog := {}
# the train
var train_cars: Array[AnimatableBody3D] = []
var train_a := -PI * 0.5
var train_speed := 7.0
var train_state := "run"          # run fast stopped crushed
var train_state_t := 0.0
var _train_hit := {}
# the rest
var _prev_speed := {}
var _puddles: Array = []
var _slip_cd := {}
var _base_skill := {}
var chaos_level := 0
var _chaos_t := 0.0
var _obj_t := 0.0
var _tents_down := {}
var _shell_down := false
var _flower_scales := {}
var _t := 0.0
var _debris_n := 0


func setup(d: TourDirector) -> void:
	director = d
	mgr = d.mgr
	world = get_parent()
	rig = _first("tour_ferris_rig") as Node3D
	if rig:
		spin_node = rig.get_node("Spin") as Node3D
	for g in get_tree().get_nodes_in_group("tour_gondola"):
		gondolas.append(g as Node3D)
	lift = _first("tour_ferris_lift") as AnimatableBody3D
	if lift:
		lift_angle = float(lift.get_meta("angle", -PI * 0.5))
	for c in get_tree().get_nodes_in_group("tour_train_car"):
		train_cars.append(c as AnimatableBody3D)
	train_cars.sort_custom(func(a, b): return int(a.get_meta("index")) < int(b.get_meta("index")))
	_hook("tour_ferris_support", _on_ferris_support)
	_hook("tour_booth_panel", _on_booth_panel)
	_hook("tour_fw_cover", _on_cover)
	_hook("tour_fw_switch", _on_fw_switch)
	_hook("tour_popcorn_link", _on_popcorn_link)
	_hook("tour_popcorn_switch", _on_popcorn_switch)
	_hook("tour_golden_flower", _on_flower)
	_hook("tour_speaker", _on_speaker)
	_hook("tour_tent_support", _on_tent_support)
	_hook("tour_lemonade", _on_lemonade)
	_hook("tour_balloons", _on_balloons)
	_hook("tour_ride_panel", _on_ride_panel)
	_hook("tour_craft_case", _on_case)
	_hook("tour_bandshell_support", _on_bandshell)
	for f in get_tree().get_nodes_in_group("tour_golden_flower"):
		for mi in (f as Node).find_children("*", "MeshInstance3D", true, false):
			_flower_scales[mi] = (mi as Node3D).scale
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	for it in get_tree().get_nodes_in_group("daffodil_items"):
		it.connect("picked", _on_ditem)
	world.child_entered_tree.connect(_on_world_child)
	_place_wheel()
	_objectives()


func _hook(group: String, f: Callable) -> void:
	for p in get_tree().get_nodes_in_group(group):
		(p as TourProp).broken.connect(f)


func _first(group: String) -> Node:
	var l := get_tree().get_nodes_in_group(group)
	return l[0] if not l.is_empty() else null


func on_start() -> void:
	# The WELCOME banner catches fire.
	for m in get_tree().get_nodes_in_group("tour_banner_fire"):
		var fire := Weapons.puffs(Color(1.0, 0.55, 0.15), 40, 1.2, 1.4)
		fire.direction = Vector3.UP
		fire.spread = 25.0
		fire.initial_velocity_min = 1.0
		fire.initial_velocity_max = 3.0
		fire.gravity = Vector3(0, 2.5, 0)
		fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fire.emission_box_extents = Vector3(3.0, 1.5, 0.2)
		(m as Node3D).add_child(fire)
		fire.emitting = true
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = 2.0
		l.omni_range = 12.0
		(m as Node3D).add_child(l)
		# (Nov 23, Q25) The nodes' own methods, not a lambda holding them: a
		# lambda kept the nodes after a scene change freed them ("Lambda capture
		# ... was freed" in the log); a method's hookup goes with its node.
		var out := get_tree().create_timer(40.0, false)
		out.timeout.connect(fire.set.bind("emitting", false))
		out.timeout.connect(l.queue_free)
	var banner := _first("tour_banner")
	if banner:
		var cloth := banner.get_node_or_null("Cloth") as MeshInstance3D
		if cloth and cloth.material_override is StandardMaterial3D:
			var m := cloth.material_override as StandardMaterial3D
			var tw := create_tween()
			tw.tween_property(m, "albedo_color", Color(0.25, 0.2, 0.12), 40.0)
	director.transmit("SHEN VIENTO", "Oh, this should be good.", 3.5, "shen_daffodil_banner_01")


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or mgr == null:
		return
	_t += delta
	_rams()
	_ferris_tick(delta)
	_train_tick(delta)
	_puddle_tick(delta)
	_finale_tick(delta)
	_weapons_tick(delta)
	_chaos_tick(delta)
	_secrets_tick()
	_obj_t -= delta
	if _obj_t <= 0.0 and (finale_left > 0.0 or pollen_left > 0.0 or kernel_left > 0.0):
		_obj_t = 0.5
		_objectives()


func _player() -> RCCar:
	return mgr.player


func _alive(c: Node) -> bool:
	return is_instance_valid(c) and BattleFX.is_alive(c)


## Cars running into the breakables.
func _rams() -> void:
	for c in mgr.cars:
		if not is_instance_valid(c):
			continue
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				(col as TourProp).battle_ram(c, sp)


func _objectives() -> void:
	var lines: Array[String] = []
	if finale_left > 0.0:
		lines.append("THE GRAND FINALE  %ds" % ceili(finale_left))
	elif finale_done:
		lines.append("GRAND FINALE: DONE")
	elif armed:
		lines.append("FIREWORKS ARMED: SHOOT THE STATION SWITCH")
	else:
		lines.append("FIREWORKS CONTROL BOXES  %d/3" % boxes_on.size())
	lines.append("THE WHEEL'S DOWN" if wheel_state == "down" else "FERRIS SUPPORTS  %d/4" % (4 - supports_left))
	match ride:
		"stopping", "lowering":
			lines.append("AN EMPTY CAR'S COMING DOWN")
		"boarding":
			lines.append("DRIVE ONTO THE EMPTY CAR")
		"top":
			lines.append("AT THE TOP: OFF ONTO THE PLATFORM")
	if show_open:
		lines.append("BEST IN SHOW: OPEN")
	elif ribbons > 0:
		lines.append("RIBBONS  %d/3%s" % [ribbons, "  → BEST IN SHOW BOOTH" if ribbons >= 3 else ""])
	if next_flower > 1 and not flowers_done:
		lines.append("GOLDEN FLOWERS  %d/5" % (next_flower - 1))
	if links_left < 3 and not popcorn_open:
		lines.append("POPCORN WIRES  %d/3" % (3 - links_left))
	for w in held:
		lines.append("%s: D-PAD UP" % WEAPON_NAMES[w])
	if pollen_left > 0.0:
		lines.append("POLLEN CLOUD  %ds" % ceili(pollen_left))
	if kernel_left > 0.0:
		lines.append("KERNEL PANIC  %ds" % ceili(kernel_left))
	if plate_now:
		lines.append("PLATE 7/8 FOUND")
	director.set_objectives(lines)


# ------------------------------------------------------------ the Ferris wheel
func _ferris_tick(delta: float) -> void:
	if rig == null or wheel_state != "":
		return
	match ride:
		"run":
			lurch_t = maxf(lurch_t - delta, 0.0)
			spin += SPIN_RUN * delta * (5.0 if lurch_t > 0.0 else 1.0)
		"stopping":
			spin = move_toward(spin, _ride_to, 0.8 * delta)
			if is_equal_approx(spin, _ride_to):
				ride = "lowering"
				Weapons.play_at(world, lift.global_position, "creak_loop", -4.0)
		"lowering":
			hang = move_toward(hang, LIFT_LOW, 1.3 * delta)
			if is_equal_approx(hang, LIFT_LOW):
				ride = "boarding"
				ride_t = 0.0
				_objectives()
		"boarding":
			ride_t = ride_t + delta if _on_lift() else 0.0
			if ride_t > 1.2:
				ride = "raising"
				director.toast("THE RIDE'S BACK ON", "hold on: off at the top, onto the platform behind the banner")
		"raising":
			hang = move_toward(hang, LIFT_HANG, 1.6 * delta)
			if is_equal_approx(hang, LIFT_HANG):
				ride = "up"
				_ride_to = _ride_to + PI
		"up":
			spin = move_toward(spin, _ride_to, SPIN_RIDE * delta)
			if is_equal_approx(spin, _ride_to):
				ride = "top"
				ride_t = 0.0
				_gate(false)
				_objectives()
		"top":
			ride_t += delta
			if ride_t > 6.0 and not _on_maint():
				ride = "down"
				_ride_to = _ride_to + PI
				_gate(true)
				_objectives()
		"down":
			spin = move_toward(spin, _ride_to, SPIN_RIDE * delta)
			if is_equal_approx(spin, _ride_to):
				ride = "run"
				_objectives()
	_place_wheel()


func _place_wheel() -> void:
	if rig == null:
		return
	spin_node.rotation.z = spin
	for g in gondolas:
		var a: float = float(g.get_meta("angle")) + spin
		g.position = AXLE_L + Vector3(cos(a), sin(a), 0) * WHEEL_R
	if lift:
		var la := lift_angle + spin
		lift.position = AXLE_L + Vector3(cos(la), sin(la), 0) * WHEEL_R + Vector3.DOWN * hang
		var rod := lift.get_node_or_null("Rod") as Node3D
		if rod:
			rod.scale.y = maxf(hang - 3.0, 0.05)
			rod.position.y = 3.0 + (hang - 3.0) * 0.5


func _gate(closed: bool) -> void:
	var g := lift.get_node_or_null("Gate") as CollisionShape3D
	if g:
		g.set_deferred("disabled", not closed)
	var m := lift.get_node_or_null("GateMesh") as Node3D
	if m:
		m.visible = closed


## The player's car in the lift car.
func _on_lift() -> bool:
	if lift == null or not _alive(_player()):
		return false
	var l := lift.global_transform.affine_inverse() * _player().global_position
	return absf(l.x) < 1.6 and absf(l.z) < 1.6 and l.y > -0.4 and l.y < 1.6


func _on_maint() -> bool:
	if not _alive(_player()):
		return false
	var p := _player().global_position
	return MAINT.grow(0.4).has_point(Vector2(p.x, p.z)) and p.y > MAINT_Y - 1.0


func _on_booth_panel(_p: TourProp, by: Node) -> void:
	booth_open = true
	if by == _player():
		director.mgr.hud.feed("THE BOOTH'S OPEN: THE MAINTENANCE SWITCH'S INSIDE", PRUI.AMBER)


func _throw_maintenance() -> void:
	ride = "stopping"
	_ride_to = ceilf(spin / TAU - 0.0001) * TAU
	var sw := _first("tour_maint_switch")
	if sw:
		var lev := sw.get_node_or_null("Lever") as Node3D
		if lev:
			lev.rotation.x = -0.5
	director.toast("MAINTENANCE SWITCH", "the wheel's stopping: an empty car's coming down to the deck")
	_objectives()


func _on_ferris_support(p: TourProp, by: Node) -> void:
	supports_left = maxi(supports_left - 1, 0)
	if by is RCCar:
		_wheel_by = by
	_objectives()
	if wheel_state != "":
		return
	Weapons.play_at(world, p.global_position, "creak_loop", 2.0)
	if supports_left > 0:
		director.mgr.hud.feed("A FERRIS WHEEL SUPPORT'S GONE: %d LEFT" % supports_left, PRUI.AMBER)
		return
	_ferris_fall(by)


## The wheel goes: it leans, then tips over south.
func _ferris_fall(by: Node) -> void:
	if wheel_state != "" or rig == null:
		return
	wheel_state = "tilting"
	if by is RCCar:
		_wheel_by = by
	director.transmit("SHEN VIENTO", "Oh, that's a shame. I always thought that ride went around in circles. Apparently, it also goes sideways.", 6.0, "shen_daffodil_wheel_01")
	mgr.hud.message("THE WHEEL'S COMING DOWN!", "get out from under it", Color(1, 0.4, 0.2), 2.6)
	Weapons.play_at(world, rig.global_position + Vector3.UP * 20.0, "creak_loop", 6.0)
	Weapons.play_at(world, rig.global_position, "rumble", 4.0)
	for s in get_tree().get_nodes_in_group("tour_ferris_support"):
		if is_instance_valid(s) and not (s as TourProp).dead:
			(s as TourProp).smash(null)
	if lift:
		lift.collision_layer = 0
	var tw := create_tween()
	tw.tween_method(_set_fall, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): wheel_state = "falling")
	tw.tween_method(_set_fall, 1.0, 2.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_ferris_crash)


## 0..1: leaning to 10 degrees; 1..2: tipping over to 88 and down onto the
## lawn (the axle ends up over WRECK_C).
func _set_fall(t: float) -> void:
	var end := deg_to_rad(88.0)
	var fix := WRECK_C + Vector3(0, 1.4, 0) - (PIVOT + Basis(Vector3.RIGHT, end) * AXLE_L)
	var th: float
	var w := 0.0
	if t <= 1.0:
		th = deg_to_rad(10.0) * t
	else:
		var s := t - 1.0
		th = lerpf(deg_to_rad(10.0), end, s)
		w = s * s
	rig.transform = Transform3D(Basis(Vector3.RIGHT, th), PIVOT + fix * w)


func _ferris_crash() -> void:
	wheel_state = "down"
	var by: Node = _wheel_by if is_instance_valid(_wheel_by) else null
	for k in 8:
		var a := TAU * k / 8.0
		BattleFX.boom(world, WRECK_C + Vector3(cos(a), 0, sin(a)) * WHEEL_R * 0.8 + Vector3.UP, 7.0, Color(0.85, 0.8, 0.7))
	Weapons.play_at(world, WRECK_C, "rumble", 6.0)
	for c in mgr.cars:
		if not _alive(c):
			continue
		var d := Vector2(c.global_position.x - WRECK_C.x, c.global_position.z - WRECK_C.z)
		if d.length() < WHEEL_R + 1.5 and c.global_position.y < 9.0:
			var away := Vector3(d.x, 0, d.y).normalized() if d.length() > 0.5 else Vector3.BACK
			BattleFX.hurt(c, 120.0, by if by != c else null, away * 8.0 + Vector3.UP * 4.0, "ferris_wheel")
	for leg in get_tree().get_nodes_in_group("tour_ferris_leg"):
		(leg as CollisionObject3D).collision_layer = 0
	for w in get_tree().get_nodes_in_group("tour_wheel_wreck"):
		(w as Node3D).visible = true
		for b in (w as Node).find_children("*", "StaticBody3D", true, false):
			(b as CollisionObject3D).collision_layer = 1
	for h in get_tree().get_nodes_in_group("tour_hay"):
		(h as Node3D).visible = false
		for b in (h as Node).find_children("*", "CollisionObject3D", true, false):
			(b as CollisionObject3D).collision_layer = 0
	for h in get_tree().get_nodes_in_group("tour_hay_after"):
		(h as Node3D).visible = true
	# The train's under it.
	train_state = "crushed"
	for tc in train_cars:
		tc.collision_layer = 0
		tc.visible = false
	# The tunnel's open.
	for door in get_tree().get_nodes_in_group("tour_tunnel_door"):
		var b := door as StaticBody3D
		b.collision_layer = 0
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y - 3.2, 1.0)
	for it in get_tree().get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == "full_health" and (it as TourItem).number == 1:
			(it as TourItem).reveal()
	var pk := BattlePickup.new()
	pk.kind = "weapon"
	world.add_child(pk)
	pk.global_position = Vector3(3, 0, -24.5)
	# The AI's routes: round the wreck, through it, into the tunnel.
	var he := world.find_child("Nav_cHE", true, false)
	if he:
		he.remove_from_group("battle_nav")
	var cn := world.find_child("Nav_cN", true, false)
	if cn:
		var links := PackedStringArray()
		for l in cn.get_meta("links", PackedStringArray()):
			if l != "cNM":
				links.append(l)
		cn.set_meta("links", links)
	_open_nav("wheel")
	if wheel_kills < 2:
		director.toast("FERRIS WHEEL OF MISFORTUNE", "it's down: and there's a tunnel in its deck")
	_objectives()


## Opens a set of route points to the AI.
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	for c in mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


func _wheel_weak() -> bool:
	if supports_left < 4:
		return true
	for s in get_tree().get_nodes_in_group("tour_ferris_support"):
		if is_instance_valid(s) and (s as TourProp).health_frac() < 0.999:
			return true
	return false


# ------------------------------------------------------------ the Grand Finale
func _on_cover(p: TourProp, by: Node) -> void:
	var i := int(p.get_meta("box"))
	covers_off[i] = true
	var sw := p.get_parent().get_node_or_null("Switch")
	if sw:
		var lamp := sw.get_node_or_null("Lamp") as MeshInstance3D
		if lamp:
			lamp.material_override = Weapons.lit(Color(1.0, 0.8, 0.15), 0.5, 2.0)
	if by == _player():
		director.toast("ELECTRICAL BOX: THE SWITCH'S BARE", "drive up to it to throw it")


func _box_switch(i: int) -> Node3D:
	for b in get_tree().get_nodes_in_group("tour_fw_box"):
		if str(b.name) == "ControlBox%d" % i:
			return b.get_node_or_null("Switch") as Node3D
	return null


func _box_on(i: int) -> void:
	boxes_on[i] = true
	var sw := _box_switch(i)
	if sw:
		var lev := sw.get_node_or_null("Lever") as Node3D
		if lev:
			lev.rotation.x = 0.6
		var lamp := sw.get_node_or_null("Lamp") as MeshInstance3D
		if lamp:
			lamp.material_override = Weapons.lit(Color(0.2, 1.0, 0.3), 0.5, 2.5)
	Weapons.play_at(world, sw.global_position if sw else _player().global_position, "zap", 0.0)
	if boxes_on.size() >= 3:
		_arm()
	else:
		director.mgr.hud.feed("CONTROL BOX ON: %d OF 3" % boxes_on.size(), PRUI.AMBER)
	_objectives()


func _arm() -> void:
	armed = true
	for s in get_tree().get_nodes_in_group("tour_fw_switch"):
		(s as TourProp).hp = 8.0
	for l in get_tree().get_nodes_in_group("tour_fw_lid"):
		(l as Node3D).visible = false
	director.toast("THE FIREWORKS ARE LIVE", "shoot the switch at the fireworks control station, behind the midway")


func _on_fw_switch(_p: TourProp, by: Node) -> void:
	if not armed or finale_left > 0.0 or finale_done:
		return
	_finale_start(by)


func _finale_start(_by: Node) -> void:
	finale_left = FINALE_TIME
	finale_kills = 0
	_stray_done = false
	_fall_t = 1.5
	director.transmit("SHEN VIENTO", "Ah! The fireworks! Wonderful! I was saving those for the closing ceremony, but I suppose there's no harm in starting the celebration early. Well, unless you're standing underneath them. In that case, there's quite a lot of harm.", 9.0, "shen_daffodil_fireworks_01")
	mgr.hud.message("THE GRAND FINALE!", "stay out of the red circles", Color(1, 0.45, 0.2), 2.6)
	if CTTour.achieve("festival_disaster"):
		director.toast("ACHIEVEMENT: FESTIVAL DISASTER", "the fireworks are going off")
	_siren = AudioStreamPlayer3D.new()
	var st: AudioStream = load("res://assets/sfx/siren_loop.wav") if ResourceLoader.exists("res://assets/sfx/siren_loop.wav") else null
	if st:
		_siren.stream = st
		_siren.bus = "SFX"
		_siren.unit_size = 60.0
		_siren.volume_db = 2.0
		world.add_child(_siren)
		_siren.global_position = Vector3(0, 10, 0)
		_siren.play()
	_launch.clear()
	for m in get_tree().get_nodes_in_group("tour_launch"):
		_launch.append([m, randf_range(0.4, 2.4), 0.0])
	# Three stalls burst (a weapon in each), two tents go up, the midway
	# barricades go, burning debris comes down across three lanes.
	var stalls: Array = []
	for s in get_tree().get_nodes_in_group("tour_stall"):
		if is_instance_valid(s) and not (s as TourProp).dead:
			stalls.append(s)
	stalls.shuffle()
	for k in mini(3, stalls.size()):
		var s := stalls[k] as TourProp
		s.drop = "weapon"
		s.drop_chance = 1.0
		get_tree().create_timer(0.6 + k * 0.7, false).timeout.connect(_smash_later.bind(s.get_instance_id()))
	var tents: Array = []
	for t in get_tree().get_nodes_in_group("tour_tent"):
		if not _tents_down.has(t):
			tents.append(t)
	tents.shuffle()
	for k in mini(2, tents.size()):
		for c in (tents[k] as Node).get_children():
			if c is TourProp and not (c as TourProp).dead:
				get_tree().create_timer(1.5 + k * 1.2, false).timeout.connect(_smash_later.bind(c.get_instance_id()))
				break
	for b in get_tree().get_nodes_in_group("tour_midway_barricade"):
		if is_instance_valid(b) and not (b as TourProp).dead:
			get_tree().create_timer(2.5, false).timeout.connect(_smash_later.bind(b.get_instance_id()))
	for m in get_tree().get_nodes_in_group("tour_fire_spot"):
		_burning_debris((m as Node3D).global_position)
	_objectives()


func _smash_later(id: int) -> void:
	var p := instance_from_id(id) as TourProp
	if p and not p.dead:
		_sky_burst(p.global_position + Vector3.UP * 3.0, Color(1.0, 0.6, 0.2), 0.5)
		p.smash(null)


func _finale_tick(delta: float) -> void:
	if finale_left <= 0.0:
		return
	finale_left -= delta
	for e in _launch:
		if not is_instance_valid(e[0]):
			continue
		e[1] -= delta
		if e[2] > 0.0:
			e[2] -= delta
			if e[2] <= 0.0:
				_launch_blast(e[0] as Node3D)
		elif e[1] <= 0.0:
			e[1] = randf_range(2.4, 4.2)
			e[2] = 1.1
			_launch_warn(e[0] as Node3D)
	_fall_t -= delta
	if _fall_t <= 0.0:
		_fall_t = randf_range(0.9, 1.6)
		_falling_firework()
	# A stray one at the wheel, if it's been weakened.
	if not _stray_done and finale_left < FINALE_TIME - 10.0:
		_stray_done = true
		if wheel_state == "" and _wheel_weak() and rig:
			var at := rig.global_position + Vector3.UP * 20.0
			_sky_burst(at, Color(1.0, 0.3, 0.2), 1.4)
			BattleFX.boom(world, at, 6.0)
			director.mgr.hud.feed("A STRAY FIREWORK HITS THE WEAKENED WHEEL", PRUI.AMBER)
			_ferris_fall(_player())
	if finale_left <= 0.0:
		finale_left = 0.0
		finale_done = true
		if is_instance_valid(_siren):
			_siren.stop()
			_siren.queue_free()
		director.mgr.hud.feed("THE GRAND FINALE'S OVER", PRUI.AMBER)
		_objectives()


func _launch_warn(m: Node3D) -> void:
	var at := m.global_position
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.25, 0.15)
	l.light_energy = 5.0
	l.omni_range = 10.0
	world.add_child(l)
	l.global_position = at + Vector3.UP * 1.5
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.5, 0.25)
	tw.tween_property(l, "light_energy", 5.0, 0.25)
	tw.tween_property(l, "light_energy", 0.5, 0.25)
	tw.tween_property(l, "light_energy", 6.0, 0.3)
	tw.tween_callback(l.queue_free)
	var s := Weapons.puffs(Color(1.0, 0.75, 0.3), 16, 0.6, 0.35)
	s.direction = Vector3.UP
	s.spread = 8.0
	s.initial_velocity_min = 14.0
	s.initial_velocity_max = 22.0
	s.gravity = Vector3.ZERO
	world.add_child(s)
	s.global_position = at + Vector3.UP * 0.8
	s.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(s.queue_free)
	Weapons.play_at(world, at, "fireworks", -2.0)


func _launch_blast(m: Node3D) -> void:
	var at := m.global_position
	BattleFX.blast(get_tree(), at + Vector3.UP * 0.5, float(m.get_meta("radius", 7.0)), 30.0, 12.0, _player(), "fireworks")
	_sky_burst(at + Vector3.UP * randf_range(26.0, 40.0), Color.from_hsv(randf(), 0.7, 1.0), 1.6)


## A falling firework: on (or near) a car, mostly the enemy ones.
func _falling_firework() -> void:
	var targets: Array = []
	for c in mgr.cars:
		if _alive(c) and (c != _player() or randf() < 0.25):
			targets.append(c)
	if targets.is_empty():
		return
	var c := targets[randi() % targets.size()] as Node3D
	var at := c.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	var ember := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	ember.mesh = sm
	var col := Color.from_hsv(randf(), 0.6, 1.0)
	ember.material_override = Weapons.lit(col, 0.5, 4.0)
	world.add_child(ember)
	ember.global_position = at + Vector3.UP * 30.0
	var tw := ember.create_tween()
	tw.tween_property(ember, "global_position", at + Vector3.UP * 0.4, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		BattleFX.blast(get_tree(), at + Vector3.UP * 0.4, 4.0, 12.0, 7.0, _player(), "fireworks")
		ember.queue_free())


## A burst of colour up in the sky.
func _sky_burst(at: Vector3, col: Color, scale := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 60
	p.lifetime = 1.6
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 9.0 * scale
	p.initial_velocity_max = 14.0 * scale
	p.gravity = Vector3(0, -4.0, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	var sm := SphereMesh.new()
	sm.radius = 0.25 * scale
	sm.height = 0.5 * scale
	sm.radial_segments = 4
	sm.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	sm.material = mat
	p.mesh = sm
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 6.0 * scale
	l.omni_range = 40.0 * scale
	world.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 1.2)
	tw.tween_callback(l.queue_free)
	get_tree().create_timer(2.5, false).timeout.connect(p.queue_free)


func _burning_debris(at: Vector3) -> void:
	var sb := StaticBody3D.new()
	_debris_n += 1
	sb.name = "BurningDebris%d" % _debris_n
	sb.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.0, 1.4, 2.2)
	cs.shape = bs
	cs.position.y = 0.7
	sb.add_child(cs)
	for k in 4:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(1.6, 3.6), randf_range(0.4, 0.9), randf_range(0.6, 1.6))
		mi.mesh = bm
		mi.material_override = Weapons.lit(Color(0.12, 0.08, 0.06), 0.9)
		mi.position = Vector3(randf_range(-1, 1), 0.4 + k * 0.25, randf_range(-0.5, 0.5))
		mi.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
		sb.add_child(mi)
	var fire := Weapons.puffs(Color(1.0, 0.55, 0.15), 36, 0.9, 0.9)
	fire.direction = Vector3.UP
	fire.spread = 20.0
	fire.initial_velocity_min = 1.5
	fire.initial_velocity_max = 3.5
	fire.gravity = Vector3(0, 2.0, 0)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(1.8, 0.4, 1.0)
	fire.position.y = 1.2
	sb.add_child(fire)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.5
	l.omni_range = 10.0
	l.position.y = 2.0
	sb.add_child(l)
	world.add_child(sb)
	sb.global_position = at
	fire.emitting = true
	var h := BattleHazard.new()
	h.kind = "damage"
	h.extent = Vector3(3.0, 1.4, 2.0)
	h.dps = 14.0
	world.add_child(h)
	h.global_position = at + Vector3.UP * 0.8
	BattleFX.boom(world, at + Vector3.UP, 4.0)
	# (Nov 23, Q25) The nodes' own methods, not a lambda holding them: a
	# lambda kept the nodes after a scene change freed them ("Lambda capture
	# ... was freed" in the log); a method's hookup goes with its node.
	var gone := get_tree().create_timer(18.0, false)
	gone.timeout.connect(sb.queue_free)
	gone.timeout.connect(h.queue_free)


# ------------------------------------------------------------ Pop Goes the Weasel
func _on_popcorn_link(_p: TourProp, _by: Node) -> void:
	links_left = maxi(links_left - 1, 0)
	if links_left > 0:
		director.mgr.hud.feed("A POPCORN MACHINE WIRE'S CUT: %d LEFT" % links_left, PRUI.AMBER)
	else:
		for s in get_tree().get_nodes_in_group("tour_popcorn_switch"):
			(s as TourProp).hp = 6.0
		for l in get_tree().get_nodes_in_group("tour_popcorn_lamp"):
			(l as MeshInstance3D).material_override = Weapons.lit(Color(0.2, 1.0, 0.3), 0.5, 2.5)
		director.toast("THE POPCORN MACHINE'S ON ITS OWN", "now shoot its control switch")
	_objectives()


func _on_popcorn_switch(p: TourProp, _by: Node) -> void:
	if popcorn_open or links_left > 0:
		return
	popcorn_open = true
	var at := p.global_position
	BattleFX.boom(world, at + Vector3(-1, 3, 2), 9.0, Color(1.0, 0.95, 0.7))
	Weapons.play_at(world, at, "egg_pop", 6.0)
	# Kernels everywhere.
	for k in 30:
		var rb := RigidBody3D.new()
		rb.collision_layer = TourProp.DEBRIS_LAYER
		rb.collision_mask = 1
		rb.mass = 0.3
		var s := randf_range(0.5, 1.0)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = s * 0.5
		cs.shape = sh
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = s * 0.5
		sm.height = s * 0.8
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.material_override = Weapons.lit(Color(1.0, 0.96, 0.8) if k % 4 != 0 else Color(1.0, 0.8, 0.3), 0.9, 0.2)
		rb.add_child(mi)
		world.add_child(rb)
		rb.global_position = at + Vector3(randf_range(-1, 1) - 1.0, 5.0, randf_range(-1, 1) + 2.0)
		rb.linear_velocity = Vector3(randf_range(-16, 16), randf_range(6, 16), randf_range(-16, 16))
		get_tree().create_timer(randf_range(7.0, 10.0), false).timeout.connect(rb.queue_free)
	for it in get_tree().get_nodes_in_group("daffodil_items"):
		if str(it.get("kind")) == "kernel":
			it.call("reveal")
	director.toast("POP GOES THE WEASEL", "something's in the machine")
	_objectives()


# ------------------------------------------------------------ Flower Power
func _on_flower(p: TourProp, by: Node) -> void:
	if flowers_done:
		return
	var bloom := p.get_node_or_null("Bloom") as Node3D
	if bloom:
		bloom.visible = false
	var o := int(p.get_meta("order"))
	if by != _player():
		get_tree().create_timer(3.0, false).timeout.connect(_regrow.bind(p))
		return
	if o == next_flower:
		next_flower += 1
		director.mgr.hud.feed("GOLDEN FLOWER %d OF 5" % (next_flower - 1), PRUI.AMBER)
		if next_flower > 5:
			_flowers_open()
	else:
		director.toast("WRONG ORDER", "the golden flowers grow back (there's a sign behind the bandshell)")
		next_flower = 1
		get_tree().create_timer(2.5, false).timeout.connect(_regrow_all)
	_objectives()


func _regrow(p: TourProp) -> void:
	if not is_instance_valid(p) or flowers_done:
		return
	if int(p.get_meta("order")) < next_flower:
		return   # (one you'd already done: stays down)
	p.dead = false
	p.hp = 10.0
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		if _flower_scales.has(mi):
			(mi as Node3D).scale = _flower_scales[mi]
	var bloom := p.get_node_or_null("Bloom") as Node3D
	if bloom:
		bloom.visible = true


func _regrow_all() -> void:
	for f in get_tree().get_nodes_in_group("tour_golden_flower"):
		var p := f as TourProp
		if p.dead:
			_regrow(p)


func _flowers_open() -> void:
	flowers_done = true
	var v := _first("tour_irrigation") as Node3D
	if v == null:
		return
	v.visible = true
	var dust := Weapons.puffs(Color(0.42, 0.33, 0.24, 0.6), 50, 2.0, 1.6)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0, 1.0, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.0, 0.3, 3.0)
	world.add_child(dust)
	dust.global_position = Vector3(v.global_position.x, 0.4, v.global_position.z)
	dust.emitting = true
	get_tree().create_timer(5.0, false).timeout.connect(dust.queue_free)
	Weapons.play_at(world, dust.global_position, "rumble", 4.0)
	var tw := v.create_tween()
	tw.tween_property(v, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		for it in get_tree().get_nodes_in_group("daffodil_items"):
			if str(it.get("kind")) == "pollen":
				it.call("reveal"))
	director.toast("FLOWER POWER", "the earth's opened: an irrigation vault in the east field")


# ------------------------------------------------------------ the finds
func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			CTTour.find_secret(ID, "around_and_around")
			director.toast("CONNECTICUT LICENSE PLATE 7/8", "" if fresh else "(you'd found this one)")
		"full_health":
			director.toast("FULL HEALTH", "")
	_objectives()


func _on_ditem(it: Area3D, _car: RCCar) -> void:
	match str(it.get("kind")):
		"ribbon":
			ribbons += 1
			director.toast("BEST IN SHOW RIBBON %d/3" % ribbons, "take all three to the Best in Show booth: the parking's south-east corner" if ribbons >= 3 else "")
		"pollen":
			held.append("pollen")
			CTTour.find_secret(ID, "flower_power")
			director.toast("POLLEN APOCALYPSE", "one use: D-pad up (X on the keyboard) to let it loose")
		"kernel":
			held.append("kernel")
			CTTour.find_secret(ID, "pop_goes_the_weasel")
			director.toast("KERNEL PANIC", "one use: D-pad up (X on the keyboard) to let it loose")
		"missiles":
			director.toast("THREE POWER MISSILES", "B to fire")
	_objectives()


func _on_case(p: TourProp, _by: Node) -> void:
	match str(p.get_meta("contents", "")):
		"ribbon":
			for it in get_tree().get_nodes_in_group("daffodil_items"):
				if str(it.get("kind")) == "ribbon" and int(it.get("number")) == 2:
					it.call("reveal")
		"health":
			for it in get_tree().get_nodes_in_group("tour_items"):
				if (it as TourItem).kind == "full_health" and (it as TourItem).number == 2:
					(it as TourItem).reveal()


func _open_show() -> void:
	show_open = true
	for s in get_tree().get_nodes_in_group("tour_show_shutter"):
		var b := s as StaticBody3D
		b.collision_layer = 0
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y + 4.4, 1.4)
	for n in get_tree().get_nodes_in_group("tour_show_prize"):
		(n as Node3D).visible = true
	Weapons.play_at(world, SHOW_DROP, "crowd_cheer", 0.0)
	director.toast("BEST IN SHOW", "Myra Rackham's Bloom & Doom: hers once you win" if CTTour.PROMISES else "All three ribbons in.")
	_objectives()


## The switches you drive up to, the ribbons' booth.
func _secrets_tick() -> void:
	var pl := _player()
	if not _alive(pl):
		return
	var p := pl.global_position
	if booth_open and ride == "run" and wheel_state == "":
		var sw := _first("tour_maint_switch") as Node3D
		if sw and Vector2(p.x - sw.global_position.x, p.z - sw.global_position.z).length() < 1.8 and absf(p.y - sw.global_position.y) < 1.6:
			_throw_maintenance()
	for i in covers_off:
		if boxes_on.has(i):
			continue
		var s := _box_switch(int(i))
		if s and p.distance_to(s.global_position) < 3.2:
			_box_on(int(i))
	if ribbons >= 3 and not show_open and Vector2(p.x - SHOW_DROP.x, p.z - SHOW_DROP.z).length() < 5.0 and p.y < 2.0:
		_open_show()


# ------------------------------------------------------------ the level weapons
func _weapons_tick(delta: float) -> void:
	if not held.is_empty() and mgr.running and _alive(_player()) and Input.is_action_just_pressed("dump_item"):
		fire_level_weapon(held[0])
	if pollen_left > 0.0:
		pollen_left -= delta
		_pollen_tick -= delta
		if _pollen_tick <= 0.0:
			_pollen_tick = 0.5
			for c in mgr.cars:
				if c != _player() and _alive(c):
					BattleFX.hurt(c, 1.2, _player(), Vector3.ZERO, "pollen")
		if pollen_left <= 0.0:
			_pollen_end()
	if kernel_left > 0.0:
		kernel_left -= delta
		_kernel_t -= delta
		if _kernel_t <= 0.0:
			_kernel_t = 0.22
			_drop_kernel()


## Lets loose a held level weapon ("pollen" / "kernel").
func fire_level_weapon(kind: String) -> void:
	if not kind in held:
		return
	held.erase(kind)
	match kind:
		"pollen":
			_pollen_start()
		"kernel":
			kernel_left = KERNEL_TIME
			_kernel_t = 0.0
			director.toast("KERNEL PANIC!", "")
	_apply_skill()
	_objectives()


func _pollen_start() -> void:
	pollen_left = POLLEN_TIME
	_pollen_tick = 0.0
	director.toast("POLLEN APOCALYPSE!", "")
	# A yellow haze over everything (and thick clouds of it).
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		var env := we.environment
		_fog = {"on": env.fog_enabled, "density": env.fog_density, "color": env.fog_light_color}
		env.fog_enabled = true
		env.fog_light_color = Color(0.85, 0.75, 0.2)
		env.fog_density = maxf(env.fog_density, 0.012)
	for k in 6:
		var p := Weapons.puffs(Color(1.0, 0.9, 0.3, 0.45), 90, 5.0, 7.0)
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.2
		p.gravity = Vector3(0, 0.15, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(50.0, 4.0, 45.0)
		world.add_child(p)
		p.global_position = Vector3(-100.0 + (k % 3) * 100.0, 4.0, -45.0 + (k / 3) * 90.0)
		p.emitting = true
		_pollen_fx.append(p)
	Weapons.play_at(world, _player().global_position, "fire_burst", 0.0)


func _pollen_end() -> void:
	pollen_left = 0.0
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment and not _fog.is_empty():
		we.environment.fog_enabled = _fog["on"]
		we.environment.fog_density = _fog["density"]
		we.environment.fog_light_color = _fog["color"]
	for p in _pollen_fx:
		if is_instance_valid(p):
			(p as CPUParticles3D).emitting = false
			get_tree().create_timer(5.0, false).timeout.connect(p.queue_free)
	_pollen_fx.clear()
	_apply_skill()
	_objectives()


## In the pollen their homing rockets lose the lock (mostly).
func _on_world_child(n: Node) -> void:
	if pollen_left > 0.0 and n is BattleShot:
		var s := n as BattleShot
		if s.owner_car != _player() and s.target != null and randf() < 0.75:
			s.target = null


func _drop_kernel() -> void:
	var at := Vector3.INF
	if randf() < 0.75:
		var es: Array = []
		for c in mgr.cars:
			if c != _player() and _alive(c):
				es.append(c)
		if not es.is_empty():
			at = (es[randi() % es.size()] as Node3D).global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	if at == Vector3.INF:
		var navs := get_tree().get_nodes_in_group("battle_nav")
		if navs.is_empty():
			return
		at = (navs[randi() % navs.size()] as Node3D).global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
	var k := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.9
	sm.height = 1.5
	sm.radial_segments = 8
	sm.rings = 4
	k.mesh = sm
	k.material_override = Weapons.lit(Color(1.0, 0.96, 0.82), 0.9, 0.3)
	world.add_child(k)
	k.global_position = at + Vector3.UP * 28.0
	var tw := k.create_tween()
	tw.tween_property(k, "global_position", at + Vector3.UP * 0.6, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		BattleFX.blast(get_tree(), at + Vector3.UP * 0.6, 3.5, 10.0, 7.0, _player(), "kernel", true)
		var puff := Weapons.puffs(Color(1.0, 0.97, 0.85, 0.8), 12, 0.8, 0.6)
		puff.one_shot = true
		puff.explosiveness = 0.9
		puff.spread = 180.0
		puff.initial_velocity_min = 3.0
		puff.initial_velocity_max = 6.0
		world.add_child(puff)
		puff.global_position = at + Vector3.UP * 0.6
		puff.emitting = true
		get_tree().create_timer(1.5, false).timeout.connect(puff.queue_free))
	tw.tween_interval(3.0)
	tw.tween_property(k, "scale", Vector3.ONE * 0.05, 0.5)
	tw.tween_callback(k.queue_free)


# ------------------------------------------------------------ Chaos Pressure
func _chaos_tick(delta: float) -> void:
	_chaos_t -= delta
	if _chaos_t > 0.0:
		return
	_chaos_t = 1.0
	var left := director.enemies_left()
	var lvl := 0 if left >= 7 else (1 if left >= 4 else 2)
	if lvl != chaos_level:
		chaos_level = lvl
		if mgr.running:
			director.mgr.hud.feed("ESCALATION: THEY'RE GETTING BOLDER" if lvl == 1 else "FINAL FRENZY: THE LAST ONES ARE OUT FOR YOU", Color(1, 0.45, 0.3))
	_apply_skill()


## Each enemy's AI skill: its own, plus the pressure, less the pollen.
func _apply_skill() -> void:
	var bonus: float = [0.0, 0.06, 0.12][chaos_level]
	if pollen_left > 0.0:
		bonus -= 0.25
	for c in mgr.cars:
		if not is_instance_valid(c) or c == _player():
			continue
		var ai := c.get_node_or_null("BattleAI")
		if ai == null:
			continue
		if not _base_skill.has(c):
			_base_skill[c] = float(ai.get("skill"))
		ai.set("skill", clampf(float(_base_skill[c]) + bonus, 0.2, 1.0))


# ------------------------------------------------------------ the train
func _train_tick(delta: float) -> void:
	if train_state == "crushed" or train_cars.is_empty():
		return
	if train_state != "run":
		train_state_t -= delta
		if train_state_t <= 0.0:
			if train_state == "fast":
				train_state = "stopped"
				train_state_t = 8.0
			else:
				train_state = "run"
	var sp := train_speed * (1.8 if train_state == "fast" else (0.0 if train_state == "stopped" else 1.0))
	var r := Vector2(-sin(train_a) * TRAIN_R.x, cos(train_a) * TRAIN_R.y).length()
	train_a = wrapf(train_a + sp * delta / maxf(r, 1.0), -PI, PI)
	var a := train_a
	for tc in train_cars:
		var rr := Vector2(-sin(a) * TRAIN_R.x, cos(a) * TRAIN_R.y).length()
		var pos := Vector3(TRAIN_C.x + cos(a) * TRAIN_R.x, 0, TRAIN_C.y + sin(a) * TRAIN_R.y)
		var tan := Vector3(-sin(a) * TRAIN_R.x, 0, cos(a) * TRAIN_R.y).normalized()
		tc.global_transform = Transform3D(Basis.looking_at(tan, Vector3.UP), pos)
		a -= 3.9 / maxf(rr, 1.0)
	if sp <= 0.5:
		return
	var now := Time.get_ticks_msec()
	for c in mgr.cars:
		if not _alive(c) or c.global_position.y > 2.6:
			continue
		if now < int(_train_hit.get(c, 0)):
			continue
		for tc in train_cars:
			var d := c.global_position - tc.global_position
			d.y = 0.0
			if d.length() < 2.4:
				_train_hit[c] = now + 1200
				var fwd := -tc.global_basis.z
				var side := d.normalized() if d.length() > 0.2 else tc.global_basis.x
				BattleFX.hurt(c, 8.0 * (1.5 if train_state == "fast" else 1.0), null, side * 10.0 + fwd * 4.0 + Vector3.UP * 3.0, "train")
				Weapons.play_at(world, c.global_position, "wall_hit", 0.0)
				break


# ------------------------------------------------------------ the breakables
func _on_speaker(p: TourProp, by: Node) -> void:
	var at := p.global_position + Vector3.UP * 1.0
	VFX.ring(world, at, "heavy", 14.0, 0.6)
	Weapons.play_at(world, at, "sonic_boom", 2.0)
	for c in mgr.cars:
		if not _alive(c):
			continue
		var d := c.global_position - at
		if absf(d.y) > 5.0:
			continue
		d.y = 0.0
		if d.length() < 13.0:
			var away := d.normalized() if d.length() > 0.3 else Vector3.BACK
			var k := 1.0 - d.length() / 13.0 * 0.5
			# A hit and a toss (an arc, like a launcher's: it lands where it lands).
			if BattleFX.hurt(c, 6.0, by if by != c else null, Vector3.ZERO, "shockwave") and _alive(c):
				c.fire_cannon(away * 14.0 * k + Vector3.UP * 7.0 * k, 1.2, 4.0)


func _on_tent_support(p: TourProp, by: Node) -> void:
	var tent := p.get_parent() as Node3D
	if tent == null or _tents_down.has(tent):
		return
	_tents_down[tent] = true
	var can := tent.get_node_or_null("Canopy") as Node3D
	if can == null:
		return
	var tilt := Vector3(p.position.z, 0, -p.position.x).normalized() * 0.2
	var tw := can.create_tween()
	tw.set_parallel(true)
	tw.tween_property(can, "position:y", -3.4, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(can, "rotation", tilt, 0.5)
	tw.chain().tween_interval(14.0)
	tw.chain().tween_property(can, "scale", Vector3(1, 0.05, 1), 0.8)
	tw.chain().tween_callback(func(): can.visible = false)
	Weapons.play_at(world, tent.global_position, "wall_hit", 0.0)
	for c in mgr.cars:
		if not _alive(c):
			continue
		var l := tent.global_transform.affine_inverse() * c.global_position
		if absf(l.x) < 4.2 and absf(l.z) < 4.2 and l.y < 3.0:
			var rr: Node = c.battle
			if rr:
				rr.call("stun", "pin", 1.6, by if by != c else null)
	if by == _player():
		director.mgr.hud.feed("A TENT'S COME DOWN", PRUI.AMBER)


func _on_lemonade(p: TourProp, _by: Node) -> void:
	var at := p.global_position
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.6
	cm.height = 0.02
	cm.radial_segments = 24
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.9, 0.3, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.2
	mi.material_override = m
	world.add_child(mi)
	mi.global_position = Vector3(at.x, 0.03, at.z)
	_puddles.append([Vector3(at.x, 0, at.z), 3.6, _t + 25.0, mi])
	Weapons.play_at(world, at, "splash", 0.0)


func _puddle_tick(_delta: float) -> void:
	if _puddles.is_empty():
		return
	for i in range(_puddles.size() - 1, -1, -1):
		var e: Array = _puddles[i]
		if _t > float(e[2]):
			var mi := e[3] as Node3D
			if is_instance_valid(mi):
				var tw := mi.create_tween()
				tw.tween_property(mi, "scale", Vector3(0.05, 1, 0.05), 1.0)
				tw.tween_callback(mi.queue_free)
			_puddles.remove_at(i)
	var now := Time.get_ticks_msec()
	for c in mgr.cars:
		if not _alive(c) or now < int(_slip_cd.get(c, 0)):
			continue
		for e in _puddles:
			var d := c.global_position - (e[0] as Vector3)
			if absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < float(e[1]):
				_slip_cd[c] = now + 700
				c.slip()
				break


func _on_balloons(p: TourProp, _by: Node) -> void:
	var at := p.global_position
	var cols := [Color(0.95, 0.2, 0.3), Color(0.6, 0.3, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.85, 0.6), Color(1.0, 0.5, 0.1)]
	for k in 5:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.42
		sm.height = 1.0
		sm.radial_segments = 8
		sm.rings = 4
		b.mesh = sm
		b.material_override = Weapons.lit(cols[k], 0.3, 0.3)
		world.add_child(b)
		b.global_position = at + Vector3(randf_range(-0.6, 0.6), 3.6 + randf(), randf_range(-0.6, 0.6))
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", b.global_position + Vector3(randf_range(-6, 6), 30.0, randf_range(-6, 6)), randf_range(5.0, 8.0))
		tw.tween_callback(b.queue_free)
	# Prize balls loose on the ground (light: cars knock them about).
	for k in 2:
		var rb := RigidBody3D.new()
		rb.name = "PrizeBall"
		rb.set_script(load("res://scripts/breakable_prop.gd"))
		rb.set("size", Vector3(1.2, 1.2, 1.2))
		rb.set("color", cols[(k + 2) % cols.size()])
		rb.set("shape_kind", "can")
		rb.transform = Transform3D(Basis.IDENTITY, at + Vector3(randf_range(-1.5, 1.5), 0.7, randf_range(-1.5, 1.5)))
		world.add_child(rb)
	Weapons.play_at(world, at, "shield_pop", 0.0)


func _on_ride_panel(p: TourProp, by: Node) -> void:
	var mine := by == _player()
	match str(p.get_meta("ride", "")):
		"teacups":
			var tc := world.find_child("TeacupRide", true, false)
			if tc and int(tc.get("_state")) == 0:
				tc.set("_state", 1)
				tc.set("_t", 0.0)
			if mine:
				director.mgr.hud.feed("THE TEACUPS ARE MALFUNCTIONING", PRUI.AMBER)
		"train":
			if train_state != "crushed":
				train_state = "fast"
				train_state_t = 10.0
				Weapons.play_at(world, p.global_position, "bridge_bell", 2.0)
				if mine:
					director.mgr.hud.feed("THE MINI EXPRESS IS OUT OF CONTROL", PRUI.AMBER)
		"ferris":
			if ride == "run" and wheel_state == "":
				lurch_t = 5.0
				if mine:
					director.mgr.hud.feed("THE FERRIS WHEEL LURCHES", PRUI.AMBER)
		_:
			if mine:
				director.mgr.hud.feed("THE CAROUSEL'S PANEL SHORTS OUT", PRUI.AMBER)


func _on_bandshell(_p: TourProp, by: Node) -> void:
	if _shell_down:
		return
	_shell_down = true
	var shell := _first("tour_bandshell_shell") as Node3D
	mgr.hud.message("STAGE COLLAPSE!", "", Color(1, 0.45, 0.2), 1.8)
	Weapons.play_at(world, Vector3(STAGE.get_center().x, 6.0, STAGE.get_center().y), "rumble", 4.0)
	if shell:
		var tw := shell.create_tween()
		tw.set_parallel(true)
		tw.tween_property(shell, "position:y", 4.4, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(shell, "rotation:x", 0.12, 0.9)
		tw.chain().tween_callback(_stage_crash.bind(by))
	else:
		_stage_crash(by)


func _stage_crash(by: Node) -> void:
	for k in 4:
		BattleFX.boom(world, Vector3(STAGE.position.x + 6.0 + k * 9.0, 3.5, 66.0), 6.0, Color(0.85, 0.8, 0.7))
	for c in mgr.cars:
		if not _alive(c):
			continue
		var p := c.global_position
		if STAGE.grow(0.5).has_point(Vector2(p.x, p.z)) and p.y > 1.5 and p.z > 59.0:
			BattleFX.hurt(c, 40.0, by if by != c else null, Vector3(0, 4, -8), "stage")
	for s in get_tree().get_nodes_in_group("tour_speaker"):
		var sp := s as TourProp
		if is_instance_valid(sp) and not sp.dead and sp.global_position.y > 1.5 and sp.global_position.z > 66.0:
			sp.smash(by)
	if by == _player():
		director.toast("STAGE COLLAPSE", "the bandshell's down")


# ------------------------------------------------------------ the director
func on_enemy_out(_c: RCCar, by: Node, source: String) -> void:
	if source == "ferris_wheel":
		wheel_kills += 1
		if wheel_kills >= 2 and wheel_state == "down" and CTTour.achieve("wheel_of_unfortune"):
			director.toast("ACHIEVEMENT: WHEEL OF UNFORTUNE", "two of them under the wheel")
	if finale_left > 0.0 and (by == _player() or source in ["fireworks", "kernel", "pollen"]):
		finale_kills += 1
		if finale_kills >= 3 and CTTour.achieve("flowerworks"):
			director.toast("ACHIEVEMENT: FLOWERWORKS", "three of them in one Grand Finale")
	_apply_skill()


func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Complete the Ferris wheel maintenance secret: plate 7/8", bool(r.get("plate", false))],
		["Collect all three Best in Show ribbons: Bloom & Doom" if CTTour.PROMISES else "Collect all three Best in Show ribbons", show_open or CTTour.has_driver("myra")],
		["Trigger The Grand Finale: Festival Disaster", CTTour.has_achievement("festival_disaster")],
		["Destroy three enemies during The Grand Finale: Flowerworks", CTTour.has_achievement("flowerworks")],
		["Eliminate two enemies with the Ferris wheel: Wheel of Unfortune", CTTour.has_achievement("wheel_of_unfortune")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if show_open:
		CTTour.find_secret(ID, "best_in_show")
		if CTTour.unlock_driver("myra") and CTTour.PROMISES:
			out.append("UNLOCKED: MYRA RACKHAM & BLOOM & DOOM (coming in an update)")
	return out
