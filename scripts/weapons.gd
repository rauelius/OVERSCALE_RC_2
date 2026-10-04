class_name Weapons
extends RefCounted
## Items you pick up from item boxes, and what happens when you use them.
##   dart    — Foam Dart: fires straight ahead, spins out the car it hits.
##   balloon — Water Balloon: lobbed forward; bursts into a slippery puddle,
##             or soaks a car directly (spin out).
##   shield  — Bubble Shield: blocks the next hit, for a while.
## Who gets what depends on your place: the further back, the better.

const NAMES := {"dart": "FOAM DART", "balloon": "WATER BALLOON", "shield": "SHIELD"}
const COLORS := {"dart": Color(1.0, 0.55, 0.15), "balloon": Color(0.3, 0.65, 1.0), "shield": Color(0.45, 1.0, 0.85)}


## Pick an item for a car in `place` (1 = leading) out of `total` cars.
static func roll(place: int, total: int) -> String:
	var back := 0.0 if total <= 1 else float(place - 1) / float(total - 1)   # 0 = leader, 1 = last
	var weights := {
		"shield": lerpf(0.5, 0.1, back),
		"dart": lerpf(0.45, 0.45, back),
		"balloon": lerpf(0.05, 0.45, back),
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
	car.set_item("")
	var world := car.get_parent()
	match item:
		"dart":
			var dart := FoamDart.new()
			world.add_child(dart)
			dart.launch(car)
			play_at(world, car.global_position, "dart_fire", -2.0)
		"balloon":
			var balloon := WaterBalloon.new()
			world.add_child(balloon)
			balloon.launch(car)
			play_at(world, car.global_position, "balloon_throw", -2.0)
		"shield":
			car.raise_shield()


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
