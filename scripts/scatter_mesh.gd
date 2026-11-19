@tool
class_name ScatterMesh
extends MultiMeshInstance3D
## Many copies of one mesh (trees, flowers, rocks, a crowd). The instance
## data is kept in `data` and the MultiMesh is built when the node loads:
## the track generators run headless, where a MultiMesh can't hold its
## instances, so they would otherwise be lost when the scene is saved.

@export var mesh_res: Mesh
@export var with_colors := false
## Per instance: 12 floats of transform (rows of the 3x4 matrix), then
## 4 of colour when with_colors is on.
@export var data := PackedFloat32Array()
## Off for things that are always far away (a skyline): one draw is better.
@export var chunked := true


## Big scatters are split into square chunks this size (metres) at load, so
## the renderer can skip the ones out of view or out of shadow range (a single
## MultiMesh is culled as one box: a whole forest drawn, and drawn into every
## shadow split, wherever you looked).
const CHUNK := 48.0
const CHUNK_MAX := 160.0
const CHUNK_MIN := 48

## (Nov 16, Rauel: "cut back the vegetation" on phones, Hammonasset Beach,
## Inda-Zone, Jester's Courtyard and other busy levels.) On the Phone
## quality level these scatters keep this share of their instances. Only
## picture-only scenery (no collision): plants, rocks, the ball pit. What's
## kept is decided by 4 m patch of ground, so a tree's crown and trunk (or a
## reed and its puff, a daffodil's parts) stay or go together.
const ENTRY_KEEP := 0.2
const PHONE_KEEP := {
	"Trees": 0.5, "Pines": 0.5, "Pine": 0.5, "SnowPines": 0.5, "FarPines": 0.5, "FarTrees": 0.5,
	"BareTrees": 0.5, "RoundTree": 0.5, "Crowns": 0.5, "Trunks": 0.5, "AutumnCrowns": 0.5,
	"AutumnTrunks": 0.5, "Apples": 0.5, "Bushes": 0.5, "Leaves": 0.5,
	"Grass": 0.4, "Cordgrass": 0.35, "DuneGrass": 0.4, "Reeds": 0.4, "Puffs": 0.4, "Tufts": 0.4,
	"Flowers": 0.4, "Wildflowers": 0.4, "Daffodils": 0.4, "DaffodilLeaf": 0.4, "DaffodilStem": 0.4,
	"DaffodilPetal": 0.4, "DaffodilCup": 0.4, "Petals": 0.4, "LilyPads": 0.5,
	"Stones": 0.5, "Rocks": 0.5, "Balls": 0.35,
}
const PHONE_PATCH := 4.0
## Parked cars have collision, so on phones they aren't removed: they just
## stop drawing past this distance (their collision stays put).
const PHONE_PARKED_RANGE := 70.0


func _ready() -> void:
	var stride := 16 if with_colors else 12
	if not Engine.is_editor_hint():
		_phone_trim(stride)
	var count := data.size() / stride
	if Engine.is_editor_hint() or count < CHUNK_MIN or not chunked:
		multimesh = _build(data)
		return
	# (Which instances go in each cell first, then each cell's buffer in one
	# go: a packed array in a dictionary is a copy, so appending to it there
	# would add to nothing.)
	# Sparse scatters get bigger cells (about 32 instances each), so a thin
	# spread of trees isn't hundreds of tiny draws.
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in count:
		var o := i * stride
		lo = lo.min(Vector2(data[o + 3], data[o + 11]))
		hi = hi.max(Vector2(data[o + 3], data[o + 11]))
	var area := maxf((hi.x - lo.x) * (hi.y - lo.y), 1.0)
	var cell := clampf(sqrt(32.0 * area / count), CHUNK, CHUNK_MAX)
	var cells := {}
	for i in count:
		var o := i * stride
		var key := Vector2i(floori(data[o + 3] / cell), floori(data[o + 11] / cell))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(i)
	multimesh = null
	for key in cells:
		var ids: Array = cells[key]
		var buf := PackedFloat32Array()
		buf.resize(ids.size() * stride)
		for k in ids.size():
			var o: int = int(ids[k]) * stride
			for j in stride:
				buf[k * stride + j] = data[o + j]
		var part := MultiMeshInstance3D.new()
		part.name = "Chunk_%d_%d" % [key.x, key.y]
		part.multimesh = _build(buf)
		part.material_override = material_override
		part.cast_shadow = cast_shadow
		part.visibility_range_begin = visibility_range_begin
		part.visibility_range_end = visibility_range_end
		part.visibility_range_end_margin = visibility_range_end_margin
		part.visibility_range_fade_mode = visibility_range_fade_mode
		part.gi_mode = gi_mode
		part.layers = layers
		add_child(part)


## (Nov 16) Phone quality only: thin the plants and rocks, and draw parked
## cars only up close. `data` is this node's copy, so the scene isn't changed.
func _phone_trim(stride: int) -> void:
	var s := get_node_or_null("/root/Settings")
	if s == null or not s.phoneish():
		return
	var entry: bool = s.entry()
	var kind := str(name).trim_suffix(str(name).lstrip("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"))
	if kind.begins_with("Parked") or kind == "CarWheels":
		if entry:   # (Nov 19, Rauel) Entry Phone: no parked cars
			data = PackedFloat32Array()
			return
		if visibility_range_end <= 0.0 or visibility_range_end > PHONE_PARKED_RANGE:
			visibility_range_end = PHONE_PARKED_RANGE
		return
	if entry and kind.begins_with("Crowd"):   # (Entry Phone: no crowds)
		data = PackedFloat32Array()
		return
	if not PHONE_KEEP.has(kind):
		return
	# (Nov 19, Rauel) Entry Phone keeps about 20% of the plants and rocks.
	data = phone_thin(data, stride, ENTRY_KEEP if entry else float(PHONE_KEEP[kind]), global_transform)


## Keeps about `keep` of the instances, by 4 m patch of ground (world x/z),
## the same patches for every scatter (so parts of one thing agree).
static func phone_thin(buf: PackedFloat32Array, stride: int, keep: float, xf: Transform3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := buf.size() / stride
	for i in n:
		var o := i * stride
		var p := xf * Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
		var cx := floori(p.x / PHONE_PATCH)
		var cz := floori(p.z / PHONE_PATCH)
		var h := (cx * 73856093) ^ (cz * 19349663)
		h = (h ^ (h >> 13)) * 1274126177
		if float((h >> 8) & 0xffff) / 65535.0 < keep:
			out.append_array(buf.slice(o, o + stride))
	return out


func _build(buf: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = with_colors
	mm.mesh = mesh_res
	mm.instance_count = buf.size() / (16 if with_colors else 12)
	if mm.instance_count > 0:
		mm.buffer = buf
	return mm


## Build one (for the track generators).
static func make(node_name: String, mesh: Mesh, xforms: Array, colors: Array = []) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.set_script(load("res://scripts/scatter_mesh.gd"))
	n.name = node_name
	var buf := PackedFloat32Array()
	var col := colors.size() == xforms.size() and not colors.is_empty()
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		buf.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x,
			t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
			t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
		if col:
			var c: Color = colors[i]
			buf.append_array([c.r, c.g, c.b, c.a])
	n.set("mesh_res", mesh)
	n.set("with_colors", col)
	n.set("data", buf)
	return n
