extends SceneTree
## Menu flow with simulated controller input: main menu → Race → track
## select → move right twice (Hubbard Park) → LB (time trial) → A → race
## starts → back to the track select (same card) → B → main menu.
var f := 0
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)
func _joy(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventJoypadButton.new()
	r.button_index = button
	r.pressed = false
	Input.parse_input_event(r)
func _focus() -> String:
	var fo := root.get_viewport().gui_get_focus_owner()
	return (fo as Button).text if fo is Button and (fo as Button).text != "" else (str(fo.name) if fo else "none")
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var music := root.get_node_or_null("Music")
		print("music: ", music.player.stream.resource_path if music and music.player.stream else "none")
		print("main menu focus: ", _focus())
		# (Story Mode is first on the Early Access main menu since Oct 14.)
		if _focus().strip_edges().to_upper() == "STORY MODE":
			_press("ui_down")
	if f == 14:
		print("pressing A on: ", _focus())
		_press("ui_accept")
	if f == 30:
		print("scene: ", current_scene.name, "  mode: ", RaceSetup.mode)
		_press("ui_right")
	if f == 34:
		_press("ui_right")
	if f == 38:
		_joy(JOY_BUTTON_LEFT_SHOULDER)
	if f == 42:
		print("mode after LB: ", RaceSetup.mode)
		_press("ui_accept")
	if f == 70:
		print("scene after A: ", current_scene.name)
		var rm := current_scene.get_node_or_null("RaceManager")
		print("race state: ", rm.state if rm else -1)
	if f == 80:
		current_scene.get_node("RaceManager").go_to_menu()
	if f == 100:
		print("back to: ", current_scene.name, "  selected card: ", current_scene.get("_selected"))
		_press("ui_cancel")
	if f == 120:
		print("after B: ", current_scene.name)
		return true
	return false
