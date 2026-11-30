extends Node
## Connecticut Tour, Level 8: Lord Hightmein Museum, "Hong Kong Krunch"
## (scene scenes/battle/tour/heitmann.tscn, built by
## tools/build_tour_heitmann.gd; the doc's Level 8 "Height of Power"). The
## level's secrets and events; the TourDirector runs the fight (the 12 cars,
## then Shen Viento) and calls setup / on_start / checklist / on_won /
## on_enemy_out / on_boss_down.
##   Shen's facility: the cellar's east wall is his secret mechanical wall
##     (two explosive hits); behind it the tunnel down to the Viento
##     Workshop, the Tower of Power, the Control Room and the Final Arena.
##     It opens by itself when Shen arrives: he comes up on his hydraulic
##     platform in the final arena. (The tower's ramp goes up to the final
##     arena; the central elevator to the deck and the control room.)
##   The Fall of Power: break both tower supports, shoot the two core
##     regulators inside them, then drive onto the emergency shutdown
##     terminal in the final arena. Before Shen: the walkways come down,
##     the cars in the tower take a heavy hit, every turret shuts down, the
##     service corridor (workshop up to the control room) opens, the
##     elevator drops and jams and a Mega Health appears on it. During
##     his fight: he takes 20% of his health, his shields are off for 20 s
##     (no Checkmate shield), the final arena's turrets are destroyed;
##     achievement Power Outage. Once only.
##   The House Comes Down: the four weakened beams upstairs over the
##     parlor; the floor section between them hinges down into a ramp from
##     the bedroom to the parlor (a full-health kit behind its foot). Cars
##     under it take a heavy hit; wreck one with it: Historical Damage.
##   Time Is Running Out: strike the grandfather clock's pendulum three
##     times while it chimes (every 24 s, for 8 s); the clock slides aside,
##     the passage behind the parlor wall leads to the Final Hour: it
##     freezes every regular car for 10 s and fills your special (with Shen
##     out, it slows him for 8 s instead).
##   The Last Plate: the control room's archive terminals, MERIDEN then
##     GROTON then HARTFORD (drive onto their pads; a wrong one resets):
##     the drawer opens, plate 8/8 and a Power Missile cache.
##   Power Trip: three generators down the vents under the control room
##     (a grate in front of each); all three and the energy chamber behind
##     the elevator opens: Power Trip hits every enemy car out there for
##     75 and knocks their weapons out for 3 s (Shen: 250 of the doc's
##     3,600, and his current attack's interrupted).
##   The Prototype Collection: six pedestals in the workshop; three hold a
##     real part (motor, chassis, targeting module), three are decoys that
##     wake the workshop's turrets. Take the parts to the empty assembly
##     bay: Shen Viento's The Archivist is yours if you win.
##   Shen's Surveillance (simplified): fire three homing rockets inside 25 s
##     and his jammers stop your homing rockets locking for 6 s; use two
##     specials inside 60 s and an energy drain takes half your meter.
##     Telegraphed, 25 s apart. Break three of the four surveillance
##     terminals in the control room and they're off for good.
##   Defenses: turrets (the workshop's when a decoy goes; the control room's
##     and the final arena's while you're in them), a control panel each to
##     shut one down; the final arena's electrified walls (a panel each),
##     its rotating barrier and energy-core pulse; the press at the end of
##     the workshop's conveyor (it pulls you in); the elevator crushes.
## Also: cars running into the breakables break them (TourProp.battle_ram);
## battery stations go off with an electrical blast.

const ID := "heitmann"
const SHEN := "SHEN VIENTO"
const ORDER := ["MERIDEN", "GROTON", "HARTFORD"]
const TOWER := Rect2(50, -24, 34, 32)
const CROOM := Rect2(50, 8.5, 34, 13.5)
const FARENA := Rect2(56, -54, 28, 30)
const ATTIC := Rect2(28.5, 8.4, 6, 22)
const CLOCK_PERIOD := 24.0
const CHIME_LEN := 8.0
const ELEV_SPEED := 3.5
const PURPLE := Color(0.85, 0.6, 1.0)
## Shen's lines for surveillance countermeasures the level hasn't got yet
## (ramming barriers, turrets that wake when you hide, electrified landing
## pads): recorded (Oct 15), not played anywhere yet.
const SURV_LATER := {
	"ram": ["shen_heitmann_watch_03", "Ramming again? I had the walls reinforced just for you."],
	"hide": ["shen_heitmann_watch_04", "Hiding won't help. The turrets don't get bored."],
	"jump": ["shen_heitmann_watch_05", "All that jumping. I took the liberty of electrifying the landing."],
}

var director: TourDirector
var player: RCCar
var facility_open := false
var supports_left := 2
var regulators_left := 2
var overloaded := false
var fall_done := ""                 # "" / "before" (Shen not out yet) / "during"
var beams_left := 4
var attic_down := false
var parts_carried := 0
var parts_delivered := 0
var generators_left := 3
var chamber_open := false
var archive_open := false
var plate_now := false
var surv_broken := 0
var surveillance_on := true
var clock_open := false
var final_hour_used := false
var power_trip_used := false
var seq: Array[String] = []

var _time := 0.0
var _clock_t := 6.0
var _clock_hits := 0
var _clock_last_hit := -10.0
var _was_chiming := false
var _bell_t := 0.0
var _clock: Node3D
var _face: MeshInstance3D
var _swing: Node3D
var _clock_told := false
var _attic_by: Node
var _prev_speed := {}
var _pads: Array[Node3D] = []
var _on_pad := ""
var _turrets: Array[Node3D] = []
var _turret_off := {}
var _turret_t := {}
var _ws_alarm_until := -1.0
var _elev: AnimatableBody3D
var _elev_state := 0               # 0 down, 1 rising, 2 up, 3 coming down, 9 jammed (down)
var _elev_t := 4.0
var _crush_t := {}
var _elev_mouth: StaticBody3D
var _elev_rails := -1
var _arm: AnimatableBody3D
var _arm_a := 0.0
var _arm_on := true
var _arm_hit := {}
var _conveyors: Array[Node] = []
var _boss_seen := false
var _shields_off := 0.0
var _slow_left := 0.0
var _slow_base := 0.0
var _homing_prev := 0
var _homing_log: Array[float] = []
var _spec_prev := 0
var _spec_log: Array[float] = []
var _surv_cool := 0.0
var _jam_left := 0.0
var _said := {}                     # Shen's surveillance lines: when he last said each (voiced)
var _boards_told := false
var _pad_on: StandardMaterial3D
var _pad_off: StandardMaterial3D
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D


func setup(d: TourDirector) -> void:
	director = d
	player = d.mgr.player
	_pad_on = Weapons.lit(Color(0.4, 1.0, 0.5), 0.4, 2.0)
	_pad_off = Weapons.lit(Color(0.5, 0.5, 0.6), 0.5, 0.5)
	_lamp_on = Weapons.lit(Color(1.0, 0.15, 0.1), 0.4, 3.0)
	_lamp_off = Weapons.lit(Color(0.25, 0.08, 0.08), 0.4, 0.1)
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p == null:
			continue
		match p.kind:
			"secret_wall":
				p.broken.connect(_on_secret_wall)
				p.hit.connect(func(q: TourProp, by: Node, _a: float):
					if not q.dead and by == player:
						director.mgr.hud.feed("THE WALL'S HOLLOW: %d OF 2" % [2 - roundi(q.health_frac() * 2.0)], PURPLE))
			"tower_support":
				p.broken.connect(_on_support)
			"regulator":
				p.broken.connect(_on_regulator)
			"attic_beam":
				p.broken.connect(_on_beam)
			"pedestal":
				p.broken.connect(_on_pedestal)
			"generator":
				p.broken.connect(_on_generator)
			"surveillance":
				p.broken.connect(_on_surveillance)
			"panel":
				p.broken.connect(_on_panel)
			"battery_station":
				p.broken.connect(_on_battery)
			"floorboard":
				p.broken.connect(_on_floorboard)
			"walkway":
				p.broken.connect(_on_walkway)
			"pendulum":
				p.hit.connect(_on_pendulum)
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	for it in get_tree().get_nodes_in_group("heit_items"):
		it.connect("picked", _on_hitem)
	for m in get_tree().get_nodes_in_group("heit_pad"):
		_pads.append(m as Node3D)
	for t in get_tree().get_nodes_in_group("heit_turret"):
		_turrets.append(t as Node3D)
		_turret_t[str(t.get_meta("id"))] = 1.0
	_elev = get_tree().get_first_node_in_group("heit_elevator") as AnimatableBody3D
	for m in get_tree().get_nodes_in_group("heit_mouth_rail"):
		if str(m.get_meta("walkway", "")) == "elevator":
			_elev_mouth = m as StaticBody3D
	_arm = get_tree().get_first_node_in_group("heit_arm") as AnimatableBody3D
	_conveyors.assign(get_tree().get_nodes_in_group("heit_conveyor"))
	# (The clock's face glows on its own material.)
	_clock = get_tree().get_first_node_in_group("heit_clock") as Node3D
	if _clock:
		_face = _clock.get_node_or_null("Case/Face") as MeshInstance3D
		_swing = _clock.get_node_or_null("Pendulum/Swing") as Node3D
	if _face and _face.material_override:
		_face.material_override = (_face.material_override as Material).duplicate()
	_objectives()


func on_start() -> void:
	var r := player.battle as BattleRig
	_homing_prev = int(r.ammo["homing"])
	_spec_prev = r.specials_used


func _objectives() -> void:
	var lines: Array[String] = []
	if fall_done != "":
		lines.append("THE FALL OF POWER")
	elif overloaded:
		lines.append("CORE OVERLOADED: THE SHUTDOWN TERMINAL")
	elif supports_left < 2:
		lines.append("TOWER SUPPORTS  %d/2   REGULATORS  %d/2" % [2 - supports_left, 2 - regulators_left])
	elif facility_open:
		lines.append("TOWER SUPPORTS  0/2")
	if attic_down:
		lines.append("THE HOUSE CAME DOWN")
	elif beams_left < 4:
		lines.append("ATTIC BEAMS  %d/4" % (4 - beams_left))
	if parts_delivered >= 3:
		lines.append("THE BLOOD HORNET: ASSEMBLED")   # (Nov 30, Q7/Q20: the Archivist is gone)
	elif parts_carried + parts_delivered > 0:
		lines.append("PROTOTYPE PARTS  %d/3%s" % [parts_carried + parts_delivered, "  → the assembly bay" if parts_carried > 0 else ""])
	if chamber_open and not power_trip_used:
		lines.append("ENERGY CHAMBER OPEN")
	elif generators_left < 3 and not chamber_open:
		lines.append("GENERATORS  %d/3" % (3 - generators_left))
	if not surveillance_on:
		lines.append("SURVEILLANCE OFFLINE")
	elif surv_broken > 0:
		lines.append("SURVEILLANCE TERMINALS  %d/3" % surv_broken)
	if plate_now:
		lines.append("PLATE 8/8 FOUND")
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null or player == null:
		return
	_time += delta
	_rams()
	_tick_clock(delta)
	_tick_elevator(delta)
	_tick_arm(delta)
	_tick_conveyors(delta)
	if not director.mgr.running:
		return
	_tick_pads()
	_tick_turrets(delta)
	_tick_boss(delta)
	_tick_surveillance(delta)


func _alive_cars() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in director.mgr.cars:
		if is_instance_valid(c) and not (c.battle as BattleRig).wrecked:
			out.append(c)
	return out


func _rams() -> void:
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				(col as TourProp).battle_ram(c, sp)


func _in_box(r: Rect2, y0: float, y1: float, p: Vector3) -> bool:
	return r.has_point(Vector2(p.x, p.z)) and p.y > y0 and p.y < y1


## Opens a set of route points to the AI.
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	_rebuild_nav()


func _rebuild_nav() -> void:
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


func _nav_node(id: String) -> Node3D:
	for m in get_tree().get_nodes_in_group("battle_nav"):
		if str((m as Node).get_meta("id", "")) == id:
			return m as Node3D
	return null


# ------------------------------------------------------------ the facility
func _on_secret_wall(_p: TourProp, _by: Node) -> void:
	_open_facility(true)


func _open_facility(by_you: bool) -> void:
	if facility_open:
		return
	facility_open = true
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p and p.kind == "secret_wall":
			p.dead = true
			p.collision_layer = 0
			var tw := p.create_tween()
			tw.tween_property(p, "position:y", p.position.y - 6.0, 1.6)
			tw.tween_callback(func(): p.visible = false)
	_open_nav("facility")
	if by_you:
		director.toast("UNDER THE FOUNDATION", "Shen's secret wall is open: a tunnel down from the cellar")
	_objectives()


# ------------------------------------------------------------ the fall of power
func _on_support(p: TourProp, _by: Node) -> void:
	supports_left -= 1
	for n in get_tree().get_nodes_in_group("battle_props"):
		var r := n as TourProp
		if r and r.kind == "regulator" and str(r.get_meta("support", "")) == str(p.name) and not r.dead:
			r.hp = 45.0
			r.set_meta("exposed", true)
	director.mgr.hud.feed("A TOWER SUPPORT'S DOWN: A CORE REGULATOR'S EXPOSED", PURPLE)
	_objectives()


func _on_regulator(p: TourProp, _by: Node) -> void:
	regulators_left -= 1
	BattleFX.boom(get_parent(), p.global_position + Vector3.UP * 1.5, 5.0, Color(0.75, 0.4, 1.0))
	if regulators_left <= 0 and not overloaded:
		overloaded = true
		Weapons.play_at(get_parent(), p.global_position, "zap", 6.0)
		director.toast("THE CORE IS OVERLOADING", "the emergency shutdown terminal: the final arena, up the ramp and through the deck")
	_objectives()


func _boss_fighting() -> bool:
	var b := director.boss
	return director.boss_state == "fighting" and b != null and is_instance_valid(b) and not (b.battle as BattleRig).wrecked


func _fall_of_power() -> void:
	if fall_done != "":
		return
	var during := _boss_fighting()
	fall_done = "during" if during else "before"
	director.transmit(SHEN, "Oh, you've got to be joking. Do you have any idea how much this facility cost me? That's a custom-built power system! You can't just shoot everything until it explodes! That's MY job!", 8.0, "shen_heitmann_power_01")
	director.mgr.hud.message("THE FALL OF POWER", "", Color(0.85, 0.5, 1.0), 2.4)
	CTTour.find_secret(ID, "fall_of_power")
	# The core blows, the barrier stops, the walkways come down.
	var core := Vector3(70, -11, -39)
	BattleFX.boom(get_parent(), core + Vector3.UP * 3.0, 10.0, Color(0.75, 0.4, 1.0))
	for h in get_tree().get_nodes_in_group("heit_core_hazard"):
		h.queue_free()
	for n in get_tree().get_nodes_in_group("heit_core"):
		for mi in (n as Node).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = Weapons.lit(Color(0.35, 0.05, 0.05), 0.6, 0.4)
	_arm_on = false
	var k := 0
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p and p.kind == "walkway" and not p.dead:
			k += 1
			get_tree().create_timer(0.25 * k, false).timeout.connect(_smash_later.bind(p.get_instance_id()))
	if during:
		var b := director.boss
		var br := b.battle as BattleRig
		br.invincible_left = 0.0
		br.guard_t = 0.0
		br.take_damage(20.0 / maxf(br.armor, 0.0001), player, Vector3.UP * 5.0, "power_outage")
		_shields_off = 20.0
		for t in _turrets:
			if str(t.get_meta("area")) == "final":
				_destroy_turret(t)
		for n in get_tree().get_nodes_in_group("battle_props"):
			var p := n as TourProp
			if p and p.kind == "barricade" and FARENA.has_point(Vector2(p.global_position.x, p.global_position.z)) and not p.dead:
				p.smash(player)
		if CTTour.achieve("power_outage"):
			director.toast("ACHIEVEMENT: POWER OUTAGE", "Shen took 20% · his shields are down for 20 seconds")
		else:
			director.toast("POWER OUTAGE", "Shen took 20% · his shields are down for 20 seconds")
	else:
		for c in _alive_cars():
			if c != player and _in_box(TOWER, -21.0, -8.0, c.global_position):
				BattleFX.hurt(c, 45.0, player, Vector3.UP * 4.0, "fall_of_power")
		for t in _turrets:
			_turret_off[str(t.get_meta("id"))] = true
		for d in get_tree().get_nodes_in_group("heit_svc_door"):
			var door := d as StaticBody3D
			door.collision_layer = 0
			var tw := door.create_tween()
			tw.tween_property(door, "position:y", door.position.y - 6.2, 1.4)
		_open_nav("shortcut")
		_elev_state = 9
		for it in get_tree().get_nodes_in_group("heit_items"):
			if str(it.get("kind")) == "mega_health":
				it.call("reveal")
		director.toast("THE FALL OF POWER", "the defenses are down · the service corridor's open · something on the wrecked elevator")
	_objectives()


func _smash_later(id: int) -> void:
	var p := instance_from_id(id) as TourProp
	if p and not p.dead:
		p.smash(player)


# ------------------------------------------------------------ the house comes down
func _on_beam(_p: TourProp, by: Node) -> void:
	beams_left -= 1
	_attic_by = by
	_objectives()
	if beams_left > 0:
		director.mgr.hud.feed("A WEAKENED BEAM'S DOWN: %d LEFT" % beams_left, PRUI.AMBER)
		return
	director.mgr.hud.message("THE FLOOR'S GOING!", "get out from under the parlor ceiling", Color(1, 0.4, 0.2), 2.4)
	var dust := Weapons.puffs(Color(0.58, 0.52, 0.45, 0.6), 60, 2.0, 1.4)
	dust.direction = Vector3.DOWN
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(ATTIC.size.x * 0.5, 0.2, ATTIC.size.y * 0.5)
	get_parent().add_child(dust)
	dust.global_position = Vector3(ATTIC.get_center().x, 7.8, ATTIC.get_center().y)
	dust.emitting = true
	get_tree().create_timer(6.0, false).timeout.connect(dust.queue_free)
	get_tree().create_timer(2.5, false).timeout.connect(_attic_collapse)


func _attic_collapse() -> void:
	if attic_down:
		return
	attic_down = true
	for s in get_tree().get_nodes_in_group("heit_attic_slab"):
		var body := s as AnimatableBody3D
		var tw := body.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(body, "transform", body.get_meta("down_xf") as Transform3D, 0.9)
	get_tree().create_timer(0.8, false).timeout.connect(_attic_impact)
	director.transmit(SHEN, "Hundreds of years that house stood there. Wars, storms, generations of families. Then you show up with a remote-controlled car. Remarkable, really.", 7.0, "shen_heitmann_house_01")
	CTTour.find_secret(ID, "house_comes_down")
	_objectives()


func _attic_impact() -> void:
	var by: Node = _attic_by if is_instance_valid(_attic_by) else null
	for c in _alive_cars():
		var p := c.global_position
		if Rect2(ATTIC.position.x - 1.5, ATTIC.position.y - 0.5, ATTIC.size.x + 3.0, ATTIC.size.y + 1.5).has_point(Vector2(p.x, p.z)):
			if p.y < 5.0:
				BattleFX.hurt(c, 60.0, by if by != c else null, Vector3.UP * 4.0, "attic_collapse")
			elif p.y < 10.5:
				BattleFX.hurt(c, 15.0, by if by != c else null, Vector3.ZERO, "attic_collapse")
	BattleFX.boom(get_parent(), Vector3(ATTIC.get_center().x, 1.0, ATTIC.get_center().y + 6.0), 8.0, Color(0.8, 0.7, 0.55))
	Weapons.play_at(get_parent(), Vector3(ATTIC.get_center().x, 2.0, ATTIC.get_center().y), "hand_slam", 4.0)
	for n in get_tree().get_nodes_in_group("heit_attic_hide"):
		(n as Node3D).visible = false
	# The bedroom's middle route points are in the hole now; the parlor's
	# south one moves off the ramp's foot.
	for id in ["bE7", "bE5"]:
		var m := _nav_node(id)
		if m:
			m.remove_from_group("battle_nav")
	var ps := _nav_node("pS")
	if ps:
		ps.global_position = Vector3(24, 0, 27)
		ps.set_meta("links", PackedStringArray())
	_open_nav("attic")
	for it in get_tree().get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == "full_health" and (it as Node).get_meta("attic", false):
			(it as TourItem).reveal()
	director.toast("THE HOUSE COMES DOWN", "a way down into the parlor (and something by its foot)")


func on_enemy_out(_c: RCCar, by: Node, source: String) -> void:
	if source == "attic_collapse" and by == player:
		if CTTour.achieve("historical_damage"):
			director.toast("ACHIEVEMENT: HISTORICAL DAMAGE", "flattened by the attic floor")


# ------------------------------------------------------------ the clock
func chiming() -> bool:
	return not clock_open and fmod(_clock_t, CLOCK_PERIOD) >= CLOCK_PERIOD - CHIME_LEN


func _tick_clock(delta: float) -> void:
	var clock := _clock
	if clock == null:
		return
	_clock_t += delta
	var ch := chiming()
	if ch != _was_chiming:
		_was_chiming = ch
		_clock_hits = 0
		_bell_t = 0.0
		if ch and player.global_position.distance_to(clock.global_position) < 45.0:
			director.mgr.hud.feed("THE GRANDFATHER CLOCK IS CHIMING", Color(1.0, 0.85, 0.4))
			if not _clock_told:
				_clock_told = true
				director.toast("THE CLOCK IS CHIMING", "strike its pendulum while it does", 2.5)
	if ch:
		_bell_t -= delta
		if _bell_t <= 0.0:
			_bell_t = 2.0
			Weapons.play_at(clock, clock.global_position + Vector3.UP * 6.0, "bridge_bell", 0.0)
	if _face and _face.material_override is StandardMaterial3D:
		var m := _face.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission = Color(1.0, 0.85, 0.5)
		m.emission_energy_multiplier = (1.5 + sin(_time * 8.0)) if ch else 0.2
	if _swing:
		_swing.rotation.x = sin(_time * (5.0 if ch else 2.4)) * (0.32 if ch else 0.16)


func _on_pendulum(_p: TourProp, by: Node, _amount: float) -> void:
	if clock_open or by != player:
		return
	if not chiming():
		return
	if _time - _clock_last_hit < 0.3:
		return
	_clock_last_hit = _time
	_clock_hits += 1
	director.mgr.hud.feed("THE PENDULUM: %d OF 3" % _clock_hits, Color(1.0, 0.85, 0.4))
	if _clock_hits >= 3:
		_open_clock()


func _open_clock() -> void:
	if clock_open:
		return
	clock_open = true
	var clock := _clock
	if clock:
		var tw := clock.create_tween()
		tw.set_trans(Tween.TRANS_SINE)
		tw.tween_property(clock, "position:z", clock.position.z + 3.0, 1.4)
		Weapons.play_at(clock, clock.global_position, "bridge_bell", 4.0)
	_open_nav("clock")
	director.toast("TIME IS RUNNING OUT", "the clock's slid aside: a passage behind the parlor wall")


# ------------------------------------------------------------ the elevator, the barrier, the conveyor
func _tick_elevator(delta: float) -> void:
	if _elev == null:
		return
	var down := float(_elev.get_meta("down_y"))
	var up := float(_elev.get_meta("up_y"))
	var p := _elev.position
	match _elev_state:
		0, 2:
			_elev_t -= delta
			if _elev_t <= 0.0:
				_elev_state += 1
		1:
			p.y = move_toward(p.y, up, ELEV_SPEED * delta)
			if p.y >= up:
				_elev_state = 2
				_elev_t = 4.0
		3:
			var blocked := false
			for c in _alive_cars():
				var q := c.global_position - _elev.global_position
				if absf(q.x) < 4.3 and absf(q.z) < 4.3 and q.y < -0.3 and q.y > -2.8:
					blocked = true
					var t := float(_crush_t.get(c, 0.0))
					if _time >= t:
						_crush_t[c] = _time + 1.0
						var away := Vector3(q.x, 0, q.z)
						away = away.normalized() if away.length() > 0.3 else Vector3.LEFT
						BattleFX.hurt(c, 20.0, null, away * 10.0 + Vector3.UP * 2.0, "elevator")
			if not blocked:
				p.y = move_toward(p.y, down, ELEV_SPEED * delta)
				if p.y <= down:
					_elev_state = 0
					_elev_t = 4.0
		9:
			# (Jammed: it comes down and stays down.)
			p.y = move_toward(p.y, down, ELEV_SPEED * delta)
	_elev.position = p
	# Its rails are up while it's off the floor; the deck's edge has a rail
	# across the shaft while it isn't up there (no driving off either).
	var rails := 1 if p.y > down + 1.5 else 0
	if rails != _elev_rails:
		_elev_rails = rails
		for n in ["RailN", "RailS", "RailW"]:
			var cs := _elev.get_node_or_null(n) as CollisionShape3D
			if cs:
				cs.disabled = rails == 0
			var mi := _elev.get_node_or_null(n + "Mesh") as Node3D
			if mi:
				mi.visible = rails == 1
	if _elev_mouth:
		var open := p.y >= up - 0.3
		_elev_mouth.collision_layer = 0 if open else 1
		_elev_mouth.visible = not open


func _tick_arm(delta: float) -> void:
	if _arm == null or not _arm_on:
		return
	_arm_a = fmod(_arm_a + 0.35 * delta, TAU)
	var c: Vector3 = _arm.get_meta("center")
	var b := Basis(Vector3.UP, _arm_a)
	_arm.global_transform = Transform3D(b, c + b * Vector3(6.75, 0.5, 0))
	var inv := _arm.global_transform.affine_inverse()
	for car in _alive_cars():
		var l := inv * car.global_position
		if absf(l.x) < 3.7 and absf(l.z) < 1.5 and l.y > -1.6 and l.y < 1.4:
			if _time >= float(_arm_hit.get(car, 0.0)):
				_arm_hit[car] = _time + 1.0
				BattleFX.hurt(car, 6.0, null, b * Vector3(0, 0, -1) * 10.0 + Vector3.UP * 2.0, "barrier")


func _tick_conveyors(delta: float) -> void:
	for cv in _conveyors:
		var r: Rect2 = cv.get_meta("rect")
		var y := float(cv.get_meta("y"))
		var dir: Vector3 = cv.get_meta("dir")
		for c in _alive_cars():
			var p := c.global_position
			if r.has_point(Vector2(p.x, p.z)) and absf(p.y - y) < 1.5:
				c.velocity += dir * 9.0 * delta


# ------------------------------------------------------------ pads: the archive, the bay, the shutdown
func _tick_pads() -> void:
	if (player.battle as BattleRig).wrecked:
		return
	var p := player.global_position
	var on := ""
	for m in _pads:
		var id := str(m.get_meta("pad"))
		var mp := m.global_position
		if Vector2(p.x - mp.x, p.z - mp.z).length() < (3.0 if id == "bay" else 1.9) and absf(p.y - mp.y) < 1.8:
			on = id
	if on == _on_pad:
		if on == "bay" and parts_carried > 0:
			_deliver()
		return
	_on_pad = on
	if on == "":
		return
	match on:
		"bay":
			if parts_carried > 0:
				_deliver()
			elif parts_delivered == 0:
				director.mgr.hud.feed("THE EMPTY ASSEMBLY BAY: BRING THE PROTOTYPE PARTS", PURPLE)
		"shutdown":
			if overloaded and fall_done == "":
				_fall_of_power()
			elif fall_done == "":
				director.mgr.hud.feed("EMERGENCY SHUTDOWN: LOCKED (the core isn't overloaded)", Color(1, 0.4, 0.3))
		_:
			_press(on)


func _press(id: String) -> void:
	if archive_open:
		return
	if id == ORDER[seq.size()]:
		seq.append(id)
		_pad_lamp(id, true)
		Weapons.play_at(get_parent(), player.global_position, "item_pickup", -4.0)
		director.mgr.hud.feed("ARCHIVE: %s ✓" % id, Color(0.5, 1.0, 0.6))
		if seq.size() >= ORDER.size():
			_open_archive()
		return
	seq.clear()
	for o in ORDER:
		_pad_lamp(o, false)
	Weapons.play_at(get_parent(), player.global_position, "zap", 0.0)
	director.mgr.hud.feed("ARCHIVE: WRONG ORDER, IT RESETS", Color(1, 0.4, 0.3))
	if id == ORDER[0]:
		seq.append(id)
		_pad_lamp(id, true)


func _pad_lamp(id: String, on: bool) -> void:
	for m in _pads:
		if str(m.get_meta("pad")) == id:
			var l := m.get_node_or_null("Lamp") as MeshInstance3D
			if l:
				l.material_override = _pad_on if on else _pad_off


func _open_archive() -> void:
	archive_open = true
	for d in get_tree().get_nodes_in_group("heit_drawer"):
		var dr := d as Node3D
		var tw := dr.create_tween()
		tw.tween_property(dr, "position:x", dr.position.x + 1.6, 0.8)
	for it in get_tree().get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == "plate":
			(it as TourItem).reveal()
	for it in get_tree().get_nodes_in_group("heit_items"):
		if str(it.get("kind")) == "power_missiles":
			it.call("reveal")
	director.toast("THE LAST PLATE", "the archive drawer's open")


func _deliver() -> void:
	parts_delivered += parts_carried
	parts_carried = 0
	if parts_delivered >= 3:
		for n in get_tree().get_nodes_in_group("heit_archivist"):
			(n as Node3D).visible = true
		director.toast("THE PROTOTYPE COLLECTION", "The Blood Hornet (Shen Viento's racing battlecar): yours if you win" if CTTour.PROMISES else "All three prototype parts in.")
	else:
		director.mgr.hud.feed("PROTOTYPE PARTS IN THE BAY: %d OF 3" % parts_delivered, PURPLE)
	_objectives()


# ------------------------------------------------------------ the breakables' events
func _on_pedestal(p: TourProp, _by: Node) -> void:
	var part := str(p.get_meta("part", ""))
	if part != "":
		for it in get_tree().get_nodes_in_group("heit_items"):
			if str(it.get("kind")) == "component" and str(it.get("part")) == part:
				it.call("reveal")
		director.mgr.hud.feed("A REAL PROTOTYPE PART: THE %s" % {"motor": "MOTOR", "chassis": "CHASSIS", "module": "TARGETING MODULE"}.get(part, part.to_upper()), PURPLE)
		return
	_ws_alarm_until = _time + 15.0
	Weapons.play_at(get_parent(), p.global_position, "zap", 4.0)
	director.toast("A DECOY!", "the workshop's turrets are awake", 2.5)


func _on_generator(_p: TourProp, _by: Node) -> void:
	generators_left -= 1
	if generators_left > 0:
		director.mgr.hud.feed("A GENERATOR'S DOWN: %d LEFT" % generators_left, Color(0.5, 1.0, 0.6))
		_objectives()
		return
	chamber_open = true
	for d in get_tree().get_nodes_in_group("heit_chamber_door"):
		var door := d as StaticBody3D
		door.collision_layer = 0
		var tw := door.create_tween()
		tw.tween_property(door, "position:y", door.position.y - 8.6, 1.6)
	director.toast("POWER TRIP", "the energy chamber's open: under the deck, behind the elevator")
	_objectives()


func _on_surveillance(_p: TourProp, _by: Node) -> void:
	surv_broken += 1
	if surv_broken >= 3 and surveillance_on:
		surveillance_on = false
		director.toast("SHEN'S SURVEILLANCE: OFFLINE", "no more countermeasures")
		var t := "You've blinded me. How terribly rude."
		director.speech(SHEN, [["shen_fx_sigh_01", t], ["shen_heitmann_watch_off_01", t]], 4.0, {"expire": TourDirector.EVENT_WAIT})
	_objectives()


func _on_panel(p: TourProp, _by: Node) -> void:
	var id := str(p.get_meta("disables", ""))
	for t in _turrets:
		if str(t.get_meta("id")) == id:
			_turret_off[id] = true
			director.mgr.hud.feed("A DEFENSE TURRET'S OFFLINE", PURPLE)
	for h in get_tree().get_nodes_in_group("heit_ewall"):
		if str((h as Node).get_meta("id", "")) == id:
			h.queue_free()
			director.mgr.hud.feed("AN ELECTRIFIED WALL'S DEAD", PURPLE)


func _on_battery(p: TourProp, by: Node) -> void:
	var at := p.global_position + Vector3.UP * 1.0
	var who: Node = by if is_instance_valid(by) else null
	get_tree().create_timer(0.15, false).timeout.connect(func():
		BattleFX.blast(get_tree(), at, 6.0, 16.0, 8.0, who, "battery_station")
		Weapons.play_at(get_parent(), at, "zap", 2.0))


## A walkway section off the deck gone: a rail across its mouth.
func _on_walkway(p: TourProp, _by: Node) -> void:
	for m in get_tree().get_nodes_in_group("heit_mouth_rail"):
		if str(m.get_meta("walkway", "")) == str(p.name):
			(m as StaticBody3D).collision_layer = 1
			(m as Node3D).visible = true


func _on_floorboard(_p: TourProp, by: Node) -> void:
	if not _boards_told and by == player:
		_boards_told = true
		director.mgr.hud.feed("THE FLOORBOARDS GIVE: A WAY DOWN", PRUI.AMBER)


# ------------------------------------------------------------ the finds
func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			var n := CTTour.plates()
			director.toast("CONNECTICUT LICENSE PLATE 8/8", ("the whole statewide collection!" if n >= 8 else "%d of the 8 plates found" % n) + ("" if fresh else " (you'd found this one)"))
		"full_health":
			director.toast("FULL HEALTH", "")
	_objectives()


func _on_hitem(it: Node, car: RCCar) -> void:
	var rig := car.battle as BattleRig
	match str(it.get("kind")):
		"final_hour":
			_final_hour()
		"power_trip":
			_power_trip()
		"power_missiles":
			rig.give_ammo("missile", 4)
			rig.give_ammo("homing", 3)
			_homing_prev = int(rig.ammo["homing"])
			director.mgr.hud.feed("POWER MISSILE CACHE: 4 MISSILES, 3 HOMING", Color(1.0, 0.6, 0.3))
		"mega_health":
			rig.heal(100.0)
			rig.make_invincible(5.0)
			director.toast("MEGA HEALTH", "full health and 5 seconds of armour")
		"component":
			parts_carried += 1
			director.toast("PROTOTYPE PART %d/3" % (parts_carried + parts_delivered), "take it to the empty assembly bay in the workshop")
	_objectives()


## The Final Hour: every regular car frozen 10 s and your special full; with
## Shen out, he's slowed (moves and attacks at half pace) 8 s instead.
func _final_hour() -> void:
	final_hour_used = true
	CTTour.find_secret(ID, "time_is_running_out")
	if _boss_fighting():
		_slow_left = 8.0
		_slow_base = director.boss.max_speed
		director.boss.max_speed = _slow_base * 0.5
		director.toast("FINAL HOUR", "Shen's slowed for 8 seconds")
		return
	var n := 0
	for c in director.enemies:
		if is_instance_valid(c) and not (c.battle as BattleRig).wrecked:
			if (c.battle as BattleRig).stun("freeze", 10.0, player):
				n += 1
	(player.battle as BattleRig).special = 100.0
	director.toast("FINAL HOUR", "%d opponent%s frozen for 10 seconds · your special's full" % [n, "" if n == 1 else "s"])


## Power Trip: every enemy car out there overloaded (75, weapons out 3 s);
## Shen: 250 of the doc's 3,600 and his attack interrupted.
func _power_trip() -> void:
	power_trip_used = true
	CTTour.find_secret(ID, "power_trip")
	var n := 0
	for c in director.enemies:
		if is_instance_valid(c) and not (c.battle as BattleRig).wrecked:
			BattleFX.boom(get_parent(), c.global_position + Vector3.UP, 3.0, Color(0.4, 0.85, 1.0))
			if BattleFX.hurt(c, 75.0, player, Vector3.UP * 3.0, "power_trip"):
				n += 1
			if not (c.battle as BattleRig).wrecked:
				(c.battle as BattleRig).stun("emp", 3.0, player)
	var extra := ""
	if _boss_fighting():
		var br := director.boss.battle as BattleRig
		br.invincible_left = 0.0
		var tb := director.boss.get_node_or_null("TourBoss")
		if tb:
			var tt: Dictionary = tb.get("_t")
			for k in tt:
				if k != "ammo":
					tt[k] = maxf(float(tt[k]), 3.0)
		br.take_damage(250.0 / 3600.0 * 100.0 / maxf(br.armor, 0.0001), player, Vector3.UP * 4.0, "power_trip")
		BattleFX.boom(get_parent(), director.boss.global_position + Vector3.UP, 4.0, Color(0.4, 0.85, 1.0))
		extra = " · Shen's attack interrupted"
	director.toast("POWER TRIP", "%d car%s overloaded%s" % [n, "" if n == 1 else "s", extra])


# ------------------------------------------------------------ turrets
func _tick_turrets(delta: float) -> void:
	var pr := player.battle as BattleRig
	var pp := player.global_position
	for t in _turrets:
		if not is_instance_valid(t):
			continue
		var id := str(t.get_meta("id"))
		var armed := false
		if not _turret_off.has(id) and not pr.wrecked:
			match str(t.get_meta("area")):
				"workshop":
					armed = _time < _ws_alarm_until
				"control":
					armed = _in_box(CROOM, -12.5, -3.0, pp)
				"final":
					armed = _in_box(FARENA, -12.5, -3.0, pp)
		var lamp := t.get_node_or_null("Head/Lamp") as MeshInstance3D
		if lamp:
			lamp.material_override = _lamp_on if armed and fmod(_time, 0.5) < 0.3 else _lamp_off
		if not armed:
			continue
		var head := t.get_node_or_null("Head") as Node3D
		var aim := pp + Vector3.UP * 0.5
		if head and head.global_position.distance_to(aim) > 1.0:
			head.look_at(aim, Vector3.UP)
		_turret_t[id] = float(_turret_t.get(id, 0.0)) - delta
		if float(_turret_t[id]) > 0.0:
			continue
		_turret_t[id] = 1.8
		var from := (head.global_position if head else t.global_position) + Vector3.DOWN * 0.2
		var to := aim + player.velocity * 0.25
		var q := PhysicsRayQueryParameters3D.create(from, aim)
		var hit := t.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider != player:
			continue
		var dir := (to - from).normalized()
		BattleShot.fire(t, "rocket", from + dir * 1.6, dir, 55.0)
		Weapons.play_at(t, from, "dart_fire", -6.0)


func _destroy_turret(t: Node3D) -> void:
	_turret_off[str(t.get_meta("id"))] = true
	BattleFX.boom(get_parent(), t.global_position, 3.0)
	var head := t.get_node_or_null("Head") as Node3D
	if head:
		head.rotation = Vector3(0.9, head.rotation.y, 0.3)
		var lamp := head.get_node_or_null("Lamp") as MeshInstance3D
		if lamp:
			lamp.material_override = _lamp_off


# ------------------------------------------------------------ Shen
func _tick_boss(delta: float) -> void:
	var b := director.boss
	if b != null and is_instance_valid(b) and not _boss_seen:
		_boss_seen = true
		_boss_arrived(b)
	if b == null or not is_instance_valid(b):
		return
	var br := b.battle as BattleRig
	var tb := b.get_node_or_null("TourBoss")
	if _shields_off > 0.0:
		_shields_off -= delta
		br.invincible_left = 0.0
		if tb:
			var tt: Dictionary = tb.get("_t")
			tt["mate"] = maxf(float(tt.get("mate", 0.0)), 1.0)
		if _shields_off <= 0.0:
			director.mgr.hud.feed("SHEN'S SHIELDS ARE BACK", PURPLE)
	if _slow_left > 0.0:
		_slow_left -= delta
		if tb:
			# (His attack timers run at half speed.)
			var tt: Dictionary = tb.get("_t")
			for k in tt:
				if k != "ammo":
					tt[k] = float(tt[k]) + delta * 0.5
		if _slow_left <= 0.0:
			b.max_speed = _slow_base


## He comes up on his hydraulic platform in the final arena; everything
## else shuts down (but the arena's own defenses), the lights go red.
func _boss_arrived(b: RCCar) -> void:
	if not facility_open:
		_open_facility(false)
	var pad := get_tree().get_first_node_in_group("heit_shen_pad") as Node3D
	if pad:
		b.warp_to(Transform3D(pad.global_basis, pad.global_position + Vector3.UP * 0.8))
		b.velocity = Vector3.ZERO
		BattleFX.boom(get_parent(), pad.global_position + Vector3.UP, 5.0, Color(0.75, 0.4, 1.0))
	for l in get_tree().get_nodes_in_group("heit_ulights"):
		(l as OmniLight3D).light_color = Color(1.0, 0.22, 0.15)
	for t in _turrets:
		if str(t.get_meta("area")) != "final":
			_turret_off[str(t.get_meta("id"))] = true
	director.toast("CONTESTANTS REMAINING: ONE", "final authorization required: Shen's on his platform in the final arena, under the house")


## (His defeat line: the TourDirector, CTTour.BOSSES.shen.defeat.)


# ------------------------------------------------------------ Shen's surveillance (simplified)
func _tick_surveillance(delta: float) -> void:
	var r := player.battle as BattleRig
	_surv_cool -= delta
	if _jam_left > 0.0:
		_jam_left -= delta
		for s in player.get_parent().get_children():
			if s is BattleShot and (s as BattleShot).owner_car == player and (s as BattleShot).kind == "homing":
				(s as BattleShot).target = null
	var h := int(r.ammo["homing"])
	if h < _homing_prev:
		for k in _homing_prev - h:
			_homing_log.append(_time)
	_homing_prev = h
	if r.specials_used > _spec_prev:
		for k in r.specials_used - _spec_prev:
			_spec_log.append(_time)
	_spec_prev = r.specials_used
	while not _homing_log.is_empty() and _time - _homing_log[0] > 25.0:
		_homing_log.pop_front()
	while not _spec_log.is_empty() and _time - _spec_log[0] > 60.0:
		_spec_log.pop_front()
	if not surveillance_on or _surv_cool > 0.0 or r.wrecked:
		return
	if _homing_log.size() >= 3:
		_homing_log.clear()
		_surv_cool = 25.0
		_jam_left = 6.0
		director.toast("SHEN'S SURVEILLANCE: MISSILE JAMMERS", "your homing rockets won't lock for 6 seconds", 2.5)
		var t := "Homing rockets again? I've watched you do that across the whole state."
		if _say_again("jam"):
			director.speech(SHEN, [["shen_fx_hm_01", t], ["shen_heitmann_watch_01", t]], 4.0, {"expire": TourDirector.EVENT_WAIT})
		else:
			director.transmit(SHEN, t, 4.0)
	elif _spec_log.size() >= 2:
		_spec_log.clear()
		_surv_cool = 25.0
		r.special = r.special * 0.5
		director.toast("SHEN'S SURVEILLANCE: ENERGY DRAIN", "half your special meter's gone", 2.5)
		director.transmit(SHEN, "Saving up for something special? Allow me to take that off your hands.", 4.0, "shen_heitmann_watch_02" if _say_again("drain") else "")


## His surveillance lines out loud once a minute and a half at most (the
## text every time).
func _say_again(what: String) -> bool:
	if _time - float(_said.get(what, -INF)) < 90.0:
		return false
	_said[what] = _time
	return true


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Find the final secret archive: license plate 8/8", bool(r.get("plate", false))],
		["Collect all 8 Connecticut license plates: the true ending", CTTour.plates() >= 8],
		["Recover all three prototype components: the Blood Hornet" if CTTour.PROMISES else "Recover all three prototype components", parts_delivered >= 3 or CTTour.has_driver("shen")],
		["Overload the energy core during the boss battle: Power Outage", CTTour.has_achievement("power_outage")],
		["Eliminate an enemy with the attic collapse: Historical Damage", CTTour.has_achievement("historical_damage")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if parts_delivered >= 3:
		CTTour.find_secret(ID, "prototype_collection")
		# (Nov 30, Q9) Shen's own "NEW DRIVER" line (tour_director) is enough,
		# like Eliza's; this only records it quietly.
		CTTour.unlock_driver("shen")
	if CTTour.difficulty() == "hard":
		# (Nov 30, Q10/Q37) A promise: behind the switch; still recorded.
		if CTTour.achieve("overlord_unlocked"):
			if CTTour.PROMISES:
				out.append("UNLOCKED: THE BLOOD HORNET, SHEN'S WAR MACHINE (coming in an update)")
		elif CTTour.PROMISES:
			out.append("THE BLOOD HORNET: UNLOCKED (coming in an update)")
	if CTTour.plates() >= 8:
		out.append("CONNECTICUT TOUR - SEASON TWO: COMING SOON")
		out.append("SHEN: \"You didn't really think I'd stop at one tournament, did you?\"")
	return out
