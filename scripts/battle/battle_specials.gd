class_name BattleSpecials
extends RefCounted
## The twelve drivers' specials, Y at a full meter. Specials v2 (Rauel,
## Oct 13; project doc claude/battlesville-specials-v2.md) is going in in
## two jobs. Job 1, built:
##   Noah      NOT TODAY      7 s giant: double size, full health, higher
##                            jumps, every landing a shockwave
##   Tyrone    HAMMER THYME   the hammer drop, plus full health and 5 s
##                            invincible
##   Chase     AIM-BOT        10 s: every shot he fires homes in, +20% damage
##   Olivia    SYSTEMS DOWN   an EMP round her (22 m): 9 s crawling with no
##                            shooting, boost or specials
##   Casandra  SLAP DOWN      the hand slams down; its shockwave freezes
##                            everyone round her (16 m) for 8 s
##   Anthony   DOWNTIME       spikes up into the air rain down round him
##                            (20 m): 20 damage and 7 s pinned
## Still the old ones until Job 2:
##   Samantha  HOPPER DRONE   a grasshopper hops to the nearest enemy, boom
##   Tabitha   BLACK HEART    homing heart latches on, drains, heals her
##   Vincenzo  AUTO-TURRET    a turret that shoots at whoever's near
##   Amelia    HONEY BEE      a bee trails honey and homes; Y again: swarm
##   Wilson    GHOST MISSILE  homes through walls
##   Snakes    SONIC PULSE    a wider radial wave
## (The Tornado class below is Snakes's FRIDGE IS OPEN in Job 2.)
## Plain numbers are starting values for playtests.

const NAMES := {
	"anthony": "DOWNTIME", "samantha": "HOPPER DRONE", "tyrone": "HAMMER THYME",
	"tabitha": "BLACK HEART", "casandra": "SLAP DOWN", "vincenzo": "AUTO-TURRET",
	"chase": "AIM-BOT", "amelia": "HONEY BEE", "wilson": "GHOST MISSILE",
	"noah": "NOT TODAY", "snakes": "SONIC PULSE", "olivia": "SYSTEMS DOWN",
}

const NOAH_TIME := 7.0
const NOAH_WAVE_RADIUS := 10.0
const NOAH_WAVE_DAMAGE := 14.0
const TYRONE_TIME := 5.0
const CHASE_TIME := 10.0
const CHASE_DAMAGE := 1.2
const OLIVIA_TIME := 9.0
const OLIVIA_RADIUS := 22.0
const CASANDRA_TIME := 8.0
const CASANDRA_RADIUS := 16.0
const ANTHONY_TIME := 7.0
const ANTHONY_RADIUS := 20.0
const ANTHONY_DAMAGE := 20.0


static func name_of(driver_id: String) -> String:
	return NAMES.get(driver_id, NAMES["noah"])


## Fire `rig`'s car's special. Returns its name.
static func fire(rig: Node) -> String:
	var car := rig.get("car") as RCCar
	var id := car.driver_id if NAMES.has(car.driver_id) else "noah"
	var fwd := -car.global_basis.z
	var up := car.global_basis.y
	var world := car.get_parent()
	var p := car.global_position
	Weapons.play_at(world, p, "surge_start", 0.0)
	match id:
		"anthony":
			_downtime(car)
		"snakes":
			_ring_wave(car, 18.0, 20.0, 22.0, Color(0.7, 0.35, 1.0), "sonic")
		"tyrone":
			_hammer(car)
			rig.set("health", 100.0)
			rig.call("make_invincible", TYRONE_TIME)
			Weapons.play_at(world, p, "shield_up", 2.0)
		"tabitha":
			var h := Seeker.new()
			h.setup(car, "heart", BattleFX.nearest_enemy(car, 140.0))
			world.add_child(h)
			h.global_position = p + up * 1.5 + fwd * 1.5
		"casandra":
			_slap_down(car)
		"vincenzo":
			var t := Turret.new()
			t.owner_car = car
			world.add_child(t)
			t.global_position = p - fwd * 3.0
		"chase":
			rig.call("start_homing", CHASE_TIME, CHASE_DAMAGE)
			Weapons.play_at(world, p, "magnet_lock", 2.0)
		"amelia":
			var b := Seeker.new()
			b.setup(car, "bee", BattleFX.nearest_enemy(car, 160.0))
			world.add_child(b)
			b.global_position = p + up * 1.8
			rig.set("special_hold", b)
		"wilson":
			var s := BattleShot.fire(car, "ghost", p + up * 1.2 + fwd * 1.8, fwd + Vector3.UP * 0.1, 40.0)
			s.target = BattleFX.nearest_enemy(car, 200.0)
		"noah":
			rig.call("start_giant", NOAH_TIME)
			VFX.ring(world, p, "heavy", 9.0, 0.6)
			Weapons.play_at(world, p, "sus_start", 2.0)
		"samantha":
			var d := Seeker.new()
			d.setup(car, "hopper", BattleFX.nearest_enemy(car, 150.0))
			world.add_child(d)
			d.global_position = p + fwd * 2.0 + up * 0.5
		"olivia":
			_emp(car)
	return name_of(id)


static func _after(node: Node, seconds: float, f: Callable) -> void:
	node.get_tree().create_timer(seconds).timeout.connect(func():
		if is_instance_valid(node): f.call())


## A ring of force round the car: damage and a shove out (and a ring you see).
static func _ring_wave(car: RCCar, radius: float, dmg: float, knock: float, color: Color, src: String) -> void:
	var p := car.global_position
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var d := o.global_position.distance_to(p)
		if d > radius:
			continue
		var away := o.global_position - p
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
		var k := 1.0 - d / radius * 0.5
		BattleFX.hurt(o, dmg * k, car, (away + Vector3.UP * 0.7) * knock * k, src)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 48
	ring.mesh = tm
	var m := Weapons.lit(color, 0.3, 3.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	car.get_parent().add_child(ring)
	ring.global_position = p + Vector3.UP * 0.4
	# Rauel's shockwave ring art (Oct 11) over the glow ring.
	VFX.ring(car.get_parent(), p, "sonic" if src == "sonic" else "heavy", radius * 2.3, 0.7)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.5, radius), 0.45)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(ring.queue_free)
	Weapons.play_at(car.get_parent(), p, "hand_slam", 2.0)


## Tyrone: the hammer comes down 5 in front, then a shockwave runs on ahead.
static func _hammer(car: RCCar) -> void:
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var at := car.global_position + fwd * 5.0
	var h := Node3D.new()
	var toy := SpecialModels.make("hammer", 10.5)
	if toy:
		# Head at the far (-Z) end of the model: put it where the box head was.
		toy.position = Vector3(0, 0, 10.5 * 0.5 - 1.3)
		h.add_child(toy)
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(4.0, 2.4, 2.4)
	head.mesh = hb
	head.material_override = Weapons.lit(Color(0.35, 0.36, 0.4), 0.3)
	var handle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.35
	cm.height = 9.0
	handle.mesh = cm
	handle.material_override = Weapons.lit(Color(0.5, 0.32, 0.18), 0.8)
	handle.position = Vector3(0, 0, 4.5)
	handle.rotation.x = PI * 0.5
	if toy == null:
		h.add_child(head)
		h.add_child(handle)
	else:
		head.free()
		handle.free()
	car.get_parent().add_child(h)
	h.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 9.0)
	var tw := h.create_tween()
	tw.tween_property(h, "global_transform", Transform3D(Basis.looking_at(fwd, Vector3.UP), at + Vector3.UP * 1.2), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Weapons.play_at(h.get_parent(), at, "hand_slam", 4.0)
		BattleFX.boom(h.get_parent(), at, 4.0, Color(0.9, 0.8, 0.6))
		VFX.ring(h.get_parent(), at, "hammer", 18.0, 0.8)
		for c in h.get_tree().get_nodes_in_group("battle_cars"):
			var o := c as Node3D
			if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
				continue
			var rel := o.global_position - at
			var along := rel.dot(fwd)
			var side := absf(rel.dot(fwd.cross(Vector3.UP)))
			if along > -3.0 and along < 24.0 and side < 3.5:
				BattleFX.hurt(o, 34.0 * (1.0 - maxf(along, 0.0) / 40.0), car, (fwd + Vector3.UP * 0.8) * 16.0, "hammer"))
	tw.tween_interval(0.6)
	tw.tween_callback(h.queue_free)


## Noah's giant landing: a ring of force round him (rig._on_landed).
static func landing_wave(car: RCCar) -> void:
	_ring_wave(car, NOAH_WAVE_RADIUS, NOAH_WAVE_DAMAGE, 16.0, Color(1.0, 0.55, 0.2), "not_today")


## Stun every enemy car within `radius` of `at` (flat distance, and not a
## whole floor away). Returns how many took it.
static func _stun_round(car: RCCar, at: Vector3, radius: float, kind: String, seconds: float) -> int:
	var n := 0
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as RCCar
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var rel := o.global_position - at
		if Vector2(rel.x, rel.z).length() > radius or absf(rel.y) > 6.0:
			continue
		if o.battle and bool(o.battle.call("stun", kind, seconds, car)):
			n += 1
	return n


## Olivia: an EMP ring out from her car; everyone it reaches crawls.
static func _emp(car: RCCar) -> void:
	var world := car.get_parent()
	var p := car.global_position
	VFX.ring(world, p, "electric", OLIVIA_RADIUS * 2.3, 0.7)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 64
	ring.mesh = tm
	var m := Weapons.lit(Color(0.45, 0.85, 1.0), 0.2, 5.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	world.add_child(ring)
	ring.global_position = p + Vector3.UP * 0.6
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.8, 1.0)
	l.light_energy = 8.0
	l.omni_range = OLIVIA_RADIUS
	world.add_child(l)
	l.global_position = p + Vector3.UP * 2.0
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(OLIVIA_RADIUS, 2.0, OLIVIA_RADIUS), 0.4)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.chain().tween_callback(func():
		ring.queue_free()
		l.queue_free())
	Weapons.play_at(world, p, "zap", 4.0)
	Weapons.play_at(world, p, "sonic_boom", 0.0)
	_stun_round(car, p, OLIVIA_RADIUS, "emp", OLIVIA_TIME)


## Casandra: the hand comes down just ahead of her, and its shockwave
## freezes everyone round her. The ring on the ground shows the reach for
## the half second before it lands.
static func _slap_down(car: RCCar) -> void:
	var world := car.get_parent()
	var flat := -car.global_basis.z
	flat.y = 0.0
	flat = flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD
	var at := car.global_position + flat * 4.0
	var mark := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = CASANDRA_RADIUS - 0.5
	cm.outer_radius = CASANDRA_RADIUS
	cm.rings = 64
	mark.mesh = cm
	var m := Weapons.lit(Color(0.85, 0.3, 1.0), 0.3, 2.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.6
	mark.material_override = m
	world.add_child(mark)
	mark.global_position = car.global_position + Vector3.UP * 0.15
	var hand_mat := Weapons.lit(Color(0.75, 0.45, 1.0, 0.8), 0.3, 1.5)
	var hand: Node3D = SpecialModels.make("hand", 10.0)
	if hand:
		hand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		SpecialModels.tint(hand, hand_mat)
		hand.rotation.y = atan2(-flat.x, -flat.z)   # fingers pointing the way she's driving
	else:
		var box := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(7, 1.4, 9)
		box.mesh = hm
		box.material_override = hand_mat
		hand = box
	world.add_child(hand)
	hand.global_position = at + Vector3.UP * 30.0
	var tw := hand.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(hand, "global_position", at + Vector3.UP * 0.8, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Weapons.play_at(hand.get_parent(), at, "hand_slam", 4.0)
		VFX.ring(hand.get_parent(), at, "neutral", CASANDRA_RADIUS * 2.3, 0.7)
		if is_instance_valid(car):
			# (Round her where she is now, so she can't drive out of her own reach.)
			_stun_round(car, car.global_position, CASANDRA_RADIUS, "freeze", CASANDRA_TIME))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		hand.queue_free()
		mark.queue_free())


## A stand-in spike (no model yet): a dark metal cone, point down.
static func spike_mesh(length: float, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = length * 0.12
	cm.bottom_radius = 0.0
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = Weapons.lit(Color(0.28, 0.29, 0.32), 0.35)
	(mi.material_override as StandardMaterial3D).metallic = 0.8
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Anthony: a volley of spikes shoots up, then rains down round him: one
## at each enemy within 20 m (where they are when it's fired; a red mark
## shows where it'll land, so they can get out of the way) and a scatter
## more. A spike that lands on a car does 20 damage and pins it.
static func _downtime(car: RCCar) -> void:
	var world := car.get_parent()
	var p := car.global_position
	var spots: Array[Vector3] = []
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var rel := o.global_position - p
		if Vector2(rel.x, rel.z).length() <= ANTHONY_RADIUS and absf(rel.y) < 6.0:
			spots.append(o.global_position)
	for i in 10:
		var a := randf() * TAU
		var r := sqrt(randf()) * ANTHONY_RADIUS
		spots.append(p + Vector3(cos(a) * r, 0.0, sin(a) * r))
	Weapons.play_at(world, p, "drone_launch", 2.0)
	var hit := {}
	for i in spots.size():
		var up := spike_mesh(1.8)
		up.rotation.x = PI   # (point up on the way out)
		world.add_child(up)
		up.global_position = p + Vector3.UP * 1.2
		var t := up.create_tween()
		t.tween_property(up, "global_position", p + Vector3(randf_range(-3, 3), 26.0 + i * 0.4, randf_range(-3, 3)), 0.45).set_ease(Tween.EASE_OUT)
		t.tween_callback(up.queue_free)
		_after(car, 0.25, func(): _spike_fall(car, spots[i], 0.9 + i * 0.04, hit))


static func _spike_fall(car: RCCar, spot: Vector3, delay: float, hit: Dictionary) -> void:
	var world := car.get_parent()
	var ground := spot
	var q := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 4.0, spot + Vector3.DOWN * 8.0)
	var ex: Array[RID] = []
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var g := car.get_world_3d().direct_space_state.intersect_ray(q)
	if not g.is_empty():
		ground = g.position
	var mark := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.8
	dm.bottom_radius = 1.8
	dm.height = 0.05
	mark.mesh = dm
	var mm := Weapons.lit(Color(1.0, 0.2, 0.1, 0.55), 0.3, 2.0)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material_override = mm
	world.add_child(mark)
	mark.global_position = ground + Vector3.UP * 0.06
	var s := spike_mesh(2.2)
	world.add_child(s)
	s.global_position = ground + Vector3.UP * 30.0
	var tw := s.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(s, "global_position", ground + Vector3.UP * 0.8, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		mark.queue_free()
		Weapons.play_at(world, ground, "wall_hit", -2.0)
		if not is_instance_valid(car):
			return
		for c in car.get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == car or hit.has(o) or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
				continue
			var rel := o.global_position - ground
			if Vector2(rel.x, rel.z).length() < 2.4 and absf(rel.y) < 3.0:
				hit[o] = true
				BattleFX.hurt(o, ANTHONY_DAMAGE, car, Vector3.ZERO, "spikes")
				if o.battle:
					o.battle.call("stun", "pin", ANTHONY_TIME, car))
	tw.tween_interval(1.2)
	tw.tween_callback(s.queue_free)


# ---------------------------------------------------------------- seekers
## Things that go after the nearest enemy: Tabitha's black heart (latches
## on and drains), Amelia's bee (honey trail; the second Y or arriving
## sets off the swarm), Samantha's hopper drone (hops, then boom). Guns
## can shoot the bee and the hopper down.
class Seeker:
	extends Node3D
	var owner_car: RCCar
	var kind := "heart"
	var target: Node3D
	var _age := 0.0
	var _vel := Vector3.ZERO
	var _hp := 12.0
	var _latched := 0.0
	var _hop_t := 0.0
	var _honey_t := 0.0
	var _model: Node3D

	func setup(c: RCCar, k: String, t: Node3D) -> void:
		owner_car = c
		kind = k
		target = t

	func _ready() -> void:
		add_to_group("battle_targets")
		_model = Node3D.new()
		add_child(_model)
		var toy := SpecialModels.make(kind, {"heart": 1.7, "bee": 2.2, "hopper": 2.6}[kind])
		if toy:
			_model.add_child(toy)
			if kind == "heart":
				var glow := OmniLight3D.new()
				glow.light_color = Color(0.8, 0.0, 0.2)
				glow.light_energy = 2.5
				glow.omni_range = 6.0
				add_child(glow)
			Weapons.play_at(get_parent(), global_position, "drone_launch", -4.0)
			return
		var col: Color = {"heart": Color(0.1, 0.0, 0.05), "bee": Color(1.0, 0.8, 0.1), "hopper": Color(0.3, 0.75, 0.25)}[kind]
		var body := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.6 if kind != "bee" else 0.9
		s.height = s.radius * 2.0
		body.mesh = s
		body.material_override = Weapons.lit(col, 0.3, 1.5 if kind == "heart" else 0.5)
		body.scale = Vector3(1, 0.9, 1.4) if kind != "heart" else Vector3(1.2, 1.0, 0.7)
		_model.add_child(body)
		if kind == "heart":
			var glow := OmniLight3D.new()
			glow.light_color = Color(0.8, 0.0, 0.2)
			glow.light_energy = 2.5
			glow.omni_range = 6.0
			add_child(glow)
		if kind == "bee":
			for sx: float in [-1.0, 1.0]:
				var w := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(1.4, 0.05, 0.6)
				w.mesh = bm
				w.material_override = Weapons.lit(Color(0.9, 0.95, 1.0, 0.6), 0.2)
				w.position = Vector3(sx * 0.9, 0.5, 0)
				_model.add_child(w)
			var stripe := MeshInstance3D.new()
			var st := CylinderMesh.new()
			st.top_radius = 0.92
			st.bottom_radius = 0.92
			st.height = 0.3
			stripe.mesh = st
			stripe.material_override = Weapons.lit(Color(0.05, 0.05, 0.05), 0.5)
			stripe.rotation.x = PI * 0.5
			_model.add_child(stripe)
		if kind == "hopper":
			for sx: float in [-1.0, 1.0]:
				var leg := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(0.12, 0.12, 1.4)
				leg.mesh = lm
				leg.material_override = Weapons.lit(Color(0.2, 0.5, 0.2), 0.5)
				leg.position = Vector3(sx * 0.5, 0.2, 0.5)
				leg.rotation.x = 0.6
				_model.add_child(leg)
		Weapons.play_at(get_parent(), global_position, "drone_launch", -4.0)

	func battle_hit(dmg: float, _by: Node) -> void:
		if kind == "heart":
			return
		_hp -= dmg
		if _hp <= 0.0:
			BattleFX.boom(get_parent(), global_position, 2.0)
			queue_free()

	func second_press() -> void:
		if kind == "bee":
			_swarm()

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age > (8.0 if kind != "heart" else 7.0) and _latched <= 0.0:
			if kind == "bee":
				_swarm()
			else:
				BattleFX.boom(get_parent(), global_position, 2.0)
				queue_free()
			return
		if target == null or not is_instance_valid(target) or not BattleFX.is_alive(target):
			target = BattleFX.nearest_enemy(owner_car, 160.0) if is_instance_valid(owner_car) else null
		# (Guns can hit the bee and the hopper.)
		if kind != "heart":
			for c in get_tree().get_nodes_in_group("battle_cars"):
				pass
		if kind == "heart" and _latched > 0.0:
			_latched -= delta
			if is_instance_valid(target):
				global_position = target.global_position + Vector3.UP * 1.6
				var drained := 4.5 * delta
				BattleFX.hurt(target, drained, owner_car, Vector3.ZERO, "heart")
				if is_instance_valid(owner_car) and owner_car.battle:
					owner_car.battle.call("heal", drained)
			_model.scale = Vector3.ONE * (1.0 + 0.15 * sin(_age * 12.0))
			if _latched <= 0.0:
				BattleFX.blast(get_tree(), global_position, 4.0, 10.0, 6.0, owner_car, "heart", true)
				queue_free()
			return
		if target == null:
			global_position += _vel * delta
			return
		var to := target.global_position + Vector3.UP * 0.8 - global_position
		if kind != "hopper" and Vector2(_vel.x, _vel.z).length() > 1.0:
			_model.rotation.y = atan2(-_vel.x, -_vel.z)
		match kind:
			"heart":
				_vel = _vel.lerp(to.normalized() * 34.0, 1.0 - exp(-3.0 * delta))
				global_position += _vel * delta
				if to.length() < 1.8:
					_latched = 4.0
					Weapons.play_at(get_parent(), global_position, "chomp", 0.0)
			"bee":
				_vel = _vel.lerp(to.normalized() * 22.0, 1.0 - exp(-2.0 * delta))
				global_position += _vel * delta
				_model.position.y = sin(_age * 9.0) * 0.2
				_honey_t -= delta
				if _honey_t <= 0.0:
					_honey_t = 0.35
					var hp := Honey.new()
					hp.owner_car = owner_car
					get_parent().add_child(hp)
					hp.global_position = global_position + Vector3.DOWN * 2.0
				if to.length() < 2.2:
					_swarm()
			"hopper":
				_hop_t -= delta
				_vel.y -= 30.0 * delta
				global_position += _vel * delta
				var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 0.6)
				var ex: Array[RID] = []
				for c in get_tree().get_nodes_in_group("battle_cars"):
					ex.append((c as CollisionObject3D).get_rid())
				q.exclude = ex
				var hit := get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty() and _vel.y < 0.0:
					global_position.y = (hit.position as Vector3).y
					_vel = Vector3.ZERO
					if _hop_t <= 0.0:
						# Another erratic hop toward them.
						var flat := Vector3(to.x, 0, to.z)
						var dir := flat.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
						_vel = dir * minf(flat.length() * 1.6, 18.0) + Vector3.UP * 9.0
						_hop_t = 0.45
						look_at(global_position + dir, Vector3.UP)
				if to.length() < 2.2:
					BattleFX.blast(get_tree(), global_position, 5.0, 26.0, 14.0, owner_car, "hopper", true)
					queue_free()

	func _swarm() -> void:
		BattleFX.blast(get_tree(), global_position, 8.0, 26.0, 12.0, owner_car, "bee", true)
		for i in 10:
			var p := Weapons.puffs(Color(1.0, 0.8, 0.1), 4, 0.6, 0.2)
			p.one_shot = true
			p.explosiveness = 1.0
			p.spread = 180.0
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 12.0
			get_parent().add_child(p)
			p.global_position = global_position
			p.emitting = true
			get_tree().create_timer(1.0).timeout.connect(p.queue_free)
		queue_free()


## A blob of honey on the ground: slows anyone (else) who drives through.
class Honey:
	extends Node3D
	var owner_car: Node3D
	var _age := 0.0

	func _ready() -> void:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.5, global_position + Vector3.DOWN * 6.0)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position = hit.position
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.6
		c.bottom_radius = 1.8
		c.height = 0.06
		m.mesh = c
		var mat := Weapons.lit(Color(0.95, 0.65, 0.1, 0.8), 0.1, 0.4)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.position.y = 0.04
		add_child(m)

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age > 9.0:
			queue_free()
			return
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var car := c as RCCar
			if car == owner_car:
				continue
			if car.global_position.distance_to(global_position) < 2.0:
				car.speed *= exp(-2.5 * delta)
				car.velocity *= exp(-2.5 * delta)


## Vincenzo's turret: shoots rounds at whoever's nearest and in sight for
## a while. Shoot it (30 health) to get rid of it early.
class Turret:
	extends StaticBody3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _hp := 30.0
	var _head: Node3D

	func _ready() -> void:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.9
		sh.height = 1.6
		cs.shape = sh
		cs.position.y = 0.8
		add_child(cs)
		var toy_base := SpecialModels.make("turret_base", 2.6)
		var toy_head := SpecialModels.make("turret_head", 2.6)
		if toy_base and toy_head:
			add_child(toy_base)
			_head = Node3D.new()
			_head.position.y = SpecialModels.height(toy_base) * 0.8
			add_child(_head)
			_head.add_child(toy_head)
			_settle()
			return
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.6
		bm.bottom_radius = 0.9
		bm.height = 1.2
		base.mesh = bm
		base.material_override = Weapons.lit(Color(0.3, 0.32, 0.35), 0.4)
		base.position.y = 0.6
		add_child(base)
		_head = Node3D.new()
		_head.position.y = 1.4
		add_child(_head)
		var hm := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(1.0, 0.6, 1.4)
		hm.mesh = hb
		hm.material_override = Weapons.lit(Color(0.85, 0.25, 0.2), 0.4)
		_head.add_child(hm)
		var barrel := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.18, 0.18, 1.4)
		barrel.mesh = cm
		barrel.material_override = Weapons.lit(Color(0.15, 0.15, 0.15), 0.4)
		barrel.position = Vector3(0, 0, -1.0)
		_head.add_child(barrel)
		_settle()

	func _settle() -> void:
		# Settle on the ground.
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 5.0)
		var ex: Array[RID] = [get_rid()]
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position = hit.position

	func battle_hit(dmg: float, by: Node) -> void:
		if by == owner_car:
			return
		_hp -= dmg
		if _hp <= 0.0:
			BattleFX.boom(get_parent(), global_position + Vector3.UP, 3.0)
			queue_free()

	func _physics_process(delta: float) -> void:
		_age += delta
		# (Oct 8: 7 seconds, rounds a quarter of a car gun's.)
		if _age > 7.0 or not is_instance_valid(owner_car):
			BattleFX.boom(get_parent(), global_position + Vector3.UP, 2.0)
			queue_free()
			return
		_t -= delta
		var best: Node3D = null
		var bd := 55.0
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as Node3D
			if o == owner_car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
				continue
			var d := o.global_position.distance_to(global_position)
			if d < bd:
				var q := PhysicsRayQueryParameters3D.create(_head.global_position, o.global_position + Vector3.UP * 0.6)
				var ex: Array[RID] = [get_rid(), (o as CollisionObject3D).get_rid()]
				q.exclude = ex
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					bd = d
					best = o
		if best:
			var aim: Vector3 = best.global_position + Vector3.UP * 0.6 + (best.get("velocity") as Vector3) * 0.15
			_head.look_at(aim, Vector3.UP)
			if _t <= 0.0:
				_t = 0.14
				var dir := (aim - _head.global_position).normalized()
				var shot := BattleShot.fire(owner_car, "gun", _head.global_position + dir * 1.6, dir, 120.0)
				shot.damage *= 0.25


## Olivia's tornado: drifts after the nearest enemy, lifts and flings cars
## it catches, a little damage while they're in it. A car is thrown at
## most once a second and a half, so it can't juggle you forever.
class Tornado:
	extends Node3D
	var owner_car: RCCar
	var target: Node3D
	var _age := 0.0
	var _thrown := {}
	var _spin: Node3D

	func _ready() -> void:
		_spin = Node3D.new()
		add_child(_spin)
		var wind := Weapons.lit(Color(0.78, 0.8, 0.84, 0.55), 0.8, 0.3)
		wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wind.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 5:
			# kamionero's whirlwind rings, wider and faster toward the top.
			var w := SpecialModels.make("whirl", 2.6 + i * 1.5)
			if w == null:
				break
			SpecialModels.tint(w, wind)
			w.position.y = 0.2 + i * 1.7
			w.rotation = Vector3(PI, i * 1.3, 0.0)   # each ring flipped to widen upward, like the funnel
			w.position.y += 0.44 * (2.6 + i * 1.5) * 0.5
			w.set_meta("spin", 6.0 + i * 2.5)
			_spin.add_child(w)
		if _spin.get_child_count() > 0:
			_dust()
			return
		for i in 6:
			var r := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.6 + i * 0.55
			tm.outer_radius = 0.9 + i * 0.6
			r.mesh = tm
			var m := Weapons.lit(Color(0.75, 0.78, 0.8, 0.4), 0.8, 0.3)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			r.material_override = m
			r.position.y = 0.6 + i * 1.6
			_spin.add_child(r)
		_dust()

	func _dust() -> void:
		var dust := Weapons.puffs(Color(0.6, 0.58, 0.55), 30, 1.2, 0.6)
		dust.direction = Vector3.UP
		dust.spread = 30.0
		dust.initial_velocity_min = 4.0
		dust.initial_velocity_max = 9.0
		add_child(dust)
		dust.emitting = true
		Weapons.play_at(get_parent(), global_position, "hiss", 4.0)

	func _physics_process(delta: float) -> void:
		_age += delta
		_spin.rotation.y += 8.0 * delta
		for w in _spin.get_children():
			if w.has_meta("spin"):
				(w as Node3D).rotation.y += float(w.get_meta("spin")) * delta
		if _age > 6.5:
			queue_free()
			return
		if target == null or not is_instance_valid(target) or not BattleFX.is_alive(target):
			target = BattleFX.nearest_enemy(owner_car, 150.0) if is_instance_valid(owner_car) else null
		if target:
			var to := target.global_position - global_position
			to.y = 0.0
			global_position += to.normalized() * minf(15.0 * delta, to.length())
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 4.0, global_position + Vector3.DOWN * 8.0)
		var ex: Array[RID] = []
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position.y = (hit.position as Vector3).y
		var now := Time.get_ticks_msec()
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var car := c as RCCar
			if car == owner_car or not BattleFX.is_alive(car) or not BattleFX.is_enemy(owner_car, car):
				continue
			var rel := car.global_position - global_position
			if Vector2(rel.x, rel.z).length() > 4.5:
				continue
			BattleFX.hurt(car, 6.0 * delta, owner_car, Vector3.ZERO, "tornado")
			if int(_thrown.get(car, 0)) < now:
				_thrown[car] = now + 1500
				var out := Vector3(rel.x, 0, rel.z).normalized().rotated(Vector3.UP, 1.2)
				BattleFX.hurt(car, 8.0, owner_car, out * 14.0 + Vector3.UP * 16.0, "tornado")
