extends Node3D
## A breakable open-world building: walls of brick and glass sections with
## floor slabs, held up by a support graph. Ported Oct 14, 2026 from Rauel's
## Constructive Destruction (scripts/fracture_structure.gd; INTEGRATION.md
## there describes the engine). Kept as it was: how a hit's energy is shared
## out between the sections near it, the support graph (a section that's
## lost its way down to the ground falls), a wall column falling once its
## footing's gone, and the whole building coming down when a wall loses too
## much of its footing or what's left is too heavy for it.
## Changed for Pocket Racing:
##   - sizes in game units, with coarse toy-town sections (about 40-180 per
##     building), so a plain block can be swapped for one the moment it's hit
##     (OWWrecks)
##   - one colour per building (the block's), glass and concrete slabs
##   - no heavy-tower or reinforced rules (no TNT here)
##   - the callbacks go to `game` (OWWrecks): material(kind, colour),
##     spawn_dust(point, intensity), play_sound(name, point) and
##     structure_changed(structure, released_fraction)
## The node's origin is the middle of the building's footprint at its base;
## local x along its front, z across, y up.

const ChunkScript := preload("res://scripts/openworld/destruction/fracture_chunk.gd")
const SECTION := 1.6       ## target section width (game units)
const STOREY := 1.27       ## target section height (a storey: 3 m at 1/18)
const WALL := 0.35
const GAP := 0.03
const DENSITY := {"brick": 100.0, "concrete": 150.0, "glass": 25.0}
const STRENGTH := {"brick": 4000.0, "concrete": 8000.0, "glass": 600.0}

var game: Node
var colour := Color.WHITE
var chunks: Array[RigidBody3D] = []
var neighbours: Array[Array] = []
var dimensions := Vector3.ONE
var total_mass := 0.0
var anchor_capacity := 0.0
var collapse_started := false
var active_count := 0
var _footing: PackedInt32Array = []      # per section: the anchored section under it (or -1)
var _walls: Array = [[], [], [], []]     # anchored sections of each wall (-x, +x, -z, +z)


## Builds the building `size` (x along, y up, z across) round this node.
func build(size: Vector3) -> void:
	dimensions = size
	var nx := clampi(roundi(size.x / SECTION), 3, 5)
	var nz := clampi(roundi((size.z - WALL * 2.0) / SECTION), 2, 4)
	var rows := clampi(roundi(size.y / STOREY), 2, 9)
	var rh := size.y / rows
	var cx := size.x / nx
	var inner_z := size.z - WALL * 2.0
	var cz := inner_z / nz
	var col_of := {}       # column key -> anchored index
	for row in rows:
		var y := rh * (row + 0.5)
		for side: float in [-1.0, 1.0]:
			# Front and back walls (whole width, corners included).
			for x in nx:
				var glass := row > 0 and x % 2 == 1 and x < nx - 1
				var pos := Vector3(-size.x * 0.5 + cx * (x + 0.5), y, side * (size.z * 0.5 - WALL * 0.5))
				_add(pos, Vector3(cx - GAP, rh - GAP, WALL), "glass" if glass else "brick", row == 0, col_of, 2 if side < 0 else 3)
			# The ends (between the front and back walls).
			for z in nz:
				var pos := Vector3(side * (size.x * 0.5 - WALL * 0.5), y, -inner_z * 0.5 + cz * (z + 0.5))
				_add(pos, Vector3(WALL, rh - GAP, cz - GAP), "brick", row == 0, col_of, 0 if side < 0 else 1)
	# Floor slabs every other storey and the roof, inside the walls.
	var slab_x := 2 if size.x > 6.0 else 1
	var sw := (size.x - WALL * 2.0) / slab_x
	var slab_rows: Array = range(2, rows, 2)
	slab_rows.append(rows)
	for row: int in slab_rows:
		for k in slab_x:
			var pos := Vector3(-(size.x - WALL * 2.0) * 0.5 + sw * (k + 0.5), rh * row - 0.12, 0.0)
			_add(pos, Vector3(sw - GAP, 0.22, inner_z - GAP), "concrete", false, col_of, -1)
	# Who touches whom.
	var n := chunks.size()
	for i in n:
		neighbours.append([])
	for i in n:
		var a := chunks[i]
		var a_box := AABB(a.initial_position - a.dimensions * 0.5, a.dimensions).grow(0.07)
		for j in range(i + 1, n):
			var b := chunks[j]
			if absf(a.initial_position.y - b.initial_position.y) > (a.dimensions.y + b.dimensions.y) * 0.5 + 0.1:
				continue
			if a_box.intersects(AABB(b.initial_position - b.dimensions * 0.5, b.dimensions)):
				neighbours[i].append(j)
				neighbours[j].append(i)
	# Each wall section's footing (the anchored one at the foot of its column).
	_footing.resize(n)
	for i in n:
		var c := chunks[i]
		_footing[i] = -1
		if c.material_kind != "concrete" and not c.anchored:
			_footing[i] = int(col_of.get(_col_key(c.initial_position), -1))
	var roots := 0
	for c in chunks:
		if c.anchored:
			roots += 1
	anchor_capacity = total_mass / maxi(roots, 1) * 1.25


func _col_key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 20.0), roundi(p.z * 20.0))


func _add(pos: Vector3, size: Vector3, kind: String, anchored: bool, col_of: Dictionary, wall: int) -> void:
	var chunk: RigidBody3D = ChunkScript.new()
	chunk.structure = self
	chunk.index = chunks.size()
	chunk.position = pos
	chunk.initial_position = pos
	chunk.dimensions = size
	chunk.material_kind = kind
	chunk.anchored = anchored
	var volume := size.x * size.y * size.z
	chunk.mass = maxf(4.0, volume * float(DENSITY.get(kind, 100.0)))
	# (Strength as if a storey tall at most: a tall building's sections are
	# taller, as it has at most 9 rows, but shouldn't be tougher to break.)
	var face := size.x * minf(size.y, STOREY) * size.z
	chunk.strength = maxf(250.0, face * float(STRENGTH.get(kind, 4000.0)))
	total_mass += chunk.mass
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	chunk.add_child(collider)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = game.material(kind, colour)
	chunk.add_child(mesh)
	add_child(chunk)
	if anchored:
		col_of[_col_key(pos)] = chunk.index
		if wall >= 0:
			_walls[wall].append(chunk.index)
	chunks.append(chunk)


## A hit: `energy` shared among the standing sections within `radius` of
## `point` (nearer ones take more). Sections that can't take their share
## break loose; loose rubble nearby gets a shove. Returns how many broke.
func apply_energy(point: Vector3, energy: float, direction: Vector3, radius: float = 1.6) -> int:
	if not is_inside_tree():
		return 0
	var dir := direction.normalized() if direction.length_squared() > 0.0001 else Vector3.ZERO
	var candidates: Array[Dictionary] = []
	var total_weight := 0.0
	for chunk in chunks:
		if chunk.released:
			if not chunk.fading and chunk.global_position.distance_to(point) < radius + chunk.dimensions.length() * 0.5:
				chunk.apply_central_impulse(dir * chunk.mass * minf(sqrt(energy / 2000.0), 6.0))
			continue
		var local_point := chunk.to_local(point)
		var closest := local_point.clamp(-chunk.dimensions * 0.5, chunk.dimensions * 0.5)
		var distance := local_point.distance_to(closest)
		if distance <= radius:
			var weight := pow(1.0 - distance / (radius + 0.01), 2.0) + 0.02
			candidates.append({"chunk": chunk, "weight": weight})
			total_weight += weight
	var removed := 0
	var glass := false
	for candidate in candidates:
		var chunk: RigidBody3D = candidate.chunk
		var share: float = energy * float(candidate.weight) / maxf(total_weight, 0.01)
		if chunk.absorb_energy(share):
			var speed := clampf(sqrt(share / chunk.strength) * 4.0, 2.0, 9.0)
			chunk.release((dir * speed + Vector3.UP * 1.5) * chunk.mass, point)
			glass = glass or chunk.material_kind == "glass"
			removed += 1
	if removed > 0:
		recompute_support()
		game.spawn_dust(point, clampf(float(removed) / 4.0, 0.4, 2.0))
		game.play_sound("glass_shatter" if glass else "land", point)
	return removed


func recompute_support() -> void:
	var n := chunks.size()
	# A wall column can't hang from a distant corner through sideways links:
	# lose its own footing and it becomes rubble.
	for i in n:
		var f := _footing[i]
		if f >= 0 and not chunks[i].released and chunks[f].released:
			chunks[i].release()
	# What's still connected to the ground.
	var visited := {}
	var queue: Array[int] = []
	var anchored_count := 0
	var supported_mass := 0.0
	for i in n:
		if not chunks[i].released and chunks[i].anchored:
			queue.append(i)
			visited[i] = true
			anchored_count += 1
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		for adjacent: int in neighbours[current]:
			if not visited.has(adjacent) and not chunks[adjacent].released:
				visited[adjacent] = true
				queue.append(adjacent)
	for i in n:
		var chunk := chunks[i]
		if chunk.released:
			continue
		if not visited.has(i):
			chunk.release()
		else:
			supported_mass += chunk.mass
	# A wall that's lost too much of its footing brings the floors down
	# (Constructive Destruction: 60% or less left; walls of 3+ here, as the
	# toy town's walls are fewer sections across).
	var failed := false
	for wall: Array in _walls:
		if wall.size() < 3:
			continue
		var left := 0
		for i: int in wall:
			if not chunks[i].released:
				left += 1
		if left <= wall.size() * 0.6:
			failed = true
	if failed or supported_mass > anchored_count * anchor_capacity:
		if not collapse_started:
			game.play_sound("rumble", global_position + Vector3.UP * dimensions.y * 0.5)
			game.spawn_dust(global_position + Vector3.UP * 0.5, 2.0)
		collapse_started = true
		for chunk in chunks:
			if not chunk.released:
				# A little outward push, so it falls apart rather than in a stack.
				var out := (chunk.position * Vector3(1, 0, 1)).normalized()
				chunk.release(global_basis * out * chunk.mass * randf_range(0.5, 2.0))
	active_count = 0
	for chunk in chunks:
		if chunk.released:
			active_count += 1
	game.structure_changed(self, float(active_count) / maxi(n, 1))


## True once everything's fallen and sunk away.
func finished() -> bool:
	if not collapse_started:
		return false
	for chunk in chunks:
		if chunk.visible:
			return false
	return true
