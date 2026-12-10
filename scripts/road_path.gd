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
## 0 = the striped block barriers; 1 = a low striped kerb on the road edge
## with a white guard rail on posts behind it (the newer look). The car
## hits exactly the same invisible wall either way.
@export var barrier_style := 0:
	set(v):
		barrier_style = v
		_queue_rebuild()
const KERB_W := 1.1          # how far the kerb reaches in from the edge
const KERB_H := 0.1
const POST_GAP := 3.2
var _kerb: SurfaceTool
var _guard: SurfaceTool
## Tints the asphalt (not the lines); the newer track look uses a cool
## charcoal so warm sunlight doesn't turn the road tan.
@export var asphalt_tint := Color(1, 1, 1):
	set(v):
		asphalt_tint = v
		_queue_rebuild()
## Brightens the asphalt styles (0, 6) by this much (Zen Leaf's indoor
## asphalt is a mid grey, not charcoal).
@export var asphalt_gain := 1.0:
	set(v):
		asphalt_gain = v
		_queue_rebuild()
## The block barriers' coloured stripe (Jester's: red and white).
@export var barrier_b := Color(0.92, 0.32, 0.14):
	set(v):
		barrier_b = v
		_queue_rebuild()
@export var barrier_height := 1.4:
	set(v):
		barrier_height = v
		_queue_rebuild()
## (Dec 8) A track's own plank wood: the detail texture (and, if given, a
## normal map) and how many road units one tile covers. Empty = the game's own. Phones get the
## "_half" copy of each file when it exists.
@export var plank_detail_path := ""
@export var plank_normal_path := ""
@export var plank_tile := 2.4
## The plank style's edge stripes (hazard yellow and black by default).
@export var edge_a := Color(1.0, 0.78, 0.1):
	set(v):
		edge_a = v
		_queue_rebuild()
@export var edge_b := Color(0.05, 0.05, 0.05):
	set(v):
		edge_b = v
		_queue_rebuild()
## A material for the road's sides and fill instead of the canyon rock
## (null = rock, or side_color if set).
@export var side_material: Material:
	set(v):
		side_material = v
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
## (Nov 10, the Finale) Road above this height goes in its own meshes
## ("...High"), and the rest joins group "realm_ground", so the sky can hide
## the roads down on the ground (RealmZone). INF: one set of meshes.
@export var split_y := INF:
	set(v):
		split_y = v
		_queue_rebuild()
## Distance between generated cross-sections. Smaller = smoother curves.
@export var step := 2.0:
	set(v):
		step = maxf(v, 0.5)
		_queue_rebuild()

const ROAD_SHADER := preload("res://shaders/road.gdshader")
## (Dec 1, Rauel) Android's Entry Phone only: the road without its 10
## surface-grain textures (shaders/road_lite.gdshader, made by
## tools/android/make_road_lite.py). The Galaxy S20's older graphics driver
## drew no road with the full one. PC never uses it.
const ROAD_LITE_PATH := "res://shaders/road_lite.gdshader"

static func lite_road() -> bool:
	if Engine.is_editor_hint() or not OS.has_feature("android"):
		return false
	var S := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Settings")
	if S == null:
		return false
	# (Dec 1, Rauel: the S20 runs well with it) Entry Phone, and Phone-Class
	# on older graphics chips (Settings.older_gpu()); the A54 and newer keep
	# the full road at Phone-Class.
	return bool(S.call("entry")) or (str(S.get("quality")) == "phone" and bool(S.call("older_gpu")))

static func road_shader() -> Shader:
	return load(ROAD_LITE_PATH) if lite_road() else ROAD_SHADER


## (Dec 1, Plan B: the S20 still drew no road with the light one) Android
## Entry Phone gets, per road style, a SHORT shader: road_lite.gdshader with
## only that style's branch kept and the style fixed, instead of one shader
## holding all 36 styles. PC: the normal road, as always.
static var _short := {}

static func road_shader_for(style: int) -> Shader:
	if not lite_road():
		return ROAD_SHADER
	if not _short.has(style):
		var sh := Shader.new()
		sh.code = short_code((load(ROAD_LITE_PATH) as Shader).code, style)
		_short[style] = sh
	return _short[style]


## The light road's code cut down to one style (also used by the test).
static func short_code(code: String, style: int) -> String:
	code = code.replace("uniform int style = 0;", "const int style = %d;" % style)
	var a := code.find("\tif (style == 0 || style == 2) {")
	var b := code.find("\n\t// (Android Entry Phone")
	if a < 0 or b < 0:
		return code
	var chain := code.substr(a, b - a)
	var lines := chain.split("\n")
	var branches: Array = []   # [condition or "", body lines]
	for ln in lines:
		var head := ""
		if ln.begins_with("\tif (") or ln.begins_with("\t} else if ("):
			head = ln.substr(ln.find("(") + 1)
			head = head.substr(0, head.rfind(")"))
			branches.append([head, []])
		elif ln == "\t} else {":
			branches.append(["else", []])
		elif ln == "\t}":
			continue
		elif not branches.is_empty():
			(branches[-1][1] as Array).append(ln)   # (an Array: a PackedStringArray would be a copy)
	var keep := PackedStringArray()
	for br in branches:
		var cond: String = br[0]
		var hit := cond == "else"
		if not hit:
			for m in RegEx.create_from_string("style == (\\d+)").search_all(cond):
				if int(m.get_string(1)) == style:
					hit = true
		if hit:
			keep = PackedStringArray(br[1])
			break
	return code.substr(0, a) + "\t{\n" + "\n".join(keep) + "\n\t}\n" + code.substr(b)
## Surface detail maps for the road shader (family -> [detail, normal]).
const DETAIL := {
	"asphalt": ["res://assets/textures/asphalt_02_detail.png", "res://assets/textures/asphalt_02_nrm.png"],
	"planks": ["res://assets/textures/planks_brown_10_detail.png", "res://assets/textures/planks_brown_10_nrm.png"],
	"sand": ["res://assets/textures/sand_01_detail.png", "res://assets/textures/sand_01_nrm.png"],
	"snow": ["res://assets/textures/snow_01_detail.png", "res://assets/textures/snow_01_nrm.png"],
	"stone": ["res://assets/textures/stone_wall_04_detail.png", "res://assets/textures/stone_wall_04_nrm.png"],
}
static var _detail_cache := {}

static func set_detail(mat: ShaderMaterial) -> void:
	if lite_road():
		return   # (Dec 1: Android Entry Phone has no detail textures)
	if _detail_cache.is_empty():
		for fam in DETAIL:
			if ResourceLoader.exists(DETAIL[fam][0]):
				_detail_cache[fam] = [load(DETAIL[fam][0]), load(DETAIL[fam][1])]
	if _detail_cache.is_empty():
		return
	for fam in _detail_cache:
		mat.set_shader_parameter("det_" + fam, _detail_cache[fam][0])
		mat.set_shader_parameter("nrm_" + fam, _detail_cache[fam][1])
	mat.set_shader_parameter("use_detail", true)
## A track's own plank textures over the game's (see plank_detail_path).
func _own_planks(mat: ShaderMaterial) -> void:
	if plank_detail_path == "" or lite_road():
		return
	var d := _phone_copy(plank_detail_path)
	var n := _phone_copy(plank_normal_path)
	if ResourceLoader.exists(d):
		mat.set_shader_parameter("det_planks", load(d))
	if n != "" and ResourceLoader.exists(n):
		mat.set_shader_parameter("nrm_planks", load(n))
	mat.set_shader_parameter("plank_tile", plank_tile)


static func _phone_copy(path: String) -> String:
	if path == "" or not OS.has_feature("mobile"):
		return path
	var h := path.get_basename() + "_half." + path.get_extension()
	return h if ResourceLoader.exists(h) else path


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


## True over a gap in the road (a jump's arc, or a stretch something else
## carries): there's no deck under the curve there.
func is_gap_at(distance: float) -> bool:
	return _per_point(point_gap, distance, 0) == 1


## (Dec 8, Rauel's mud answers Q27-Q30) Road styles that are dirt: dirt,
## its banks, gravel, trails, mud.
const DIRT_STYLES := [4, 5, 7, 9, 16]


## Where a stretch of `style` (not dirt) meets a dirt stretch on this road:
## the distances along it (at most 8), for the mud and dust spilling over.
func _spill_points(style: int, length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if style in DIRT_STYLES or point_styles.is_empty():
		return out
	var was := _style_at(0.0)
	var d := 1.0
	while d <= length and out.size() < 8:
		var st := _style_at(d)
		if st != was and ((st == style and was in DIRT_STYLES) or (was == style and st in DIRT_STYLES)):
			out.append(d - 0.5)
		was = st
		d += 1.0
	return out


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
		10, 35:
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
		30, 36:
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
	var split := split_y < INF
	var sides_hi := SurfaceTool.new()
	sides_hi.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails_hi := SurfaceTool.new()
	rails_hi.begin(Mesh.PRIMITIVE_TRIANGLES)
	_kerb = SurfaceTool.new()
	_kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	_guard = SurfaceTool.new()
	_guard.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			var hi := split and minf((prev.l as Vector3).y, (cur.l as Vector3).y) > split_y
			var key: Variant = (str(style) + "_hi") if hi else style
			if not tops.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tops[key] = st
			_add_segment(prev, cur, tops[key], sides_hi if hi else sides, rails_hi if hi else rails, collision)
		prev = cur

	var side_shader := ShaderMaterial.new()
	side_shader.shader = ROCK_SHADER
	if surface == Surface.DIRT:
		side_shader.shader = road_shader_for(5)
		side_shader.set_shader_parameter("style", 5)
		# (Dec 8, Rauel's quick-job answers Q2/Q4; ORC's, brought to RC 2 Dec 10)
		# The banks get the real dirt too, and plain mud in the rain (no ruts or
		# puddles on a slope).
		side_shader.set_shader_parameter("is_bank", true)
		set_detail(side_shader)
		if not lite_road():
			sides.generate_tangents()
			if split:
				sides_hi.generate_tangents()
	if surface == Surface.WOOD_PLANK and not fill and point_fill.is_empty():
		side_shader = ShaderMaterial.new()
		side_shader.shader = road_shader_for(3)
		side_shader.set_shader_parameter("style", 3)
	var mat_side: Material = side_shader
	if side_material:
		mat_side = side_material
	elif side_color.a > 0.0:
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(side_color.r, side_color.g, side_color.b)
		plain.roughness = 0.9
		mat_side = plain
	var mat_rail := ShaderMaterial.new()
	mat_rail.shader = BARRIER_SHADER
	mat_rail.set_shader_parameter("color_b", barrier_b)

	for key in tops:
		var style := int(str(key).trim_suffix("_hi"))
		var mat_top := ShaderMaterial.new()
		mat_top.shader = road_shader_for(style)
		mat_top.set_shader_parameter("style", style)
		mat_top.set_shader_parameter("asphalt_tint", asphalt_tint)
		mat_top.set_shader_parameter("asphalt_gain", asphalt_gain)
		mat_top.set_shader_parameter("hazard", edge_a)
		mat_top.set_shader_parameter("hazard_b", edge_b)
		set_detail(mat_top)
		_own_planks(mat_top)
		var spill := _spill_points(style, length)
		if not spill.is_empty():
			mat_top.set_shader_parameter("spill_at", spill)
			mat_top.set_shader_parameter("spill_count", spill.size())
		(tops[key] as SurfaceTool).generate_tangents()   # for the detail normal maps
		_add_mesh(tops[key], mat_top, ("RoadSurface" if tops.size() == 1 else "RoadSurface%d" % style) + ("High" if str(key).ends_with("_hi") else ""), split and not str(key).ends_with("_hi"))
	_add_mesh(sides, mat_side, "RoadSides", split)
	if split:
		_add_mesh(sides_hi, mat_side, "RoadSidesHigh")
	if barrier_style == 1:
		var mat_kerb := ShaderMaterial.new()
		mat_kerb.shader = BARRIER_SHADER
		mat_kerb.set_shader_parameter("stripe_length", 1.8)
		mat_kerb.set_shader_parameter("color_a", Color(0.96, 0.95, 0.92))
		mat_kerb.set_shader_parameter("color_b", Color(0.98, 0.42, 0.1))
		_add_mesh(_kerb, mat_kerb, "RoadKerbs")
		var mat_guard := StandardMaterial3D.new()
		mat_guard.albedo_color = Color(0.9, 0.9, 0.88)
		mat_guard.metallic = 0.35
		mat_guard.roughness = 0.45
		_add_mesh(_guard, mat_guard, "RoadGuardRails")
	else:
		_add_mesh(rails, mat_rail, "RoadBarriers", split)
		if split:
			_add_mesh(rails_hi, mat_rail, "RoadBarriersHigh")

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


func _add_mesh(st: SurfaceTool, mat: Material, mesh_name: String, ground := false) -> void:
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	if ground:
		mi.add_to_group("realm_ground")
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
		if barrier_style == 1:
			_kerb_and_rail(p0, p1, up, out, a.d, b.d, h)
			col.append_array([p0, p1, t1, p0, t1, t0])
			continue
		var o0 := p0 + out * 0.4
		var o1 := p1 + out * 0.4
		_quad(rails, p0, p1, t1, t0, -out, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
		_quad(rails, t0, t1, o1 + up * h, o0 + up * h, up, Vector2(1, a.d), Vector2(1, b.d), Vector2(1, b.d), Vector2(1, a.d))
		_quad(rails, o0, o1, o1 + up * h, o0 + up * h, out, Vector2(0, a.d), Vector2(0, b.d), Vector2(1, b.d), Vector2(1, a.d))
		col.append_array([p0, p1, t1, p0, t1, t0])


## The newer edge: a rounded kerb lying on the last KERB_W of the road
## (striped along its length), and a guard rail at the edge: a white beam
## at about car height on posts every POST_GAP. Visual only; the collision
## wall is added by the caller as before.
func _kerb_and_rail(p0: Vector3, p1: Vector3, up: Vector3, out: Vector3, d0: float, d1: float, h: float) -> void:
	var lift := up * 0.012
	var in0 := p0 - out * KERB_W + lift
	var in1 := p1 - out * KERB_W + lift
	var m0 := p0 - out * KERB_W * 0.6 + up * KERB_H
	var m1 := p1 - out * KERB_W * 0.6 + up * KERB_H
	var e0 := p0 + up * KERB_H
	var e1 := p1 + up * KERB_H
	var slope := (up * (KERB_W * 0.4) + out * KERB_H).normalized()
	_quad(_kerb, in0, in1, m1, m0, slope, Vector2(0, d0), Vector2(0, d1), Vector2(1, d1), Vector2(1, d0))
	_quad(_kerb, m0, m1, e1, e0, up, Vector2(0, d0), Vector2(0, d1), Vector2(1, d1), Vector2(1, d0))
	# The beam: a flat band facing the road, with a top and a back.
	var b_lo := h * 0.42
	var b_hi := h * 0.7
	var f0 := p0 + out * 0.08
	var f1 := p1 + out * 0.08
	var k0 := p0 + out * 0.16
	var k1 := p1 + out * 0.16
	_quad(_guard, f0 + up * b_lo, f1 + up * b_lo, f1 + up * b_hi, f0 + up * b_hi, -out, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_quad(_guard, f0 + up * b_hi, f1 + up * b_hi, k1 + up * b_hi, k0 + up * b_hi, up, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_quad(_guard, k0 + up * b_lo, k1 + up * b_lo, k1 + up * b_hi, k0 + up * b_hi, out, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_quad(_guard, f0 + up * b_lo, f1 + up * b_lo, k1 + up * b_lo, k0 + up * b_lo, -up, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	# Posts where this piece crosses a multiple of POST_GAP.
	if floorf(d1 / POST_GAP) > floorf(d0 / POST_GAP) and d1 > d0:
		var t := (floorf(d1 / POST_GAP) * POST_GAP - d0) / (d1 - d0)
		var base := p0.lerp(p1, t) + out * 0.24
		var along := (p1 - p0).normalized()
		_box(_guard, base, along, out, up, Vector3(0.14, b_hi + 0.05, 0.14))


## A box standing on `base` (bottom centre), axes along / out / up.
func _box(st: SurfaceTool, base: Vector3, along: Vector3, out: Vector3, up: Vector3, size: Vector3) -> void:
	var ax := along * size.x * 0.5
	var az := out * size.z * 0.5
	var top := up * size.y
	var c := [base - ax - az, base + ax - az, base + ax + az, base - ax + az]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var n := ((a + b) * 0.5 - base).normalized()
		_quad(st, a, b, b + top, a + top, n, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_quad(st, c[0] + top, c[1] + top, c[2] + top, c[3] + top, up, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
