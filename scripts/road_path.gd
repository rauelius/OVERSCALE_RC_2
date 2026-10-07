@tool
class_name RoadPath
extends Path3D
## A road built along this curve: driving surface with lane markings, edge
## barriers, and optional "fill" down to the ground so it looks like solid
## terrain instead of a floating ribbon.
##
## To make your own: add a RoadPath node, select it, and click points with
## the curve tools at the top of the 3D view. Everything regenerates as you
## edit. Per-point widths and barriers are optional arrays below.

enum Surface { ASPHALT, WOOD_PLANK, MAGNETIC, DIRT }

## Side roads only: AI racers who end up on this road follow it to where
## it rejoins (instead of steering straight back at the main road).
@export var ai_follow := false
## Road width (used for every point unless Point Widths is filled in).
@export var width := 24.0:
	set(v):
		width = v
		_queue_rebuild()
## Optional: one width per curve point, to make the road widen or narrow.
@export var point_widths := PackedFloat32Array():
	set(v):
		point_widths = v
		_queue_rebuild()
## Optional: one value per curve point for the stretch AFTER that point:
## 0 = no barriers, 1 = left only, 2 = right only, 3 = both.
@export var point_barriers := PackedInt32Array():
	set(v):
		point_barriers = v
		_queue_rebuild()
## Barriers on both sides when Point Barriers is empty.
@export var barriers := true:
	set(v):
		barriers = v
		_queue_rebuild()
## Tints the asphalt (not the lines); the newer track look uses a cool
## charcoal so warm sunlight doesn't turn the road tan.
@export var asphalt_tint := Color(1, 1, 1):
	set(v):
		asphalt_tint = v
		_queue_rebuild()
@export var barrier_height := 1.4:
	set(v):
		barrier_height = v
		_queue_rebuild()
## If set (alpha above 0), the road's sides and underside are this plain
## colour instead of the canyon rock (concrete in a city, say).
@export var side_color := Color(0, 0, 0, 0):
	set(v):
		side_color = v
		_queue_rebuild()
@export var surface: Surface = Surface.ASPHALT:
	set(v):
		surface = v
		_queue_rebuild()
## Thickness of the road slab (for roads in the air).
@export var thickness := 1.2:
	set(v):
		thickness = v
		_queue_rebuild()
## If on, the road's sides go all the way down to Fill Bottom Y, like an
## embankment or canyon ledge.
@export var fill := false:
	set(v):
		fill = v
		_queue_rebuild()
## Optional: one value per curve point (1 = fill, 0 = hollow bridge) for the
## stretch AFTER that point. Overrides Fill when filled in.
@export var point_fill := PackedInt32Array():
	set(v):
		point_fill = v
		_queue_rebuild()
## Optional: one value per curve point (1 = no road) for the stretch AFTER
## that point: a gap the cars fly over (a jump), or where something else
## (a bridge) carries the road. The curve still runs through it for the AI.
@export var point_gap := PackedInt32Array():
	set(v):
		point_gap = v
		_queue_rebuild()
## Optional: one road-shader style per curve point for the stretch AFTER that
## point (-1 = the road's Surface). 0 asphalt, 1 planks, 4 dirt, 6 cracked
## asphalt, 7 gravel, 8 stone, 9 grass trail.
@export var point_styles := PackedInt32Array():
	set(v):
		point_styles = v
		_queue_rebuild()
@export var fill_bottom_y := -12.0:
	set(v):
		fill_bottom_y = v
		_queue_rebuild()
## Distance between generated cross-sections. Smaller = smoother curves.
@export var step := 2.0:
	set(v):
		step = maxf(v, 0.5)
		_queue_rebuild()

const ROAD_SHADER := preload("res://shaders/road.gdshader")
const BARRIER_SHADER := preload("res://shaders/barrier.gdshader")
const ROCK_SHADER := preload("res://shaders/rock.gdshader")

var _rebuild_queued := false
var _offsets := PackedFloat32Array()


func _ready() -> void:
	if not curve_changed.is_connected(_queue_rebuild):
		curve_changed.connect(_queue_rebuild)
	_rebuild()


func _queue_rebuild() -> void:
	if not is_inside_tree() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


## Width of the road at a distance along the curve.
func width_at(distance: float) -> float:
	if point_widths.size() != curve.point_count or curve.point_count < 2:
		return width
	var offsets := _cached_offsets()
	for i in range(curve.point_count - 1):
		if distance <= offsets[i + 1]:
			var t := inverse_lerp(offsets[i], offsets[i + 1], distance)
			return lerpf(point_widths[i], point_widths[i + 1], clampf(t, 0.0, 1.0))
	return point_widths[point_widths.size() - 1]


func _barrier_mask_at(distance: float) -> int:
	if point_barriers.size() != curve.point_count or curve.point_count < 2:
		return 3 if barriers else 0
	var offsets := _cached_offsets()
	for i in range(curve.point_count - 1):
		if distance < offsets[i + 1]:
			return point_barriers[i]
	return point_barriers[point_barriers.size() - 1]


func _fill_at(distance: float) -> bool:
	if point_fill.size() != curve.point_count or curve.point_count < 2:
		return fill
	var offsets := _cached_offsets()
	for i in range(curve.point_count - 1):
		if distance < offsets[i + 1]:
			return point_fill[i] != 0
	return point_fill[point_fill.size() - 1] != 0


func _per_point(arr: PackedInt32Array, distance: float, fallback: int) -> int:
	if arr.size() != curve.point_count or curve.point_count < 2:
		return fallback
	var offsets := _cached_offsets()
	for i in range(curve.point_count - 1):
		if distance < offsets[i + 1]:
			return arr[i]
	return arr[arr.size() - 1]


func _style_at(distance: float) -> int:
	var st := _per_point(point_styles, distance, -1)
	if st < 0:
		st = 4 if surface == Surface.DIRT else int(surface)
	return st


## What the wheels are on at a spot (for the car's sounds): "asphalt",
## "wood", "sand" (dirt, gravel, grass) or "magnetic".
func surface_at(global_pos: Vector3) -> String:
	if curve == null:
		return "asphalt"
	var local := to_local(global_pos)
	var d := curve.get_closest_offset(local)
	var st := _style_at(d)
	if st == 19 or st == 20:
		# The shore: packed wet sand on the water side, soft sand inland.
		var fr := _frame(d, curve.get_baked_length())
		var u := 0.5 + (local - (fr[0] as Vector3)).dot(fr[2]) / maxf(width_at(d), 1.0)
		if st == 19:
			u = 1.0 - u
		return "wet_sand" if u > 1.0 - shore_wet_fraction(d) else "soft_sand"
	match st:
		1, 3:
			return "wood"
		2:
			return "magnetic"
		4, 5, 7, 9:
			return "sand"
		10:
			return "tile"
		11:
			return "marble"
		12:
			return "carpet"
		13:
			return "concrete"
		14:
			return "wet_sand"
		15:
			return "soft_sand"
		16:
			return "mud"
		17:
			return "metal"
		18:
			return "water"
		22:
			return "playfield"
		23:
			return "carpet"
		24, 25:
			return "metal"
		26:
			return "carpet"
		27:
			return "concrete"
		28:
			return "glass"
		29:
			return "leaf"
		30:
			return "snow"
		31:
			return "ice"
		32:
			return "powder"
		33:
			return "belt"
		34:
			return "dust"
	return "asphalt"


## How much of a shore road (styles 19/20) is wet sand at a distance along
## it. The road shader draws the same wavy line.
static func shore_wet_fraction(d: float) -> float:
	return 0.42 + 0.07 * sin(d * 0.045) + 0.03 * sin(d * 0.13 + 1.0)


## Where the AI should lean (metres right of centre) for the best surface.
func line_bias_at(d: float) -> float:
	var st := _style_at(d)
	if st != 19 and st != 20:
		return 0.0
	var off := width_at(d) * (0.5 - shore_wet_fraction(d) * 0.5)
	return off if st == 20 else -off


func _cached_offsets() -> PackedFloat32Array:
	if _offsets.size() != curve.point_count:
		_offsets = _point_offsets()
	return _offsets


func _point_offsets() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in curve.point_count:
		out.append(curve.get_closest_offset(curve.get_point_position(i)))
	return out


func _frame(distance: float, length: float) -> Array:
	# Position, forward and right at a distance. The road stays level side
	# to side (its "up" is as close to world up as the slope allows).
	var p := curve.sample_baked(distance, true)
	var a := curve.sample_baked(clampf(distance - 0.5, 0.0, length), true)
	var b := curve.sample_baked(clampf(distance + 0.5, 0.0, length), true)
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	return [p, fwd, right, up]


func _rebuild() -> void:
	_rebuild_queued = false
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	if curve == null or curve.point_count < 2:
		return
	var length := curve.get_baked_length()
	if length < 1.0:
		return

	_offsets = _point_offsets()
	var count := int(ceil(length / step)) + 1
	var tops := {}   # shader style -> SurfaceTool
	var sides := SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails := SurfaceTool.new()
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collision := PackedVector3Array()

	var prev: Dictionary = {}
	for i in count:
		var d := minf(i * step, length)
		var f := _frame(d, length)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var up: Vector3 = f[3]
		var w := width_at(d)
		var cur := {
			"d": d, "w": w,
			"l": p - right * w * 0.5, "r": p + right * w * 0.5,
			"up": up, "right": right, "mask": _barrier_mask_at(d),
		}
		# In a corner tighter than half the road width the inside edge would
		# run backwards and fold the surface over itself. Hold it in place
		# instead (the inside of the turn just pivots).
		# (Ahead along both this frame's heading and the last one's: the
		# heading swings round in the turn, and an edge let go too soon
		# came back across the road as a diagonal barrier.)
		var fwd: Vector3 = f[1]
		if not prev.is_empty():
			var pf: Vector3 = prev.fwd
			if (cur.l - prev.l).dot(fwd) < 0.0 or (cur.l - prev.l).dot(pf) < 0.0:
				cur["l"] = prev.l
				cur["held_l"] = true
			if (cur.r - prev.r).dot(fwd) < 0.0 or (cur.r - prev.r).dot(pf) < 0.0:
				cur["r"] = prev.r
				cur["held_r"] = true
		cur["fwd"] = fwd
		var filled := _fill_at(d)
		cur["filled"] = filled
		cur["lb"] = (Vector3(cur.l.x, fill_bottom_y, cur.l.z) if filled else cur.l - up * thickness)
		cur["rb"] = (Vector3(cur.r.x, fill_bottom_y, cur.r.z) if filled else cur.r - up * thickness)
		if not prev.is_empty() and _per_point(point_gap, (prev.d + d) * 0.5, 0) == 0:
			var style := _style_at((prev.d + d) * 0.5)
			if not tops.has(style):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tops[style] = st
			_add_segment(prev, cur, tops[style], sides, rails, collision)
		prev = cur

	var side_shader := ShaderMaterial.new()
	side_shader.shader = ROCK_SHADER
	if surface == Surface.DIRT:
		side_shader.shader = ROAD_SHADER
		side_shader.set_shader_parameter("style", 5)
	if surface == Surface.WOOD_PLANK and not fill and point_fill.is_empty():
		side_shader = ShaderMaterial.new()
		side_shader.shader = ROAD_SHADER
		side_shader.set_shader_parameter("style", 3)
	var mat_side: Material = side_shader
	if side_color.a > 0.0:
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(side_color.r, side_color.g, side_color.b)
		plain.roughness = 0.9
		mat_side = plain
	var mat_rail := ShaderMaterial.new()
	mat_rail.shader = BARRIER_SHADER

	for style in tops:
		var mat_top := ShaderMaterial.new()
		mat_top.shader = ROAD_SHADER
		mat_top.set_shader_parameter("style", int(style))
		mat_top.set_shader_parameter("asphalt_tint", asphalt_tint)
		_add_mesh(tops[style], mat_top, "RoadSurface" if tops.size() == 1 else "RoadSurface%d" % int(style))
	_add_mesh(sides, mat_side, "RoadSides")
	_add_mesh(rails, mat_rail, "RoadBarriers")

	var body := StaticBody3D.new()
	body.set_meta("generated", true)
	body.name = "RoadBody"
	if surface == Surface.MAGNETIC:
		body.add_to_group("magnetic")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(collision)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _add_mesh(st: SurfaceTool, mat: Material, mesh_name: String) -> void:
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.set_meta("generated", true)
	mi.name = mesh_name
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2, uv2 := Vector2.ZERO) -> void:
	# Two triangles: a-b-c and a-c-d, wound so their front side faces n
	# (otherwise lighting treats the surface as facing the other way).
	var verts := [[a, uva], [b, uvb], [c, uvc], [a, uva], [c, uvc], [d, uvd]]
	# (Uses the diagonals, so a quad with two corners at the same spot, like
	# the pinned inside edge of a tight turn, still gets the right way round.)
	if (c - a).cross(d - b).dot(n) > 0.0:
		verts = [[a, uva], [c, uvc], [b, uvb], [a, uva], [d, uvd], [c, uvc]]
	for v in verts:
		st.set_normal(n)
		st.set_uv(v[1])
		st.set_uv2(uv2)
		st.add_vertex(v[0])


func _add_segment(a: Dictionary, b: Dictionary, top: SurfaceTool, sides: SurfaceTool,
		rails: SurfaceTool, col: PackedVector3Array) -> void:
	var up: Vector3 = (a.up + b.up).normalized()
	# Driving surface. UV.x = 0..1 across, UV.y = distance; UV2.x = width.
	_quad(top, a.l, a.r, b.r, b.l, up,
		Vector2(0, a.d), Vector2(1, a.d), Vector2(1, b.d), Vector2(0, b.d), Vector2((a.w + b.w) * 0.5, 0))
	col.append_array([a.l, a.r, b.r, a.l, b.r, b.l])

	# Sides and underside.
	var right: Vector3 = (a.right + b.right).normalized()
	_quad(sides, a.l, b.l, b.lb, a.lb, -right, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
	_quad(sides, a.r, b.r, b.rb, a.rb, right, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
	if not (a.filled and b.filled):
		_quad(sides, a.lb, a.rb, b.rb, b.lb, -up, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	col.append_array([a.l, b.l, b.lb, a.l, b.lb, a.lb, a.r, b.r, b.rb, a.r, b.rb, a.rb])

	# Barriers: a short wall standing on each edge.
	var mask: int = a.mask
	var h := barrier_height
	for side in [[1, a.l, b.l, -right, a.get("held_l", false)], [2, a.r, b.r, right, a.get("held_r", false)]]:
		if mask & int(side[0]) == 0:
			continue
		# Where a pinned inside edge lets go after a hairpin it jumps
		# forward: a barrier along that chord would cut across the road.
		if side[4] and (side[1] as Vector3).distance_to(side[2]) > 2.5:
			continue
		var p0: Vector3 = side[1]
		var p1: Vector3 = side[2]
		var out: Vector3 = side[3]
		var t0 := p0 + up * h
		var t1 := p1 + up * h
		var o0 := p0 + out * 0.4
		var o1 := p1 + out * 0.4
		_quad(rails, p0, p1, t1, t0, -out, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
		_quad(rails, t0, t1, o1 + up * h, o0 + up * h, up, Vector2(1, a.d), Vector2(1, b.d), Vector2(1, b.d), Vector2(1, a.d))
		_quad(rails, o0, o1, o1 + up * h, o0 + up * h, out, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
		col.append_array([p0, p1, t1, p0, t1, t0])
