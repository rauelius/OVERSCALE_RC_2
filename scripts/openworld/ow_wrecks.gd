extends Node3D
## Breakable buildings for an open-world town (Oct 14, 2026; Rauel: "the
## buildings ... don't take any damage whatsoever from me hitting them").
## A town's blocks stay plain boxes (one draw per cell of the town, one box
## shape each: cheap). When the player's car hits one hard, that block is
## swapped on the spot for a breakable building of the same size and colour
## (destruction/fracture_structure.gd, from Constructive Destruction's
## engine), which takes the hit. A full-speed hit knocks a hole in a wall;
## a second or third brings it down. Smaller knocks add up.
## Made by OWTown when the town joins the world; implements the callbacks
## the structures make (material, spawn_dust, play_sound, structure_changed).

const StructureScript := preload("res://scripts/openworld/destruction/fracture_structure.gd")
const BURY := 1.5                ## each block's bottom is this far underground (build_town.gd)
const ENERGY_K := 6.0            ## a hit's energy = this x closing speed squared
const RADIUS := 1.7              ## sections within this of the hit share it

var car: RCCar
var town: Node3D
var structures: Array = []
var broken := 0                  ## buildings brought down
var hits := 0                    ## hits that reached a building
var last_broke := 0              ## sections the last hit broke
var swap_ms := 0.0               ## the slowest swap so far (for the tests)
var _mats := {}
var _tick := 0


func setup(world: Node, t: Node3D) -> void:
	town = t
	car = world.get("car") as RCCar
	if car:
		car.wall_hit.connect(_on_wall_hit)


func _exit_tree() -> void:
	if car and is_instance_valid(car) and car.wall_hit.is_connected(_on_wall_hit):
		car.wall_hit.disconnect(_on_wall_hit)


func _on_wall_hit(closing: float) -> void:
	for i in car.get_slide_collision_count():
		var col := car.get_slide_collision(i)
		var n := col.get_normal()
		if absf(n.y) > 0.6:
			continue
		var s := _structure_for(col)
		if s:
			hit(s, col.get_position(), closing, -n)
			return


## The building the car's touching in `col` (swapping the block for one if
## it's still a plain block); null if it isn't one of this town's.
func _structure_for(col: KinematicCollision3D) -> Node3D:
	var o := col.get_collider()
	if o is RigidBody3D and (o as Node).has_meta("fracture_chunk"):
		var s: Node3D = o.get("structure")
		return s if s and is_instance_valid(s) and s.get_parent() == self else null
	if o is StaticBody3D and (o as Node).has_meta("ow_blocks") and town.is_ancestor_of(o):
		var body := o as StaticBody3D
		var cs := body.shape_owner_get_owner(body.shape_find_owner(col.get_collider_shape_index())) as CollisionShape3D
		if cs:
			return swap(cs)
	return null


## The car hit building `s` at `point` (world), closing at `closing`.
func hit(s: Node3D, point: Vector3, closing: float, dir: Vector3) -> int:
	hits += 1
	var n := int(s.call("apply_energy", point, ENERGY_K * closing * closing, dir, RADIUS))
	print_verbose("OWWrecks: hit at %.1f broke %d" % [closing, n])
	last_broke = n
	return n


## Swaps the plain block with box shape `cs` for a breakable building.
func swap(cs: CollisionShape3D) -> Node3D:
	if cs.disabled:
		return null
	var t0 := Time.get_ticks_usec()
	var body := cs.get_parent()
	var blocks := town.get_node_or_null(NodePath("Blocks" + String(body.name).trim_prefix("Solid"))) as MultiMeshInstance3D
	if blocks == null or blocks.multimesh == null:
		return null
	var k := String(cs.name).trim_prefix("B").to_int()
	var data: PackedFloat32Array = blocks.get("data")
	var o := k * 16
	if o + 15 >= data.size():
		return null
	var b := Basis(Vector3(data[o], data[o + 4], data[o + 8]), Vector3(data[o + 1], data[o + 5], data[o + 9]), Vector3(data[o + 2], data[o + 6], data[o + 10]))
	var origin := Vector3(data[o + 3], data[o + 7], data[o + 11])
	var size := b.get_scale()
	# The block goes (drawn at no size; its shape off).
	blocks.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), origin))
	cs.set_deferred("disabled", true)
	# The building: on the block's footprint, its foot half a unit underground.
	var s: Node3D = StructureScript.new()
	s.set("game", self)
	s.set("colour", Color(data[o + 12], data[o + 13], data[o + 14]))
	var bottom := origin.y - size.y * 0.5 + BURY - 0.5
	s.transform = Transform3D(b.orthonormalized(), Vector3(origin.x, bottom, origin.z))
	add_child(s)
	s.call("build", Vector3(size.x, size.y - (BURY - 0.5), size.z))
	structures.append(s)
	swap_ms = maxf(swap_ms, (Time.get_ticks_usec() - t0) / 1000.0)
	return s


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _tick % 30 != 0 or structures.is_empty():
		return
	# Buildings that have fallen and sunk away are gone for good (until the
	# town's loaded again).
	for s: Node3D in structures.duplicate():
		if bool(s.call("finished")):
			structures.erase(s)
			s.queue_free()


# --- Callbacks from the structures ----------------------------------------

func material(kind: String, colour: Color) -> Material:
	var key := "%s %s" % [kind, colour.to_html(false) if kind == "brick" else ""]
	if not _mats.has(key):
		match kind:
			"glass":
				var m := Weapons.lit(Color(0.12, 0.15, 0.2), 0.15)
				m.metallic = 0.4
				_mats[key] = m
			"concrete":
				_mats[key] = Weapons.lit(Color(0.56, 0.56, 0.54), 0.95)
			_:
				_mats[key] = Weapons.lit(colour, 0.9)
	return _mats[key]


func spawn_dust(point: Vector3, intensity: float) -> void:
	var fx := Weapons.puffs(Color(0.62, 0.58, 0.52, 0.8), int(10.0 * intensity) + 4, 1.4, 0.5 + 0.3 * intensity)
	fx.one_shot = true
	fx.explosiveness = 0.85
	fx.direction = Vector3.UP
	fx.spread = 70.0
	fx.initial_velocity_min = 1.0
	fx.initial_velocity_max = 3.0 + intensity * 2.0
	fx.gravity = Vector3(0, -2, 0)
	add_child(fx)
	fx.global_position = point
	fx.emitting = true
	get_tree().create_timer(2.0).timeout.connect(fx.queue_free)


func play_sound(sound: String, point: Vector3) -> void:
	Weapons.play_at(self, point, sound, -3.0)


func structure_changed(s: Node3D, _released_fraction: float) -> void:
	if bool(s.get("collapse_started")) and not s.has_meta("counted"):
		s.set_meta("counted", true)
		broken += 1
