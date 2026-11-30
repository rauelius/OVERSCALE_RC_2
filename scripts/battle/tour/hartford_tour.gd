extends Node
## Connecticut Tour, Level 5: Hartford, "The Big Leap" (scene
## scenes/battle/tour/hartford.tscn, built by tools/build_tour_hartford.gd;
## Rauel's doc, Level 5 "America's Filing Cabinet"). The level's events and
## secrets; the TourDirector runs the fight and calls setup / on_start /
## checklist / on_won.
##   Corporate Downsizing: break the four marked support brackets under
##     the Filing Department (explosives only); siren, Shen ("Oh dear. It
##     appears Hartford's records department..."), the cabinets topple and
##     after a moment the annex comes down: every opponent on it or under it
##     is out (Budget Cuts: three at once, if it was you), you take a heavy
##     hit; the deck halves end up leaning on a pile of cabinets (a way
##     across), bridge A goes, Lift B stops; the Mega Health and a weapon
##     cache on the pile. Achievement: Corporate Restructuring.
##   The Drone Incident: break the helipad's control tower; the drone
##     crash-lands on the helipad, knocks things over, scatters weapon
##     crates and blocks that side for a while (Shen: "And that's why we
##     don't outsource air traffic control..."). Air Traffic Violation.
##   Classified Information: the cabinets lettered A-F on the annex, broken
##     by you in reverse order (F first): a compartment in the floor opens:
##     Red Tape (every opponent wrapped up for 15 s, the moment you take
##     it). Out of order and it's jammed for this run. (Only your hits
##     count on those six.)
##   Against the Clock: up the maintenance ramp on Tinker's Tower into the
##     clock room; wind the three gears III, IX, VI (drive onto them) within
##     30 s of the first; the clock face swings open: plate 5/8 and three
##     power missiles.
##   Golden Parachute: shoot the gold panel marked $ on Prime Financial's
##     penthouse; up the kicker in the corridor behind it and over the gap
##     onto the helipad: the Golden Parachute (your next fall off the
##     rooftops doesn't cost you anything; a fall that would wreck you
##     doesn't).
##   Employee of the Month: three ID badges (the annex, the helipad, riding
##     Lift A in the maintenance shaft) to the TownPlace display case:
##     Barry Sheffield's Paper Pusher, his after you win.
## And the rooftops: skylights break under fire or a car sitting on one;
## vents burst into a blast of air; electrical panels give a short EMP;
## hanging loads fall on whoever's under them; bridge sections and
## barricades break (the AI's routes follow); a lift stops when its support
## goes; wind gusts across the east rooftops; loose papers from a broken
## cabinet blow across your screen.
## Falls: this arena (BattleRig.fell) puts a car that falls off back where
## it was a moment ago, 10 health down. Not changed here.

const ID := "hartford"
const ORDER := ["F", "E", "D", "C", "B", "A"]
const GEAR_ORDER := [3, 9, 6]
const GEAR_TIME := 30.0
const RED_TAPE_TIME := 15.0
const ANNEX := Rect2(52, -82, 24, 20)
const ANNEX_Y := 13.0
const ROOF := 9.0
const CLOCK_ROOM := Rect2(-101, -70, 9, 8)
const HELI := Rect2(96, -92, 28, 34)
const GUST_EVERY := 18.0
const GUST_TIME := 3.5
const GUST := Vector3(10.0, 0, 0)       # m/s^2 on a 1-mass car, across the east rooftops

var director: TourDirector
var brackets_left := 4
var collapsing := false
var collapsed := false
var collapse_kills := 0
var badges := 0
var badges_delivered := false
var clock_done := false
var gear_seq: Array = []
var gear_left := 0.0
var classified_next := 0
var classified_jammed := false
var red_tape_found := false
var red_tape_used := 0
var parachute_held := false
var parachute_used := false
var corridor_open := false
var drone_incident := false
var plate_now := false
var bridges_down := {}
var gust_t := 0.0
var gust_left := 0.0
var _last_breaker: Node
var _prev_speed := {}
var _sky_weight := {}
var _gear_on := {}
var _lip_t := -100.0
var _chute_armed := false
var _papers: CanvasLayer
var _papers_t := 0.0
var _wind_fx: CPUParticles3D
var _t := 0.0
var _drone: Node3D


func setup(d: TourDirector) -> void:
	director = d
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p == null:
			continue
		p.broken.connect(_on_prop_broken)
		if p.is_in_group("tour_classified"):
			p.hit.connect(_on_classified_hit)
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	for it in get_tree().get_nodes_in_group("hartford_items"):
		it.connect("picked", _on_hitem)
	_drone = get_tree().get_first_node_in_group("tour_drone") as Node3D
	if _drone:
		_drone.connect("crash_landed", _on_drone_crashed)
		_drone.connect("delivered", _on_drone_delivered)
	var rig := director.mgr.player.battle as BattleRig
	rig.fell_off.connect(_on_player_fell)
	_build_papers()
	_build_wind()
	_objectives()


func on_start() -> void:
	if _drone:
		_drone.call("start")
	gust_t = 8.0


func _objectives() -> void:
	var lines: Array[String] = []
	lines.append("ANNEX DOWN" if collapsed else "SUPPORT BRACKETS  %d/4" % (4 - brackets_left))
	if badges > 0 or badges_delivered:
		lines.append("DISPLAY CASE OPEN" if badges_delivered else ("EMPLOYEE BADGES  %d/3%s" % [badges, "  → TownPlace" if badges >= 3 else ""]))
	if gear_seq.size() > 0 and not clock_done:
		lines.append("CLOCK GEARS  %d/3  (%d s)" % [gear_seq.size(), ceili(gear_left)])
	if classified_next > 0 and not red_tape_found:
		lines.append("FILES JAMMED" if classified_jammed else "CLASSIFIED FILES  %d/6" % classified_next)
	if plate_now:
		lines.append("PLATE 5/8 FOUND")
	if parachute_held:
		lines.append("GOLDEN PARACHUTE READY")
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null:
		return
	_t += delta
	var player := director.mgr.player
	# Cars running into the breakables.
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				(col as TourProp).battle_ram(c, sp)
	_skylight_weight(delta)
	_sway()
	if not director.mgr.running:
		return
	_gears(delta)
	_badge_bay(player)
	_gold_jump(player)
	_parachute(player)
	_wind(delta)
	if _papers_t > 0.0:
		_papers_t -= delta
		_papers.visible = _papers_t > 0.0
		for c in _papers.get_children():
			(c as CanvasItem).modulate.a = clampf(_papers_t / 0.6, 0.0, 1.0)
			(c as Control).position += Vector2(260.0, -60.0) * delta


## A car sitting on a skylight for a moment breaks it.
func _skylight_weight(delta: float) -> void:
	for s in get_tree().get_nodes_in_group("tour_skylight"):
		var p := s as TourProp
		if p == null or p.dead:
			continue
		var r: Rect2 = p.get_meta("rect")
		var top := float(p.get_meta("top"))
		var on := false
		for c in director.mgr.cars:
			if is_instance_valid(c) and c.is_on_floor() and r.has_point(Vector2(c.global_position.x, c.global_position.z)) and absf(c.global_position.y - top) < 1.3:
				on = true
				break
		var w := float(_sky_weight.get(p, 0.0))
		w = w + delta if on else maxf(w - delta * 2.0, 0.0)
		_sky_weight[p] = w
		if w > 1.6:
			Weapons.play_at(get_parent(), p.global_position, "glass_shatter", 0.0)
			p.smash(null)


## The hanging loads swing a little.
func _sway() -> void:
	var i := 0
	for n in get_tree().get_nodes_in_group("tour_load"):
		i += 1
		var p := n as TourProp
		if p == null or p.dead:
			continue
		var sw := p.get_node_or_null("Swing") as Node3D
		if sw:
			sw.rotation = Vector3(0.05 * sin(_t * 0.7 + i), 0, 0.09 * sin(_t * 0.9 + i * 1.7))


# ------------------------------------------------------------ the breakables
func _on_prop_broken(p: TourProp, by: Node) -> void:
	match p.kind:
		"bracket":
			_on_bracket(p, by)
		"cabinet":
			_papers_near(p.global_position)
			if p.is_in_group("tour_classified"):
				_on_classified(p, by)
		"skylight":
			Weapons.play_at(get_parent(), p.global_position, "glass_shatter", -2.0)
		"vent":
			_air_blast(p.global_position)
		"electrical":
			for c in director.mgr.cars:
				if is_instance_valid(c) and c.global_position.distance_to(p.global_position) < 5.5:
					(c.battle as BattleRig).stun("emp", 2.0, null)
		"load":
			_drop_load(p, by)
		"bridge":
			_on_bridge(p)
		"barricade":
			_on_barricade(p)
		"lift_support":
			_stop_lift(str(p.get_meta("lift_name", "")))
			if by == director.mgr.player:
				director.mgr.hud.feed("A LIFT'S OUT", PRUI.AMBER)
		"control_tower":
			_on_control_tower(by)
		"gold_panel":
			_on_gold_panel(p)


## A ventilation unit bursting: a blast of air throws the cars round it.
func _air_blast(at: Vector3) -> void:
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var d := c.global_position - at
		d.y = 0.0
		var dist := d.length()
		if dist > 7.0:
			continue
		var k := 1.0 - dist / 7.0
		var dir := d / dist if dist > 0.3 else Vector3.RIGHT
		c.velocity += (dir * 9.0 + Vector3.UP * 6.0) * k / maxf(c.mass, 0.5)
	Weapons.play_at(get_parent(), at, "hiss", 2.0)


## A hanging load shot down: it falls straight onto the roof below,
## hurting whoever's under it, and lies there.
func _drop_load(p: TourProp, by: Node) -> void:
	var sw := p.get_node_or_null("Swing") as Node3D
	if sw:
		sw.rotation = Vector3.ZERO
		var cable := sw.get_node_or_null("Cable") as Node3D
		if cable:
			cable.visible = false
	var floor_y := _floor_under(p.global_position + Vector3.UP * 0.2)
	var tw := p.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "global_position:y", floor_y, 0.7)
	tw.tween_callback(func():
		BattleFX.boom(get_parent(), p.global_position + Vector3.UP * 0.8, 4.0, Color(0.85, 0.7, 0.5))
		for c in director.mgr.cars:
			if not is_instance_valid(c):
				continue
			var d := c.global_position - p.global_position
			if Vector2(d.x, d.z).length() < 3.2 and absf(d.y) < 2.5:
				BattleFX.hurt(c, 35.0, by if by != c else null, Vector3.UP * 4.0, "prop"))


func _floor_under(from: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0)
	q.collision_mask = 1
	var excl: Array[RID] = []
	for c in director.mgr.cars:
		if is_instance_valid(c):
			excl.append(c.get_rid())
	q.exclude = excl
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else from.y - 6.0


func _on_bridge(p: TourProp) -> void:
	var set_name := "bridge_" + str(p.get_meta("bridge", ""))
	if not bridges_down.has(set_name):
		bridges_down[set_name] = true
		_close_nav(set_name)
		if not collapsing:
			director.mgr.hud.feed("A BRIDGE IS DOWN: FIND ANOTHER WAY", PRUI.AMBER)


func _on_barricade(p: TourProp) -> void:
	var sc := str(p.get_meta("shortcut", ""))
	if sc == "":
		return
	for n in get_tree().get_nodes_in_group("battle_props"):
		var o := n as TourProp
		if o and not o.dead and str(o.get_meta("shortcut", "")) == sc:
			return
	if sc == "bridge_b" and not bridges_down.has("bridge_b"):
		_open_nav("bridge_b")
		director.mgr.hud.feed("SHORTCUT OPEN: THE PLANKS TO TOWNPLACE", PRUI.AMBER)
	elif sc == "lift_a":
		director.mgr.hud.feed("THE MAINTENANCE SHAFT'S OPEN", PRUI.AMBER)


func _lift(lift_name: String) -> Node3D:
	for n in get_tree().get_nodes_in_group("tour_lift"):
		if str((n as Node).get_meta("lift_name", "")) == lift_name:
			return n as Node3D
	return null


## A lift whose support's gone: it stops, and settles at the bottom.
func _stop_lift(lift_name: String) -> void:
	var mv := _lift(lift_name)
	if mv == null or not mv.is_physics_processing():
		return
	mv.set_physics_process(false)
	var body := mv.get_child(0) as Node3D
	var tw := body.create_tween()
	tw.tween_property(body, "global_position", mv.get("from"), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Weapons.play_at(get_parent(), body.global_position, "rattle", 2.0)


## Loose papers from a filing cabinet across your screen (if it was near).
func _papers_near(at: Vector3) -> void:
	var player := director.mgr.player
	if not is_instance_valid(player) or player.global_position.distance_to(at) > 9.0:
		return
	for c in _papers.get_children():
		var cr := c as Control
		cr.position = Vector2(randf_range(-100, 1500), randf_range(0, 800))
		cr.rotation = randf_range(-0.8, 0.8)
	_papers_t = 1.6
	_papers.visible = true


func _build_papers() -> void:
	_papers = CanvasLayer.new()
	_papers.layer = 4
	_papers.visible = false
	add_child(_papers)
	for i in 16:
		var r := ColorRect.new()
		r.color = Color(0.97, 0.96, 0.9) if i % 3 else Color(0.92, 0.9, 0.82)
		r.size = Vector2(randf_range(140, 260), randf_range(180, 320))
		r.pivot_offset = r.size * 0.5
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in 5:
			var line := ColorRect.new()
			line.color = Color(0.3, 0.32, 0.4, 0.5)
			line.size = Vector2(r.size.x * 0.75, 4)
			line.position = Vector2(r.size.x * 0.12, 24 + k * 26)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.add_child(line)
		_papers.add_child(r)


# ------------------------------------------------------------ the wind
func _build_wind() -> void:
	_wind_fx = Weapons.puffs(Color(0.9, 0.93, 1.0, 0.25), 90, 1.4, 0.35)
	_wind_fx.direction = Vector3.RIGHT
	_wind_fx.spread = 4.0
	_wind_fx.initial_velocity_min = 26.0
	_wind_fx.initial_velocity_max = 34.0
	_wind_fx.gravity = Vector3.ZERO
	_wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wind_fx.emission_box_extents = Vector3(4.0, 3.0, 50.0)
	get_parent().add_child.call_deferred(_wind_fx)
	_wind_fx.position = Vector3(22, ROOF + 4.0, -40)


## Gusts across the east rooftops, every GUST_EVERY seconds (a warning
## first): cars up there are pushed east, the light ones more.
func _wind(delta: float) -> void:
	gust_t -= delta
	if gust_t <= 1.5 and gust_t + delta > 1.5:
		var p := director.mgr.player
		if _on_east_roofs(p):
			director.mgr.hud.feed("WIND GUST COMING", Color(0.75, 0.9, 1.0))
			Weapons.play_at(get_parent(), p.global_position + Vector3(-6, 2, 0), "hammer_wind", 0.0)
	if gust_t <= 0.0:
		gust_t = GUST_EVERY
		gust_left = GUST_TIME
		_wind_fx.emitting = true
	if gust_left > 0.0:
		gust_left -= delta
		if gust_left <= 0.0:
			_wind_fx.emitting = false
		for c in director.mgr.cars:
			if is_instance_valid(c) and _on_east_roofs(c) and BattleFX.is_alive(c):
				c.velocity += GUST * delta / maxf(c.mass, 0.5)


func _on_east_roofs(c: Node3D) -> bool:
	return c.global_position.x > 22.0 and c.global_position.y > ROOF - 0.5


# ------------------------------------------------------------ Corporate Downsizing
func _on_bracket(_p: TourProp, by: Node) -> void:
	if collapsing:
		return
	brackets_left -= 1
	_last_breaker = by
	_objectives()
	if brackets_left > 0:
		director.mgr.hud.feed("A SUPPORT BRACKET'S DOWN: %d LEFT" % brackets_left, PRUI.AMBER)
		return
	collapsing = true
	director.transmit("SHEN VIENTO", "Oh dear. It appears Hartford's records department is experiencing some unexpected downsizing. Thousands of important documents, years of meticulous filing, all gone in seconds. On the bright side, I think you've just eliminated a considerable amount of government spending.", 9.0, "shen_hartford_annex_01")
	director.mgr.hud.message("CORPORATE DOWNSIZING", "the annex is coming down: get clear", Color(1, 0.4, 0.2), 2.6)
	_siren(Vector3(ANNEX.get_center().x, ANNEX_Y, ANNEX.get_center().y), 3.2)
	_shake()
	get_tree().create_timer(3.0, false).timeout.connect(_collapse)


func _siren(at: Vector3, seconds: float) -> void:
	var path := "res://assets/sfx/siren_loop.wav"
	if not ResourceLoader.exists(path):
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = load(path)
	a.bus = "SFX"
	a.unit_size = 40.0
	get_parent().add_child(a)
	a.global_position = at
	a.play()
	get_tree().create_timer(seconds, false).timeout.connect(a.queue_free)


## The building shakes and the cabinets start to topple.
func _shake() -> void:
	var dust := Weapons.puffs(Color(0.7, 0.68, 0.62, 0.5), 60, 2.4, 1.6)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0, 0.6, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(ANNEX.size.x * 0.5, 0.4, ANNEX.size.y * 0.5)
	get_parent().add_child(dust)
	dust.global_position = Vector3(ANNEX.get_center().x, ROOF + 0.5, ANNEX.get_center().y)
	dust.emitting = true
	get_tree().create_timer(7.0, false).timeout.connect(dust.queue_free)
	Weapons.play_at(get_parent(), dust.global_position, "rumble", 4.0)
	for h in get_tree().get_nodes_in_group("tour_annex_half"):
		var body := h as Node3D
		var base := body.position
		var tw := body.create_tween()
		for i in 12:
			tw.tween_property(body, "position", base + Vector3(randf_range(-0.12, 0.12), randf_range(-0.08, 0.0), randf_range(-0.12, 0.12)), 0.12)
		tw.tween_property(body, "position", base, 0.1)
	for n in get_tree().get_nodes_in_group("tour_annex_prop"):
		var p := n as TourProp
		if p and not p.dead and p.kind == "cabinet":
			var tw := p.create_tween()
			tw.tween_property(p, "rotation", p.rotation + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _collapse() -> void:
	if collapsed:
		return
	collapsed = true
	var player := director.mgr.player
	var by_you := _last_breaker == player
	# Everyone on it or under it: the opponents are out, you take a hit.
	for c in director.mgr.cars:
		if not is_instance_valid(c) or not BattleFX.is_alive(c):
			continue
		var q := c.global_position
		if not ANNEX.grow(1.0).has_point(Vector2(q.x, q.z)) or q.y < ROOF - 1.0 or q.y > ANNEX_Y + 3.0:
			continue
		var rig := c.battle as BattleRig
		if c == player:
			BattleFX.hurt(c, 45.0, null, Vector3.UP * 3.0, "collapse")
		elif c.has_meta("boss"):
			BattleFX.hurt(c, 45.0, _last_breaker, Vector3.UP * 3.0, "collapse")
		elif rig.instant_wreck(_last_breaker if is_instance_valid(_last_breaker) and _last_breaker != c else null, "collapse"):
			collapse_kills += 1
	# The deck halves fall onto the pile; everything on them goes.
	for h in get_tree().get_nodes_in_group("tour_annex_half"):
		var body := h as AnimatableBody3D
		var tw := body.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(body, "transform", body.get_meta("after_xf"), 0.9)
	var t := 0.0
	for n in get_tree().get_nodes_in_group("tour_annex_prop"):
		t += 0.05
		get_tree().create_timer(t, false).timeout.connect(_smash_later.bind(n.get_instance_id()))
	for n in get_tree().get_nodes_in_group("tour_compartment"):
		(n as Node3D).visible = false
	# Bridge A goes with it; Lift B has nowhere to go.
	t = 0.2
	for n in get_tree().get_nodes_in_group("tour_bridge"):
		if str(n.get_meta("bridge", "")) == "a":
			t += 0.15
			get_tree().create_timer(t, false).timeout.connect(_smash_later.bind(n.get_instance_id()))
	_stop_lift("LiftB")
	_close_nav("annex")
	_close_nav("bridge_a")
	var mid := Vector3(ANNEX.get_center().x, ROOF + 2.0, ANNEX.get_center().y)
	BattleFX.boom(get_parent(), mid, 10.0, Color(0.85, 0.75, 0.6))
	get_tree().create_timer(0.5, false).timeout.connect(func(): BattleFX.boom(get_parent(), mid + Vector3(-7, 0, 4), 7.0, Color(0.85, 0.75, 0.6)))
	get_tree().create_timer(0.95, false).timeout.connect(_collapsed)
	_papers_near(mid)
	_objectives()
	if CTTour.achieve("corporate_restructuring"):
		director.toast("ACHIEVEMENT: CORPORATE RESTRUCTURING", "the Filing Department's been downsized")
	if collapse_kills >= 3 and by_you:
		get_tree().create_timer(1.2, false).timeout.connect(func():
			if CTTour.achieve("budget_cuts"):
				director.toast("ACHIEVEMENT: BUDGET CUTS", "%d opponents downsized at once" % collapse_kills))
	if collapse_kills > 0:
		director.mgr.hud.feed("%d OPPONENT%s CAUGHT IN THE COLLAPSE" % [collapse_kills, "S" if collapse_kills > 1 else ""], PRUI.AMBER)


func _collapsed() -> void:
	for h in get_tree().get_nodes_in_group("tour_annex_half"):
		var body := h as AnimatableBody3D
		body.collision_layer = 0
		body.visible = false
	for n in get_tree().get_nodes_in_group("tour_collapse_after"):
		(n as Node3D).visible = true
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer = 1
	BattleFX.boom(get_parent(), Vector3(ANNEX.get_center().x, ROOF + 1.0, ANNEX.get_center().y), 9.0, Color(0.85, 0.75, 0.6))
	# The cache it exposes, and what was up there that you'd still want.
	for it in get_tree().get_nodes_in_group("tour_items"):
		if (it as Node).get_meta("cache", false):
			(it as TourItem).reveal()
	for m in get_tree().get_nodes_in_group("tour_cache_spot"):
		var p := BattlePickup.new()
		p.kind = "weapon"
		p.set_meta("once", true)
		get_parent().add_child(p)
		p.global_position = (m as Node3D).global_position + Vector3.UP * 0.2
	var pile_top := Vector3(ANNEX.get_center().x, 12.4, ANNEX.get_center().y)
	var k := 0
	for it in get_tree().get_nodes_in_group("hartford_items"):
		var a := it as Node3D
		if bool(a.get("taken")) or not ANNEX.has_point(Vector2(a.global_position.x, a.global_position.z)) or a.global_position.y < ANNEX_Y - 0.5:
			continue
		if str(a.get("kind")) == "red_tape" and not a.visible:
			continue   # (still in its compartment: gone with it)
		k += 1
		a.global_position = pile_top + Vector3(0, 0, -5.0 + k * 3.0)
	director.toast("CORPORATE DOWNSIZING", "a Mega Health and a weapon cache on the pile")


func _smash_later(id: int) -> void:
	var p := instance_from_id(id) as TourProp
	if p and not p.dead:
		p.smash(null)


# ------------------------------------------------------------ the AI's routes
## Puts a set of route points on the AI's graph (bridge B, once open).
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	_rebuild_ai()


## Takes a set off it (a bridge down, the annex gone).
func _close_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("battle_nav"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).remove_from_group("battle_nav")
	_rebuild_ai()


func _rebuild_ai() -> void:
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


# ------------------------------------------------------------ the Drone Incident
func _on_control_tower(by: Node) -> void:
	if drone_incident:
		return
	drone_incident = true
	director.transmit("SHEN VIENTO", "And that's why we don't outsource air traffic control to the lowest bidder.", 6.0, "shen_hartford_drone_01")
	director.mgr.hud.message("THE DRONE INCIDENT", "it's lost control: look out on the helipad", Color(1, 0.5, 0.2), 2.4)
	_last_breaker = by
	if _drone:
		_drone.call("crash")


func _on_drone_crashed(at: Vector3) -> void:
	BattleFX.boom(get_parent(), at, 9.0)
	for c in director.mgr.cars:
		if is_instance_valid(c) and c.global_position.distance_to(at) < 6.0:
			BattleFX.hurt(c, 30.0, _last_breaker if _last_breaker != c else null, (c.global_position - at).normalized() * 8.0 + Vector3.UP * 4.0, "prop")
	# It knocks the helipad's equipment over and scatters its cargo.
	var t := 0.0
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p and not p.dead and p.kind in ["crate", "dish", "vent", "barricade", "electrical"] and p.global_position.distance_to(at) < 13.0:
			t += 0.08
			get_tree().create_timer(t, false).timeout.connect(_smash_later.bind(p.get_instance_id()))
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var spot := at + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0)
		spot.x = clampf(spot.x, HELI.position.x + 1.5, HELI.end.x - 1.5)
		spot.z = clampf(spot.z, HELI.position.y + 1.5, HELI.end.y - 1.5)
		var p := BattlePickup.new()
		p.kind = "weapon"
		p.set_meta("once", true)
		get_parent().add_child(p)
		p.global_position = Vector3(spot.x, 12.2, spot.z)
	if CTTour.achieve("air_traffic_violation"):
		director.toast("ACHIEVEMENT: AIR TRAFFIC VIOLATION", "the drone's down on the helipad")
	else:
		director.toast("THE DRONE INCIDENT", "weapon crates all over the helipad")


## A delivery: two crates by the pad (if they're not still there).
func _on_drone_delivered(at: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var spot := at + Vector3(s * 9.5, 0.2, 2.0)
		var near := false
		for p in get_tree().get_nodes_in_group("battle_pickups"):
			if (p as Node3D).global_position.distance_to(spot) < 2.0:
				near = true
		if near:
			continue
		var p := BattlePickup.new()
		p.kind = "weapon"
		p.set_meta("once", true)
		get_parent().add_child(p)
		p.global_position = spot


# ------------------------------------------------------------ the secrets
func _on_classified_hit(p: TourProp, by: Node, amount: float) -> void:
	# (Only your hits count on these: the AI's stray fire doesn't ruin it.)
	if by != director.mgr.player and not p.dead and not collapsing:
		p.hp += amount


func _on_classified(p: TourProp, by: Node) -> void:
	if collapsing or classified_jammed or red_tape_found or by != director.mgr.player:
		return
	var letter := str(p.get_meta("letter", ""))
	if classified_next < ORDER.size() and letter == ORDER[classified_next]:
		classified_next += 1
		if classified_next >= ORDER.size():
			_open_compartment()
		else:
			director.mgr.hud.feed("FILE %s: SHREDDED (%d/6)" % [letter, classified_next], PRUI.AMBER)
	else:
		classified_jammed = true
		director.toast("WRONG FILE", "the compartment's jammed: that's lost this time")
	_objectives()


func _open_compartment() -> void:
	for n in get_tree().get_nodes_in_group("tour_compartment"):
		var lid := n as Node3D
		var tw := lid.create_tween()
		tw.tween_property(lid, "position:x", lid.position.x + 3.2, 0.8)
	for it in get_tree().get_nodes_in_group("hartford_items"):
		if str(it.get("kind")) == "red_tape":
			it.call("reveal")
	CTTour.find_secret(ID, "classified_information")
	director.toast("CLASSIFIED INFORMATION", "a compartment in the floor: something red inside")


func _gears(delta: float) -> void:
	if clock_done:
		return
	var p := director.mgr.player.global_position
	if not CLOCK_ROOM.grow(0.5).has_point(Vector2(p.x, p.z)) or p.y < 4.0 or p.y > 9.0:
		_gear_on.clear()
	else:
		for g in get_tree().get_nodes_in_group("tour_gear"):
			var gear := g as Node3D
			var d := Vector2(p.x - gear.global_position.x, p.z - gear.global_position.z).length()
			var inside := d < 1.5
			if inside and not _gear_on.get(gear, false):
				_wind_gear(gear)
			_gear_on[gear] = inside
	if gear_seq.size() > 0:
		gear_left -= delta
		if gear_left <= 0.0:
			_reset_gears("OUT OF TIME", "the clock wound back")
		elif int(gear_left + delta) != int(gear_left):
			_objectives()
	for g in get_tree().get_nodes_in_group("tour_gear"):
		var gear := g as Node3D
		if int(gear.get_meta("number")) in gear_seq:
			var w := gear.get_node_or_null("Wheel") as Node3D
			if w:
				w.rotation.y += delta * 2.5


func _wind_gear(gear: Node3D) -> void:
	var num := int(gear.get_meta("number"))
	if num in gear_seq:
		return
	if num != GEAR_ORDER[gear_seq.size()]:
		_reset_gears("WRONG GEAR", "start again: %s" % "  ·  ".join(["III", "IX", "VI"]))
		return
	if gear_seq.is_empty():
		gear_left = GEAR_TIME
	gear_seq.append(num)
	Weapons.play_at(get_parent(), gear.global_position, "gear_shift", 2.0)
	_gear_lamp(gear, true)
	if gear_seq.size() >= GEAR_ORDER.size():
		_open_clock()
	else:
		director.mgr.hud.feed("GEAR %d OF 3" % gear_seq.size(), PRUI.AMBER)
	_objectives()


func _reset_gears(text: String, sub: String) -> void:
	gear_seq.clear()
	gear_left = 0.0
	for g in get_tree().get_nodes_in_group("tour_gear"):
		_gear_lamp(g as Node3D, false)
	director.toast(text, sub, 2.0)
	_objectives()


func _gear_lamp(gear: Node3D, on: bool) -> void:
	var lamp := gear.get_node_or_null("Lamp") as MeshInstance3D
	if lamp:
		lamp.material_override = Weapons.lit(Color(0.3, 1.0, 0.4) if on else Color(0.3, 0.3, 0.32), 0.5, 2.0 if on else 0.0)


func _open_clock() -> void:
	clock_done = true
	for n in get_tree().get_nodes_in_group("tour_clock_door"):
		var door := n as StaticBody3D
		door.collision_layer = 0
		var tw := door.create_tween()
		tw.tween_property(door, "rotation:y", -PI * 0.45, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Weapons.play_at(get_parent(), director.mgr.player.global_position, "bridge_bell", 2.0)
	CTTour.find_secret(ID, "against_the_clock")
	director.toast("AGAINST THE CLOCK", "the clock face is open: something behind it")


func _badge_bay(player: RCCar) -> void:
	if badges < 3 or badges_delivered:
		return
	var bay := get_tree().get_first_node_in_group("tour_badge_bay") as Node3D
	if bay and player.global_position.distance_to(bay.global_position) < 3.5:
		badges_delivered = true
		for n in get_tree().get_nodes_in_group("tour_display_glass"):
			(n as Node3D).visible = false
			if n is CollisionObject3D:
				(n as CollisionObject3D).collision_layer = 0
		for n in get_tree().get_nodes_in_group("tour_display_prize"):
			(n as Node3D).visible = true
		CTTour.find_secret(ID, "employee_of_the_month")
		director.toast("EMPLOYEE OF THE MONTH", "Barry Sheffield's Paper Pusher: yours if you win" if CTTour.PROMISES else "All three badges in.")
		_objectives()


func _on_gold_panel(p: TourProp) -> void:
	if corridor_open:
		return
	corridor_open = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.visible = false
	director.toast("A HIDDEN CORRIDOR", "and a ramp pointing at the helipad: make the jump")


## The jump from the corridor's kicker over the gap onto the helipad.
func _gold_jump(player: RCCar) -> void:
	if not corridor_open or parachute_held or parachute_used:
		return
	var lip := get_tree().get_first_node_in_group("tour_jump_lip") as Node3D
	if lip == null:
		return
	var p := player.global_position
	var l := lip.global_position
	if absf(p.x - l.x) < 3.5 and p.z < l.z + 4.0 and p.z > l.z - 1.0 and p.y > l.y - 2.5:
		_lip_t = _t
	if _t - _lip_t < 2.5 and p.z < HELI.end.y - 0.3 and p.y > 11.5 and p.y < 14.0 and HELI.has_point(Vector2(p.x, p.z)):
		_lip_t = -100.0
		parachute_held = true
		CTTour.find_secret(ID, "golden_parachute")
		director.toast("GOLDEN PARACHUTE", "your next fall off the rooftops costs you nothing")
		Weapons.play_at(get_parent(), p, "item_pickup", 3.0)
		_objectives()


## With the parachute: about to fall into a drop (or out of the arena),
## no harm is done (the fall puts you back as usual, nothing lost).
func _parachute(player: RCCar) -> void:
	if not parachute_held:
		return
	var rig := player.battle as BattleRig
	if player.is_on_floor():
		_chute_armed = false
		return
	var p := player.global_position
	var falling := p.y < rig.kill_height_override + 6.0 if rig.kill_height_override != INF else false
	if not falling:
		for z in get_tree().get_nodes_in_group("battle_lethal"):
			var a := z as Node3D
			var ex: Vector3 = a.get_meta("extent", Vector3.ONE)
			var lp := a.global_transform.affine_inverse() * p
			if absf(lp.x) < ex.x + 1.0 and absf(lp.z) < ex.z + 1.0 and lp.y < ex.y + 2.0 and lp.y > -ex.y - 1.0 and player.velocity.y < 0.0:
				falling = true
				break
	if falling:
		_chute_armed = true
		rig.invincible_left = maxf(rig.invincible_left, 0.4)


func _on_player_fell() -> void:
	if not parachute_held or not _chute_armed:
		return
	parachute_held = false
	parachute_used = true
	_chute_armed = false
	director.toast("GOLDEN PARACHUTE", "saved: no harm done")
	var car := director.mgr.player
	var chute := Node3D.new()
	var canopy := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.8
	sm.height = 1.6
	sm.is_hemisphere = true
	canopy.mesh = sm
	canopy.material_override = Weapons.lit(Color(1.0, 0.78, 0.25), 0.4, 0.8)
	canopy.position.y = 3.2
	chute.add_child(canopy)
	car.add_child(chute)
	var tw := chute.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(chute, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(chute.queue_free)
	_objectives()


func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 5/8", "" if fresh else "(you'd found this one)")
		"full_health":
			CTTour.find_secret(ID, "mega_health")
			director.toast("MEGA HEALTH", "")
	_objectives()


func _on_hitem(it: Area3D, _car: RCCar) -> void:
	match str(it.get("kind")):
		"badge":
			badges += 1
			director.toast("EMPLOYEE BADGE %d/3" % badges, "take all three to the display case at TownPlace" if badges >= 3 else "")
		"power_missiles":
			director.toast("THREE POWER MISSILES", "loaded (B to fire)")
		"red_tape":
			red_tape_found = true
			_red_tape()
	_objectives()


## Red Tape: every opponent out there wrapped up and stuck for 15 s.
func _red_tape() -> void:
	var player := director.mgr.player
	red_tape_used = 0
	for c in director.enemies:
		if not is_instance_valid(c) or not BattleFX.is_alive(c):
			continue
		var rig := c.battle as BattleRig
		if rig.stun("freeze", RED_TAPE_TIME, player):
			red_tape_used += 1
			_wrap(c)
	director.toast("RED TAPE", "%d opponent%s tied up for %d s" % [red_tape_used, "" if red_tape_used == 1 else "s", int(RED_TAPE_TIME)])


func _wrap(c: RCCar) -> void:
	var wrap := Node3D.new()
	wrap.name = "RedTape"
	var m := Weapons.lit(Color(0.9, 0.12, 0.1), 0.5, 0.6)
	var paper := Weapons.lit(Color(0.97, 0.96, 0.9), 0.8, 0.2)
	for i in 4:
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, 0.25, 0.08) if i % 2 == 0 else Vector3(0.08, 0.25, 2.6)
		strip.mesh = bm
		strip.material_override = m if i < 2 else paper
		strip.position = Vector3(0, 0.6 + i * 0.12, 0)
		strip.rotation = Vector3(0, i * 0.7, 0.4 * (1 if i % 2 else -1))
		wrap.add_child(strip)
	c.add_child(wrap)
	get_tree().create_timer(RED_TAPE_TIME, false).timeout.connect(func():
		if is_instance_valid(wrap):
			wrap.queue_free())


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Complete the Tinker's Tower clock secret: plate 5/8", bool(r.get("plate", false))],
		["Collect all three employee badges: the Paper Pusher" if CTTour.PROMISES else "Collect all three employee badges", badges_delivered or CTTour.has_driver("barry")],
		["Trigger Corporate Downsizing: Corporate Restructuring", CTTour.has_achievement("corporate_restructuring")],
		["Eliminate three opponents with the collapse: Budget Cuts", CTTour.has_achievement("budget_cuts")],
		["Cause the Drone Incident: Air Traffic Violation", CTTour.has_achievement("air_traffic_violation")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if badges_delivered and CTTour.unlock_driver("barry") and CTTour.PROMISES:
		out.append("UNLOCKED: BARRY SHEFFIELD & THE PAPER PUSHER (coming in an update)")
	return out
