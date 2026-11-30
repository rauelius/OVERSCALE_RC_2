extends Node
## Connecticut Tour, Level 4: Groton Trailer Park, "Fire Walk" (scene
## scenes/battle/tour/trailer_park.tscn, built by
## tools/build_tour_trailer_park.gd). The level's fire, secrets and events;
## the TourDirector runs the fight (nine cars, then Eliza Viento: TourBoss)
## and calls setup / on_start / checklist / on_won / on_boss_down.
##   Fire: a broken grill drops burning coals (a fire that dies down), a
##     propane cylinder blows (and sets off what's near it); a fire that
##     sits by something that burns (tables, chairs, fences, sheds,
##     skirting, grills, propane) for a few seconds sets it going too, two
##     steps from where it started at most (so it stays local); grease
##     puddles make you skid and catch from a fire next to them; a cooler
##     spills ice (slippery for a while).
##   The Great Barbecue: break the four ventilation units (two in Barbecue
##     Row, two in the Maintenance Yard): the smoker's gauge goes into the
##     red; one explosive hit on it: the explosion (Shen: "I asked for a
##     barbecue..."), a scorched crater, everything near it flattened, the
##     service tunnel blown open. During the Eliza fight it takes 15% of her
##     health and knocks out her coffee projector for a while.
##     Achievement: Flame Broiled.
##   Under the Double-Wide: break the skirting under Lot 13, follow the
##     pipes: the toolbox at the end hides Inferno-Tsunami (a level-only
##     weapon, once: d-pad up sends a wave of fire over the whole park and
##     every enemy car burns for 12 s).
##   Pool Party's Over: the pool's three wall sections: the water floods
##     out (the fires near it go out for a while) and the basin's open;
##     break the drainage cover down there: plate 4/8 and the Fireproof
##     Shield (fire can't hurt your car for the rest of the level).
##   Well Done (the grills): the five grills with the golden C: each burns a
##     colour; all five and the smoker's lid lifts: Water Logged (once:
##     d-pad up, every other car's slowed for 20 s, every fire's out).
##   Child Support: the motor (under a picnic table in Barbecue Row), the
##     transmitter (in Trailer 7) and the oversized tire (in the garden
##     shed in the east yard) to the hobbyist's workbench behind the
##     Maintenance Yard: Mike Jenkins' Child Support, his once you win.
##   The maintenance shed: break it and the service tunnel's open (down
##     under the north yards, up beside the smoker).
##   Lot 13's porch: two of its four supports and it comes down on whoever's
##     under it. The trailer support system (or Eliza arriving): the porch
##     comes down and the front yard goes up in flames.
##   Eliza: when the ninth car's out the lights flicker, the music cuts,
##     the smoker rattles; she comes out from under Lot 13. At her second
##     phase she lights the grills near her.
## Achievement Well Done: finish Eliza within 10 s of using your special.

const ID := "trailer_park"
const FIRE := preload("res://scripts/battle/tour/trailer_park_tour_fire.gd")
## What catches from a fire next to it.
const COMBUSTIBLE := ["grill", "propane", "fence", "picnic", "chair", "skirting", "shed", "porch_support", "mshed"]
const SMOKER_AT := Vector3(62, 0, -76.5)
const POOL_C := Vector3(-53, 0, 50)
const HOBBY_BAY := Rect2(-72, -77.5, 6, 3.6)
const PORCH := Rect2(36, -72, 12, 3)
const PORCH_Y := 1.85
const ELIZA_DOOR := Vector3(42, 0, -66.0)
## The golden grills' flames.
const TINTS := [Color(0.3, 0.55, 1.0), Color(0.35, 1.0, 0.4), Color(0.75, 0.35, 1.0), Color(1.0, 0.4, 0.75), Color(1.0, 0.95, 0.55)]
const MAX_FIRES := 12             # temporary fires burning at once
const SPREAD_REACH := 1.8         # past a fire's edge, metres
const SPREAD_TIME := 2.5          # seconds next to one to catch
const BURN_DPS := 3.5             # Inferno-Tsunami, per enemy car
const INFERNO_TIME := 12.0
const WATER_TIME := 20.0
const SLOW := 0.55                # Water Logged: top speed x
const BARBECUE_R := 15.0
const SHEN_BARBECUE := "I asked for a barbecue, not a volcanic eruption. Still, I suppose the guests are getting exactly what they deserve."

var director: TourDirector
var smoker: TourProp
var vents_left := 4
var smoker_armed := false
var barbecue_done := false
var golden_left := 5
var smoker_open := false
var pool_walls_left := 3
var drained := false
var parts: Array[String] = []
var hobby_open := false
var plate_now := false
var tunnel_open := false
var porch_down := false
var supports_broken := 0
var transformed := false
var fireproof := false
## Level weapons you've found and not used yet ("inferno", "water").
var held: Array[String] = []
var _heat := {}
var _burning := {}
var _burn_fx := {}
var _slowed := {}
var _slip_cd := {}
var _prev_speed := {}
var _spread_t := 0.0
var _burn_t := 0.0
var _time := 0.0
var _special_t := -100.0
var _coming_seen := false
var _boss_seen := false
var _boss_phase := 0
var _skirting_told := false
var _smoker_told := 0.0


func setup(d: TourDirector) -> void:
	director = d
	for p in get_tree().get_nodes_in_group("battle_props"):
		if p is TourProp:
			(p as TourProp).broken.connect(_on_broken)
	var sm := get_tree().get_nodes_in_group("tp_smoker")
	if not sm.is_empty():
		smoker = sm[0] as TourProp
		smoker.hit.connect(_on_smoker_hit)
	for it in get_tree().get_nodes_in_group("tp_items"):
		it.connect("picked", _on_item)
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	var rig := director.mgr.player.battle as BattleRig
	rig.special_fired.connect(func(_n: String): _special_t = _time)
	_objectives()


func on_start() -> void:
	pass


func _player() -> RCCar:
	return director.mgr.player


func _objectives() -> void:
	var lines: Array[String] = []
	if barbecue_done:
		lines.append("THE GREAT BARBECUE: DONE")
	elif smoker_armed:
		lines.append("THE SMOKER'S IN THE RED: ONE EXPLOSIVE HIT")
	else:
		lines.append("VENTILATION UNITS  %d/4" % (4 - vents_left))
	if golden_left < 5 and not smoker_open:
		lines.append("GOLDEN GRILLS  %d/5" % (5 - golden_left))
	if pool_walls_left < 3 and not drained:
		lines.append("POOL WALLS  %d/3" % (3 - pool_walls_left))
	if not parts.is_empty() or hobby_open:
		lines.append("WORKBENCH OPEN" if hobby_open else ("RC COMPONENTS  %d/3%s" % [parts.size(), "  → the hobbyist's shed" if parts.size() >= 3 else ""]))
	if plate_now:
		lines.append("PLATE 4/8 FOUND")
	if fireproof:
		lines.append("FIREPROOF")
	for k in held:
		lines.append("%s READY: D-PAD UP" % ("INFERNO-TSUNAMI" if k == "inferno" else "WATER LOGGED"))
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null:
		return
	_time += delta
	var me := _player()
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
	# A level weapon let go.
	if not held.is_empty() and is_instance_valid(me) and BattleFX.is_alive(me) and me._just_pressed("dump_item"):
		use_power(held.back())
	# The three components to the workbench.
	if parts.size() >= 3 and not hobby_open and is_instance_valid(me):
		var p := me.global_position
		if HOBBY_BAY.grow(0.8).has_point(Vector2(p.x, p.z)) and absf(p.y) < 2.0:
			_open_hobby()
	_grease(delta)
	_tick_powers(delta)
	_spread_t -= delta
	if _spread_t <= 0.0:
		_spread_t = 0.5
		_spread()
	_watch_boss()


func _grease(delta: float) -> void:
	for c in _slip_cd.keys():
		_slip_cd[c] = float(_slip_cd[c]) - delta
	for m in get_tree().get_nodes_in_group("tp_grease"):
		var at := (m as Node3D).global_position
		for c in director.mgr.cars:
			if not is_instance_valid(c) or not c.is_on_floor() or float(_slip_cd.get(c, 0.0)) > 0.0:
				continue
			var q := c.global_position
			if Vector2(q.x - at.x, q.z - at.z).length() < 1.4 and absf(q.y - at.y) < 1.5 and c.velocity.length() > 4.0:
				_slip_cd[c] = 1.5
				c.slip()


# ------------------------------------------------------------ fire
## A temporary fire at `at`: "smolder" (coals), "burn", "inferno".
func spawn_fire(at: Vector3, life: float, gen: int, size := "burn", tint := Color(0, 0, 0, 0)) -> Node3D:
	if get_tree().get_nodes_in_group("tp_temp_fires").size() >= MAX_FIRES:
		return null
	var f := FIRE.new() as Node3D
	f.name = "TempFire"
	f.set("kind", "pit")
	match size:
		"smolder":
			f.set("radius", 1.8)
			f.set("dps", 8.0)
			f.set("flame_size", 0.6)
			f.set("glow", 1.2)
		"inferno":
			f.set("radius", 3.6)
			f.set("dps", 22.0)
			f.set("flame_size", 1.6)
			f.set("glow", 3.5)
		_:
			f.set("radius", 2.6)
			f.set("dps", 14.0)
			f.set("flame_size", 0.95)
			f.set("glow", 2.0)
	f.set("life", life)
	f.set("generation", gen)
	f.set("tint", tint)
	f.add_to_group("tp_temp_fires")
	get_parent().add_child(f)
	f.global_position = at + Vector3.UP * 0.3
	return f


## Every half second: what's been sitting by a fire long enough catches.
func _spread() -> void:
	var fires: Array = []
	for f in get_tree().get_nodes_in_group("tp_temp_fires"):
		if bool(f.call("is_burning")) and int(f.get("generation")) < 2:
			fires.append(f)
	if fires.is_empty():
		_heat.clear()
		return
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p == null or p.dead or not p.visible or not p.kind in COMBUSTIBLE or p.collision_layer == 0:
			continue
		var gen := 99
		for f in fires:
			var fp := (f as Node3D).global_position
			var d := Vector2(fp.x - p.global_position.x, fp.z - p.global_position.z).length() - p.radius
			if d < float(f.get("radius")) + SPREAD_REACH and absf(fp.y - p.global_position.y) < 3.0:
				gen = mini(gen, int(f.get("generation")))
		if gen == 99:
			_heat.erase(p)
			continue
		_heat[p] = float(_heat.get(p, 0.0)) + 0.5
		if float(_heat[p]) >= SPREAD_TIME:
			_heat.erase(p)
			p.set_meta("burning", true)
			p.set_meta("fire_gen", gen + 1)
			p.smash(null)
	# Grease next to a fire goes up.
	for m in get_tree().get_nodes_in_group("tp_grease"):
		var at := (m as Node3D).global_position
		for f in fires:
			if (f as Node3D).global_position.distance_to(at) < float(f.get("radius")) + 2.0:
				spawn_fire(at, 8.0, int(f.get("generation")) + 1, "burn")
				(m as Node).queue_free()
				(m as Node).remove_from_group("tp_grease")
				break


## Glowing coals thrown out of a broken grill.
func _coals(at: Vector3, n: int) -> void:
	var world := get_parent()
	for k in n:
		var rb := RigidBody3D.new()
		rb.collision_layer = TourProp.DEBRIS_LAYER
		rb.collision_mask = 1
		rb.mass = 0.2
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.14
		cs.shape = sh
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.24
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.material_override = Weapons.lit(Color(1.0, 0.4, 0.08), 0.6, 3.0)
		rb.add_child(mi)
		world.add_child(rb)
		rb.global_position = at + Vector3(randf_range(-0.5, 0.5), 1.8, randf_range(-0.5, 0.5))
		rb.linear_velocity = Vector3(randf_range(-5, 5), randf_range(3, 7), randf_range(-5, 5))
		get_tree().create_timer(randf_range(4.0, 6.0), false).timeout.connect(rb.queue_free)


## Ice from a broken cooler: a slippery patch for a while.
func _ice(at: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.name = "IcePatch"
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.set_meta("surface", "ice")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.4, 0.06, 3.4)
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.4, 0.06, 3.4)
	mi.mesh = bm
	var m := Weapons.lit(Color(0.8, 0.92, 1.0), 0.05, 0.3)
	m.albedo_color.a = 0.7
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	sb.add_child(mi)
	for k in 8:
		var cube := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3.ONE * randf_range(0.15, 0.3)
		cube.mesh = cb
		cube.material_override = m
		cube.position = Vector3(randf_range(-1.4, 1.4), 0.1, randf_range(-1.4, 1.4))
		cube.rotation = Vector3(randf(), randf(), randf())
		sb.add_child(cube)
	get_parent().add_child(sb)
	sb.global_position = Vector3(at.x, at.y + 0.0, at.z)
	get_tree().create_timer(14.0, false).timeout.connect(func():
		if is_instance_valid(sb):
			var tw := sb.create_tween()
			tw.tween_property(sb, "scale", Vector3(0.05, 1.0, 0.05), 1.5)
			tw.tween_callback(sb.queue_free))


# ------------------------------------------------------------ the breakables
func _on_broken(p: TourProp, by: Node) -> void:
	_heat.erase(p)
	var burning := bool(p.get_meta("burning", false))
	var gen := int(p.get_meta("fire_gen", 0))
	var calm := bool(p.get_meta("no_fire", false))
	match p.kind:
		"grill":
			var tint := Color(0, 0, 0, 0)
			if p.has_meta("golden"):
				tint = TINTS[clampi(int(p.get_meta("golden")), 0, TINTS.size() - 1)]
				_golden_grill()
			if not calm:
				spawn_fire(p.global_position, 10.0 if tint.a == 0.0 else 14.0, gen, "smolder" if tint.a == 0.0 else "burn", tint)
				_coals(p.global_position, 6)
		"propane":
			if not calm:
				var at := p.global_position + Vector3.UP * 0.6
				var owner_car: Node = by if is_instance_valid(by) and by is RCCar else null
				get_tree().create_timer(0.15, false).timeout.connect(func():
					BattleFX.blast(get_tree(), at, 7.0, 22.0, 12.0, owner_car if is_instance_valid(owner_car) else null, "prop")
					spawn_fire(at - Vector3.UP * 0.6, 9.0, gen, "burn"))
		"cooler":
			_ice(p.global_position)
		"vent":
			_vent_broken()
		"smoker":
			call_deferred("_great_barbecue", by)
		"pool_wall":
			_pool_wall()
		"drain_cover":
			_reveal_near("plate", p.global_position)
			_reveal_near("fireproof", p.global_position)
			director.toast("THE DRAINAGE COVER", "something was down the drain")
		"toolbox":
			_reveal_near("inferno", p.global_position)
			director.toast("THE DISCARDED TOOLBOX", "a weapon cache")
		"skirting":
			if not _skirting_told and is_instance_valid(by) and by == _player():
				_skirting_told = true
				director.toast("UNDER THE DOUBLE-WIDE", "a crawlspace under Lot 13: follow the pipes")
		"porch_support":
			supports_broken += 1
			if supports_broken >= 2 and not porch_down:
				_porch_collapse(by)
		"dw_support":
			_transform("support")
		"mshed":
			_open_tunnel("shed")
	if p.has_meta("hides"):
		_reveal_near(str(p.get_meta("hides")), p.global_position)
	# Something that burns, caught from a fire: it goes on burning.
	if burning and not calm and p.kind in ["fence", "picnic", "chair", "skirting", "shed", "porch_support", "mshed"]:
		spawn_fire(p.global_position, 8.0, gen, "burn")


func _reveal_near(kind: String, at: Vector3) -> void:
	var best: Node3D = null
	for it in get_tree().get_nodes_in_group("tp_items") + get_tree().get_nodes_in_group("tour_items"):
		var n := it as Node3D
		if str(n.get("kind")) != kind or n.visible or bool(n.get("taken")):
			continue
		if best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = n
	if best:
		best.call("reveal")


# ------------------------------------------------------------ the Great Barbecue
func _vent_broken() -> void:
	vents_left = maxi(vents_left - 1, 0)
	for n in get_tree().get_nodes_in_group("tp_smoker_needle"):
		var tw := (n as Node3D).create_tween()
		tw.tween_property(n, "rotation:z", 1.2 - 2.4 * float(4 - vents_left) / 4.0, 0.8)
	if vents_left > 0:
		director.mgr.hud.feed("SMOKER PRESSURE: %d OF 4 VENTS DOWN" % (4 - vents_left), PRUI.AMBER)
	elif not smoker_armed and smoker and not smoker.dead:
		smoker_armed = true
		smoker.set("armed", true)
		director.toast("THE SMOKER'S IN THE RED", "one explosive hit sets it off")
		Weapons.play_at(get_parent(), SMOKER_AT, "hiss", 4.0)
		var s := Weapons.puffs(Color(0.92, 0.94, 0.96, 0.7), 40, 1.6, 1.0)
		s.direction = Vector3.UP
		s.initial_velocity_min = 4.0
		s.initial_velocity_max = 8.0
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		s.emission_box_extents = Vector3(3.5, 0.3, 1.5)
		smoker.add_child(s)
		s.position = Vector3(0.5, 3.6, 0)
		s.emitting = true
	_objectives()


func _on_smoker_hit(_p: TourProp, by: Node, _a: float) -> void:
	if not smoker_armed and is_instance_valid(by) and by == _player():
		_smoker_hint()


## The smoker shrugging off a hit before it's armed: say why (now and then).
func _smoker_hint() -> void:
	if _time - _smoker_told > 8.0:
		_smoker_told = _time
		director.mgr.hud.feed("THE SMOKER HOLDS: BREAK THE FOUR VENTILATION UNITS", PRUI.AMBER)


func _great_barbecue(by: Node) -> void:
	if barbecue_done:
		return
	barbecue_done = true
	var at := SMOKER_AT
	var by_car: RCCar = null
	if is_instance_valid(by) and by is RCCar:
		by_car = by as RCCar
	# Eliza first, if she's out there ("My smoker!"), then Shen on the radio.
	var eliza := director.boss if director.boss and is_instance_valid(director.boss) else null
	if eliza and director.boss_state == "fighting" and BattleFX.is_alive(eliza):
		director.boss_speech([["eliza_smoker_01", "My smoker! Do you know how long it took to season that?!"]])
	director.transmit("SHEN VIENTO", SHEN_BARBECUE, 7.0, "shen_trailer_park_barbecue_01")
	director.mgr.hud.message("THE GREAT BARBECUE!", "", Color(1, 0.45, 0.15), 2.6)
	BattleFX.boom(get_parent(), at + Vector3.UP * 3.0, 14.0, Color(1.0, 0.5, 0.15))
	for k in 5:
		var off := Vector3(randf_range(-8, 8), randf_range(1, 4), randf_range(-6, 8))
		get_tree().create_timer(0.2 + 0.22 * k, false).timeout.connect(func(): BattleFX.boom(get_parent(), at + off, 8.0, Color(1.0, 0.45, 0.1)))
	var music := get_node_or_null("/root/Music")
	if music:
		music.call("duck", 1.5, -10.0)
	# Everyone near it (not Eliza: she takes her share below).
	var boss := director.boss if director.boss and is_instance_valid(director.boss) else null
	for c in director.mgr.cars:
		if not is_instance_valid(c) or c == boss or not BattleFX.is_alive(c):
			continue
		var to := c.global_position - at
		var d := to.length()
		if d > BARBECUE_R:
			continue
		var away := Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.1 else Vector3.FORWARD
		BattleFX.hurt(c, 40.0 * (1.0 - d / BARBECUE_R * 0.6), by_car if by_car != c else null, (away + Vector3.UP * 0.7) * 16.0 * (1.0 - d / BARBECUE_R * 0.5), "barbecue")
	# Eliza: 15% of her health, her coffee projector out for a while.
	if boss and director.boss_state == "fighting" and BattleFX.is_alive(boss):
		var rig := boss.battle as BattleRig
		rig.take_damage(0.15 * 100.0 / rig.armor, by_car, Vector3.UP * 4.0, "barbecue")
		var tb := boss.get_node_or_null("TourBoss")
		if tb:
			var t: Dictionary = tb.get("_t")
			t["recipe"] = maxf(float(t.get("recipe", 0.0)), 10.0)
			t["feast"] = maxf(float(t.get("feast", 0.0)), 10.0)
		director.toast("MR. LUMPY'S COFFEE PROJECTOR'S DOWN", "the Great Barbecue caught Eliza: 15%", 3.0)
	# Everything near it flattened (no fires from those: the blast blew them
	# out), the fires near it out.
	for n in get_tree().get_nodes_in_group("battle_props"):
		var p := n as TourProp
		if p == null or p.dead or p == smoker or p.kind in ["drain_cover", "pool_wall", "toolbox"] or p.collision_layer == 0:
			continue
		var fp := p.global_position
		if Vector2(fp.x - at.x, fp.z - at.z).length() - p.radius < BARBECUE_R:
			p.set_meta("no_fire", true)
			p.smash(by_car)
	for f in get_tree().get_nodes_in_group("tp_fires"):
		if (f as Node3D).global_position.distance_to(at) < BARBECUE_R + 3.0:
			f.call("douse", 30.0)
	# The crater: scorched ground, smouldering coals round it, flying grates,
	# a smoke column; the lid gone.
	for n in get_tree().get_nodes_in_group("tp_crater"):
		(n as Node3D).visible = true
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		spawn_fire(at + Vector3(cos(a) * 6.0, 0, sin(a) * 4.5 + 3.5), 12.0, 2, "smolder")
	for n in get_tree().get_nodes_in_group("tp_smoker_lid"):
		var lid := n as Node3D
		var tw := lid.create_tween()
		tw.tween_property(lid, "position", lid.position + Vector3(2.0, 9.0, 3.0), 0.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(lid, "position", lid.position + Vector3(4.0, -3.2, 7.0), 0.7).set_ease(Tween.EASE_IN)
	_grates(at + Vector3.UP * 3.0, 10)
	var col := Weapons.puffs(Color(0.12, 0.11, 0.11, 0.6), 50, 6.0, 2.6)
	col.direction = Vector3.UP
	col.spread = 14.0
	col.initial_velocity_min = 4.0
	col.initial_velocity_max = 7.0
	col.gravity = Vector3(0.8, 0.4, 0.2)
	get_parent().add_child(col)
	col.global_position = at + Vector3.UP * 3.0
	col.emitting = true
	var col_tw := col.create_tween()   # (Nov 1: dies with the smoke, not a SceneTree timer)
	col_tw.tween_callback(func(): col.emitting = false).set_delay(18.0)
	col_tw.tween_callback(col.queue_free).set_delay(8.0)
	_open_tunnel("barbecue")
	CTTour.find_secret(ID, "great_barbecue")
	if CTTour.achieve("flame_broiled"):
		get_tree().create_timer(2.8, false).timeout.connect(func(): director.toast("ACHIEVEMENT: FLAME BROILED", "the Great Barbecue"))
	_objectives()


## Metal grates flying out of the smoker.
func _grates(at: Vector3, n: int) -> void:
	var world := get_parent()
	for k in n:
		var rb := RigidBody3D.new()
		rb.collision_layer = TourProp.DEBRIS_LAYER
		rb.collision_mask = 1
		rb.mass = 0.6
		var size := Vector3(randf_range(0.8, 1.6), 0.08, randf_range(0.6, 1.1))
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = Weapons.lit(Color(0.25, 0.25, 0.27), 0.5, 0.0)
		rb.add_child(mi)
		world.add_child(rb)
		rb.global_position = at
		rb.linear_velocity = Vector3(randf_range(-12, 12), randf_range(8, 16), randf_range(-12, 12))
		rb.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		get_tree().create_timer(randf_range(6.0, 8.0), false).timeout.connect(rb.queue_free)
	_coals(at, 10)


## The tunnel open: the hatch by the smoker off, the maintenance shed down.
func _open_tunnel(why: String) -> void:
	if tunnel_open:
		return
	tunnel_open = true
	for n in get_tree().get_nodes_in_group("tp_hatch"):
		var h := n as StaticBody3D
		h.collision_layer = 0
		var tw := h.create_tween()
		if why == "barbecue":
			tw.tween_property(h, "position", h.position + Vector3(3.0, 7.0, 6.0), 0.5)
			tw.tween_property(h, "position", h.position + Vector3(5.0, -0.2, 9.5), 0.6)
		else:
			tw.tween_property(h, "position", h.position + Vector3(0, -0.3, -4.6), 1.4)
			tw.tween_callback(func(): h.visible = false)
	for n in get_tree().get_nodes_in_group("tp_mshed"):
		var ms := n as TourProp
		if not ms.dead:
			ms.set_meta("no_fire", true)
			ms.smash(null)
	_open_nav("tunnel")
	if why == "shed":
		director.toast("THE SERVICE TUNNEL", "under the yards to Barbecue Row: the hatch by the smoker's open")


## Opens a set of route points to the AI (the tunnel, the drained pool).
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


# ------------------------------------------------------------ the pool
func _pool_wall() -> void:
	pool_walls_left = maxi(pool_walls_left - 1, 0)
	if pool_walls_left > 0:
		director.mgr.hud.feed("A POOL WALL'S DOWN: %d LEFT" % pool_walls_left, PRUI.AMBER)
	elif not drained:
		_drain()
	_objectives()


func _drain() -> void:
	drained = true
	for n in get_tree().get_nodes_in_group("tp_pool_water"):
		var w := n as Node3D
		var tw := w.create_tween()
		tw.tween_property(w, "position:y", -3.9, 2.5)
		tw.tween_callback(func(): w.visible = false)
	for n in get_tree().get_nodes_in_group("tp_pool_lethal"):
		(n as Node).remove_from_group("battle_lethal")
		(n as Area3D).set_deferred("monitoring", false)
		(n as Node).queue_free()
	# The wave: water over the ground all round, the fires near it out.
	for k in 3:
		var wv := Wave.new()
		wv.color = Color(0.35, 0.65, 1.0)
		wv.max_r = 45.0
		wv.speed = 16.0 + k * 3.0
		get_parent().add_child(wv)
		wv.global_position = POOL_C + Vector3.UP * 0.3
	for side: float in [-1.0, 1.0]:
		var s := Weapons.puffs(Color(0.75, 0.88, 1.0, 0.8), 60, 1.4, 1.0)
		s.direction = Vector3(side, 0.6, 0)
		s.spread = 35.0
		s.initial_velocity_min = 8.0
		s.initial_velocity_max = 14.0
		s.gravity = Vector3(0, -9, 0)
		s.one_shot = true
		s.explosiveness = 0.5
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		s.emission_box_extents = Vector3(0.5, 0.5, 9.0)
		get_parent().add_child(s)
		s.global_position = POOL_C + Vector3(side * 17.5, 0.6, 0)
		s.emitting = true
		get_tree().create_timer(3.0, false).timeout.connect(s.queue_free)
	Weapons.play_at(get_parent(), POOL_C, "splash", 6.0)
	for f in get_tree().get_nodes_in_group("tp_fires"):
		if (f as Node3D).global_position.distance_to(POOL_C) < 50.0:
			f.call("douse", 20.0)
	for n in get_tree().get_nodes_in_group("tp_drain"):
		var dc := n as TourProp
		dc.visible = true
		dc.collision_layer = 1
		dc.hp = 25.0
	_open_nav("pool")
	director.toast("POOL PARTY'S OVER", "the water's out: something down in the basin")


# ------------------------------------------------------------ secrets
func _golden_grill() -> void:
	golden_left = maxi(golden_left - 1, 0)
	if golden_left > 0:
		director.mgr.hud.feed("A GOLDEN GRILL: %d OF 5" % (5 - golden_left), Color(1.0, 0.8, 0.3))
	elif not smoker_open:
		smoker_open = true
		for n in get_tree().get_nodes_in_group("tp_smoker_lid"):
			if barbecue_done:
				continue
			var tw := (n as Node3D).create_tween()
			tw.tween_property(n, "rotation:x", 1.1, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_reveal_near("water", SMOKER_AT)
		director.toast("WELL DONE", "five golden grills: the smoker's open (by its firebox)")
		Weapons.play_at(get_parent(), SMOKER_AT, "hiss", 2.0)
	_objectives()


func _on_item(it: Node, car: RCCar) -> void:
	match str(it.get("kind")):
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 4/8", "" if fresh else "(you'd found this one)")
		"fireproof":
			_fireproof(car)
			CTTour.find_secret(ID, "pool_party")
			director.toast("FIREPROOF SHIELD", "fire can't touch your car now")
		"full_health":
			director.toast("FULL HEALTH", "")
		"motor", "transmitter", "tire":
			parts.append(str(it.get("kind")))
			director.toast("RC COMPONENT %d/3: %s" % [parts.size(), str(it.get("kind")).to_upper()], "take all three to the hobbyist's shed, behind the Maintenance Yard" if parts.size() >= 3 else "")
		"inferno":
			held.append("inferno")
			CTTour.find_secret(ID, "under_the_double_wide")
			director.toast("SECRET WEAPON: INFERNO-TSUNAMI", "d-pad up to let it go (once)")
		"water":
			held.append("water")
			CTTour.find_secret(ID, "golden_grills")
			director.toast("SECRET WEAPON: WATER LOGGED", "d-pad up to let it go (once)")
	_objectives()


func _fireproof(car: RCCar) -> void:
	fireproof = true
	car.set_meta("fireproof", true)
	_burning.erase(car)
	if car.get_node_or_null("FireproofGlow") == null:
		var ring := MeshInstance3D.new()
		ring.name = "FireproofGlow"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.0
		ring.mesh = tm
		var m := Weapons.lit(Color(1.0, 0.75, 0.2), 0.4, 1.6)
		m.albedo_color.a = 0.6
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = m
		ring.position.y = 0.15
		car.add_child(ring)


func _open_hobby() -> void:
	hobby_open = true
	for n in get_tree().get_nodes_in_group("tp_hobby_door"):
		var d := n as Node3D
		var tw := d.create_tween()
		tw.tween_property(d, "position:y", d.position.y + 3.4, 1.2)
	for n in get_tree().get_nodes_in_group("tp_hobby_prize"):
		(n as Node3D).visible = true
	director.toast("CHILD SUPPORT" if CTTour.PROMISES else "RC COMPONENTS", "Mike Jenkins' monster truck: yours if you win" if CTTour.PROMISES else "All three in.")
	_objectives()


# ------------------------------------------------------------ level weapons
## Let go of a level weapon you're holding.
func use_power(kind: String) -> void:
	if not kind in held:
		return
	held.erase(kind)
	var me := _player()
	if kind == "inferno":
		for k in 2:
			var wv := Wave.new()
			wv.color = Color(1.0, 0.4, 0.08)
			wv.max_r = 170.0
			wv.speed = 60.0 + k * 10.0
			wv.flames = true
			get_parent().add_child(wv)
			wv.global_position = me.global_position + Vector3.UP * 0.3
		for c in director.mgr.cars:
			if is_instance_valid(c) and c != me and BattleFX.is_alive(c):
				_burning[c] = INFERNO_TIME
				_burn_look(c, true)
		director.mgr.hud.message("INFERNO-TSUNAMI!", "every car out there's burning", Color(1, 0.45, 0.15), 2.0)
		Weapons.play_at(get_parent(), me.global_position, "fire_burst", 6.0)
	else:
		var wv := Wave.new()
		wv.color = Color(0.3, 0.6, 1.0)
		wv.max_r = 170.0
		wv.speed = 55.0
		get_parent().add_child(wv)
		wv.global_position = me.global_position + Vector3.UP * 0.3
		for c in director.mgr.cars:
			if is_instance_valid(c) and c != me and BattleFX.is_alive(c):
				if not _slowed.has(c):
					c.max_speed *= SLOW
					c.boost_speed *= SLOW
				_slowed[c] = WATER_TIME
				_burning.erase(c)
				_burn_look(c, false)
		for f in get_tree().get_nodes_in_group("tp_fires"):
			f.call("douse", WATER_TIME)
		director.mgr.hud.message("WATER LOGGED!", "everyone else is wading", Color(0.4, 0.7, 1.0), 2.0)
		Weapons.play_at(get_parent(), me.global_position, "splash", 6.0)
	_objectives()


func _burn_look(c: RCCar, on: bool) -> void:
	var fx: Node = _burn_fx.get(c)
	if on and (fx == null or not is_instance_valid(fx)):
		var p := Weapons.puffs(Color(1.0, 0.5, 0.12, 0.85), 24, 0.6, 0.45)
		p.direction = Vector3.UP
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 4.0
		p.gravity = Vector3(0, 3, 0)
		p.position.y = 0.6
		c.add_child(p)
		p.emitting = true
		_burn_fx[c] = p
	elif not on and fx != null and is_instance_valid(fx):
		fx.queue_free()
		_burn_fx.erase(c)


func _tick_powers(delta: float) -> void:
	_burn_t -= delta
	var tick := _burn_t <= 0.0
	if tick:
		_burn_t = 0.5
	for c in _burning.keys():
		var car := c as RCCar
		if not is_instance_valid(car) or not BattleFX.is_alive(car):
			_burning.erase(c)
			if is_instance_valid(car):
				_burn_look(car, false)
			continue
		_burning[c] = float(_burning[c]) - delta
		if tick:
			var me := _player()
			(car.battle as BattleRig).take_damage(BURN_DPS * 0.5, me if is_instance_valid(me) else null, Vector3.ZERO, "inferno")
		if float(_burning.get(c, 0.0)) <= 0.0:
			_burning.erase(c)
			_burn_look(car, false)
	for c in _slowed.keys():
		var car := c as RCCar
		_slowed[c] = float(_slowed[c]) - delta
		if not is_instance_valid(car):
			_slowed.erase(c)
		elif float(_slowed[c]) <= 0.0:
			car.max_speed /= SLOW
			car.boost_speed /= SLOW
			_slowed.erase(c)


# ------------------------------------------------------------ Lot 13
func _porch_collapse(by: Node) -> void:
	if porch_down:
		return
	porch_down = true
	var by_car: Node = by if is_instance_valid(by) and by is RCCar else null
	for c in director.mgr.cars:
		if not is_instance_valid(c) or not BattleFX.is_alive(c):
			continue
		var q := c.global_position
		if PORCH.grow(0.6).has_point(Vector2(q.x, q.z)) and q.y < PORCH_Y:
			BattleFX.hurt(c, 30.0, by_car if by_car != c else null, Vector3.UP * 2.0, "collapse")
	for n in get_tree().get_nodes_in_group("tp_porch"):
		var deck := n as Node3D
		var to := Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(PORCH.get_center().x, 0.55, PORCH.get_center().y))
		var tw := deck.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(deck, "transform", to, 0.45)
	for n in get_tree().get_nodes_in_group("tp_porch_support"):
		var sp := n as TourProp
		if not sp.dead:
			sp.set_meta("no_fire", true)
			sp.smash(null)
	var dust := Weapons.puffs(Color(0.6, 0.55, 0.5, 0.6), 30, 1.8, 1.2)
	dust.one_shot = true
	dust.explosiveness = 0.8
	dust.spread = 80.0
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 5.0
	get_parent().add_child(dust)
	dust.global_position = Vector3(PORCH.get_center().x, 0.6, PORCH.get_center().y)
	dust.emitting = true
	get_tree().create_timer(3.0, false).timeout.connect(dust.queue_free)
	Weapons.play_at(get_parent(), dust.global_position, "hand_slam", 4.0)
	director.mgr.hud.feed("LOT 13'S PORCH CAME DOWN", PRUI.AMBER)


## The double-wide's front yard goes up: the porch down, fire all round.
func _transform(why: String) -> void:
	if transformed:
		return
	transformed = true
	_porch_collapse(null)
	for at: Vector3 in [Vector3(33, 0, -66.5), Vector3(51, 0, -66.5), Vector3(36.5, 0, -63.0), Vector3(47.5, 0, -63.0)]:
		spawn_fire(at, 16.0, 2, "inferno")
	if why == "support":
		director.toast("THE SUPPORT SYSTEM'S GONE", "Lot 13's yard is an inferno")
	else:
		director.mgr.hud.feed("LOT 13'S YARD IS AN INFERNO", Color(1, 0.5, 0.2))


# ------------------------------------------------------------ Eliza
func _watch_boss() -> void:
	if director.boss_state == "coming" and not _coming_seen:
		_coming_seen = true
		_eliza_coming()
	var boss := director.boss
	if boss and is_instance_valid(boss):
		if not _boss_seen:
			_boss_seen = true
			_eliza_arrives(boss)
		var tb := boss.get_node_or_null("TourBoss")
		if tb and int(tb.get("phase")) > _boss_phase:
			_boss_phase = int(tb.get("phase"))
			if _boss_phase == 1:
				_eliza_lights_grills(boss)


## The lights flicker, the music cuts, the smoker rattles.
func _eliza_coming() -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.call("duck", 5.0, -40.0)
	var root := get_parent()
	for l in root.find_children("Fill*", "OmniLight3D", true, false):
		var light := l as OmniLight3D
		var e := light.light_energy
		var tw := light.create_tween()
		for k in 5:
			tw.tween_property(light, "light_energy", e * 0.1, 0.08)
			tw.tween_property(light, "light_energy", e, 0.12)
	if smoker and not smoker.dead:
		var tw := smoker.create_tween()
		var base := smoker.position
		for k in 12:
			tw.tween_property(smoker, "position", base + Vector3(randf_range(-0.12, 0.12), 0.05, randf_range(-0.12, 0.12)), 0.06)
		tw.tween_property(smoker, "position", base, 0.08)
		Weapons.play_at(root, SMOKER_AT, "rattle", 4.0)


## She comes out from under Lot 13 in a cloud of black smoke (the smoker's
## lid jumps); the yard goes up; her bodywork's heat-proof.
func _eliza_arrives(boss: RCCar) -> void:
	boss.warp_to(Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), ELIZA_DOOR + Vector3.UP * 0.7))
	boss.velocity = Vector3.ZERO
	boss.set_meta("fireproof", true)
	var smoke := Weapons.puffs(Color(0.06, 0.06, 0.06, 0.85), 60, 2.4, 1.6)
	smoke.one_shot = true
	smoke.explosiveness = 0.7
	smoke.spread = 70.0
	smoke.direction = Vector3(0, 0.6, 1)
	smoke.initial_velocity_min = 3.0
	smoke.initial_velocity_max = 7.0
	get_parent().add_child(smoke)
	smoke.global_position = ELIZA_DOOR + Vector3(0, 1.0, -2.0)
	smoke.emitting = true
	get_tree().create_timer(4.0, false).timeout.connect(smoke.queue_free)
	if smoker and not smoker.dead and not smoker_open:
		for n in get_tree().get_nodes_in_group("tp_smoker_lid"):
			var tw := (n as Node3D).create_tween()
			tw.tween_property(n, "rotation:x", 1.5, 0.25).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		BattleFX.boom(get_parent(), SMOKER_AT + Vector3.UP * 4.0, 5.0, Color(0.3, 0.3, 0.3))
	_transform("eliza")


## Turn Up the Heat: she lights the grills nearest her.
func _eliza_lights_grills(boss: RCCar) -> void:
	var grills: Array = []
	for n in get_tree().get_nodes_in_group("tp_grills"):
		var p := n as TourProp
		if p and not p.dead:
			grills.append(p)
	grills.sort_custom(func(a: Node3D, b: Node3D): return a.global_position.distance_to(boss.global_position) < b.global_position.distance_to(boss.global_position))
	for k in mini(3, grills.size()):
		spawn_fire((grills[k] as Node3D).global_position + Vector3(0, 0, 1.6), 20.0, 1, "burn")
	if not grills.is_empty():
		director.toast("ELIZA'S LIT THE GRILLS", "the pool's water would put them out" if not drained else "")


func on_boss_down() -> void:
	var boss := director.boss
	if boss == null or not is_instance_valid(boss):
		return
	var rig := boss.battle as BattleRig
	if rig.last_hit_by == _player() and _time - _special_t <= 10.0:
		if CTTour.achieve("well_done"):
			director.toast("ACHIEVEMENT: WELL DONE", "Eliza, finished with your special")


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Find the hidden license plate: 4/8", bool(r.get("plate", false))],
		["Recover all three RC components: Child Support" if CTTour.PROMISES else "Recover all three RC components", hobby_open or CTTour.has_driver("mike")],
		["Cause the Great Barbecue: Flame Broiled", CTTour.has_achievement("flame_broiled")],
		["Defeat Eliza with your special: Well Done", CTTour.has_achievement("well_done")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if hobby_open:
		CTTour.find_secret(ID, "child_support")
		if CTTour.unlock_driver("mike") and CTTour.PROMISES:
			out.append("UNLOCKED: MIKE JENKINS & CHILD SUPPORT (coming in an update)")
	return out


## A wave rolling out over the park (Inferno-Tsunami's fire, the pool's
## and Water Logged's water): a ring that grows and fades.
class Wave extends Node3D:
	var color := Color(1, 0.4, 0.1)
	var max_r := 100.0
	var speed := 50.0
	var flames := false
	var r := 1.0
	var _mesh: MeshInstance3D
	var _mat: StandardMaterial3D
	var _fx: CPUParticles3D

	func _ready() -> void:
		_mesh = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.0
		tm.rings = 64
		_mesh.mesh = tm
		_mat = Weapons.lit(color, 0.4, 1.8)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mesh.material_override = _mat
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)
		_fx = Weapons.puffs(Color(color.r, color.g, color.b, 0.8) if flames else Color(0.85, 0.92, 1.0, 0.7), 80, 0.7, 0.9)
		_fx.direction = Vector3.UP
		_fx.initial_velocity_min = 2.0
		_fx.initial_velocity_max = 5.0
		_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_fx.emission_ring_axis = Vector3.UP
		_fx.emission_ring_height = 0.2
		_fx.emission_ring_radius = 1.0
		_fx.emission_ring_inner_radius = 0.9
		_fx.local_coords = true
		add_child(_fx)
		_fx.emitting = true

	func _physics_process(delta: float) -> void:
		r += speed * delta
		_mesh.scale = Vector3(r, 2.5, r)
		_fx.emission_ring_radius = r
		_fx.emission_ring_inner_radius = r * 0.95
		_mat.albedo_color.a = clampf(1.0 - r / max_r, 0.0, 0.85)
		if r >= max_r:
			queue_free()
