class_name Weapons
extends RefCounted
## Items you pick up from item boxes, and what happens when you use them.
##   dart    — Foam Dart: fires straight ahead, spins out the car it hits.
##   balloon — Water Balloon: lobbed forward; bursts into a slippery puddle,
##             or soaks a car directly (spin out).
##   shield  — Bubble Shield: blocks the next hit, for a while.
##   magnet  — Magnet: locks on to the car ahead and tows you to it, then
##             lets go with a slingshot and steals some of its boost.
##             Fired backward it repels the car behind you instead.
## Hold down (aim_back) when using a dart, balloon or magnet to use it
## behind you: the dart flies backward, the balloon drops right behind.
##   surge   — Battery Surge: a fresh battery. Faster than boost for a few
##             seconds, full meter, and any car you touch gets zapped.
##   sus     — Track-Sus: invincibility. A fedora, a red-then-gold glow,
##             perfect handling and huge top speed for 5 s; nearby cars get
##             pulled in and knocked out (+1 s each). The fuller your boost
##             meter, the stronger the pull (RCCar.start_track_sus).
##   drone   — Drone Attack: a drone flies to the leader and knocks them into
##             a spin; the fuller your boost meter, the longer (DroneAttack).
## Who gets what depends on your place: the further back, the better.

const NAMES := {"dart": "FOAM DART", "balloon": "WATER BALLOON", "shield": "SHIELD",
		"magnet": "MAGNET", "surge": "BATTERY SURGE", "drone": "DRONE ATTACK", "sus": "TRACK-SUS"}
const COLORS := {"dart": Color(1.0, 0.55, 0.15), "balloon": Color(0.3, 0.65, 1.0), "shield": Color(0.45, 1.0, 0.85),
		"magnet": Color(1.0, 0.25, 0.3), "surge": Color(0.55, 0.8, 1.0), "drone": Color(1.0, 0.45, 0.2), "sus": Color(1.0, 0.78, 0.2)}


## Pick an item for a car in `place` (1 = leading) out of `total` cars.
static func roll(place: int, total: int) -> String:
	var back := 0.0 if total <= 1 else float(place - 1) / float(total - 1)   # 0 = leader, 1 = last
	var weights := {
		"shield": lerpf(0.5, 0.08, back),
		"dart": lerpf(0.45, 0.3, back),
		"balloon": lerpf(0.05, 0.3, back),
		"magnet": lerpf(0.0, 0.2, back),   # catch-up items: never for the leader
		"surge": lerpf(0.0, 0.16, back),
		"drone": 0.0 if back < 0.3 else lerpf(0.0, 0.12, back),   # for the back of the pack
		"sus": 0.0 if back < 0.45 else lerpf(0.0, 0.09, back),    # rare, way back only
	}
	var sum := 0.0
	for k in weights:
		sum += weights[k]
	var pick := randf() * sum
	for k in weights:
		pick -= weights[k]
		if pick <= 0.0:
			return k
	return "dart"


## Use the car's item.
static func use(car: RCCar) -> void:
	var item := car.item
	if item == "":
		return
	var back := car.aiming_back()
	car.set_item("")
	car.item_used.emit(item + ("_back" if back else ""))
	var world := car.get_parent()
	match item:
		"dart":
			var dart := FoamDart.new()
			world.add_child(dart)
			dart.launch(car, back)
			play_at(world, car.global_position, "dart_fire", -2.0)
		"balloon":
			var balloon := WaterBalloon.new()
			world.add_child(balloon)
			balloon.launch(car, back)
			play_at(world, car.global_position, "balloon_throw", -2.0)
		"shield":
			car.raise_shield()
		"magnet":
			if back:
				var t := magnet_target(car, true)
				car.repel(t)
			else:
				car.start_tow(magnet_target(car))
		"surge":
			car.start_surge()
		"sus":
			car.start_track_sus()
		"drone":
			var drone := DroneAttack.new()
			world.add_child(drone)
			drone.launch(car)
			play_at(world, car.global_position, "drone_launch", -1.0)


## Can this car use its item right now? (A magnet needs someone to grab.)
static func can_use(car: RCCar) -> bool:
	if car.item == "magnet":
		if car.in_cannon_flight():
			return false
		return magnet_target(car, car.aiming_back()) != null
	if car.item == "drone":
		return DroneAttack.pick_target(car) != null
	return car.item != ""


## The car a Magnet would grab: the nearest car in front of you (within
## reach, roughly straight ahead, about the same height, in plain sight).
static func magnet_target(car: RCCar, behind := false) -> RCCar:
	var fwd := car.global_basis.z if behind else -car.global_basis.z
	var up := car.global_basis.y
	var best: RCCar = null
	var best_d := car.magnet_reach
	for c in cars(car.get_tree()):
		var other := c as RCCar
		if other == car or other.is_spinning() or other.in_cannon_flight():
			continue
		var rel := other.global_position - car.global_position
		var d := rel.length()
		if d < 6.0 or d > best_d:
			continue
		if rel.normalized().dot(fwd) < 0.8 or absf(rel.dot(up)) > 4.0:
			continue
		if not clear_view(car, other):
			continue
		best = other
		best_d = d
	return best


## True if nothing solid is between two cars.
static func clear_view(a: RCCar, b: RCCar) -> bool:
	var from := a.global_position + a.global_basis.y * 0.6
	var to := b.global_position + b.global_basis.y * 0.6
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [a.get_rid(), b.get_rid()]
	return a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Every car in the scene (player and AI).
static func cars(tree: SceneTree) -> Array[Node]:
	return tree.get_nodes_in_group("cars")


## A one-shot sound at a spot in the world.
static func play_at(parent: Node, pos: Vector3, sound: String, db := 0.0) -> void:
	var path := "res://assets/sfx/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.bus = "SFX"
	p.volume_db = db
	p.unit_size = 25.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


static func flat_material(color: Color, alpha := 1.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = 0.45
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## The player's current lap (1 if there's no race running): track hazards
## use it to get wilder each lap.
static func race_lap(tree: SceneTree) -> int:
	var rm := tree.get_first_node_in_group("race_manager")
	if rm == null:
		return 1
	return maxi(int(rm.get("lap")), 1)


## A plain glowing/unshaded or lit material.
static func lit(color: Color, rough := 0.8, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## Puff particles (dust, steam, smoke): a soft sphere that grows and fades.
static func puffs(color: Color, amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 8
	s.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.material = m
	p.mesh = s
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.85))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = grow
	return p
