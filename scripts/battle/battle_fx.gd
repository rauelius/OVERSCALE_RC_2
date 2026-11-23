class_name BattleFX
extends RefCounted
## Battlesville's shared bits: damage (with splash and knockback) and the
## look of explosions, so every weapon and special hits the same way.

## Damage `amount` to `car` from `owner_car` (knockback along `push`).
## Returns true if it landed.
static func hurt(car: Node, amount: float, owner_car: Node, push := Vector3.ZERO, source := "") -> bool:
	if car == null or not is_instance_valid(car):
		return false
	var rig: Node = car.get("battle")
	if rig == null:
		return false
	return bool(rig.call("take_damage", amount, owner_car, push, source))


## An explosion at `pos`: everyone within `radius` takes up to `amount`
## (less further out) and is thrown away from it. The owner too if close
## (but half).
static func blast(tree: SceneTree, pos: Vector3, radius: float, amount: float, knock: float, owner_car: Node, source := "", owner_safe := false) -> void:
	for c in tree.get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		var d := car.global_position.distance_to(pos)
		if d > radius:
			continue
		if car == owner_car and owner_safe:
			continue
		var k := 1.0 - d / radius * 0.6
		var away := (car.global_position - pos)
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.ZERO
		var push := (away + Vector3.UP * 0.6) * knock * k
		hurt(car, amount * k * (0.5 if car == owner_car else 1.0), owner_car, push, source)
	blast_props(tree, pos, radius, amount, owner_car)
	boom(tree.current_scene if tree.current_scene else tree.root, pos, radius)


## Breakable things in the blast (group battle_props, the Connecticut
## Tour's: carts, boxes, skylights, supports...): each takes the blast's
## damage, less further out (battle_blast(amount, by)).
static func blast_props(tree: SceneTree, pos: Vector3, radius: float, amount: float, owner_car: Node) -> void:
	for p in tree.get_nodes_in_group("battle_props"):
		var n := p as Node3D
		if n == null or not n.has_method("battle_blast"):
			continue
		var d := n.global_position.distance_to(pos) - float(n.get_meta("radius", 1.0))
		if d > radius:
			continue
		n.call("battle_blast", amount * (1.0 - clampf(d / radius, 0.0, 1.0) * 0.6), owner_car)


## The look and sound of an explosion.
static func boom(parent: Node, pos: Vector3, size: float, color := Color(1.0, 0.55, 0.15)) -> void:
	# Rauel's explosion flipbook and star flash (Oct 11) at the heart of it.
	VFX.explosion(parent, pos, size)
	var p := Weapons.puffs(color, 30, 0.6, maxf(size * 0.12, 0.6))
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = size * 0.6
	p.initial_velocity_max = size * 1.4
	p.gravity = Vector3(0, -6, 0)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var smoke := Weapons.puffs(Color(0.25, 0.24, 0.24), 18, 1.4, maxf(size * 0.18, 0.8))
	smoke.one_shot = true
	smoke.explosiveness = 0.8
	smoke.spread = 180.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 4.0
	smoke.gravity = Vector3(0, 2, 0)
	parent.add_child(smoke)
	smoke.global_position = pos
	smoke.emitting = true
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 6.0
	l.omni_range = size * 2.0
	parent.add_child(l)
	l.global_position = pos + Vector3.UP
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	# (Nov 23, Q25) The nodes' own methods, not a lambda holding them: a
	# lambda kept the nodes after a scene change freed them ("Lambda capture
	# ... was freed" in the log); a method's hookup goes with its node.
	var gone := parent.get_tree().create_timer(2.0)
	gone.timeout.connect(p.queue_free)
	gone.timeout.connect(smoke.queue_free)
	# Rauel's explosions (Oct 15), sized by the blast: a pop (rockets,
	# props), a bang (missiles, mines, wrecks) or a boom with a rolling tail
	# (set pieces); a random take of each.
	if size < 4.0:
		Weapons.play_at(parent, pos, take("bv_explosion_small", 3), -4.0)
	elif size < 7.0:
		Weapons.play_at(parent, pos, take("bv_explosion_medium", 3), -1.0)
	else:
		Weapons.play_at(parent, pos, take("bv_explosion_big", 3), 2.0)
		var now := Time.get_ticks_msec()
		if now - _tail_ms > 600:   # (a chain of big booms shares one tail)
			_tail_ms = now
			Weapons.play_at(parent, pos, take("bv_explosion_tail", 2), -2.0)


static var _tail_ms := -100000


## One of a sound's `takes` at random: `sound`, `sound_2`, `sound_3`...
static func take(sound: String, takes: int) -> String:
	var k := randi() % takes
	return sound if k == 0 else "%s_%d" % [sound, k + 1]


## The nearest living enemy of `car` within `reach` (optionally in front).
static func nearest_enemy(car: Node3D, reach := 200.0, front_dot := -2.0) -> Node3D:
	var best: Node3D = null
	var bd := reach
	var fwd := -car.global_basis.z
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not is_alive(o) or not is_enemy(car, o):
			continue
		var to := o.global_position - car.global_position
		var d := to.length()
		if d < bd and (front_dot < -1.0 or to.normalized().dot(fwd) > front_dot):
			bd = d
			best = o
	return best


static func is_alive(car: Node) -> bool:
	var rig: Node = car.get("battle")
	return rig != null and not bool(rig.get("wrecked"))


static func is_enemy(a: Node, b: Node) -> bool:
	var ra: Node = a.get("battle")
	var rb: Node = b.get("battle")
	if ra == null or rb == null:
		return true
	var ta := int(ra.get("team"))
	return ta < 0 or ta != int(rb.get("team"))
