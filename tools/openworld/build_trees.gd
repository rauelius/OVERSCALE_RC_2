extends SceneTree
## Bakes the open world's tree meshes (Oct 14) to assets/openworld/trees/:
##   leafy_a.res, leafy_b.res : low-poly broadleaf trees made here (a six-sided
##                              trunk under one or two faceted crowns; about
##                              50 triangles, for whole forests). Original.
##   pine_tall.res, pine_round.res : Kenney Nature Kit pines (CC0,
##                              assets/nature/kenney), merged into one mesh.
## Each is 1 unit tall, standing on y = 0. OWTerrain scatters them on the
## near ground (instance colours tint them).
## Run: godot --headless --path . -s res://tools/openworld/build_trees.gd

const OUT := "res://assets/openworld/trees/"
const BARK := Color(0.36, 0.25, 0.17)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_leafy([[Vector3(0, 0.62, 0), Vector3(0.36, 0.32, 0.36)], [Vector3(0.1, 0.8, -0.06), Vector3(0.22, 0.2, 0.22)]], Color(0.25, 0.44, 0.17), 0.42), "leafy_a")
	_save(_leafy([[Vector3(0, 0.66, 0), Vector3(0.26, 0.36, 0.26)]], Color(0.32, 0.5, 0.19), 0.36), "leafy_b")
	var ku: Script = load("res://tools/kit_util.gd")
	_save(ku.call("mesh", "kenney/tree_pineTallA_detailed.glb") as ArrayMesh, "pine_tall")
	_save(ku.call("mesh", "kenney/tree_pineRoundA.glb") as ArrayMesh, "pine_round")
	quit()


func _save(m: ArrayMesh, name: String) -> void:
	var err := ResourceSaver.save(m, OUT + name + ".res")
	var tris := 0
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	print("%s: %d triangles, %s" % [name, tris, "ok" if err == OK else "ERROR %d" % err])


## A broadleaf tree: a trunk up to `trunk_top`, and crowns [centre, radii]
## (icosahedra, flat-shaded).
func _leafy(crowns: Array, leaf: Color, trunk_top: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# The trunk: six sides, a little narrower at the top.
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var b0 := Vector3(cos(a0), 0, sin(a0)) * 0.045
		var b1 := Vector3(cos(a1), 0, sin(a1)) * 0.045
		var t0 := Vector3(cos(a0) * 0.03, trunk_top, sin(a0) * 0.03)
		var t1 := Vector3(cos(a1) * 0.03, trunk_top, sin(a1) * 0.03)
		st.set_color(BARK)
		for v in [b0, t1, t0, b0, b1, t1]:
			st.add_vertex(v)
	# The crowns.
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var iv := [Vector3(-1, phi, 0), Vector3(1, phi, 0), Vector3(-1, -phi, 0), Vector3(1, -phi, 0),
		Vector3(0, -1, phi), Vector3(0, 1, phi), Vector3(0, -1, -phi), Vector3(0, 1, -phi),
		Vector3(phi, 0, -1), Vector3(phi, 0, 1), Vector3(-phi, 0, -1), Vector3(-phi, 0, 1)]
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for cr: Array in crowns:
		var c: Vector3 = cr[0]
		var r: Vector3 = cr[1]
		for fc: Array in faces:
			# A little light and shade per face (darker underneath).
			var mid: Vector3 = ((iv[fc[0]] + iv[fc[1]] + iv[fc[2]]) as Vector3).normalized()
			st.set_color(leaf * (0.82 + 0.22 * mid.y))
			for q in [fc[0], fc[2], fc[1]]:
				st.add_vertex(c + (iv[q] as Vector3).normalized() * r)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m
