extends Node
## Connecticut Tour, Level 6: Flurry Ridge, "The Drop Zone" (scene
## scenes/battle/tour/powder_ridge.tscn, built by
## tools/build_tour_powder_ridge.gd). The level's events and secrets; the
## TourDirector runs the fight and calls setup / on_start / on_enemy_out /
## checklist / on_won.
##   The Ice Collapse System: the Frozen Basin's 66 pieces
##     (powder_ridge_ice.gd) over water that wrecks any car that goes in.
##     Weapons and hard landings wear pieces down; the basin also goes in
##     stages as the opponents go (or the clock runs): Frozen Solid, Stress
##     Fractures (the outer tiles; 3 out or 1:50), Breaking Point (the rest
##     of the tiles, the outer bridges; 6 out or 3:30), The Drop Zone (four
##     large platforms and their bridges; 9 out or 5:10). Every piece cracks
##     and glows before it goes (a crack, a rumble, a shake when it's under
##     you). The centre, the shore ice, the dock, the west and east
##     platforms and their bridges to the centre are never scripted away.
##     The AI keeps off cracking and sunk ice (no-go boxes merged from the
##     basin's 5 m cells) and its routes over the basin go with the ice.
##   The Big Thaw: break the covers on the three heater stations round the
##     shore, throw the three switches, then break the central valve: Shen,
##     every piece left that the thaw takes cracks and sinks (3.5 s to get
##     clear; enemies on them take a heavy hit), the maintenance walkways
##     rise from under the water (north shore, west and east bridges to the
##     centre) and a frozen ramp rises to the Lodge Terrace. Achievements:
##     Ice Age Over; Icebreaker (three enemies out in the 20 s after it, of
##     those that were out on the basin when it went).
##   Blizzard Warning: break the snowmaking generator: Shen, 30 s of
##     whiteout (fog, a white screen, heavier in the alley), every snow
##     cannon blowing, homing rockets lose targets beyond 35 m, light cars
##     pushed about, the alley slows everyone, snowdrifts pile up; two
##     snowbanks stay in the alley. Achievement: Snow Blind (an enemy out by
##     you during it).
##   Absolute Zero: the three blue-light snow cannons in the alley freeze
##     the service tunnel's flood for 45 s (for good once you've been in):
##     the chamber at its end has the weapon (every enemy frozen 12 s:
##     BattleRig.stun "freeze") and a full-health kit.
##   Lift Ticket to Nowhere: the lift control room's vent grille, three
##     switches inside; then drive onto the maintenance basket at the
##     loading pad: it carries you (held, like a set piece) over the basin
##     to the hidden maintenance platform: plate 6/8 and the Power Missile
##     cache (4 missiles, 3 homing rockets). Breaking a control panel at
##     the pad while it runs stops it for a moment.
##   Tubular Destruction: five star tubes in Tube Town; then back to the
##     tubing conveyor (or the starting platform): the hatch opens, the
##     Snowball Effect (powder_ridge_snowball.gd).
##   Snow Problem: the snow tires (Tube Town's tube pile), the thermal
##     battery (behind the summit's patrol hut), the chassis plate (under
##     the chairlift), to the workshop on the Lodge Terrace (its frozen door
##     broken): Frostbite, yours after the win.
##   The level's two weapons are one-time pickups, fired with D-pad down
##     (X on the keyboard: the racing "drop item" button, unused in battle).
## Also: Tube Town's black-ice lanes (a slide at speed), the rolling tubes
## down the middle lane, the tubing conveyor, summit wind gusts, snow
## cannons blowing in turn (whiteout, slow), icicles that drop on cars under
## them, ice signs that come down across the way, ski racks that spill skis
## downhill, snowmobiles that blow, cars running into breakables.

const ID := "powder_ridge"
const POND_C := Vector2(98, 4)
const POND_R := Vector2(38, 30)
const CS := 5.0
const GI := 6
const GJ := 4
const STAGE_NAMES := ["", "FROZEN SOLID", "STRESS FRACTURES", "BREAKING POINT", "THE DROP ZONE"]
const STAGE_KILLS := [0, 0, 3, 6, 9]
const STAGE_TIME := [0.0, 0.0, 110.0, 210.0, 310.0]
const STAGE_WARN := 3.0
const THAW_WARN := 3.5
const FREEZE_TIME := 12.0
const TUNNEL_TIME := 45.0
const STORM_TIME := 30.0
const TERR := Rect2(64, -50, 18, 10)
const TERR_Y := 3.2
const SHED := Rect2(75, -50, 6, 5)
const PAD := Vector2(136, -13)
const PLAT := Rect2(53, -18, 8, 10)
const PLAT_Y := 9.5
const CABLE_Y := 13.5
const RIDE_SPEED := 6.5
const START := Rect2(-162, -57, 6, 14)
const LANES := [-55.0, -51.0, -47.0]
const BELT_Z := -41.5
const ALLEY := Rect2(56, 36, 70, 14)
const WIND := Rect2(-190, -90, 40, 32)

var director: TourDirector
var stage := 1
var ice: Array = []
var heaters := 0
var valve_open := false
var thawed := false
var stars := 0
var hatch_open := false
var parts: Array[String] = []
var delivered := false
var workshop_open := false
var lift_switches := 0
var lift_ready := false
var riding := false
var ride_done := false
var plate_now := false
var blue_left := 3
var tunnel_t := 0.0
var tunnel_frozen := false
var az_taken := false
var storm_t := 0.0
var storm_done := false
var weapons_held: Array[String] = []
var thaw_outs := 0

var _time := 0.0
var _cell_pieces := {}
var _walk_up := {}
var _lethal: Array[Node3D] = []
var _lethal_root: Node3D
var _nav_dirty := false
var _queue: Array = []              # [time, piece, warn, by]
var _prev_speed := {}
var _prev_vy := {}
var _slip_cd := {}
var _thaw_t := -1.0
var _thaw_by: Node
var _thaw_cars := {}
var _valve: TourProp
var _basket: Node3D
var _ride_pts: Array[Vector3] = []
var _ride_d := 0.0
var _ride_len := 0.0
var _ride_back := false
var _ride_wait := 0.0
var _ride_pause := 0.0
var _ride_car: RCCar
var _cannons: Array = []            # [TourProp, spray]
var _bursts: Array = []             # [pos, until]
var _icicles_falling := {}
var _icicle_t := 0.0
var _rollers: Array = []            # [node, x, hit]
var _roll_t := 6.0
var _wind_t := 0.0
var _wind_fx: CPUParticles3D
var _storm_fx: CPUParticles3D
var _white := 0.0
var _white_rect: ColorRect
var _env: Environment
var _fog0 := 0.0
var _fog_on0 := false
var _obj_t := 0.0
var _told := {}
var _homing_t := 0.0


func setup(d: TourDirector) -> void:
	director = d
	_lethal_root = Node3D.new()
	_lethal_root.name = "IceNoGo"
	get_parent().add_child(_lethal_root)
	for n in get_tree().get_nodes_in_group("pr_ice"):
		ice.append(n)
		n.connect("cracking", _on_ice_cracking)
		n.connect("sunk", _on_ice_sunk)
	_map_cells()
	_connect_group("pr_star_tube", _on_star_tube)
	_connect_group("pr_cover", _on_cover)
	_connect_group("pr_heater_switch", _on_heater_switch)
	_connect_group("pr_valve", _on_valve)
	_connect_group("pr_generator", _on_generator)
	_connect_group("pr_cannon", _on_cannon)
	_connect_group("pr_grille", _on_grille)
	_connect_group("pr_lift_switch", _on_lift_switch)
	_connect_group("pr_lift_panel", _on_lift_panel)
	_connect_group("pr_fixture", _on_fixture)
	_connect_group("pr_workshop_door", _on_workshop_door)
	_connect_group("pr_pump_door", _on_pump_door)
	_connect_group("pr_icicle", _on_icicle)
	_connect_group("pr_sign", _on_sign)
	_connect_group("pr_rack", _on_rack)
	_connect_group("pr_snowmobile", _on_snowmobile)
	var vs := get_tree().get_nodes_in_group("pr_valve")
	if not vs.is_empty():
		_valve = vs[0] as TourProp
	var bs := get_tree().get_nodes_in_group("pr_basket")
	if not bs.is_empty():
		_basket = bs[0] as Node3D
	for c in get_tree().get_nodes_in_group("pr_cannon"):
		var cn := c as TourProp
		var face: Vector3 = cn.get_meta("face", Vector3.BACK)
		var sp := Weapons.puffs(Color(0.96, 0.98, 1.0, 0.75), 60, 1.6, 1.4)
		sp.direction = (face + Vector3.UP * 0.35).normalized()
		sp.spread = 14.0
		sp.initial_velocity_min = 9.0
		sp.initial_velocity_max = 14.0
		sp.gravity = Vector3(0, -2.0, 0)
		cn.add_child(sp)
		sp.position = Vector3(0, 4.6, 0.6)
		sp.emitting = false
		_cannons.append([cn, sp])
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	for it in get_tree().get_nodes_in_group("pr_finds"):
		it.connect("picked", _on_find)
	# The whiteout: a white screen over the view.
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_white_rect = ColorRect.new()
	_white_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white_rect.color = Color(0.93, 0.96, 1.0, 0.0)
	layer.add_child(_white_rect)
	var we := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		_env = we.environment
		_fog0 = _env.fog_density
		_fog_on0 = _env.fog_enabled
	# Wind off the summit's edge, the blizzard's flakes.
	_wind_fx = Weapons.puffs(Color(0.95, 0.97, 1.0, 0.6), 80, 1.6, 0.9)
	_wind_fx.direction = Vector3(0, 0.1, -1)
	_wind_fx.spread = 15.0
	_wind_fx.initial_velocity_min = 10.0
	_wind_fx.initial_velocity_max = 16.0
	_wind_fx.gravity = Vector3(0, -0.5, -2.0)
	_wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wind_fx.emission_box_extents = Vector3(WIND.size.x * 0.5, 2.0, WIND.size.y * 0.5)
	get_parent().add_child(_wind_fx)
	_wind_fx.global_position = Vector3(WIND.get_center().x, 26.0, WIND.get_center().y)
	_wind_fx.emitting = false
	_storm_fx = Weapons.puffs(Color(1, 1, 1, 0.85), 900, 2.5, 0.25)
	_storm_fx.direction = Vector3(0.6, -1, 0.2)
	_storm_fx.spread = 20.0
	_storm_fx.initial_velocity_min = 8.0
	_storm_fx.initial_velocity_max = 14.0
	_storm_fx.gravity = Vector3(3, -4, 1)
	_storm_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_storm_fx.emission_box_extents = Vector3(30, 2, 30)
	get_parent().add_child(_storm_fx)
	_storm_fx.emitting = false
	_objectives()


func _connect_group(g: String, f: Callable) -> void:
	for n in get_tree().get_nodes_in_group(g):
		(n as TourProp).broken.connect(f)


func on_start() -> void:
	_time = 0.0


func _player() -> RCCar:
	return director.mgr.player if director and director.mgr else null


# ------------------------------------------------------------ objectives
func ice_left() -> float:
	var all := 0.0
	var left := 0.0
	for p in ice:
		var a: float = p.call("area")
		all += a
		if int(p.get("state")) < 2:
			left += a
	return left / maxf(all, 1.0)


func _objectives() -> void:
	if director == null:
		return
	var lines: Array[String] = []
	lines.append("BASIN ICE  %d%%  ·  %s" % [roundi(ice_left() * 100.0), "THE BIG THAW" if thawed else STAGE_NAMES[stage]])
	if not thawed:
		lines.append("THE VALVE IS EXPOSED: the centre" if valve_open else "HEATER SWITCHES  %d/3" % heaters)
	if storm_t > 0.0:
		lines.append("BLIZZARD WARNING  %ds" % ceili(storm_t))
	if stars > 0 and not hatch_open:
		lines.append("STAR TUBES  %d/5%s" % [stars, "  → the tubing conveyor" if stars >= 5 else ""])
	if not parts.is_empty() and not delivered:
		lines.append("WINTER RC PARTS  %d/3%s" % [parts.size(), "  → the terrace workshop" if parts.size() >= 3 else ""])
	if delivered:
		lines.append("FROSTBITE: YOURS IF YOU WIN" if CTTour.PROMISES else "ALL THREE PARTS IN")
	if tunnel_frozen and not az_taken:
		lines.append("THE TUNNEL'S FROZEN  %ds" % ceili(tunnel_t))
	elif blue_left < 3 and not tunnel_frozen and not az_taken and blue_left > 0:
		lines.append("BLUE CANNONS  %d/3" % (3 - blue_left))
	if lift_switches > 0 and not ride_done:
		lines.append("THE BASKET'S ON: the loading pad" if lift_ready else "LIFT SWITCHES  %d/3" % lift_switches)
	for w in weapons_held:
		lines.append("%s: D-pad down" % ("ABSOLUTE ZERO" if w == "absolute_zero" else "SNOWBALL EFFECT"))
	if plate_now:
		lines.append("PLATE 6/8 FOUND")
	director.set_objectives(lines)


func _feed(text: String, once := "") -> void:
	if once != "":
		if _told.has(once):
			return
		_told[once] = true
	director.mgr.hud.feed(text, PRUI.AMBER)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null:
		return
	if riding or _ride_back or _ride_d > 0.0:
		_ride_tick(delta)
	if not director.mgr.running:
		return
	_time += delta
	_check_stage()
	# Cracks queued (the stages and the thaw go in a ripple, not all at once).
	var i := 0
	while i < _queue.size():
		var q: Array = _queue[i]
		if _time >= float(q[0]):
			_queue.remove_at(i)
			if is_instance_valid(q[1]):
				q[1].call("crack", float(q[2]), q[3])
		else:
			i += 1
	var player := _player()
	_white_target_reset()
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var rig := c.battle as BattleRig
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		var prev_vy := float(_prev_vy.get(c, 0.0))
		_prev_vy[c] = c.velocity.y
		if rig.wrecked:
			continue
		var p := c.global_position
		# Into the water: gone.
		if p.y < -0.7 and _ell(Vector2(p.x, p.z)) < 1.0:
			_into_water(c)
			continue
		for k in c.get_slide_collision_count():
			var col := c.get_slide_collision(k)
			var o := col.get_collider()
			if o is TourProp:
				(o as TourProp).battle_ram(c, sp)
			elif o != null and o.has_method("damage") and c.is_on_floor() and prev_vy < -11.0 and col.get_normal().y > 0.7:
				# A hard landing on the ice cracks it.
				o.call("damage", (-prev_vy - 11.0) * 5.0, c)
		_zones(c, p, delta)
	_white_tick(delta)
	_cannons_tick()
	_bursts_tick()
	_icicles_tick(delta)
	_rollers_tick(delta)
	_wind_tick(delta)
	_storm_tick(delta)
	_tunnel_tick(delta)
	# The thaw's window for Icebreaker.
	if _thaw_t >= 0.0:
		_thaw_t += delta
	# Finds that open by being there.
	if player and not (player.battle as BattleRig).wrecked:
		var pp := player.global_position
		if stars >= 5 and not hatch_open and player.is_on_floor() and (_on_belt(pp) or START.has_point(Vector2(pp.x, pp.z))):
			_open_hatch()
		if parts.size() >= 3 and not delivered:
			var inner := SHED.grow(-0.4)
			if workshop_open and inner.has_point(Vector2(pp.x, pp.z)) and pp.y > TERR_Y - 0.6:
				_deliver()
			elif not workshop_open and Vector2(pp.x, pp.z).distance_to(Vector2(SHED.get_center().x, SHED.end.y)) < 6.0 and pp.y > TERR_Y - 0.6:
				_feed("THE WORKSHOP DOOR'S FROZEN SHUT: BREAK IT", "door")
		if _basket and not riding and not _ride_back and _ride_d <= 0.0:
			var bp := _basket.global_position
			if Vector2(pp.x - bp.x, pp.z - bp.z).length() < 1.6 and absf(pp.y - bp.y) < 1.2:
				if lift_ready:
					_start_ride(player)
				else:
					_feed("THE BASKET'S DEAD: ITS SWITCHES ARE IN THE LIFT CONTROL ROOM", "basket")
		# The level's weapons: D-pad down.
		if not weapons_held.is_empty() and player.controls_enabled and player._just_pressed("dump_item"):
			fire_secret(weapons_held[0])
	if _nav_dirty:
		_nav_dirty = false
		_rebuild_no_go()
	_obj_t -= delta
	if _obj_t <= 0.0:
		_obj_t = 0.5
		if storm_t > 0.0 or tunnel_frozen:
			_objectives()


func _ell(p: Vector2) -> float:
	return Vector2((p.x - POND_C.x) / POND_R.x, (p.y - POND_C.y) / POND_R.y).length()


func _light(c: RCCar) -> bool:
	return str(c.get("car_class")) == "light" or c.mass < 0.95


func _on_belt(p: Vector3) -> bool:
	return p.x > -156.5 and p.x < -120.5 and absf(p.z - BELT_Z) < 1.5


func _into_water(c: RCCar) -> void:
	var rig := c.battle as BattleRig
	var by: Node = rig.last_hit_by if is_instance_valid(rig.last_hit_by) else null
	if _thaw_t >= 0.0 and _thaw_t < 20.0 and _thaw_cars.has(c) and is_instance_valid(_thaw_by):
		by = _thaw_by
	if by == c:
		by = null
	if rig.instant_wreck(by, "water"):
		Weapons.play_at(get_parent(), c.global_position, "splash", 4.0)
		director.mgr.hud.feed("%s WENT THROUGH THE ICE" % str(c.get_meta("driver_name", "A CAR")).to_upper(), Color(0.6, 0.85, 1.0))


## Per car: the conveyor, black ice, the wind, the cannons' whiteout, the storm.
func _zones(c: RCCar, p: Vector3, delta: float) -> void:
	var on_floor := c.is_on_floor()
	var is_player := c == _player()
	if on_floor and _on_belt(p):
		var dir := Vector3(-1, 0.235 if p.x > -156.0 else 0.0, 0).normalized()
		c.global_position += dir * 7.0 * delta
	# Black ice on the tubing lanes: a slide at speed.
	_slip_cd[c] = float(_slip_cd.get(c, 0.0)) - delta
	if on_floor and p.x > -156.0 and p.x < -124.0 and float(_slip_cd[c]) <= 0.0 and absf(c.speed) > 10.0:
		for z: float in LANES:
			if absf(p.z - z) < 1.7:
				c.set("_slip_left", 0.45)
				_slip_cd[c] = 1.6
				break
	# Summit wind gusts toward the cliff.
	if _wind_t > 11.5 and on_floor and WIND.has_point(Vector2(p.x, p.z)):
		c.velocity.z -= (26.0 if _light(c) else 14.0) * delta
	# The cannons (blowing in turn, all at once in the storm) and their bursts.
	for e: Array in _cannons:
		if not is_instance_valid(e[0]):
			continue
		var cn := e[0] as TourProp
		if cn.dead or not (e[1] as CPUParticles3D).emitting:
			continue
		var face: Vector3 = cn.get_meta("face", Vector3.BACK)
		var d := p - cn.global_position
		var along := d.dot(face)
		var lat := (d - face * along)
		lat.y = 0.0
		if along > 0.5 and along < 13.0 and lat.length() < 3.2 and d.y < 7.0:
			_in_whiteout(c, is_player, 0.65)
	for b: Array in _bursts:
		if p.distance_to(b[0]) < 7.0:
			_in_whiteout(c, is_player, 0.75)
	if storm_t > 0.0:
		if is_player:
			_white_goal = maxf(_white_goal, 0.62 if ALLEY.has_point(Vector2(p.x, p.z)) else 0.38)
		if ALLEY.has_point(Vector2(p.x, p.z)) and c.speed > 12.0:
			c.speed = lerpf(c.speed, 12.0, 4.0 * delta)
		if on_floor:
			var side := c.global_basis.x
			side.y = 0.0
			c.velocity += side.normalized() * randf_range(-1.0, 1.0) * (12.0 if _light(c) else 3.0) * delta * 6.0


var _white_goal := 0.0

func _white_target_reset() -> void:
	_white_goal = 0.0


func _in_whiteout(c: RCCar, is_player: bool, amount: float) -> void:
	if is_player:
		_white_goal = maxf(_white_goal, amount)
	if str(c.get("car_class")) != "heavy" and c.speed > 11.0:
		c.speed = lerpf(c.speed, 11.0, 0.05)


func _white_tick(delta: float) -> void:
	_white = move_toward(_white, _white_goal, 1.4 * delta)
	if _white_rect:
		_white_rect.color.a = _white


# ------------------------------------------------------------ the ice
func _map_cells() -> void:
	for p in ice:
		var r: Rect2 = p.get("rect")
		for i in range(-GI, GI + 1):
			for j in range(-GJ, GJ + 1):
				var cr := _cell_rect(i, j).grow(-0.4)
				if r.intersects(cr):
					var k := Vector2i(i, j)
					if not _cell_pieces.has(k):
						_cell_pieces[k] = []
					(_cell_pieces[k] as Array).append(p)


func _cell_rect(i: int, j: int) -> Rect2:
	return Rect2(POND_C.x + (i - 0.5) * CS, POND_C.y + (j - 0.5) * CS, CS, CS)


func _danger(c: Vector2i) -> bool:
	if _walk_up.has(c):
		return false
	for p in _cell_pieces.get(c, []):
		if int(p.get("state")) > 0:
			return true
	return false


## The AI's no-go boxes over cracking and sunk ice (merged rectangles of
## the basin's cells), its routes over the basin without the points on it,
## and every AI told.
func _rebuild_no_go() -> void:
	for n in _lethal:
		n.remove_from_group("battle_lethal")
		n.queue_free()
	_lethal.clear()
	var used := {}
	for j in range(-GJ, GJ + 1):
		for i in range(-GI, GI + 1):
			var c := Vector2i(i, j)
			if used.has(c) or not _danger(c):
				continue
			var i1 := i
			while i1 + 1 <= GI and not used.has(Vector2i(i1 + 1, j)) and _danger(Vector2i(i1 + 1, j)):
				i1 += 1
			var j1 := j
			while j1 + 1 <= GJ:
				var ok := true
				for ii in range(i, i1 + 1):
					if used.has(Vector2i(ii, j1 + 1)) or not _danger(Vector2i(ii, j1 + 1)):
						ok = false
						break
				if not ok:
					break
				j1 += 1
			for jj in range(j, j1 + 1):
				for ii in range(i, i1 + 1):
					used[Vector2i(ii, jj)] = true
			var r := Rect2(POND_C.x + (i - 0.5) * CS, POND_C.y + (j - 0.5) * CS, (i1 - i + 1) * CS, (j1 - j + 1) * CS)
			var m := Node3D.new()
			m.name = "NoGo"
			m.set_meta("extent", Vector3(r.size.x * 0.5 - 0.3, 1.0, r.size.y * 0.5 - 0.3))
			_lethal_root.add_child(m)
			m.global_position = Vector3(r.get_center().x, -1.6, r.get_center().y)
			m.add_to_group("battle_lethal")
			_lethal.append(m)
	for m in get_tree().get_nodes_in_group("battle_nav"):
		var pn := str((m as Node).get_meta("ice_piece", ""))
		if pn == "":
			continue
		for p in ice:
			if str((p as Node).name) == pn and int(p.get("state")) > 0:
				(m as Node).remove_from_group("battle_nav")
	_rebuild_ai()


func _rebuild_ai() -> void:
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


func no_go_count() -> int:
	return _lethal.size()


func _on_ice_cracking(p: Node, _by: Node) -> void:
	_nav_dirty = true
	var player := _player()
	if player and _on_piece(player, p):
		director.mgr.hud.message("MOVE!", "the ice under you is going", Color(1, 0.5, 0.2), 1.6)
		var cam := get_viewport().get_camera_3d()
		if cam and cam.has_method("shake"):
			cam.call("shake", 0.25)


func _on_ice_sunk(p: Node, _by: Node) -> void:
	_nav_dirty = true
	if thawed and is_instance_valid(_thaw_by):
		for c in director.mgr.cars:
			if c != _player() and is_instance_valid(c) and not (c.battle as BattleRig).wrecked and _on_piece(c, p):
				BattleFX.hurt(c, 35.0, _thaw_by, Vector3.UP * 3.0, "thaw")
	_objectives()


func _on_piece(c: Node3D, p: Node) -> bool:
	var r: Rect2 = p.get("rect")
	var q := c.global_position
	return r.grow(0.3).has_point(Vector2(q.x, q.z)) and q.y > -0.8 and q.y < 2.0


func _check_stage() -> void:
	if thawed:
		return
	while stage < 4:
		var s := stage + 1
		if director.killed >= int(STAGE_KILLS[s]) or _time >= float(STAGE_TIME[s]):
			_enter_stage(s)
		else:
			break


## The basin's next stage: its pieces crack in a ripple from the outside in.
func _enter_stage(s: int) -> void:
	stage = s
	var go: Array = []
	for p in ice:
		if int(p.get("stage")) == s and int(p.get("state")) == 0:
			go.append(p)
	go.sort_custom(func(a, b): return _ell((a.get("rect") as Rect2).get_center()) > _ell((b.get("rect") as Rect2).get_center()))
	for k in go.size():
		_queue.append([_time + 0.5 + 6.0 * float(k) / maxf(go.size(), 1.0), go[k], STAGE_WARN, null])
	var lines := {2: "Do you hear that? That's the sound of my ice deposit getting smaller. I'd keep moving if I were you.",
		3: "Breaking point, everyone. The bridges are next. Do try not to be standing on one.",
		4: "Now this is what I call The Drop Zone. Find something solid. If there's anything left."}
	var voices := {2: "shen_powder_ridge_ice_01", 3: "shen_powder_ridge_ice_02", 4: "shen_powder_ridge_ice_03"}
	var subs := {2: "the outer ice is going: get to the big platforms", 3: "the tiles and the outer bridges are going", 4: "the big platforms are going: the centre holds"}
	director.transmit("SHEN VIENTO", str(lines[s]), 5.5, str(voices[s]))
	director.mgr.hud.message(STAGE_NAMES[s], str(subs[s]), Color(0.6, 0.85, 1.0), 2.4)
	Weapons.play_at(get_parent(), Vector3(POND_C.x, 2.0, POND_C.y), "rumble", 6.0)
	_objectives()


## For tests: the stage now (skipping the wait).
func force_stage(s: int) -> void:
	while stage < s:
		_enter_stage(stage + 1)


# ------------------------------------------------------------ the Big Thaw
func _on_cover(p: TourProp, by: Node) -> void:
	_feed("HEATER %d: THE SWITCH IS EXPOSED" % (int(p.get_meta("station", 0)) + 1))
	if by == _player():
		director.toast("A HEATER STATION", "throw the switch behind the cover")


func _on_heater_switch(p: TourProp, _by: Node) -> void:
	heaters += 1
	var lever := p.get_node_or_null("Lever") as Node3D
	if lever:
		var tw := lever.create_tween()
		tw.tween_property(lever, "rotation:x", 0.5, 0.3)
	var lamp := p.get_node_or_null("Lamp") as MeshInstance3D
	if lamp:
		lamp.material_override = Weapons.lit(Color(1.0, 0.4, 0.1), 0.3, 2.4)
	Weapons.play_at(get_parent(), p.global_position, "magnet_lock", 0.0)
	if heaters < 3:
		_feed("HEATER SWITCH %d OF 3: ON" % heaters)
	elif not valve_open:
		valve_open = true
		if _valve and not _valve.dead:
			_valve.hp = 60.0
			var gl := _valve.get_node_or_null("Glow") as MeshInstance3D
			if gl:
				gl.material_override = Weapons.lit(Color(1.0, 0.35, 0.1), 0.3, 3.0)
		director.toast("THE HEATERS ARE ON", "now break the central valve on the middle platform")
		Weapons.play_at(get_parent(), Vector3(POND_C.x, 1.0, POND_C.y), "hiss", 4.0)
	_objectives()


func _on_valve(_p: TourProp, by: Node) -> void:
	thaw(by)


## The Big Thaw (the valve's gone).
func thaw(by: Node = null) -> void:
	if thawed:
		return
	thawed = true
	_thaw_by = by
	_thaw_t = 0.0
	thaw_outs = 0
	_thaw_cars.clear()
	_queue.clear()
	for c in director.mgr.cars:
		if c != _player() and is_instance_valid(c) and not (c.battle as BattleRig).out:
			var q := c.global_position
			if _ell(Vector2(q.x, q.z)) < 1.05 and q.y > -1.0:
				_thaw_cars[c] = true
	director.transmit("SHEN VIENTO", "Oh, fantastic. Someone turned on the heating. Do you have any idea what my electric bill is going to look like? No matter. I suppose you'll all be taking a little swim. Hope your batteries are waterproof!", 9.0, "shen_powder_ridge_thaw_01")
	director.mgr.hud.message("THE BIG THAW", "the ice is going: get to solid ground", Color(1, 0.45, 0.2), 2.8)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.has_method("shake"):
		cam.call("shake", 0.4)
	var at := Vector3(POND_C.x, 0.5, POND_C.y)
	Weapons.play_at(get_parent(), at, "rumble", 8.0)
	Weapons.play_at(get_parent(), at, "glass_shatter", 6.0)
	VFX.ring(get_parent(), at, "heavy", 30.0, 1.2)
	var steam := Weapons.puffs(Color(0.92, 0.94, 0.96, 0.7), 120, 4.0, 3.0)
	steam.direction = Vector3.UP
	steam.initial_velocity_min = 2.0
	steam.initial_velocity_max = 5.0
	steam.gravity = Vector3(0.3, 0.8, 0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(POND_R.x * 0.7, 0.3, POND_R.y * 0.7)
	get_parent().add_child(steam)
	steam.global_position = at
	steam.emitting = true
	var steam_tw := steam.create_tween()   # (Nov 1: dies with the steam, not a SceneTree timer)
	steam_tw.tween_callback(func(): steam.emitting = false).set_delay(9.0)
	steam_tw.tween_callback(steam.queue_free).set_delay(5.0)
	var go: Array = []
	for p in ice:
		if bool(p.get("thaw")) and int(p.get("state")) == 0:
			go.append(p)
	for k in go.size():
		_queue.append([_time + 0.2 + 1.2 * float(k) / maxf(go.size(), 1.0), go[k], THAW_WARN, by])
	get_tree().create_timer(THAW_WARN + 3.0, false).timeout.connect(_after_thaw)
	if CTTour.achieve("ice_age_over"):
		director.toast("ACHIEVEMENT: ICE AGE OVER", "the Big Thaw")
	_objectives()


## The walkways up from under the water, the frozen ramp to the terrace.
func _after_thaw() -> void:
	for w in get_tree().get_nodes_in_group("pr_walkway"):
		var sb := w as StaticBody3D
		var r: Rect2 = sb.get_meta("rect")
		for i in range(-GI, GI + 1):
			for j in range(-GJ, GJ + 1):
				if r.has_point(_cell_rect(i, j).get_center()):
					_walk_up[Vector2i(i, j)] = true
		var tw := sb.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sb, "position:y", 0.0, 2.0)
		tw.tween_callback(func(): sb.collision_layer = 1)
	for n in get_tree().get_nodes_in_group("pr_thaw_ramp"):
		var rb := n as StaticBody3D
		rb.visible = true
		var full := rb.scale
		rb.scale = Vector3(1, 0.05, 1)
		var tw := rb.create_tween()
		tw.tween_property(rb, "scale", full, 2.0)
		tw.tween_callback(func(): rb.collision_layer = 1)
	Weapons.play_at(get_parent(), Vector3(POND_C.x, 1.0, POND_C.y), "hook_drag", 4.0)
	director.toast("MAINTENANCE WALKWAYS", "up from under the water; a frozen ramp to the Lodge Terrace")
	get_tree().create_timer(2.2, false).timeout.connect(func():
		_open_nav("thaw")
		_nav_dirty = true)


## Opens a set of route points to the AI.
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	_rebuild_ai()


# ------------------------------------------------------------ Blizzard Warning
func _on_generator(_p: TourProp, by: Node) -> void:
	storm(by)


func storm(_by: Node = null) -> void:
	if storm_done:
		return
	storm_done = true
	storm_t = STORM_TIME
	director.transmit("SHEN VIENTO", "Wonderful. You broke the snow machine. Now we're having a blizzard. In Connecticut. How completely unexpected.", 7.0, "shen_powder_ridge_blizzard_01")
	director.mgr.hud.message("BLIZZARD WARNING", "30 seconds of whiteout", Color(0.75, 0.9, 1.0), 2.4)
	Weapons.play_at(get_parent(), Vector3(60, 2, 44), "rumble", 4.0)
	for d in get_tree().get_nodes_in_group("pr_storm_drift"):
		var sb := d as StaticBody3D
		sb.visible = true
		sb.scale = Vector3(1, 0.1, 1)
		sb.collision_layer = 1
		var tw := sb.create_tween()
		tw.tween_property(sb, "scale", Vector3.ONE, 8.0)
	for b in get_tree().get_nodes_in_group("pr_storm_bank"):
		var sb := b as StaticBody3D
		sb.visible = true
		sb.scale = Vector3(1, 0.05, 1)
		var tw := sb.create_tween()
		tw.tween_property(sb, "scale", Vector3.ONE, STORM_TIME - 2.0)
	if _storm_fx:
		_storm_fx.emitting = true
	_objectives()


func _storm_tick(delta: float) -> void:
	if storm_t <= 0.0:
		return
	storm_t -= delta
	var cam := get_viewport().get_camera_3d()
	if cam and _storm_fx:
		_storm_fx.global_position = cam.global_position + Vector3.UP * 12.0
	if _env:
		_env.fog_enabled = true
		_env.fog_density = lerpf(_env.fog_density, 0.03, 1.0 - exp(-1.5 * delta))
	# Homing rockets lose what's out of sight in it.
	_homing_t -= delta
	if _homing_t <= 0.0:
		_homing_t = 0.2
		for n in get_parent().get_children():
			if n is BattleShot:
				var s := n as BattleShot
				if s.target and is_instance_valid(s.target) and s.global_position.distance_to(s.target.global_position) > 35.0:
					s.target = null
	if storm_t <= 0.0:
		storm_t = 0.0
		if _storm_fx:
			_storm_fx.emitting = false
		for b in get_tree().get_nodes_in_group("pr_storm_bank"):
			(b as StaticBody3D).scale = Vector3.ONE
			(b as StaticBody3D).collision_layer = 1
		if _env:
			var e := _env
			var tw := create_tween()
			tw.tween_property(e, "fog_density", _fog0, 3.0)
			tw.tween_callback(func(): e.fog_enabled = _fog_on0)
		_feed("THE BLIZZARD'S BLOWN OUT: THE SNOWBANKS STAY")
		_objectives()


# ------------------------------------------------------------ the snow cannons, Absolute Zero
func _cannons_tick() -> void:
	var k := 0
	for e: Array in _cannons:
		k += 1
		if not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			continue
		var cn := e[0] as TourProp
		var sp := e[1] as CPUParticles3D
		if cn.dead:
			continue
		sp.emitting = storm_t > 0.0 or fmod(_time + k * 1.5, 12.0) < 4.0


func _bursts_tick() -> void:
	var i := 0
	while i < _bursts.size():
		if _time > float(_bursts[i][1]):
			_bursts.remove_at(i)
		else:
			i += 1


func _on_cannon(p: TourProp, by: Node) -> void:
	var at := p.global_position + Vector3.UP * 3.0
	var face: Vector3 = p.get_meta("face", Vector3.BACK)
	_bursts.append([p.global_position + face * 4.0, _time + 6.0])
	var poof := Weapons.puffs(Color(0.96, 0.98, 1.0, 0.85), 80, 3.0, 2.2)
	poof.one_shot = true
	poof.explosiveness = 0.85
	poof.spread = 180.0
	poof.initial_velocity_min = 3.0
	poof.initial_velocity_max = 9.0
	poof.gravity = Vector3(0, -1.0, 0)
	get_parent().add_child(poof)
	poof.global_position = at
	poof.emitting = true
	get_tree().create_timer(5.0, false).timeout.connect(poof.queue_free)
	if bool(p.get_meta("blue", false)) and blue_left > 0:
		blue_left -= 1
		if blue_left > 0:
			_feed("A BLUE-LIGHT CANNON'S DOWN: %d TO GO" % blue_left)
		else:
			_freeze_tunnel()
		if by == _player() and blue_left == 2:
			director.toast("BLUE LIGHTS", "something's fed by those cannons")
	_objectives()


func _freeze_tunnel() -> void:
	tunnel_frozen = true
	tunnel_t = TUNNEL_TIME
	for n in get_tree().get_nodes_in_group("pr_tunnel_ice"):
		(n as StaticBody3D).visible = true
		(n as StaticBody3D).collision_layer = 1
	for n in get_tree().get_nodes_in_group("pr_tunnel_flow"):
		(n as CPUParticles3D).emitting = false
	director.toast("THE SERVICE TUNNEL'S FROZEN", "east end of the alley: before it melts")
	_objectives()


func _tunnel_tick(delta: float) -> void:
	if not tunnel_frozen or az_taken:
		return
	tunnel_t -= delta
	if tunnel_t < 5.0:
		_feed("THE TUNNEL ICE IS MELTING", "melt")
	if tunnel_t <= 0.0:
		tunnel_frozen = false
		tunnel_t = 0.0
		for n in get_tree().get_nodes_in_group("pr_tunnel_ice"):
			(n as StaticBody3D).visible = false
			(n as StaticBody3D).collision_layer = 0
		for n in get_tree().get_nodes_in_group("pr_tunnel_flow"):
			(n as CPUParticles3D).emitting = true
		_feed("THE TUNNEL'S FLOODED AGAIN")
		_objectives()


## The level's one-time weapons (D-pad down).
func fire_secret(kind: String) -> bool:
	var player := _player()
	if player == null or not kind in weapons_held or (player.battle as BattleRig).wrecked:
		return false
	if not (player.battle as BattleRig).can_shoot():
		return false
	weapons_held.erase(kind)
	match kind:
		"absolute_zero":
			var n := 0
			for e in director.enemies:
				if not is_instance_valid(e):
					continue
				var r := e.battle as BattleRig
				if r.out or r.wrecked:
					continue
				if r.stun("freeze", FREEZE_TIME, player):
					n += 1
					VFX.flash(get_parent(), e.global_position + Vector3.UP, 5.0, Color(0.6, 0.9, 1.0), 0.4)
			VFX.ring(get_parent(), player.global_position, "electric", 24.0, 1.0)
			Weapons.play_at(get_parent(), player.global_position, "glass_crack", 6.0)
			director.toast("ABSOLUTE ZERO", "%d frozen for %d seconds" % [n, int(FREEZE_TIME)])
		"snowball":
			var s := Node3D.new()
			s.set_script(load("res://scripts/battle/tour/powder_ridge_snowball.gd"))
			var fwd := -player.global_basis.z
			fwd.y = 0.0
			s.set("owner_car", player)
			s.set("dir", fwd.normalized())
			get_parent().add_child(s)
			s.global_position = player.global_position + fwd.normalized() * 6.0 + Vector3.UP * 3.0
			director.toast("SNOWBALL EFFECT", "")
	_objectives()
	return true


# ------------------------------------------------------------ Lift Ticket to Nowhere
func _on_grille(_p: TourProp, by: Node) -> void:
	if by == _player():
		director.toast("LIFT CONTROL", "the vent grille's off: three switches inside")
	else:
		_feed("THE LIFT CONTROL ROOM'S VENT GRILLE IS DOWN")


func _on_lift_switch(p: TourProp, _by: Node) -> void:
	lift_switches += 1
	var lever := p.get_node_or_null("Lever") as Node3D
	if lever:
		var tw := lever.create_tween()
		tw.tween_property(lever, "rotation:z", -0.5, 0.3)
	var lamp := p.get_node_or_null("Lamp") as MeshInstance3D
	if lamp:
		lamp.material_override = Weapons.lit(Color(0.3, 1.0, 0.4), 0.3, 2.4)
	Weapons.play_at(get_parent(), p.global_position, "magnet_lock", 0.0)
	if lift_switches >= 3 and not lift_ready:
		lift_ready = true
		if _basket:
			var lamp2 := _basket.get_node_or_null("Lamp") as MeshInstance3D
			if lamp2:
				lamp2.material_override = Weapons.lit(Color(0.3, 1.0, 0.4), 0.3, 2.4)
		director.toast("LIFT TICKET TO NOWHERE", "the basket's on: drive onto it at the loading pad")
	else:
		_feed("LIFT SWITCH %d OF 3" % lift_switches)
	_objectives()


func _start_ride(car: RCCar) -> void:
	riding = true
	_ride_car = car
	_ride_back = false
	_ride_d = 0.0
	_ride_pause = 0.0
	var dock: Vector3 = _basket.get_meta("dock", _basket.global_position)
	_ride_pts = [dock, Vector3(PAD.x - 4.0, CABLE_Y - 3.0, PAD.y), Vector3(PLAT.end.x + 1.7, CABLE_Y - 3.0, PAD.y), Vector3(PLAT.end.x + 1.7, PLAT_Y + 0.12, PAD.y)]
	_ride_len = _path_len(_ride_pts)
	car.hold(_ride_len / RIDE_SPEED + 4.0)
	Weapons.play_at(get_parent(), dock, "hook_drag", 2.0)
	_feed("HOLD ON: THE BASKET'S MOVING")


func _path_len(pts: Array[Vector3]) -> float:
	var l := 0.0
	for i in pts.size() - 1:
		l += pts[i].distance_to(pts[i + 1])
	return l


func _path_at(pts: Array[Vector3], d: float) -> Vector3:
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return pts[pts.size() - 1]


func _ride_tick(delta: float) -> void:
	if _basket == null:
		return
	if _ride_back:
		_ride_wait -= delta
		if _ride_wait > 0.0:
			return
		_ride_d -= RIDE_SPEED * 1.6 * delta
		_basket.global_position = _path_at(_ride_pts, maxf(_ride_d, 0.0))
		if _ride_d <= 0.0:
			_ride_d = 0.0
			_ride_back = false
		return
	if _ride_pause > 0.0:
		_ride_pause -= delta
	else:
		_ride_d += RIDE_SPEED * delta
	var pos := _path_at(_ride_pts, _ride_d)
	_basket.global_position = pos
	var car := _ride_car
	var carrying := riding and car != null and is_instance_valid(car) and not (car.battle as BattleRig).wrecked
	if carrying:
		car.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), pos + Vector3.UP * 0.3)
		car.velocity = Vector3.ZERO
		car.held_left = maxf(car.held_left, 0.5)
	elif riding:
		riding = false   # (wrecked on the way: the basket goes on alone)
	if _ride_d >= _ride_len:
		if riding and carrying:
			car.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), Vector3(PLAT.end.x - 2.4, PLAT_Y + 0.4, PAD.y))
			car.velocity = Vector3.ZERO
			car.held_left = 0.0
			ride_done = true
			CTTour.find_secret(ID, "lift_ticket")
			director.toast("THE HIDDEN MAINTENANCE PLATFORM", "a lift ticket to nowhere")
		riding = false
		_ride_back = true
		_ride_wait = 2.5
		_ride_d = _ride_len
		_objectives()


func _on_lift_panel(p: TourProp, _by: Node) -> void:
	if riding and p.global_position.distance_to(Vector3(PAD.x, p.global_position.y, PAD.y)) < 12.0:
		_ride_pause = 2.5
		_feed("THE LIFT JOLTS TO A STOP")
	else:
		_feed("A LIFT CONTROL PANEL SHORTS OUT")


func _on_fixture(_p: TourProp, _by: Node) -> void:
	_feed("A LIFT SUPPORT GIVES: A SUPPLY CHAIR DROPS")


# ------------------------------------------------------------ Tubular Destruction, Snow Problem
func _on_star_tube(_p: TourProp, _by: Node) -> void:
	stars += 1
	if stars < 5:
		_feed("STAR TUBE %d OF 5" % stars)
	else:
		director.toast("TUBULAR", "all five star tubes: back to the tubing conveyor")
	_objectives()


func _open_hatch() -> void:
	hatch_open = true
	for h in get_tree().get_nodes_in_group("pr_hatch"):
		var n := h as Node3D
		var tw := n.create_tween()
		tw.tween_property(n, "position:x", n.position.x + 2.8, 0.8)
	for f in get_tree().get_nodes_in_group("pr_finds"):
		if str(f.get("kind")) == "snowball":
			f.call("reveal")
	Weapons.play_at(get_parent(), Vector3(-159, 25, -50), "hook_drag", 2.0)
	director.toast("TUBULAR DESTRUCTION", "a hatch under the starting platform")
	_objectives()


func _on_workshop_door(_p: TourProp, _by: Node) -> void:
	workshop_open = true
	_feed("THE WORKSHOP ON THE LODGE TERRACE IS OPEN")


func _deliver() -> void:
	delivered = true
	for n in get_tree().get_nodes_in_group("pr_workshop_prize"):
		(n as Node3D).visible = true
	director.toast("SNOW PROBLEM", "Frostbite's whole again: yours if you win" if CTTour.PROMISES else "All three parts in.")
	_objectives()


func _on_pump_door(_p: TourProp, _by: Node) -> void:
	for it in get_tree().get_nodes_in_group("tour_items"):
		var ti := it as TourItem
		if ti.kind == "full_health" and ti.hidden_until_shown and not ti.visible:
			ti.reveal()
	_feed("A FROZEN DOOR GIVES: SOMETHING BEHIND IT")


func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 6/8", "" if fresh else "(you'd found this one)")
		"full_health":
			director.toast("FULL HEALTH", "")
	_objectives()


func _on_find(f: Node, car: RCCar) -> void:
	var kind := str(f.get("kind"))
	var rig := car.battle as BattleRig
	match kind:
		"absolute_zero":
			az_taken = true
			if not "absolute_zero" in weapons_held:
				weapons_held.append("absolute_zero")
			CTTour.find_secret(ID, "absolute_zero")
			director.toast("SECRET WEAPON: ABSOLUTE ZERO", "D-pad down: every enemy frozen for 12 seconds")
		"snowball":
			if not "snowball" in weapons_held:
				weapons_held.append("snowball")
			CTTour.find_secret(ID, "tubular_destruction")
			director.toast("SECRET WEAPON: SNOWBALL EFFECT", "D-pad down: an enormous snowball")
		"power":
			rig.give_ammo("missile", 4)
			rig.give_ammo("homing", 3)
			CTTour.find_secret(ID, "power_cache")
			director.toast("RARE POWER MISSILE CACHE", "4 missiles, 3 homing rockets")
		"tires", "battery", "chassis":
			if not kind in parts:
				parts.append(kind)
			director.toast("WINTER RC PART %d/3: %s" % [parts.size(), str(f.call("display_name"))], "take all three to the workshop on the Lodge Terrace" if parts.size() >= 3 else "")
	_objectives()


# ------------------------------------------------------------ the breakables
func _on_icicle(p: TourProp, by: Node) -> void:
	var at := p.global_position
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 30.0)
	q.collision_mask = 1
	var ex: Array[RID] = []
	for c in get_tree().get_nodes_in_group("battle_cars"):
		ex.append((c as CollisionObject3D).get_rid())
	ex.append(p.get_rid())
	q.exclude = ex
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	var gy := float(hit.position.y) if not hit.is_empty() else at.y - 6.0
	var shard := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.0
	cm.height = 1.4
	shard.mesh = cm
	shard.material_override = Weapons.lit(Color(0.8, 0.93, 1.0), 0.15, 0.3)
	get_parent().add_child(shard)
	shard.global_position = at + Vector3.UP * 0.7
	var by_ok: Node = by if by != null and is_instance_valid(by) else null
	var tw := shard.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(shard, "position:y", gy + 0.7, clampf(sqrt(maxf(at.y - gy, 0.1) / 15.0), 0.15, 0.8))
	tw.tween_callback(func():
		var land := Vector3(at.x, gy, at.z)
		for c in director.mgr.cars:
			if not is_instance_valid(c) or (c.battle as BattleRig).wrecked:
				continue
			var d := c.global_position - land
			if Vector2(d.x, d.z).length() < 2.6 and absf(d.y) < 3.0:
				BattleFX.hurt(c, 25.0, by_ok if by_ok != c else null, Vector3.UP * 2.0, "icicle")
		var bits := Weapons.puffs(Color(0.85, 0.95, 1.0, 0.8), 20, 0.8, 0.3)
		bits.one_shot = true
		bits.explosiveness = 1.0
		bits.spread = 180.0
		bits.initial_velocity_min = 2.0
		bits.initial_velocity_max = 5.0
		get_parent().add_child(bits)
		bits.global_position = land + Vector3.UP * 0.3
		bits.emitting = true
		get_tree().create_timer(2.0, false).timeout.connect(bits.queue_free)
		Weapons.play_at(get_parent(), land, "glass_shatter", 0.0)
		shard.queue_free())


## Icicles over a car let go (a moment's wobble first).
func _icicles_tick(delta: float) -> void:
	_icicle_t -= delta
	if _icicle_t > 0.0:
		return
	_icicle_t = 0.2
	for n in get_tree().get_nodes_in_group("pr_icicle"):
		var ic := n as TourProp
		if ic.dead or _icicles_falling.has(ic):
			continue
		var at := ic.global_position
		for c in director.mgr.cars:
			if not is_instance_valid(c) or (c.battle as BattleRig).wrecked:
				continue
			var d := at - c.global_position
			if Vector2(d.x, d.z).length() < 2.0 and d.y > 0.0 and d.y < 12.0:
				_icicles_falling[ic] = true
				var tw := ic.create_tween()
				for k in 3:
					tw.tween_property(ic, "rotation:z", 0.08, 0.07)
					tw.tween_property(ic, "rotation:z", -0.08, 0.07)
				tw.tween_callback(func():
					if is_instance_valid(ic) and not ic.dead:
						ic.smash(null))
				break


func _on_sign(p: TourProp, by: Node) -> void:
	p.collision_layer = 0
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	if by is Node3D and is_instance_valid(by):
		dir = p.global_position - (by as Node3D).global_position
		dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
	var axis := Vector3.UP.cross(dir).normalized()
	var to := (Basis(axis, PI * 0.47) * p.basis).get_rotation_quaternion()
	var tw := p.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "quaternion", to, 0.8)
	tw.tween_callback(func():
		var land := p.global_position + dir * 3.2
		for c in director.mgr.cars:
			if is_instance_valid(c) and not (c.battle as BattleRig).wrecked and c.global_position.distance_to(land) < 2.6:
				BattleFX.hurt(c, 15.0, by if by != c and is_instance_valid(by) else null, dir * 4.0 + Vector3.UP * 2.0, "prop")
		Weapons.play_at(get_parent(), land, "wall_hit", 2.0))


func _on_rack(p: TourProp, _by: Node) -> void:
	var at := p.global_position + Vector3.UP * 1.0
	var down := Vector3.RIGHT if at.x < -12.0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var cols := [Color(0.9, 0.15, 0.12), Color(0.2, 0.45, 0.95), Color(0.98, 0.78, 0.12), Color(0.95, 0.95, 0.92), Color(1.0, 0.45, 0.08)]
	for k in 5:
		var rb := RigidBody3D.new()
		rb.collision_layer = TourProp.DEBRIS_LAYER
		rb.collision_mask = 1
		rb.mass = 0.3
		rb.physics_material_override = PhysicsMaterial.new()
		rb.physics_material_override.friction = 0.05
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.14, 0.08, 2.2)
		cs.shape = bs
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bs.size
		mi.mesh = bm
		mi.material_override = Weapons.lit(cols[k], 0.5, 0.0)
		rb.add_child(mi)
		get_parent().add_child(rb)
		rb.global_transform = Transform3D(Basis.looking_at(down, Vector3.UP), at + Vector3(randf_range(-1, 1), randf() * 0.5, randf_range(-1, 1)))
		rb.linear_velocity = down * randf_range(6.0, 11.0) + Vector3.UP * 2.0
		get_tree().create_timer(7.0, false).timeout.connect(rb.queue_free)


func _on_snowmobile(p: TourProp, by: Node) -> void:
	if not bool(p.get_meta("boom", false)):
		return
	BattleFX.blast(get_tree(), p.global_position + Vector3.UP * 0.6, 7.0, 22.0, 12.0, by if is_instance_valid(by) else null, "prop")


# ------------------------------------------------------------ Tube Town's rolling tubes, the wind
func _rollers_tick(delta: float) -> void:
	_roll_t -= delta
	if _roll_t <= 0.0:
		_roll_t = 11.0
		var n := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.6
		tm.outer_radius = 1.4
		n.mesh = tm
		n.material_override = Weapons.lit(Color.from_hsv(randf(), 0.75, 0.95), 0.45, 0.0)
		get_parent().add_child(n)
		n.global_position = Vector3(-156.0, 30.0, LANES[1])
		_rollers.append([n, -156.0, {}, 0.0])
	var space := (get_parent() as Node3D).get_world_3d().direct_space_state if get_parent() is Node3D else null
	var i := 0
	while i < _rollers.size():
		var r: Array = _rollers[i]
		var n := r[0] as MeshInstance3D
		var x := float(r[1]) + 13.0 * delta
		r[1] = x
		if x > -122.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_rollers.remove_at(i)
			continue
		if space:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 40.0, LANES[1]), Vector3(x, 0.0, LANES[1]))
			q.collision_mask = 1
			var ex: Array[RID] = []
			for c in get_tree().get_nodes_in_group("battle_cars"):
				ex.append((c as CollisionObject3D).get_rid())
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				r[3] = float(hit.position.y)
		n.global_transform = Transform3D(Basis(Vector3.BACK, -x / 1.4) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, float(r[3]) + 1.4, LANES[1]))
		for c in director.mgr.cars:
			if not is_instance_valid(c) or (r[2] as Dictionary).has(c) or (c.battle as BattleRig).wrecked:
				continue
			var d := c.global_position - n.global_position
			if Vector2(d.x, d.z).length() < 2.2 and absf(d.y) < 2.5:
				(r[2] as Dictionary)[c] = true
				var side := Vector3(0, 0, signf(d.z) if absf(d.z) > 0.1 else 1.0)
				BattleFX.hurt(c, 8.0, null, side * 11.0 + Vector3.UP * 4.0 + Vector3.RIGHT * 4.0, "tube")
		i += 1


func _wind_tick(delta: float) -> void:
	_wind_t = fmod(_wind_t + delta, 15.0)
	if _wind_fx:
		_wind_fx.emitting = _wind_t > 11.0


# ------------------------------------------------------------ the end
func on_enemy_out(c: RCCar, by: Node, _source: String) -> void:
	if _thaw_t >= 0.0 and _thaw_t <= 20.0 and _thaw_cars.has(c):
		thaw_outs += 1
		if thaw_outs >= 3 and CTTour.achieve("icebreaker"):
			director.toast("ACHIEVEMENT: ICEBREAKER", "three out with one Big Thaw")
	if storm_t > 0.0 and by == _player() and CTTour.achieve("snow_blind"):
		director.toast("ACHIEVEMENT: SNOW BLIND", "a wreck in the blizzard")
	_objectives()


func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Complete the hidden chairlift route: plate 6/8", bool(r.get("plate", false))],
		["Recover all three winter RC components: Frostbite" if CTTour.PROMISES else "Recover all three winter RC components", delivered or CTTour.has_driver("frostbite")],
		["Trigger The Big Thaw: Ice Age Over", CTTour.has_achievement("ice_age_over")],
		["Eliminate three opponents with The Big Thaw: Icebreaker", CTTour.has_achievement("icebreaker")],
		["Destroy an opponent during Blizzard Warning: Snow Blind", CTTour.has_achievement("snow_blind")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if delivered:
		CTTour.find_secret(ID, "snow_problem")
		if CTTour.unlock_driver("frostbite") and CTTour.PROMISES:
			out.append("UNLOCKED: FROSTBITE (coming in an update)")
	return out
