class_name GrassTufts
extends MultiMeshInstance3D
## (Dec 9, Rauel's textures job 2, Q4/Q13-Q20) Small grass tufts along the
## road edges of racing tracks, where the edge meets grass (Q17): looks
## only, no effect on handling (Q16), swaying gently (Q15), about wheel
## height (Q19), tinted to the ground's grass there (Q18). A light fringe
## on Medium, a little denser on High and Ultra, none on Low or phones
## (Q13/Q14). SurfaceDress adds one per racing track.
##
## Placement: every few metres along each road, just past each edge, a ray
## down finds the ground; a tuft goes there only if it's the track's grass
## ground (terrain or lawn drawn in code: not a wall, kerb, road, building,
## water or sand), flat, and about level with the road.

## (Dec 9, Rauel's toy-tuft answers T1-T40) Which sheet: Rauel's ChatGPT
## cartoon tufts, or the Grass Bermuda 01 clumps (kept so we can switch
## back, T17/T21): change this one line.
const TOY := true
## (Dec 10, Rauel's ground-and-walls Q19: "Dudleytown tufts only on grass edges,
## not on the leaf floor".) Dudleytown's whole ground body is tagged "leaf" (the
## falling leaves) but is drawn as dark olive grass, so there is no separate
## leaf floor to leave out: the tufts stand on that grass. Change this one line
## to true to leave out everything tagged "leaf" (Dudleytown then has no tufts).
const SKIP_LEAF_GROUND := false
const SHEET: Texture2D = preload("res://assets/textures/grass_tufts_toy.png") if TOY else preload("res://assets/textures/grass_tuft_sheet.png")
const SHADER := preload("res://shaders/grass_tuft.gdshader")
const HEIGHT := 0.5 if TOY else 0.55
const TIERS := ["medium", "high", "ultra"]

var _root: Node
var _f := 0


static func add_to(root: Node) -> void:
	if root.has_node("GrassTufts"):
		return
	var t := GrassTufts.new()
	t.name = "GrassTufts"
	t._root = root
	root.add_child(t)


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (No visibility range: for a MultiMesh it's measured from the node's own
	# origin, the middle of the map, which hid every tuft.)
	visible = false


func _physics_process(_d: float) -> void:
	# (After two physics frames, so the rays see the track.)
	_f += 1
	if _f == 3:
		_build()
		set_physics_process(false)


static func showing() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var st: Node = tree.root.get_node_or_null("Settings") if tree else null
	return st != null and str(st.get("quality")) in TIERS


func _ground_shader(n: Node) -> String:
	for c in n.get_children() + [n]:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var m: Material = mi.material_override
		if m == null and mi.mesh.get_surface_count() > 0:
			m = mi.mesh.surface_get_material(0)
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			return (m as ShaderMaterial).shader.resource_path.get_file()
	return ""


func _build() -> void:
	var space := get_world_3d().direct_space_state
	var step := 1.6 if str(get_tree().root.get_node("Settings").get("quality")) != "medium" else 3.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 1209
	var xforms: Array[Transform3D] = []
	var customs: Array[Color] = []
	var tint := Color(0.0, 0.0, 0.0)
	var tints := 0
	for r in _root.find_children("*", "Path3D", true, false):
		var road := r as RoadPath
		if road == null or road.curve == null:
			continue
		var c := road.curve
		var length := c.get_baked_length()
		var d := 0.0
		while d < length:
			d += step * rng.randf_range(0.6, 1.4)
			var p := road.to_global(c.sample_baked(d))
			var p2 := road.to_global(c.sample_baked(minf(d + 0.5, length)))
			var fw := (p2 - p)
			fw.y = 0.0
			if fw.length() < 0.01:
				continue
			fw = fw.normalized()
			var right := fw.cross(Vector3.UP).normalized()
			for side in [-1.0, 1.0]:
				if rng.randf() < 0.45:
					continue
				# (T4) 1.5-4 m past the edge, so the kerbs don't hide them.
				var q: Vector3 = p + right * side * (road.width * 0.5 + rng.randf_range(1.5, 4.0)) + fw * rng.randf_range(-0.5, 0.5)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 3.0, q - Vector3.UP * 4.0))
				if hit.is_empty() or (hit.normal as Vector3).y < 0.9 or absf((hit.position as Vector3).y - p.y) > 1.2:
					continue
				if SKIP_LEAF_GROUND and str((hit.collider as Node).get_meta("surface", "")) == "leaf":
					continue
				var shader := _ground_shader(hit.collider as Node)
				if shader != "terrain.gdshader" and shader != "lawn.gdshader":
					continue
				# (No tufts in the sand by the sea: Q17.)
				var hp: Vector3 = hit.position
				# (A tuft: Rauel's cartoon tufts are one each; the thin Bermuda
				# clumps three close together, so they read as one bushy tuft.)
				for j in (1 if TOY else 3):
					var s := HEIGHT * rng.randf_range(0.75, 1.25)
					var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
					var o := Vector3(rng.randf_range(-0.14, 0.14), -0.03, rng.randf_range(-0.14, 0.14))
					xforms.append(Transform3D(b, hp + o))
					customs.append(Color(float(rng.randi() % 4) / 4.0, rng.randf(), 0.0, 0.0))
				if tints < 1:
					var mat := _grass_colour(hit.collider as Node)
					# (T12/T35) No tufts on snow (Powder Ridge's near-white grass).
					if mat != Color.BLACK and mat.get_luminance() > 0.6:
						return
					if mat != Color.BLACK:
						tint = mat
						tints += 1
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _cards()
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_custom_data(i, customs[i])
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("sheet", SHEET)
	# (A Color, so Godot turns it from screen colour into light like the
	# ground's own: a Vector3 skips that and came out pale.)
	m.set_shader_parameter("tint", tint if tints > 0 else Color(0.3, 0.5, 0.18))
	m.set_shader_parameter("toy", TOY)
	material_override = m
	visible = showing()
	if OS.has_environment("TUFT_DEBUG"):
		print("TUFTS ", xforms.size(), " tint ", tint)


## The ground's own grass colour (terrain or lawn: halfway between its two
## greens), or black when it can't tell.
func _grass_colour(n: Node) -> Color:
	for c in n.get_children() + [n]:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var sm := mi.material_override as ShaderMaterial
		if sm == null and mi.mesh.get_surface_count() > 0:
			sm = mi.mesh.surface_get_material(0) as ShaderMaterial
		if sm == null:
			continue
		var a: Variant = sm.get_shader_parameter("grass_a")
		var b: Variant = sm.get_shader_parameter("grass_b")
		var ca := Color(0.30, 0.52, 0.18)
		var cb := Color(0.22, 0.40, 0.13)
		if a is Color:
			ca = a
		elif a is Vector3:
			ca = Color((a as Vector3).x, (a as Vector3).y, (a as Vector3).z)
		if b is Color:
			cb = b
		elif b is Vector3:
			cb = Color((b as Vector3).x, (b as Vector3).y, (b as Vector3).z)
		return ca.lerp(cb, 0.5)
	return Color.BLACK


## Two cards crossed, 1 unit tall, roots at 0.
static func _cards() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI * 0.5]:
		var x := Vector3(cos(a), 0, sin(a)) * 0.5
		var y := Vector3.UP
		var v := [-x, x, x + y, -x + y]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.add_vertex(v[i])
	return st.commit()
