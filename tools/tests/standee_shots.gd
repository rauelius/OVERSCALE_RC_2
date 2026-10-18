extends SceneTree
## The drivers' pictures beside their cars (Oct 18): every driver with their
## own car in one framing, a PNG each. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/tests/standee_shots.gd
## env: OUT (folder, default /tmp/standees), FRAME (menu / garage, default menu).


func _init() -> void:
	await process_frame
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/standees"
	var kind := OS.get_environment("FRAME") if OS.has_environment("FRAME") else "menu"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var bd := GarageBackdrop.new()
	root.add_child(bd)
	bd.size = Vector2(1600, 900)
	bd.spin_speed = 0.0
	bd.frame(kind)
	for d in Roster.DRIVERS:
		var pool := Garage.pool_for(d)
		bd.show_car(pool[0] if not pool.is_empty() else 0)
		bd.show_driver(str(d.id))
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [kind, d.id]))
	print("STANDEE_SHOTS saved %d" % Roster.DRIVERS.size())
	quit()
