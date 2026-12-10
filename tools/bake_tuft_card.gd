extends SceneTree
## (Dec 9, Rauel's textures job 2, Q4/Q13-Q20) Bakes Poly Haven's Grass
## Bermuda 01 (CC0: 21 clumps in a row, 224k triangles, far too heavy to
## scatter) into a 2x2 sheet of see-through side-on pictures of its four
## tallest clumps, for cheap crossed-card tufts along road edges
## (scripts/grass_tufts.gd).
##   godot --path . --rendering-driver vulkan --script res://tools/bake_tuft_card.gd -- <grass_bermuda_01_4k.gltf> <its _diff_4k.jpg> <out.png> <_alpha_4k.png from the .blend zip>
## Drawn unshaded (its own colour only; lit and tinted in the game, Q18).
var out := ""
var vp: SubViewport
var cam: Camera3D
var meshes: Array[MeshInstance3D] = []
var cells: Array[Image] = []
var f := 0
var idx := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[2]
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(args[0], st) != OK:
		push_error("can't read " + args[0])
		quit(1)
		return
	var col := Image.load_from_file(args[1])
	col.convert(Image.FORMAT_RGBA8)
	var al := Image.load_from_file(args[3])
	al.convert(Image.FORMAT_L8)
	for y in col.get_height():
		for x in col.get_width():
			var c := col.get_pixel(x, y)
			c.a = al.get_pixel(x, y).r
			col.set_pixel(x, y, c)
	col.generate_mipmaps()
	var tex := ImageTexture.create_from_image(col)
	var model := doc.generate_scene(st) as Node3D
	vp = SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	vp.add_child(model)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mi.material_override = mat
		meshes.append(mi)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true


func _frame(mi: MeshInstance3D) -> void:
	for m in meshes:
		m.visible = m == mi
	var b := mi.global_transform * mi.get_aabb()
	var s := maxf(b.size.x, b.size.y) * 1.05
	cam.size = s
	var c := b.get_center()
	# Bottom of the clump at the bottom of the cell.
	cam.global_position = Vector3(c.x, b.position.y + s * 0.5 - s * 0.02, b.end.z + 2.0)


func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		# The four bushiest clumps (width x height; the tallest are bare stalks).
		meshes.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
			var sa := (a.global_transform * a.get_aabb()).size
			var sb := (b.global_transform * b.get_aabb()).size
			return sa.x * sa.y > sb.x * sb.y)
		meshes = meshes.slice(0, 4)
		for m in vp.find_children("*", "MeshInstance3D", true, false):
			if not m in meshes:
				(m as MeshInstance3D).visible = false
				m.queue_free()
		_frame(meshes[0])
	elif f > 3 and (f - 3) % 6 == 0:
		cells.append(vp.get_texture().get_image())
		idx += 1
		if idx >= 4:
			var sheet := Image.create(512, 512, false, Image.FORMAT_RGBA8)
			for i in 4:
				cells[i].convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(cells[i], Rect2i(0, 0, 256, 256), Vector2i((i % 2) * 256, (i / 2) * 256))
			sheet.save_png(out)
			print("saved ", out)
			quit(0)
		else:
			_frame(meshes[idx])
	return false
