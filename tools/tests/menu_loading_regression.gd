extends SceneTree
## The menu's race footage (GPT review, Oct 21): the screen stays dark until
## the first track's footage is ready, and a failed first load still tries
## the next track. Prints MENU LOADING: N failed.
## godot --headless --path . -s res://tools/tests/menu_loading_regression.gd
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _run() -> void:
	var footage := MenuFootage.new()
	footage.fade = ColorRect.new()
	footage.fade.color = Color.BLACK
	footage._process(1.0)
	check(footage.fade.color.a == 1.0, "first load keeps the empty world hidden")
	# A failed first load has no coverage camera, but must still retry.
	footage._order = ["backyard_canyon"]
	footage._left = 0.01
	footage._process(0.02)
	check(not footage._loading.is_empty(), "first-load failure can advance to another track")
	# (Let the queued load finish the way the game does, checking each frame:
	# one blocking load_threaded_get() here sometimes hung, Oct 21.)
	if not footage._loading.is_empty():
		var path := str(footage._loading.scene)
		for i in 3600:
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			await process_frame
	footage.fade.free()
	footage.free()
	print("MENU LOADING: %d failed" % failed)
	quit(1 if failed else 0)
