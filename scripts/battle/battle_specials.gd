class_name BattleSpecials
extends RefCounted
## The twelve drivers' specials (Rauel's Battlesville doc), Y at a full
## meter. Each has a tell you can see coming and a way out:
##   Anthony   SEISMIC SLAM   radial shockwave round the car
##   Samantha  HOPPER DRONE   a grasshopper hops to the nearest enemy, boom
##   Tyrone    HAMMER DROP    a giant hammer in front: a line shockwave
##   Tabitha   BLACK HEART    homing heart latches on, drains, heals her
##   Casandra  PSYCHIC SLAM   a marker on the nearest enemy, then a hand
##   Vincenzo  AUTO-TURRET    a turret that shoots at whoever's near
##   Chase     ROCKET SPREAD  a wide volley of unguided rockets
##   Amelia    HONEY BEE      a bee trails honey and homes; Y again: swarm
##   Wilson    GHOST MISSILE  homes through walls
##   Noah      CANNON SHELL   a huge straight shell, big knockback
##   Snakes    SONIC PULSE    a wider radial wave
##   Olivia    TORNADO        a moving tornado that lifts and throws
## Numbers are first-playtest guesses (the doc leaves them for testing).

const NAMES := {
	"anthony": "SEISMIC SLAM", "samantha": "HOPPER DRONE", "tyrone": "HAMMER DROP",
	"tabitha": "BLACK HEART", "casandra": "PSYCHIC SLAM", "vincenzo": "AUTO-TURRET",
	"chase": "ROCKET SPREAD", "amelia": "HONEY BEE", "wilson": "GHOST MISSILE",
	"noah": "CANNON SHELL", "snakes": "SONIC PULSE", "olivia": "TORNADO",
}


static func name_of(driver_id: String) -> String:
	return NAMES.get(driver_id, "CANNON SHELL")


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
			car.velocity.y = maxf(car.velocity.y, 6.0)
			_after(car, 0.35, func(): _ring_wave(car, 14.0, 28.0, 18.0, Color(0.95, 0.6, 0.25), "seismic"))
		"snakes":
			_ring_wave(car, 18.0, 20.0, 22.0, Color(0.7, 0.35, 1.0), "sonic")
		"tyrone":
			_hammer(car)
		"tabitha":
			var h := Seeker.new()
			h.setup(car, "heart", BattleFX.nearest_enemy(car, 140.0))
			world.add_child(h)
			h.global_position = p + up * 1.5 + fwd * 1.5
		"casandra":
			_psychic(car)
		"vincenzo":
			var t := Turret.new()
			t.owner_car = car
			world.add_child(t)
			t.global_position = p - fwd * 3.0
		"chase":
			for k in 7:
				var a := deg_to_rad(-21.0 + k * 7.0)
				BattleShot.fire(car, "rocket", p + up * 0.9 + fwd * 1.8, fwd.rotated(up, a) + Vector3.UP * 0.03, 64.0 + car.velocity.length())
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
			BattleShot.fire(car, "shell", p + up * 1.0 + fwd * 2.0, fwd, 82.0 + car.velocity.length())
			car.velocity -= fwd * 8.0   # (the recoil)
		"samantha":
			var d := Seeker.new()
			d.setup(car, "hopper", BattleFX.nearest_enemy(car, 150.0))
			world.add_child(d)
			d.global_position = p + fwd * 2.0 + up * 0.5
		"olivia":
			var tw := Tornado.new()
			tw.owner_car = car
			tw.target = BattleFX.nearest_enemy(car, 150.0)
			world.add_child(tw)
			tw.global_position = p + fwd * 6.0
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


## Casandra: a marker locks onto the nearest enemy, then a hand slams down.
static func _psychic(car: RCCar) -> void:
	var target := BattleFX.nearest_enemy(car, 100.0)
	var at := target.global_position if target else car.global_position - car.global_basis.z * 20.0
	var mark := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 6.0
	cm.bottom_radius = 6.0
	cm.height = 0.1
	mark.mesh = cm
	var m := Weapons.lit(Color(0.85, 0.3, 1.0), 0.3, 2.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.45
	mark.material_override = m
	car.get_parent().add_child(mark)
	mark.global_position = at + Vector3.UP * 0.1
	var hand_mat := Weapons.lit(Color(0.75, 0.45, 1.0, 0.8), 0.3, 1.5)
	var hand: Node3D = SpecialModels.make("hand", 10.0)
	if hand:
		hand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		SpecialModels.tint(hand, hand_mat)
		var flat := -car.global_basis.z
		hand.rotation.y = atan2(-flat.x, -flat.z)   # fingers pointing the way she's driving
	else:
		var box := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(7, 1.4, 9)
		box.mesh = hm
		box.material_override = hand_mat
		hand = box
	car.get_parent().add_child(hand)
	hand.global_position = at + Vector3.UP * 30.0
	var tw := hand.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(hand, "global_position", at + Vector3.UP * 0.8, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Weapons.play_at(hand.get_parent(), at, "hand_slam", 4.0)
		for c in hand.get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
				continue
			if Vector2(o.global_position.x - at.x, o.global_position.z - at.z).length() < 6.0:
				if BattleFX.hurt(o, 32.0, car, Vector3.ZERO, "psychic"):
					o.hold(1.0))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		hand.queue_free()
		mark.queue_free())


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
