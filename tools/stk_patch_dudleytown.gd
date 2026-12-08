extends SceneTree
## (Dec 8, Rauel's SuperTuxKart pass, Q29) Puts the new Dudleytown look onto
## the SAVED scene without rebuilding it: a fresh run of build_dudleytown.gd
## would also rebuild the signs unfitted (they are fitted and swapped by
## tools/signs), so the road, signs and everything else are left exactly as
## they were and only these things change:
##  - the stone material (stone_blocks, colour 0.42/0.41/0.38) gets the rock photo,
##  - the wood materials (the three browns) get the plank photo, by world position,
##  - every road gets the plank grain and the finer plank tile (its own plank relief stays),
##  - the StkDressing (pine cards), LeafFall and PhoneTextures nodes are added.
## The same stone and wood changes go into dudleytown_dressing.scn (the baked
## small scatters). The builder (tools/build_dudleytown.gd) has the same
## changes, so a rebuild gives the same look.
##   godot --headless --path . -s tools/stk_patch_dudleytown.gd -- <raw builder scene .tscn>
## The raw scene is what build_dudleytown.gd saves (before any sign step); only
## its three new nodes are taken from it.

const TRACK := "res://scenes/tracks/dudleytown.tscn"
const DRESS := "res://scenes/tracks/dudleytown_dressing.scn"
const WOODS := [Color(0.28, 0.22, 0.16), Color(0.26, 0.19, 0.13), Color(0.24, 0.17, 0.11)]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <raw builder scene>")
		quit(1)
		return
	var ps: PackedScene = load(TRACK)
	var root := ps.instantiate()
	var raw_root: Node = (load(args[0]) as PackedScene).instantiate()
	# 1. Materials in the track scene.
	var counts := _patch_materials(root)
	print("TRACK stone=%d wood=%d" % [counts[0], counts[1]])
	# 2. Roads.
	var roads := 0
	for n in root.find_children("*", "Path3D", true, false):
		if "plank_detail_path" in n:
			n.set("plank_detail_path", "res://assets/textures/stk/wood_planks1_detail.png")
			n.set("plank_tile", 1.1)
			roads += 1
	print("ROADS %d" % roads)
	# 3. New nodes, copied from the raw scene.
	for nm in ["StkDressing", "LeafFall", "PhoneTextures"]:
		if root.get_node_or_null(nm) != null:
			root.get_node(nm).free()
		var src := raw_root.get_node(nm)
		var dup := src.duplicate(Node.DUPLICATE_USE_INSTANTIATION | Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS)
		root.add_child(dup)
		_own_all(dup, root)
	var out := PackedScene.new()
	print("PACK track ", out.pack(root))
	print("SAVE track ", ResourceSaver.save(out, TRACK))
	# 4. The baked dressing.
	var dps: PackedScene = load(DRESS)
	var droot := dps.instantiate()
	var dc := _patch_materials(droot)
	print("DRESSING stone=%d wood=%d" % [dc[0], dc[1]])
	var dout := PackedScene.new()
	print("PACK dressing ", dout.pack(droot))
	print("SAVE dressing ", ResourceSaver.save(dout, DRESS, ResourceSaver.FLAG_COMPRESS))   # (as merge_small_scatters.gd saves it)
	quit()


func _own_all(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)
	n.owner = owner_node


## Returns [stones patched, woods patched] (each material once).
func _patch_materials(root: Node) -> Array:
	var seen := {}
	var stone := 0
	var wood := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [(node as GeometryInstance3D).material_override]
		if node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			if mesh != null:
				for s in mesh.get_surface_count():
					mats.append(mesh.surface_get_material(s))
					mats.append((node as MeshInstance3D).get_surface_override_material(s))
		elif node is MultiMeshInstance3D:
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				for s in mm.mesh.get_surface_count():
					mats.append(mm.mesh.surface_get_material(s))
		for m in mats:
			if m == null or seen.has(m):
				continue
			seen[m] = true
			if _is_stone(m):
				var sm := m as ShaderMaterial
				sm.set_shader_parameter("photo", load("res://assets/textures/stk/rockwall.jpg"))
				sm.set_shader_parameter("photo_mix", 0.8)
				sm.set_shader_parameter("photo_tile", 3.0)
				sm.set_shader_parameter("photo_bump", 0.2)
				stone += 1
			elif _is_wood(m):
				var st := m as StandardMaterial3D
				var c := st.albedo_color
				st.albedo_color = Color(c.r * 2.0, c.g * 2.0, c.b * 2.0, c.a)
				st.albedo_texture = load("res://assets/textures/stk/wood_planks1_detail.png")
				st.normal_enabled = true
				st.normal_texture = load("res://assets/textures/stk/wood_planks1_nrm.png")
				st.normal_scale = 0.8
				st.uv1_triplanar = true
				st.uv1_world_triplanar = true
				st.uv1_scale = Vector3(0.9, 0.9, 0.9)
				st.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				wood += 1
	return [stone, wood]


func _is_stone(m: Material) -> bool:
	if not (m is ShaderMaterial):
		return false
	var sm := m as ShaderMaterial
	if sm.shader == null or not sm.shader.resource_path.ends_with("stone_blocks.gdshader"):
		return false
	var a = sm.get_shader_parameter("stone_a")
	return a is Color and (a as Color).is_equal_approx(Color(0.42, 0.41, 0.38))


func _is_wood(m: Material) -> bool:
	if not (m is StandardMaterial3D):
		return false
	var st := m as StandardMaterial3D
	if st.albedo_texture != null or not is_equal_approx(st.roughness, 0.95):
		return false
	for w: Color in WOODS:
		if st.albedo_color.is_equal_approx(w):
			return true
	return false
