extends SceneTree
## xvfb-run -a godot --path . --resolution 960x540 --rendering-driver opengl3 -s res://tools/tests/attract_mode_test.gd
## (Nov 21, Rauel) The main menu's attract mode: after 30 s idle the replays
## fade in (racing, BattlesVille and WheelBall mixed) with the logo, the
## prompt and a caption; a press fades back to the menu without picking
## anything, and the replays are freed. Needs a display (not headless).
## Saves /tmp/attract.png. Prints ATTRACT: <n> failed.

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait_state(am: AttractMode, want: String, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if am.state == want:
			return true
	return false


func _run() -> void:
	var places := MenuFootage.places(true)
	var kinds := {}
	for p in places:
		kinds[str(p.kind)] = true
	_ok(kinds.has("track") and kinds.has("battle") and kinds.has("wheelball"), "the footage mixes racing, BattlesVille and WheelBall (%d places)" % places.size())
	_ok(AttractMode.caption_for({"kind": "battle", "id": "missile_site"}).begins_with("BATTLESVILLE  ·  "), "captions name the mode and place (%s)" % AttractMode.caption_for({"kind": "battle", "id": "missile_site"}))
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 10:
		await process_frame
	var am := menu.get_node_or_null("AttractMode") as AttractMode
	_ok(am != null, "the main menu has attract mode (PC)")
	if am == null:
		return _end()
	_ok(am.state == "off" and AttractMode.IDLE == 30.0, "it waits 30 s")
	# A key press keeps it away.
	am.idle = 20.0
	var ev := InputEventKey.new()
	ev.keycode = KEY_SHIFT
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	_ok(am.idle < 1.0, "any press resets the wait (%.1f s)" % am.idle)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	am.idle = AttractMode.IDLE - 0.2
	var on: bool = await _wait_state(am, "on", 180.0)
	_ok(on, "after 30 s idle the replays fade in")
	if on:
		am._footage.clip_started.connect(func(pl): print("  clip ", pl.scene, " ", pl.footage))
		print("  world: ", am._footage._world.name if am._footage._world else "-", " cov ", am._footage._cov.get_class() if am._footage._cov else "-", " ", am._footage._cov.get_script().resource_path if am._footage._cov else "")
		for i in 20:
			await process_frame
		_ok(am._caption.text != "", "a caption: %s" % am._caption.text)
		root.get_viewport().get_texture().get_image().save_png("/tmp/attract.png")
		var scene_before := current_scene
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_A
		jb.pressed = true
		Input.parse_input_event(jb)
		await process_frame
		var back: bool = await _wait_state(am, "off", 40.0)
		print("  state %s box %s footage %s" % [am.state, am._box, am._footage])
		_ok(back and am._box == null and am._footage == null, "a press fades back to the menu and frees the replays")
		_ok(current_scene == scene_before, "...without picking anything")
		jb = jb.duplicate()
		jb.pressed = false
		Input.parse_input_event(jb)
	_end()


func _end() -> void:
	print("ATTRACT: %d failed" % fails)
	quit(1 if fails > 0 else 0)
