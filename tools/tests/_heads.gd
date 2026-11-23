extends SceneTree
func _initialize():
	var ids := PixelHeads.ids()
	print("IDS ", ids.size(), " ", ids)
	var out := Image.create(64 * ids.size(), 64, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.15, 0.15, 0.25))
	for i in ids.size():
		var t := PixelHeads.head(ids[i])
		if t == null:
			print("NOHEAD ", ids[i]); continue
		var im := t.get_image()
		im.resize(60, 60, Image.INTERPOLATE_NEAREST)
		out.blend_rect(im, Rect2i(0, 0, 60, 60), Vector2i(i * 64 + 2, 2))
	out.save_png("/tmp/heads.png")
	quit()
