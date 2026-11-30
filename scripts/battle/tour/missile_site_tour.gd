extends Node
## Connecticut Tour, Level 2: Meshomasic Missile Site, "Riverside Slide"
## (scene scenes/battle/tour/missile_site.tscn, built by
## tools/build_tour_missile_site.gd). The level's secrets and events; the
## TourDirector runs the fight and calls setup / on_start / checklist /
## on_won / on_enemy_out.
##   Missile Malfunction: break the three highlighted power couplings round
##     the pad, then shoot the emergency panel they expose in the Control
##     Bunker (Shen: "Someone found the big red button..."). The missile in
##     the launch shaft goes up and comes down on the cordoned-off section
##     of the pad: everyone near takes a big hit, crates and barriers go,
##     the crater's a ramp down into the junction hall (a new way under),
##     the black ice round it thaws. Achievement: Going Ballistic.
##   Cold Storage: break the three cooling units in the flooded maintenance
##     chamber (off the east silo); the channel freezes over and the
##     refrigerator vault opens: the special meter stays full for 45 s.
##   The Mouse Hole: the broken grille in the bunker (by the ramp well),
##     up the duct to the overlook: the Nuclear Option, a one-use weapon
##     (the special button): a blast 54 m round you (Tabitha's heart has
##     12 m: twenty times the area), through walls and floors, every
##     opponent in it wrecked.
##   Authorization Denied: three access cards (the radar platform, the
##     launch pit, the drainage tunnel) to the card reader in the bunker:
##     the silo's maintenance elevator comes on, the lower silo opens (off
##     the west silo's shelf) with plate 2/8 and the Power Missile cache.
##     The silo blast door there also breaks with three explosive hits.
##   Project B16 Diecast: break the ammunition rack in the Equipment Depot
##     (shoot the depot's lock, or blast a door, to get in): the prototype's
##     control chip is under the loading crane; Benji Owens' B16 Diecast is
##     yours if you win with it.
##   Slippery Situation: an opponent you've just hit goes into a silo shaft
##     (it's the end of them: the service hatch isn't open).
## The rest: fuel barrels go off in chains, pipes burst into slicks,
## cooling units spill coolant (no grip for a moment, slow going), steam
## vents shove cars sideways (heavy ones less), the live puddles in the
## drainage dip take your steering for a moment, cameras can set off an
## alarm, the crane falls, fences go down at a touch.

const ID := "missile_site"
const WS := Vector2(-62, 8)
const ES := Vector2(62, 8)
const LP := Vector2(0, 49)
const IMPACT := Vector3(22, 0, -17)
const CRATER := Rect2(16, -30, 12, 26)
const TUN := -8.0
const PIT := -14.0
## The Nuclear Option's reach: Tabitha's BLACK HEART (12 m) with twenty
## times the area.
const NUKE_RADIUS := 54.0
const COLD_TIME := 45.0
const SHEN_BUTTON := "Well, well. Someone found the big red button. I was wondering how long that would take. Five... four... three... actually, you know what? Let's skip the countdown."

var director: TourDirector
var couplings_left := 3
var panel_exposed := false
var malfunction := false
var crater_open := false
var cards := 0
var elevator_open := false
var lower_open := false
var coolant_left := 3
var frozen := false
var rack_down := false
var chip_found := false
var nuke_armed := false
var nuke_used := false
var nuke_kills := 0
var cold_left := 0.0
var plate_now := false
var crane_down := false
var depot_w := false
var depot_s := false
var thawed := 0
var _breaker: Node
var _prev_speed := {}
var _prev_pos := {}
var _hooked := {}
var _zones: Array = []
var _zapped := {}
var _vents: Array = []
var _puddles: Array = []
var _press_head: Node3D
var _press_hz: Node
var _cold_shown := -1


func setup(d: TourDirector) -> void:
	director = d
	_hook("ms_barrel", _on_barrel)
	_hook("ms_coupling", _on_coupling)
	_hook("ms_panel", _on_panel)
	_hook("ms_coolant", _on_coolant)
	_hook("ms_pipe", _on_pipe)
	_hook("ms_camera", _on_camera)
	_hook("ms_crane", _on_crane)
	_hook("ms_rack", _on_rack)
	_hook("ms_lock", _on_lock)
	_hook("ms_depot_door", _on_depot_door)
	_hook("ms_blast_door", _on_blast_door)
	_hook("ms_grille", _on_grille)
	for g in ["ms_depot_door", "ms_blast_door"]:
		for p in get_tree().get_nodes_in_group(g):
			(p as TourProp).hit.connect(_on_door_hit)
	# (The emergency panel's behind its cover till the couplings go.)
	for p in get_tree().get_nodes_in_group("ms_panel"):
		(p as Node).remove_from_group("battle_props")
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_titem)
	for it in get_tree().get_nodes_in_group("ms_items"):
		it.connect("picked", _on_mitem)
	_vents = get_tree().get_nodes_in_group("ms_vent")
	_puddles = get_tree().get_nodes_in_group("ms_puddle")
	var ph := get_tree().get_nodes_in_group("ms_press_head")
	_press_head = ph[0] as Node3D if not ph.is_empty() else null
	var pz := get_tree().get_nodes_in_group("ms_press_hazard")
	_press_hz = pz[0] if not pz.is_empty() else null
	_objectives()


func _hook(group: String, f: Callable) -> void:
	for p in get_tree().get_nodes_in_group(group):
		(p as TourProp).broken.connect(f)


func on_start() -> void:
	pass


func _objectives() -> void:
	if director == null:
		return
	var lines: Array[String] = []
	if malfunction:
		lines.append("MISSILE MALFUNCTION")
	elif panel_exposed:
		lines.append("EMERGENCY PANEL OPEN  →  the bunker")
	else:
		lines.append("POWER COUPLINGS  %d/3" % (3 - couplings_left))
	if cards > 0 or elevator_open:
		lines.append("SILO ELEVATOR ON" if elevator_open else ("ACCESS CARDS  %d/3%s" % [cards, "  →  the bunker" if cards >= 3 else ""]))
	if coolant_left < 3 or frozen:
		lines.append("COLD STORAGE OPEN" if frozen else "COOLING UNITS  %d/3" % (3 - coolant_left))
	if chip_found:
		lines.append("B16 CONTROL CHIP FOUND" if CTTour.PROMISES else "CONTROL CHIP FOUND")
	elif rack_down:
		lines.append("B16 CHIP  →  under the loading crane" if CTTour.PROMISES else "CONTROL CHIP  →  under the loading crane")
	if nuke_armed:
		lines.append("NUCLEAR OPTION READY  ·  SPECIAL")
	if cold_left > 0.0:
		lines.append("SPECIALS UNLIMITED  %ds" % ceili(cold_left))
	if plate_now:
		lines.append("PLATE 2/8 FOUND")
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(delta: float) -> void:
	if director == null or director.mgr == null:
		return
	var mgr := director.mgr
	var now := Time.get_ticks_msec()
	for c in mgr.cars:
		if not is_instance_valid(c):
			continue
		_hook_car(c)
		var v := c.velocity.length()
		var sp := maxf(float(_prev_speed.get(c, 0.0)), v)
		_prev_speed[c] = v
		_prev_pos[c] = c.global_position
		# Cars running into the breakables (a fence goes at a touch).
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				var tp := col as TourProp
				if tp.kind == "fence":
					if not tp.dead:
						tp.smash(c)
				else:
					tp.battle_ram(c, sp)
		_surfaces(c, delta, now)
	_tick_press()
	var player := mgr.player
	if player == null or not is_instance_valid(player):
		return
	var rig := player.battle as BattleRig
	# The access cards to the reader.
	if cards >= 3 and not elevator_open:
		for m in get_tree().get_nodes_in_group("ms_reader"):
			var rel := player.global_position - (m as Node3D).global_position
			if Vector2(rel.x, rel.z).length() < 3.4 and absf(rel.y) < 2.0:
				_elevator()
	# Cold Storage: the special meter stays full.
	if cold_left > 0.0:
		cold_left = maxf(cold_left - delta, 0.0)
		if rig and not rig.wrecked:
			rig.special = 100.0
		if ceili(cold_left) != _cold_shown:
			_cold_shown = ceili(cold_left)
			_objectives()
	# The Nuclear Option: on the special button while it's armed.
	if nuke_armed and rig and not rig.wrecked:
		player.blocked_actions.erase("battle_special")
		var pressed := player._just_pressed("battle_special")
		player.blocked_actions["battle_special"] = true
		if pressed and rig.can_shoot():
			fire_nuke()


func _hook_car(c: RCCar) -> void:
	if _hooked.has(c):
		return
	_hooked[c] = true
	var rig := c.battle as BattleRig
	if rig:
		rig.fell_off.connect(_on_fell.bind(c))


func _inside(n: Node3D, p: Vector3, pad := 0.3) -> bool:
	var ex: Vector3 = n.get_meta("extent", Vector3.ONE)
	var l := p - n.global_position
	return absf(l.x) < ex.x + pad and absf(l.y) < ex.y + pad and absf(l.z) < ex.z + pad


## The surfaces and the bits of weather: vents, live puddles, coolant.
func _surfaces(c: RCCar, delta: float, now: int) -> void:
	var rig := c.battle as BattleRig
	if rig == null or rig.wrecked:
		return
	var p := c.global_position
	for hz in _vents:
		if is_instance_valid(hz) and (hz as BattleHazard).active() and _inside(hz as Node3D, p):
			var push: Vector3 = (hz as Node).get_meta("push", Vector3.ZERO)
			# (Heavy cars less: by mass.)
			c.velocity += push * 26.0 * delta / maxf(c.mass, 0.6)
	for hz in _puddles:
		if is_instance_valid(hz) and (hz as BattleHazard).active() and _inside(hz as Node3D, p):
			var h := hz as BattleHazard
			var pulse := int(float(h.get("_t")) / maxf(h.pulse_on + h.pulse_off, 0.1))
			var key := "%d:%d:%d" % [c.get_instance_id(), h.get_instance_id(), pulse]
			if not _zapped.has(key):
				_zapped[key] = true
				rig.stun("pin", 0.8)
				BattleFX.hurt(c, 5.0, null, Vector3.ZERO, "hazard")
				Weapons.play_at(get_parent(), p, "zap", -2.0)
	for z in _zones:
		if now > int(z.until):
			continue
		var rel: Vector3 = p - (z.at as Vector3)
		if absf(rel.x) < (z.half as Vector3).x and absf(rel.z) < (z.half as Vector3).z and absf(rel.y) < 2.0:
			var nxt: Dictionary = z.next
			if now >= int(nxt.get(c, 0)):
				nxt[c] = now + 1300
				c.slip()
			# (Coolant: slow going.)
			c.velocity *= 1.0 - 1.1 * delta


func _tick_press() -> void:
	if _press_head == null or _press_hz == null or not is_instance_valid(_press_hz):
		return
	var down := (_press_hz as BattleHazard).active()
	var want := 0.75 if down else 4.6
	_press_head.position.y = lerpf(_press_head.position.y, want, 0.5 if down else 0.06)


# ------------------------------------------------------------ the breakables
func _on_barrel(p: TourProp, by: Node) -> void:
	# Fuel: a real blast (it sets off the next one).
	var at := p.global_position + Vector3.UP * 0.8
	var who: WeakRef = weakref(by) if by else null
	get_tree().create_timer(0.12, false).timeout.connect(func():
		var owner_car: Node = who.get_ref() if who else null
		BattleFX.blast(get_tree(), at, 6.5, 30.0, 10.0, owner_car, "barrel"))


func _on_pipe(p: TourProp, _by: Node) -> void:
	# A burst pipe: a slick on the floor below it.
	var at: Vector3 = p.get_meta("slick", p.global_position)
	var sb := StaticBody3D.new()
	sb.set_meta("surface", "ice")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.6, 0.04, 3.6)
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.material_override = Weapons.flat_material(Color(0.7, 0.8, 0.9), 0.45, 0.15)
	sb.add_child(mi)
	sb.add_to_group("ms_slick")
	get_parent().add_child(sb)
	sb.global_transform = Transform3D(Basis(Vector3.UP, p.global_basis.get_euler().y), at + Vector3.UP * 0.02)


func _on_camera(p: TourProp, by: Node) -> void:
	# Sometimes the alarm goes.
	if randf() < 0.5:
		_alarm(p.global_position, by)


func _alarm(at: Vector3, by: Node) -> void:
	var world := get_parent()
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.1, 0.05)
	l.light_energy = 3.0
	l.omni_range = 16.0
	world.add_child(l)
	l.global_position = at + Vector3.DOWN * 1.0
	var tw := l.create_tween().set_loops(10)
	tw.tween_property(l, "light_energy", 0.2, 0.3)
	tw.tween_property(l, "light_energy", 3.0, 0.3)
	get_tree().create_timer(6.0, false).timeout.connect(l.queue_free)
	var path := "res://assets/sfx/alarm_loop.wav"
	if ResourceLoader.exists(path):
		var a := AudioStreamPlayer3D.new()
		a.stream = load(path)
		a.bus = "SFX"
		a.unit_size = 30.0
		world.add_child(a)
		a.global_position = at
		a.play()
		get_tree().create_timer(4.0, false).timeout.connect(a.queue_free)
	if by == director.mgr.player:
		director.mgr.hud.feed("ALARM!  THE CAMERA SAW YOU", Color(1, 0.35, 0.25))


func _on_crane(p: TourProp, by: Node) -> void:
	if crane_down:
		return
	crane_down = true
	p.collision_layer = 0
	var tw := p.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "rotation:x", PI * 0.48, 1.3)
	tw.tween_callback(func():
		var at := p.global_position + Vector3(0, 0.6, 8.6)
		BattleFX.boom(get_parent(), at, 8.0, Color(0.9, 0.75, 0.5))
		BattleFX.boom(get_parent(), at + Vector3(-5, 0, -2), 5.0, Color(0.9, 0.75, 0.5))
		for c in director.mgr.cars:
			var q := c.global_position - p.global_position
			if absf(q.x) < 7.5 and q.z > 4.0 and q.z < 11.0 and q.y < 3.0:
				BattleFX.hurt(c, 40.0, by if by != c else null, Vector3.UP * 4.0, "prop"))
	director.mgr.hud.feed("THE LOADING CRANE'S COMING DOWN", PRUI.AMBER)


func _on_door_hit(p: TourProp, by: Node, _a: float) -> void:
	if p.dead or by != director.mgr.player:
		return
	var n := int(p.hits_needed)
	var name_ := "THE SILO BLAST DOOR" if p.kind == "blast_door" else "THE DEPOT DOOR"
	director.mgr.hud.feed("%s'S GIVING: %d OF %d" % [name_, n - roundi(p.health_frac() * n), n], PRUI.AMBER)


func _on_grille(_p: TourProp, by: Node) -> void:
	if by == director.mgr.player:
		director.toast("THE MOUSE HOLE", "a duct only an RC car fits through")


# ------------------------------------------------------------ the depot
func _on_lock(_p: TourProp, _by: Node) -> void:
	_open_depot("w")


func _on_depot_door(p: TourProp, _by: Node) -> void:
	_open_depot(str(p.get_meta("side", "w")))


func _open_depot(side: String) -> void:
	if (side == "w" and depot_w) or (side == "s" and depot_s):
		return
	if side == "w":
		depot_w = true
	else:
		depot_s = true
	for n in get_tree().get_nodes_in_group("ms_depot_door"):
		var d := n as TourProp
		if str(d.get_meta("side", "")) != side:
			continue
		d.collision_layer = 0
		var tw := d.create_tween()
		tw.tween_property(d, "position:y", d.position.y + 6.2, 1.2)
	_open_nav("depot_" + side)
	_open_nav("depot_in")
	director.toast("THE EQUIPMENT DEPOT", "the %s door's open" % ("west" if side == "w" else "south"))


func _on_rack(_p: TourProp, _by: Node) -> void:
	if rack_down:
		return
	rack_down = true
	for it in get_tree().get_nodes_in_group("ms_items"):
		if str(it.get("kind")) == "chip":
			it.call("reveal")
	director.toast("PROJECT B16 DIECAST", "a prototype, its control chip missing: look under the loading crane")
	_objectives()


# ------------------------------------------------------------ the silos
func _on_blast_door(_p: TourProp, _by: Node) -> void:
	if _open_lower():
		director.toast("THE SILO BLAST DOOR", "the lower silo's open (off the west silo's shelf)")


## The lower silo's door goes up. True if it was shut.
func _open_lower() -> bool:
	if lower_open:
		return false
	lower_open = true
	for n in get_tree().get_nodes_in_group("ms_blast_door"):
		var d := n as Node3D
		(d as CollisionObject3D).collision_layer = 0
		var tw := d.create_tween()
		tw.tween_property(d, "position:y", d.position.y + 6.2, 1.4)
	return true


func _elevator() -> void:
	if elevator_open:
		return
	elevator_open = true
	CTTour.find_secret(ID, "authorization_denied")
	_open_lower()
	for grp in ["tour_items", "ms_items"]:
		for it in get_tree().get_nodes_in_group(grp):
			if str(it.get("kind")) in ["plate", "cache"]:
				it.call("reveal")
	director.toast("AUTHORIZATION ACCEPTED", "the silo's maintenance elevator is on: the lower silo, off the west silo's shelf")
	Weapons.play_at(get_parent(), director.mgr.player.global_position, "magnet_lock", 0.0)
	_objectives()


func _in_silo(p: Vector3) -> bool:
	if p.y > -3.0:
		return false
	for c: Vector2 in [WS, ES]:
		if Vector2(p.x - c.x, p.z - c.y).length() < 9.5:
			return true
	return Vector2(p.x - LP.x, p.z - LP.y).length() < 11.0


## An opponent fell into a shaft: if you'd just hit it, that's the end of it.
func _on_fell(c: RCCar) -> void:
	if director == null or c == director.mgr.player or not is_instance_valid(c):
		return
	var rig := c.battle as BattleRig
	var p: Vector3 = _prev_pos.get(c, c.global_position)
	if not _in_silo(p):
		return
	var player := director.mgr.player
	if rig.last_hit_by != player or Time.get_ticks_msec() / 1000.0 - rig.last_hit_time > 6.0:
		return
	rig.guard_t = 0.0
	if rig.instant_wreck(player, "silo"):
		_slippery()


func on_enemy_out(c: RCCar, by: Node, source: String) -> void:
	if source == "silo":
		return
	var rig := c.battle as BattleRig
	if source == "fall" and by == director.mgr.player and _in_silo(_prev_pos.get(c, c.global_position)) \
			and Time.get_ticks_msec() / 1000.0 - rig.last_hit_time < 6.0:
		_slippery()


func _slippery() -> void:
	director.mgr.hud.feed("DOWN THE SILO", PRUI.AMBER)
	if CTTour.achieve("slippery_situation"):
		director.toast("ACHIEVEMENT: SLIPPERY SITUATION", "slid one into a silo")


# ------------------------------------------------------------ cold storage
func _on_coolant(p: TourProp, _by: Node) -> void:
	coolant_left = maxi(coolant_left - 1, 0)
	# Coolant over the floor round it.
	var at := Vector3(p.global_position.x, p.global_position.y, p.global_position.z)
	_zones.append({"at": at, "half": Vector3(3.6, 2.0, 3.6), "until": Time.get_ticks_msec() + 90000, "next": {}})
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.6
	cm.height = 0.02
	mi.mesh = cm
	mi.material_override = Weapons.flat_material(Color(0.35, 0.95, 0.85), 0.5, 0.6)
	get_parent().add_child(mi)
	mi.global_position = at + Vector3.UP * 0.03
	_objectives()
	if coolant_left > 0:
		director.mgr.hud.feed("A COOLING UNIT'S DOWN: %d LEFT" % coolant_left, PRUI.AMBER)
		return
	get_tree().create_timer(1.2, false).timeout.connect(_freeze)


func _freeze() -> void:
	if frozen:
		return
	frozen = true
	for n in get_tree().get_nodes_in_group("ms_flood_water"):
		(n as Node3D).visible = false
	for n in get_tree().get_nodes_in_group("ms_flood_hazard"):
		var h := n as Area3D
		h.set_deferred("monitoring", false)
		h.remove_from_group("battle_lethal")
	for n in get_tree().get_nodes_in_group("ms_flood_ice"):
		(n as Node3D).visible = true
		(n as CollisionObject3D).collision_layer = 1
	for n in get_tree().get_nodes_in_group("ms_vault_door"):
		var d := n as Node3D
		(d as CollisionObject3D).collision_layer = 0
		var tw := d.create_tween()
		tw.tween_property(d, "position:y", d.position.y + 4.8, 1.6)
	_refresh_ai()
	Weapons.play_at(get_parent(), director.mgr.player.global_position, "glass_crack", 0.0)
	director.toast("COLD STORAGE", "the flooded chamber's frozen solid: the vault's open")
	_objectives()


# ------------------------------------------------------------ the finds
func _on_titem(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 2/8", "" if fresh else "(you'd found this one)")
		"full_health":
			director.toast("FULL HEALTH", "")
	_objectives()


func _on_mitem(it: Area3D, car: RCCar) -> void:
	var rig := car.battle as BattleRig
	match str(it.get("kind")):
		"card":
			cards += 1
			director.toast("ACCESS CARD %d/3" % cards, "take all three to the card reader in the Control Bunker" if cards >= 3 else "")
		"chip":
			chip_found = true
			director.toast("B16 CONTROL CHIP" if CTTour.PROMISES else "CONTROL CHIP", "Benji Owens' B16 Diecast: yours if you win" if CTTour.PROMISES else "Found.")
		"nuke":
			nuke_armed = true
			CTTour.find_secret(ID, "mouse_hole")
			director.toast("SECRET WEAPON: THE NUCLEAR OPTION", "one use: the special button")
		"cold":
			cold_left = COLD_TIME
			CTTour.find_secret(ID, "cold_storage")
			if rig:
				rig.special = 100.0
			director.toast("COLD STORAGE", "a full special meter for %d seconds" % int(COLD_TIME))
		"cache":
			if rig:
				rig.give_ammo("missile", 6)
				rig.give_ammo("homing", 4)
			director.toast("POWER MISSILE CACHE", "6 missiles, 4 homing rockets")
	_objectives()


# ------------------------------------------------------------ the nuclear option
func fire_nuke() -> void:
	if not nuke_armed or nuke_used:
		return
	nuke_armed = false
	nuke_used = true
	var car := director.mgr.player
	# (The button's free again in a moment: not this press, or the car's
	# own special would go off with it.)
	get_tree().create_timer(0.25, false).timeout.connect(func():
		if is_instance_valid(car):
			car.blocked_actions.erase("battle_special"))
	var at := car.global_position
	var world := get_parent()
	var ring := BattleSpecials._ground_ring(NUKE_RADIUS, Color(1.0, 0.35, 0.1, 0.55), 3.0)
	world.add_child(ring)
	ring.global_position = at + Vector3.UP * 0.15
	Weapons.play_at(world, at, "drone_launch", 4.0)
	director.mgr.hud.message("NUCLEAR OPTION", "", Color(1, 0.4, 0.15), 1.6)
	_objectives()
	get_tree().create_timer(1.5, false).timeout.connect(_nuke_off.bind(at, ring))


func _nuke_off(at: Vector3, ring: Node) -> void:
	var mgr := director.mgr
	var by := mgr.player
	var world := get_parent()
	nuke_kills = 0
	for c in mgr.cars:
		if c == by or not is_instance_valid(c) or not BattleFX.is_alive(c):
			continue
		var rel := c.global_position - at
		if Vector2(rel.x, rel.z).length() <= NUKE_RADIUS:
			if bool(c.battle.call("instant_wreck", by, "nuke")):
				nuke_kills += 1
	BattleFX.blast_props(get_tree(), at, NUKE_RADIUS, 120.0, by)
	BattleFX.boom(world, at + Vector3.UP * 4.0, 18.0, Color(1.0, 0.85, 0.5))
	for k in 6:
		var a := TAU * k / 6.0
		BattleFX.boom(world, at + Vector3(cos(a) * NUKE_RADIUS * 0.55, 2.0, sin(a) * NUKE_RADIUS * 0.55), 10.0, Color(1.0, 0.6, 0.25))
	VFX.ring(world, at, "heavy", NUKE_RADIUS * 2.0, 1.2)
	VFX.flash(world, at + Vector3.UP * 6.0, 40.0, Color(1.0, 0.95, 0.8), 0.6)
	Weapons.play_at(world, at, "sonic_boom", 6.0)
	if is_instance_valid(ring):
		ring.queue_free()
	mgr.hud.feed("THE NUCLEAR OPTION: %d WRECKED" % nuke_kills, PRUI.AMBER)


# ------------------------------------------------------------ the malfunction
func _on_coupling(_p: TourProp, _by: Node) -> void:
	couplings_left = maxi(couplings_left - 1, 0)
	_objectives()
	if couplings_left > 0:
		director.mgr.hud.feed("A POWER COUPLING'S DOWN: %d LEFT" % couplings_left, PRUI.AMBER)
		return
	_expose_panel()


func _expose_panel() -> void:
	if panel_exposed:
		return
	panel_exposed = true
	for n in get_tree().get_nodes_in_group("ms_panel_cover"):
		var c := n as Node3D
		(c as CollisionObject3D).collision_layer = 0
		var tw := c.create_tween()
		tw.tween_property(c, "position:y", c.position.y - 3.0, 1.0)
		tw.tween_callback(func(): c.visible = false)
	for n in get_tree().get_nodes_in_group("ms_panel"):
		var p := n as TourProp
		p.collision_layer = 1
		p.add_to_group("battle_props")
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.15, 0.1)
		l.light_energy = 2.5
		l.omni_range = 8.0
		l.position = Vector3(0, 1.6, 1.2)
		p.add_child(l)
	director.toast("THE EMERGENCY PANEL", "the couplings are out: the panel in the Control Bunker's open")
	_objectives()


func _on_panel(_p: TourProp, by: Node) -> void:
	if malfunction:
		return
	malfunction = true
	_breaker = by
	_objectives()
	director.transmit("SHEN VIENTO", SHEN_BUTTON, 7.0, "shen_missile_site_button_01")
	director.mgr.hud.message("MISSILE MALFUNCTION!", "get off the cordon on the pad", Color(1, 0.35, 0.2), 2.8)
	get_tree().create_timer(1.0, false).timeout.connect(_launch)


func _missile() -> Node3D:
	var m := get_tree().get_nodes_in_group("ms_missile")
	return m[0] as Node3D if not m.is_empty() else null


func _launch() -> void:
	var m := _missile()
	var world := get_parent()
	# The exhaust: fire across the pit floor for a few seconds.
	var fire := BattleHazard.new()
	fire.kind = "damage"
	fire.extent = Vector3(14.5, 1.5, 13.5)
	fire.dps = 25.0
	fire.fx = "smoke"
	world.add_child(fire)
	fire.global_position = Vector3(0, PIT + 1.5, 51.5)
	get_tree().create_timer(5.0, false).timeout.connect(fire.queue_free)
	BattleFX.boom(world, Vector3(6.2, PIT + 2.0, 49.0), 12.0)
	BattleFX.boom(world, Vector3(0, PIT + 1.0, 44.0), 8.0)
	Weapons.play_at(world, Vector3(6, 0, 49), "rumble", 6.0)
	if m == null:
		get_tree().create_timer(4.4, false).timeout.connect(_impact)
		return
	for c in m.get_children():
		if c is CollisionObject3D:
			(c as CollisionObject3D).collision_layer = 0
	var flame := Weapons.puffs(Color(1.0, 0.6, 0.2), 60, 0.7, 1.6)
	flame.direction = Vector3.DOWN
	flame.spread = 18.0
	flame.initial_velocity_min = 12.0
	flame.initial_velocity_max = 20.0
	flame.gravity = Vector3.ZERO
	flame.local_coords = false
	m.add_child(flame)
	flame.position = Vector3(0, -1.5, 0)
	flame.emitting = true
	var smoke := Weapons.puffs(Color(0.8, 0.8, 0.78, 0.7), 60, 3.0, 2.6)
	smoke.direction = Vector3.DOWN
	smoke.spread = 40.0
	smoke.gravity = Vector3(0, 1.0, 0)
	smoke.local_coords = false
	m.add_child(smoke)
	smoke.position = Vector3(0, -2.0, 0)
	smoke.emitting = true
	var tw := m.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "position:y", 30.0, 2.6)
	tw.tween_callback(_arc)


## Over the top and down on the cordon.
func _arc() -> void:
	var m := _missile()
	if m == null:
		_impact()
		return
	var c0 := m.position + Vector3.UP * 26.0
	var c1 := Vector3(14, 120, 16)
	var c2 := IMPACT + Vector3.UP * 27.0
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		var u := t * t
		var center := c0.lerp(c1, u).lerp(c1.lerp(c2, u), u)
		var b := Basis(Vector3.RIGHT, -PI * u)
		m.transform = Transform3D(b, center - b * Vector3(0, 26.0, 0)), 0.0, 1.0, 1.8)
	tw.tween_callback(_impact)


func _impact() -> void:
	var m := _missile()
	if m:
		m.visible = false
	var world := get_parent()
	var by: Node = _breaker if _breaker and is_instance_valid(_breaker) else null
	# The blast: everyone near (up top and in the hall under it).
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var d := c.global_position.distance_to(IMPACT)
		if d < 26.0:
			var away := c.global_position - IMPACT
			away.y = 0.0
			var push := (away.normalized() if away.length() > 0.1 else Vector3.ZERO) * 12.0 + Vector3.UP * 6.0
			BattleFX.hurt(c, 75.0 * (1.0 - d / 26.0 * 0.6), by if by != c else null, push, "missile")
	BattleFX.blast_props(get_tree(), IMPACT, 30.0, 200.0, by)
	for n in get_tree().get_nodes_in_group("ms_blast_barriers"):
		var b := n as Node3D
		if b.visible:
			(b as CollisionObject3D).collision_layer = 0
			b.visible = false
			BattleFX.boom(world, b.global_position + Vector3.UP * 0.6, 3.0, Color(0.85, 0.82, 0.78))
	BattleFX.boom(world, IMPACT + Vector3.UP * 2.0, 16.0)
	for k in 5:
		var a := TAU * k / 5.0
		var at := IMPACT + Vector3(cos(a) * 8.0, 1.0 + k, sin(a) * 11.0)
		# (Nov 1: on the level's own clock, so it can't go off after the level's gone.)
		world.create_tween().tween_callback(func(): BattleFX.boom(world, at, 9.0, Color(1.0, 0.55, 0.15))).set_delay(0.1 + k * 0.12)
	VFX.flash(world, IMPACT + Vector3.UP * 6.0, 34.0, Color(1.0, 0.9, 0.7), 0.5)
	VFX.ring(world, IMPACT, "heavy", 60.0, 1.0)
	Weapons.play_at(world, IMPACT, "sonic_boom", 6.0)
	_open_crater()
	_thaw()
	# The fuel burning on the ramp for a while.
	var fire := BattleHazard.new()
	fire.kind = "damage"
	fire.extent = Vector3(5.5, 3.0, 6.0)
	fire.dps = 18.0
	fire.fx = "smoke"
	world.add_child(fire)
	fire.global_position = Vector3(22, -3.0, -17)
	get_tree().create_timer(8.0, false).timeout.connect(fire.queue_free)
	var flames := Weapons.puffs(Color(1.0, 0.5, 0.15), 50, 1.0, 1.4)
	flames.direction = Vector3.UP
	flames.gravity = Vector3(0, 3, 0)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(5.0, 0.5, 9.0)
	world.add_child(flames)
	flames.global_position = Vector3(22, -4.0, -17)
	flames.emitting = true
	var flames_tw := flames.create_tween()   # (Nov 1: dies with the flames, not a SceneTree timer)
	flames_tw.tween_callback(func(): flames.emitting = false).set_delay(8.0)
	flames_tw.tween_callback(flames.queue_free).set_delay(2.0)
	if by == director.mgr.player and CTTour.achieve("going_ballistic"):
		director.toast("ACHIEVEMENT: GOING BALLISTIC", "the missile's down: a new way into the tunnels")
	else:
		director.mgr.hud.feed("THE MISSILE'S DOWN: A NEW WAY INTO THE TUNNELS", PRUI.AMBER)


static func ramp_y(z: float) -> float:
	return TUN + (-TUN) * clampf((-4.0 - z) / 26.0, 0.0, 1.0)


func _open_crater() -> void:
	if crater_open:
		return
	crater_open = true
	_objectives()
	for n in get_tree().get_nodes_in_group("ms_lid"):
		(n as CollisionObject3D).collision_layer = 0
		(n as Node3D).visible = false
	for n in get_tree().get_nodes_in_group("ms_cordon"):
		(n as Node3D).visible = false
	for n in get_tree().get_nodes_in_group("ms_crater_clear"):
		if n is Area3D:
			n.queue_free()
			continue
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer = 0
		if n is Node3D:
			(n as Node3D).visible = false
	# Anyone down in the hall where the ramp lands: on top of it.
	for c in director.mgr.cars:
		var p := c.global_position
		if CRATER.grow(0.3).has_point(Vector2(p.x, p.z)) and p.y > TUN - 1.5 and p.y < ramp_y(p.z) + 0.3:
			c.warp_to(Transform3D(c.global_basis, Vector3(clampf(p.x, 17.0, 27.0), ramp_y(p.z) + 1.2, p.z)))
	for n in get_tree().get_nodes_in_group("ms_crater_after"):
		(n as Node3D).visible = true
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer = 1
	# The AI's routes: the hall's corner under the ramp's gone, the straight
	# lines over the hole are cut, the ramp's in.
	for m in get_tree().get_nodes_in_group("battle_nav"):
		if str(m.get_meta("id", "")) == "hne":
			(m as Node).remove_from_group("battle_nav")
	_cut_link("c0", "enw")
	_cut_link("cn", "enw")
	_open_nav("crater")


func _cut_link(a: String, b: String) -> void:
	for m in get_tree().get_nodes_in_group("battle_nav"):
		var id := str(m.get_meta("id", ""))
		if id != a and id != b:
			continue
		var other := b if id == a else a
		var links := PackedStringArray()
		for l in m.get_meta("links", PackedStringArray()):
			if str(l) != other:
				links.append(str(l))
		m.set_meta("links", links)


## The black ice near the blast thaws (wet concrete now).
func _thaw() -> void:
	var wet := Weapons.flat_material(Color(0.22, 0.24, 0.27), 0.45)
	wet.roughness = 0.08
	for n in get_tree().get_nodes_in_group("ms_ice"):
		var b := n as Node3D
		if b.global_position.distance_to(IMPACT) > 75.0:
			continue
		b.set_meta("surface", "concrete")
		for mi in b.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = wet
		thawed += 1


## Opens a set of route points to the AI (see build_tour_missile_site's
## _tour_navs).
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	_refresh_ai()


func _refresh_ai() -> void:
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Collect all three access cards: license plate 2/8", bool(r.get("plate", false))],
		["Find the B16 Diecast's control chip: the B16 Diecast" if CTTour.PROMISES else "Find the control chip", chip_found or CTTour.has_driver("benji")],
		["Trigger the Missile Malfunction: Going Ballistic", CTTour.has_achievement("going_ballistic")],
		["Slide an opponent into a silo: Slippery Situation", CTTour.has_achievement("slippery_situation")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if chip_found:
		CTTour.find_secret(ID, "b16_chip")
		if CTTour.unlock_driver("benji") and CTTour.PROMISES:
			out.append("UNLOCKED: BENJI OWENS & THE B16 DIECAST (coming in an update)")
	return out
