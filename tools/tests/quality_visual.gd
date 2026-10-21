extends SceneTree
## Render one scene to QA_OUT; requires a real rendering backend.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var scene := OS.get_environment("QA_SCENE")
	if change_scene_to_file(scene) != OK:
		quit(1)
		return
	for i in 180:
		await process_frame
	var footage := current_scene.get_node_or_null("Footage")
	if footage:
		for i in 1800:
			if footage.get("_world") != null:
				break
			await process_frame
		for i in 60:
			await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(OS.get_environment("QA_OUT"))
	print("QA CAPTURE: ", scene, " error=", error)
	quit(0 if error == OK else 1)
