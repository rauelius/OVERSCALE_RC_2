extends Node
## Connecticut Tour, Level 3: Washington Park, "Monumental Disaster" (scene
## scenes/battle/tour/washington_park.tscn, built by
## tools/build_tour_washington_park.gd). The level's events and secrets;
## the TourDirector runs the fight and calls setup / on_start / checklist /
## on_won (and on_enemy_out).
##   Tokyo Tower-ish Collapse: four red-and-white support sections at its feet
##     (explosive hits, three each). Each one down tilts it further; the
##     fourth: a siren, Shen ("...held together by four screws. I suggest
##     you move. Quickly."), and it falls north-west across the plaza onto
##     Memorial Walk. Cars underneath (not on its own platform, where it
##     pivots): wrecked (you: a heavy hit). Its shaft
##     is then an elevated route from the platform to the north lawn (Mega
##     Health on it); the foundation's shutters come off the arch under the
##     platform (a weapon cache in there). Achievements: Towering
##     Achievement (it's down, and you had a hand in it), Two Birds, One
##     Tower (two enemy cars crushed in the one collapse).
##   The overload switch (the panel on the obelisk stump, on the platform):
##     drive into it, the lights flash, a surge stuns every enemy car round
##     the base for 6 s, and the tower comes down on them (stay on the
##     platform or get clear of the north-west).
##   Tokyo Drift: the service box at the end of the beam east of the
##     platform: full health and three Power Missiles (your next three
##     missiles hit 2.5x as hard with a bigger blast).
##   Money Down the Drain: break four of the fountain's six fixtures, the
##     drain valve shows; shoot it and the fountain drains: the grate at the
##     bottom opens, the maintenance tunnel to plate 3/8, the lost coin and
##     the Remote Bomb cache (four mines). Deep water drowns a car (two
##     seconds in it); the drain ramp gets you out.
##   Little Meriden, Big Problems: break City Hall's front doors, down the
##     ramp to the raceway; a lap (round the block, all three sectors) in
##     45 s opens the display case: the prototype turbo motor (saved; +8%
##     top speed for the rest of the level).
##   The Tourist Trap: three souvenir tokens (the bandstand, the model
##     train's last carriage, the tower's platform) to the souvenir machine
##     by the obelisk's foot: the Tourist Trap, unlocked if you win.
##   Also: speakers blow up (a shockwave), pedestals topple on whoever's
##     near, the generator sets the sprinklers off (they shove cars about),
##     the model train knocks cars aside (shoot its engine: it derails),
##     cars running into the breakables break them (TourProp.battle_ram).

const ID := "washington_park"
const FC := Vector3(-14, 0, 57)
const BASIN_R := 7.0
const BASIN_Y := -2.2
const WATER_Y := -0.3
const SWITCH := Vector3(-3.5, 5.0, 0)
const MACHINE := Vector3(-4.4, 0, 12.4)
const FALL_D := Vector3(-0.70710678, 0, -0.70710678)
const FALL_LEN := 74.0
const LAP_LIMIT := 45.0
## Seconds in the deep water before it's over (the drain ramp's the way out).
const DROWN_TIME := 2.0
## The tower's base (its own platform): not crushed (it pivots there).
const FALL_FROM := 12.0
const UG := Rect2(-40.5, -69.5, 35, 21)

var director: TourDirector
var supports_left := 4
var collapsing := false
var collapsed := false
var overload := false
var tilt := 0.0
var fixtures := 0
var valve_shown := false
var drained := false
var tokens := 0
var deposited := false
var plate_now := false
var power_left := 0
var crushed := 0
var lap_best := 0.0
var case_open := false
var sprinkling := 0.0
var player_hit_tower := false
var _breaker: Node
var _tower: Node3D
var _lights: Node3D
var _blink := 0.0
var _flash := 0.0
var _prev_speed := {}
var _drown := {}
var _lap_t0 := -1.0
var _lap_cps := {}
var _lap_zone := ""
var _lap_board: Label3D
var _machine_told := false
var _sprays: Array[Node] = []
var _siren: AudioStreamPlayer3D


func setup(d: TourDirector) -> void:
	director = d
	_tower = _first("tour_tower") as Node3D
	_lights = _first("tour_tower_lights") as Node3D
	_lap_board = _first("tour_lap_board") as Label3D
	for s in _group("tour_tower_support"):
		(s as TourProp).broken.connect(_on_support)
		(s as TourProp).hit.connect(func(p: TourProp, by: Node, _a: float):
			if not p.dead and by == director.mgr.player:
				player_hit_tower = true
				director.mgr.hud.feed("THE SUPPORT'S GIVING: %d OF 3" % [3 - roundi(p.health_frac() * 3.0)], PRUI.AMBER))
	for s in _group("tour_fountain_fixture"):
		(s as TourProp).broken.connect(_on_fixture)
	for s in _group("tour_drain_valve"):
		var v := s as TourProp
		v.broken.connect(_on_valve)
		# (hidden under its cover till four fixtures are broken)
		v.remove_from_group("battle_props")
		v.collision_layer = 0
		v.visible = false
	for s in _group("tour_speaker"):
		(s as TourProp).broken.connect(_on_speaker)
	for s in _group("tour_pedestal"):
		(s as TourProp).broken.connect(_on_pedestal)
	for s in _group("tour_generator"):
		(s as TourProp).broken.connect(_on_generator)
	for s in _group("tour_barricade"):
		(s as TourProp).broken.connect(_on_barricade)
	for s in _group("tour_planter"):
		(s as TourProp).broken.connect(_on_planter)
	for s in _group("tour_cityhall_door"):
		(s as TourProp).broken.connect(_on_cityhall)
	for s in _group("tour_finds"):
		s.connect("picked", _on_find)
	for it in _group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	for t in _group("tour_train"):
		t.connect("derailed", func(): director.mgr.hud.feed("THE MODEL TRAIN'S OFF THE RAILS", PRUI.AMBER))
	# Power Missiles: the player's missiles as they're fired.
	var world := director.mgr.player.get_parent()
	if world:
		world.child_entered_tree.connect(_on_world_child)
	_objectives()


func on_start() -> void:
	pass


func _first(g: String) -> Node:
	var l := get_tree().get_nodes_in_group(g)
	return l[0] if not l.is_empty() else null


func _group(g: String) -> Array[Node]:
	return get_tree().get_nodes_in_group(g)


func _objectives() -> void:
	var lines: Array[String] = []
	if collapsed:
		lines.append("TOKYO TOWER-ISH IS DOWN")
	elif collapsing:
		lines.append("TOKYO TOWER-ISH: TIMBER!")
	else:
		lines.append("TOWER SUPPORTS  %d/4" % (4 - supports_left))
	if drained:
		lines.append("FOUNTAIN DRAINED" + ("" if plate_now else "  → the tunnel"))
	elif valve_shown:
		lines.append("THE DRAIN VALVE'S SHOWING: SHOOT IT")
	elif fixtures > 0:
		lines.append("FOUNTAIN FIXTURES  %d/4" % fixtures)
	if deposited:
		lines.append("TOURIST TRAP: YOURS IF YOU WIN" if CTTour.PROMISES else "ALL THREE TOKENS IN")
	elif tokens > 0:
		lines.append("SOUVENIR TOKENS  %d/3%s" % [tokens, "  → the souvenir machine" if tokens >= 3 else ""])
	if _lap_t0 >= 0.0:
		lines.append("RACEWAY LAP  %.1f s" % (director.time - _lap_t0))
	if power_left > 0:
		lines.append("POWER MISSILES  %d" % power_left)
	if plate_now:
		lines.append("PLATE 3/8 FOUND")
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null:
		return
	var mgr := director.mgr
	# Cars running into the breakables.
	for c in mgr.cars:
		if not is_instance_valid(c):
			continue
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				(col as TourProp).battle_ram(c, sp)
	_tower_lights(delta)
	if not drained:
		_drowning(delta)
	if sprinkling > 0.0:
		_sprinklers(delta)
	var p := mgr.player
	if p == null or not is_instance_valid(p) or (p.battle as BattleRig).wrecked:
		return
	var pos := p.global_position
	# The overload switch.
	if not collapsing and not collapsed and absf(pos.y - SWITCH.y) < 1.6 and Vector2(pos.x - SWITCH.x, pos.z - SWITCH.z).length() < 2.0:
		_overload()
	# The souvenir machine.
	if not deposited and absf(pos.y) < 1.5 and Vector2(pos.x - MACHINE.x, pos.z - MACHINE.z).length() < 3.0:
		if tokens >= 3:
			_deposit()
		elif not _machine_told:
			_machine_told = true
			director.toast("THE SOUVENIR MACHINE", "three souvenir tokens (you have %d)" % tokens)
	elif _machine_told and Vector2(pos.x - MACHINE.x, pos.z - MACHINE.z).length() > 8.0:
		_machine_told = false
	# The raceway under Little Meriden.
	if not case_open:
		_raceway(pos)


# ------------------------------------------------------------ the tower
func _on_support(_p: TourProp, by: Node) -> void:
	supports_left -= 1
	if by == director.mgr.player:
		player_hit_tower = true
	_breaker = by
	_objectives()
	if collapsing or collapsed:
		return
	_tilt_to(tilt + deg_to_rad(2.5))
	_rumble(0.6)
	if supports_left > 0:
		director.mgr.hud.feed("A TOWER SUPPORT'S DOWN: %d LEFT. IT'S LEANING" % supports_left, PRUI.AMBER)
		return
	_begin_fall(2.6)


func _tilt_to(a: float) -> void:
	var a0 := tilt
	tilt = a
	if _tower == null:
		return
	var ax := _axis()
	var tw := _tower.create_tween()
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): _tower.transform.basis = Basis(ax, v), a0, a, 0.8)


## The axis the tower falls about (it goes over towards FALL_D).
func _axis() -> Vector3:
	return Vector3.UP.cross(FALL_D).normalized()


func _begin_fall(warn: float) -> void:
	if collapsing or collapsed:
		return
	collapsing = true
	_objectives()
	director.transmit("SHEN VIENTO", "Oh, that's unfortunate. All those years of architectural achievement, and it turns out the whole thing was held together by four screws. I suggest you move. Quickly.", 7.0, "shen_washington_park_tower_01")
	director.mgr.hud.message("THE TOWER'S COMING DOWN!", "get clear of the north-west", Color(1, 0.35, 0.2), 2.6)
	_siren_on(warn + 2.4)
	_rumble(warn + 2.4)
	# The warning: it creaks over a little more, then goes.
	_tilt_to(tilt + deg_to_rad(3.0))
	get_tree().create_timer(warn, false).timeout.connect(_fall)


func _fall() -> void:
	if _tower == null:
		_impact()
		return
	var a0 := tilt
	var ax := _axis()
	var tw := _tower.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(a: float): _tower.transform.basis = Basis(ax, a), a0, deg_to_rad(84.0), 2.2)
	tw.tween_callback(_impact)


func _impact() -> void:
	if collapsed:
		return
	collapsed = true
	collapsing = false
	var mgr := director.mgr
	var by: Node = _breaker if _breaker == mgr.player else null
	# Cars under it: wrecked (you: a heavy hit); near it: a hit.
	crushed = 0
	for c in mgr.cars:
		if not is_instance_valid(c):
			continue
		var rig := c.battle as BattleRig
		if rig.wrecked:
			continue
		var dist := _from_line(c.global_position)
		if dist.y > 12.0:
			continue
		if dist.x < 6.0:
			if c == mgr.player:
				BattleFX.hurt(c, 55.0, null, Vector3.UP * 4.0, "tower")
			elif rig.instant_wreck(by, "tower"):
				crushed += 1
		elif dist.x < 10.0:
			BattleFX.hurt(c, 22.0, by if c != by else null, (Vector3.UP + _side_of(c.global_position)) * 6.0, "tower")
	# The breakables it comes down on (and what's left of its feet).
	for n in _group("battle_props"):
		var tp := n as TourProp
		if tp == null or tp.dead:
			continue
		if tp.is_in_group("tour_tower_support") or _from_line(tp.global_position).x < 6.5 + float(tp.radius):
			tp.smash(by)
	# The standing tower goes; the fallen one's there.
	if _tower:
		_tower.visible = false
	for g in _group("tour_tower_fallen"):
		(g as Node3D).visible = true
		for n in (g as Node).find_children("*", "CollisionObject3D", true, false):
			(n as CollisionObject3D).collision_layer = 1
	for k in 6:
		var at := FALL_D * (10.0 + k * 11.0) + Vector3.UP * 1.0
		get_tree().create_timer(k * 0.08, false).timeout.connect(func(): BattleFX.boom(get_parent(), at, 8.0, Color(0.8, 0.7, 0.55)))
	_dust()
	Weapons.play_at(get_parent(), FALL_D * 30.0, "hand_slam", 6.0)
	# The foundation's open: the shutters off the arch, the cache inside.
	for s in _group("tour_arch_shutter"):
		var sh := s as StaticBody3D
		sh.collision_layer = 0
		var tw := sh.create_tween()
		tw.tween_property(sh, "position", sh.position + Vector3(signf(sh.position.x) * 3.0, 6.0, 0), 0.6)
		tw.tween_callback(func(): sh.visible = false)
	for f in _group("tour_finds"):
		if str(f.get("kind")) in ["mega_health", "weapon_cache"]:
			f.call("reveal")
	_open_nav("collapse")
	_objectives()
	if player_hit_tower or overload:
		if CTTour.achieve("towering_achievement"):
			director.toast("ACHIEVEMENT: TOWERING ACHIEVEMENT", "Tokyo Tower-ish is down")
		else:
			director.toast("TOKYO TOWER-ISH IS DOWN", "a new way across, and the foundation's open")
	if crushed >= 2 and (player_hit_tower or overload):
		_two_birds()
	mgr.hud.feed("THE TOWER'S DOWN: ITS SHAFT'S A ROAD NOW", PRUI.AMBER)


func _two_birds() -> void:
	if CTTour.achieve("two_birds_one_tower"):
		get_tree().create_timer(2.0, false).timeout.connect(func(): director.toast("ACHIEVEMENT: TWO BIRDS, ONE TOWER", "%d crushed in one collapse" % crushed))


## How far `p` is from where the tower comes down (x: sideways, beyond its
## top end counts too; nothing at its own base; y: height).
func _from_line(p: Vector3) -> Vector2:
	var flat := Vector3(p.x, 0, p.z)
	var raw := flat.dot(FALL_D)
	if raw < FALL_FROM:
		return Vector2(INF, p.y)
	var s := minf(raw, FALL_LEN)
	return Vector2((flat - FALL_D * s).length(), p.y)


func _side_of(p: Vector3) -> Vector3:
	var flat := Vector3(p.x, 0, p.z)
	var s := clampf(flat.dot(FALL_D), 0.0, FALL_LEN)
	var off := flat - FALL_D * s
	return off.normalized() if off.length() > 0.1 else Vector3.RIGHT


## The overload switch: the lights go mad, a surge stuns everyone round
## the base, then it falls.
func _overload() -> void:
	overload = true
	collapsing = true
	_breaker = director.mgr.player
	player_hit_tower = true
	_objectives()
	_flash = 3.0
	director.toast("ELECTRICAL OVERLOAD", "get off the platform!")
	director.mgr.hud.message("OVERLOAD!", "the tower's lights are going", Color(1, 0.3, 0.2), 2.0)
	Weapons.play_at(get_parent(), SWITCH, "zap", 4.0)
	_siren_on(7.0)
	get_tree().create_timer(3.0, false).timeout.connect(_surge)


func _surge() -> void:
	var mgr := director.mgr
	var n := 0
	for c in mgr.cars:
		if c == mgr.player or not is_instance_valid(c):
			continue
		var p := c.global_position
		if Vector2(p.x, p.z).length() < 34.0 and p.y < 14.0:
			BattleFX.hurt(c, 8.0, mgr.player, Vector3.UP * 2.0, "surge")
			if (c.battle as BattleRig).stun("emp", 6.0, mgr.player):
				n += 1
	for k in 4:
		var foot := Vector3(14.5 * (1 if k % 2 == 0 else -1), 1.0, 14.5 * (1 if k < 2 else -1))
		var s := Weapons.puffs(Color(0.6, 0.85, 1.0), 40, 0.5, 0.15)
		s.spread = 180.0
		s.initial_velocity_min = 6.0
		s.initial_velocity_max = 14.0
		s.one_shot = true
		s.explosiveness = 0.9
		get_parent().add_child(s)
		s.global_position = foot
		s.emitting = true
		get_tree().create_timer(2.0, false).timeout.connect(s.queue_free)
	Weapons.play_at(get_parent(), Vector3(0, 6, 0), "surge_start", 6.0)
	mgr.hud.feed("THE SURGE: %d STUNNED" % n, PRUI.AMBER)
	collapsing = false
	_begin_fall(1.6)


func _tower_lights(delta: float) -> void:
	if _lights == null or collapsed:
		return
	if _flash > 0.0:
		_flash -= delta
		_lights.visible = int(_flash * 10.0) % 2 == 0
		return
	_blink += delta
	_lights.visible = fmod(_blink, 1.4) < 0.9


func _siren_on(seconds: float) -> void:
	if _siren == null:
		_siren = AudioStreamPlayer3D.new()
		var path := "res://assets/sfx/siren_loop.wav"
		if ResourceLoader.exists(path):
			_siren.stream = load(path)
		_siren.unit_size = 40.0
		_siren.bus = "SFX"
		get_parent().add_child(_siren)
		_siren.global_position = Vector3(0, 10, 0)
	if _siren.stream:
		_siren.play()
	get_tree().create_timer(seconds, false).timeout.connect(_siren_off)


func _siren_off() -> void:
	if is_instance_valid(_siren):
		_siren.stop()


func _rumble(seconds: float) -> void:
	var dust := Weapons.puffs(Color(0.65, 0.62, 0.58, 0.5), 50, 2.0, 1.4)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0, 0.6, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(16, 0.3, 16)
	get_parent().add_child(dust)
	dust.global_position = Vector3(0, 0.3, 0)
	dust.emitting = true
	var dust_tw := dust.create_tween()   # (Nov 1: dies with the dust, not a SceneTree timer)
	dust_tw.tween_callback(func(): dust.emitting = false).set_delay(seconds)
	dust_tw.tween_callback(dust.queue_free).set_delay(3.0)
	Weapons.play_at(get_parent(), Vector3(0, 2, 0), "rumble", 4.0)


func _dust() -> void:
	var dust := Weapons.puffs(Color(0.7, 0.66, 0.6, 0.55), 120, 3.0, 2.4)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0, 0.5, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(8, 1.0, 8)
	get_parent().add_child(dust)
	dust.global_position = FALL_D * 30.0 + Vector3.UP
	dust.emitting = true
	var dust_tw := dust.create_tween()   # (Nov 1: dies with the dust)
	dust_tw.tween_callback(func(): dust.emitting = false).set_delay(2.5)
	dust_tw.tween_callback(dust.queue_free).set_delay(3.5)


## Opens a set of route points to the AI (the arch, the fallen shaft).
func _open_nav(set_name: String) -> void:
	for m in _group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	_rebuild_nav()


func _rebuild_nav() -> void:
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


## (Called by the TourDirector when an enemy car's out.)
func on_enemy_out(_c: RCCar, _by: Node, _source: String) -> void:
	pass


# ------------------------------------------------------------ the fountain
func _drowning(delta: float) -> void:
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var p := c.global_position
		var rel := Vector2(p.x - FC.x, p.z - FC.z)
		var rig := c.battle as BattleRig
		if rel.length() < BASIN_R - 0.2 and p.y < BASIN_Y + 1.0 and p.y > BASIN_Y - 1.5 and not rig.wrecked:
			if not _drown.has(c):
				_drown[c] = 0.0
				Weapons.play_at(get_parent(), p, "splash", 2.0)
				if c == director.mgr.player:
					director.mgr.hud.message("DEEP WATER!", "up the drain ramp, quick", Color(0.4, 0.75, 1.0), 1.0)
			_drown[c] = float(_drown[c]) + delta
			if float(_drown[c]) > DROWN_TIME:
				_drown.erase(c)
				var by: Node = rig.last_hit_by if rig.last_hit_by == director.mgr.player else null
				rig.instant_wreck(by, "drown")
		else:
			_drown.erase(c)


func _on_fixture(p: TourProp, _by: Node) -> void:
	fixtures += 1
	_spray(p.global_position + Vector3.UP * 0.9, 6.0)
	_objectives()
	if fixtures == 4 and not valve_shown:
		valve_shown = true
		for c in _group("tour_valve_cover"):
			(c as StaticBody3D).collision_layer = 0
			(c as Node3D).visible = false
		for v in _group("tour_drain_valve"):
			var tp := v as TourProp
			tp.visible = true
			tp.collision_layer = 1
			tp.add_to_group("battle_props")
		director.toast("MONEY DOWN THE DRAIN", "the drain valve's showing (the fountain's north side): shoot it")
		_objectives()
	elif fixtures < 4:
		director.mgr.hud.feed("A FOUNTAIN FIXTURE: %d OF 4" % fixtures, PRUI.AMBER)


func _on_valve(_p: TourProp, _by: Node) -> void:
	if drained:
		return
	drained = true
	for w in _group("tour_fountain_water"):
		var m := w as Node3D
		var tw := m.create_tween()
		tw.tween_property(m, "position:y", BASIN_Y + 0.05, 4.0)
		tw.tween_callback(func(): m.visible = false)
	for d in _group("tour_fountain_deep"):
		(d as Node).remove_from_group("battle_lethal")
	for gr in _group("tour_drain_grate"):
		var g := gr as StaticBody3D
		g.collision_layer = 0
		var tg := g.create_tween()
		tg.tween_property(g, "position:y", g.position.y - 2.5, 1.0)
		tg.tween_callback(func(): g.visible = false)
	Weapons.play_at(get_parent(), FC, "hiss", 4.0)
	_spray(FC + Vector3.UP * 1.0, 4.0)
	_drown.clear()
	_rebuild_nav()
	director.toast("THE FOUNTAIN'S DRAINED", "the grate at the bottom's open: a tunnel west")
	_objectives()


## Water gushing (a broken fixture, the drain).
func _spray(at: Vector3, seconds: float) -> void:
	var s := Weapons.puffs(Color(0.75, 0.9, 1.0, 0.75), 50, 1.2, 0.4)
	s.direction = Vector3.UP
	s.spread = 25.0
	s.initial_velocity_min = 5.0
	s.initial_velocity_max = 9.0
	s.gravity = Vector3(0, -9.8, 0)
	get_parent().add_child(s)
	s.global_position = at
	s.emitting = true
	var s_tw := s.create_tween()   # (Nov 1: dies with the puff)
	s_tw.tween_callback(func(): s.emitting = false).set_delay(seconds)
	s_tw.tween_callback(s.queue_free).set_delay(1.5)


# ------------------------------------------------------------ the rest of the park
func _on_speaker(p: TourProp, by: Node) -> void:
	BattleFX.blast(get_tree(), p.global_position + Vector3.UP * 1.2, 7.0, 12.0, 14.0, by, "speaker", true)
	Weapons.play_at(get_parent(), p.global_position, "sonic_boom", 2.0)


func _on_pedestal(p: TourProp, by: Node) -> void:
	for c in director.mgr.cars:
		if not is_instance_valid(c) or c == by:
			continue
		var d := c.global_position - p.global_position
		if Vector2(d.x, d.z).length() < 4.5 and absf(d.y) < 3.0:
			var away := Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.2 else Vector3.RIGHT
			BattleFX.hurt(c, 15.0, by, (away + Vector3.UP * 0.4) * 6.0, "monument")
			(c.battle as BattleRig).stun("pin", 1.2, by)


func _on_generator(_p: TourProp, by: Node) -> void:
	sprinkling = 30.0
	for s in _group("tour_sprinkler"):
		var sp := Weapons.puffs(Color(0.75, 0.9, 1.0, 0.6), 40, 1.4, 0.35)
		sp.direction = Vector3.UP
		sp.spread = 70.0
		sp.initial_velocity_min = 4.0
		sp.initial_velocity_max = 8.0
		sp.gravity = Vector3(0, -9.8, 0)
		(s as Node).add_child(sp)
		sp.position = Vector3.UP * 0.4
		sp.emitting = true
		_sprays.append(sp)
	if by == director.mgr.player:
		director.toast("SPRINKLER MALFUNCTION", "the groundskeeper's generator's gone: the lawns are soaked")
	else:
		director.mgr.hud.feed("THE SPRINKLERS HAVE GONE HAYWIRE", PRUI.AMBER)


func _sprinklers(delta: float) -> void:
	sprinkling -= delta
	if sprinkling <= 0.0:
		for s in _sprays:
			if is_instance_valid(s):
				s.queue_free()
		_sprays.clear()
		return
	var spin := Time.get_ticks_msec() / 1000.0
	for s in _group("tour_sprinkler"):
		var at := (s as Node3D).global_position
		for c in director.mgr.cars:
			if not is_instance_valid(c):
				continue
			var d := c.global_position - at
			var flat := Vector2(d.x, d.z)
			if flat.length() < 7.0 and d.y < 2.0 and d.y > -1.0:
				var away := Vector3(d.x, 0, d.z).normalized() if flat.length() > 0.2 else Vector3.RIGHT
				var swirl := away.rotated(Vector3.UP, PI * 0.5 * sin(spin * 2.0))
				c.velocity += (away * 9.0 + swirl * 5.0) * delta


func _on_barricade(_p: TourProp, by: Node) -> void:
	if by == director.mgr.player:
		director.mgr.hud.feed("BARRICADE DOWN: A SHORTCUT'S OPEN", PRUI.AMBER)


func _on_planter(p: TourProp, _by: Node) -> void:
	var s := Weapons.puffs(Color(1.0, 0.5, 0.7), 30, 1.6, 0.25)
	s.one_shot = true
	s.explosiveness = 0.9
	s.spread = 180.0
	s.initial_velocity_min = 3.0
	s.initial_velocity_max = 7.0
	s.gravity = Vector3(0, -4.0, 0)
	get_parent().add_child(s)
	s.global_position = p.global_position + Vector3.UP
	s.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(s.queue_free)


func _on_cityhall(_p: TourProp, by: Node) -> void:
	if by == director.mgr.player:
		director.toast("LITTLE MERIDEN, BIG PROBLEMS", "City Hall's doors are in: a tunnel under the exhibition")
	else:
		director.mgr.hud.feed("CITY HALL'S DOORS ARE IN", PRUI.AMBER)


# ------------------------------------------------------------ the raceway
## One lap round the block under Little Meriden (the north, east and south
## sectors, either way round, back to the start line) inside 45 s opens the
## display case.
func _raceway(pos: Vector3) -> void:
	var zone := ""
	if pos.y < -2.0 and pos.y > -4.5 and UG.has_point(Vector2(pos.x, pos.z)):
		if pos.x < -32.0 and pos.z > -62.5 and pos.z < -58.5:
			zone = "start"
		elif pos.z < -63.5 and pos.x > -32.0 and pos.x < -14.0:
			zone = "n"
		elif pos.x > -14.0 and pos.z < -58.0 and pos.z > -63.5:
			zone = "e"
		elif pos.z > -58.0 and pos.x > -32.0 and pos.x < -14.0:
			zone = "s"
	else:
		if _lap_t0 >= 0.0:
			_lap_t0 = -1.0
			_objectives()
		_lap_zone = ""
		return
	if zone != _lap_zone:
		if zone == "start":
			if _lap_t0 >= 0.0 and _lap_cps.size() >= 3:
				_lap_done(director.time - _lap_t0)
			else:
				_lap_t0 = director.time
				_lap_cps.clear()
				director.mgr.hud.feed("RACEWAY: LAP STARTED (45 s)", PRUI.AMBER)
		elif zone != "" and _lap_t0 >= 0.0:
			_lap_cps[zone] = true
		_lap_zone = zone
	if _lap_t0 >= 0.0:
		var t := director.time - _lap_t0
		if _lap_board:
			_lap_board.text = "LAP  %.1f" % t
		if Engine.get_physics_frames() % 15 == 0:
			_objectives()


func _lap_done(t: float) -> void:
	lap_best = t if lap_best <= 0.0 else minf(lap_best, t)
	if _lap_board:
		_lap_board.text = "LAP  %.1f  %s" % [t, "OK!" if t <= LAP_LIMIT else "TOO SLOW"]
	if t > LAP_LIMIT:
		director.mgr.hud.feed("LAP %.1f s: TOO SLOW (45 s). GO AGAIN" % t, PRUI.AMBER)
		_lap_t0 = director.time
		_lap_cps.clear()
		return
	_lap_t0 = -1.0
	_open_case()
	director.toast("LAP %.1f s!" % t, "the display case is open: the prototype turbo motor")
	_objectives()


func _open_case() -> void:
	if case_open:
		return
	case_open = true
	for c in _group("tour_display_case"):
		var cs := c as StaticBody3D
		cs.collision_layer = 0
		var tw := cs.create_tween()
		tw.tween_property(cs, "position:y", cs.position.y + 2.6, 0.8)
		tw.tween_callback(func(): cs.visible = false)
	Weapons.play_at(get_parent(), director.mgr.player.global_position, "glass_shatter", 2.0)
	for f in _group("tour_finds"):
		if str(f.get("kind")) == "turbo_motor":
			get_tree().create_timer(0.8, false).timeout.connect(f.call.bind("reveal"))


# ------------------------------------------------------------ finds
func _on_find(f: Node, car: RCCar) -> void:
	var rig := car.battle as BattleRig
	match str(f.get("kind")):
		"token":
			tokens += 1
			director.toast("SOUVENIR TOKEN %d/3" % tokens, "take all three to the souvenir machine by the tower" if tokens >= 3 else "")
		"power_missiles":
			rig.give_ammo("missile", 3)
			rig.selected = BattleRig.WEAPONS.find("missile")
			power_left += 3
			CTTour.find_secret(ID, "tokyo_drift")
			director.toast("TOKYO DRIFT: POWER MISSILES", "your next three missiles hit far harder")
		"remote_bombs":
			rig.give_ammo("mine", 4)
			rig.selected = BattleRig.WEAPONS.find("mine")
			CTTour.find_secret(ID, "remote_bombs")
			director.toast("REMOTE BOMB CACHE", "four bombs (drop them behind you)")
		"mega_health":
			rig.heal(100.0)
			rig.make_invincible(6.0)
			director.toast("MEGA HEALTH", "full health, and 6 s untouchable")
		"weapon_cache":
			rig.give_ammo("missile", 3)
			rig.give_ammo("homing", 3)
			rig.give_ammo("ricochet", 2)
			CTTour.find_secret(ID, "weapon_cache")
			director.toast("THE FOUNDATION'S WEAPON CACHE", "missiles, homing rockets, ricochets")
		"turbo_motor":
			CTTour.find_secret(ID, "turbo_motor")
			car.max_speed *= 1.08
			car.boost_speed *= 1.08
			director.toast("PROTOTYPE TURBO MOTOR", "collected (and 8% more top speed this level)")
	_objectives()


func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 3/8", "and an enormous lost coin" if fresh else "(you'd found this one)")
		"full_health":
			CTTour.find_secret(ID, "tokyo_drift")
			director.toast("FULL HEALTH", "Tokyo Drift")
	_objectives()


func _deposit() -> void:
	deposited = true
	for n in _group("tour_souvenir_prize"):
		(n as Node3D).visible = true
	Weapons.play_at(get_parent(), MACHINE, "ring", 3.0)
	director.toast("THE TOURIST TRAP" if CTTour.PROMISES else "SOUVENIR TOKENS", "a limited-edition RC stunt car: yours if you win" if CTTour.PROMISES else "All three in.")
	_objectives()


## A missile fired by you while there are Power Missiles left: harder, bigger.
func _on_world_child(n: Node) -> void:
	if power_left <= 0 or not (n is BattleShot):
		return
	var s := n as BattleShot
	if s.owner_car != director.mgr.player or s.kind != "missile":
		return
	power_left -= 1
	s.damage *= 2.5
	s.splash *= 1.6
	s.knock *= 1.5
	_objectives()


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Drain the fountain and recover the plate: 3/8", bool(r.get("plate", false))],
		["Collect all three souvenir tokens: the Tourist Trap" if CTTour.PROMISES else "Collect all three souvenir tokens", deposited or CTTour.has_driver("tourist_trap")],
		["Destroy Tokyo Tower-ish: Towering Achievement", CTTour.has_achievement("towering_achievement")],
		["Crush two enemies in one tower collapse: Two Birds, One Tower", CTTour.has_achievement("two_birds_one_tower")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if deposited:
		CTTour.find_secret(ID, "souvenir_tokens")
		if CTTour.unlock_driver("tourist_trap") and CTTour.PROMISES:
			out.append("UNLOCKED: THE TOURIST TRAP (coming in an update)")
	return out
