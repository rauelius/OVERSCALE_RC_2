extends SceneTree
## Renders models from the asset library (glTF loaded at runtime, so the
## .gdignore'd library needs no import) in a grid with labels, under the
## new-look lighting. Env MODELS = "label=abs_path;...", COLS, OUT, SPACING.
func _initialize() -> void:
	var specs := OS.get_environment("MODELS").split(";", false)
	var cols := int(OS.get_environment("COLS")) if OS.has_environment("COLS") else 6
	var spacing := float(OS.get_environment("SPACING")) if OS.has_environment("SPACING") else 6.0
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/skies/rural_asphalt_road.exr")
	sky.sky_material = pm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.9
	sun.light_color = Color(1.0, 0.82, 0.62)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(400, 400)
	ground.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.52, 0.18)
	ground.material_override = gm
	root.add_child(ground)
	var rows := int(ceil(specs.size() / float(cols)))
	for i in specs.size():
		var parts := specs[i].split("=")
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(parts[1], st) != OK:
			print("can't load ", parts[1])
			continue
		var node := doc.generate_scene(st) as Node3D
		# fit into a box `spacing * 0.8` wide, keep proportions; normalise height for trees
		var box := AABB()
		var first := true
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != node:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var b := t * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var k := (spacing * 0.8) / maxf(maxf(box.size.x, box.size.z), box.size.y * 0.6)
		node.scale = Vector3.ONE * k
		var x := (i % cols - (cols - 1) * 0.5) * spacing
		var z := (i / cols) * spacing * 1.3
		node.position = Vector3(x - box.get_center().x * k, -box.position.y * k, z - box.get_center().z * k)
		root.add_child(node)
		var l := Label3D.new()
		l.text = "%s\n%d tris" % [parts[0], _tris(node)]
		l.font_size = 48
		l.pixel_size = 0.006 * spacing / 6.0
		l.position = Vector3(x, 0.05, z + spacing * 0.55)
		l.rotation_degrees.x = -60
		l.modulate = Color(1, 1, 1)
		l.outline_size = 12
		root.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	var depth := rows * spacing * 1.3
	cam.look_at_from_position(Vector3(0, depth * 0.9 + 8, depth + spacing * 2.5), Vector3(0, 1.5, depth * 0.42))
	cam.current = true
func _tris(n: Node) -> int:
	var t := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t
func _process(_d: float) -> bool:
	if Engine.get_process_frames() < 12:
		return false
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	return true
