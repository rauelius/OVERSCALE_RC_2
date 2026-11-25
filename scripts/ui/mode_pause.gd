class_name ModePause
extends CanvasLayer
## The pause menu shared by Basher Park, Battlesville and WheelBall (Oct 11,
## Rauel: "the full menu available in the pause screen for the other
## modes", like racing's): Resume, the mode's own extras (reset the car...),
## Restart, Settings, back to the mode's level select, Main menu. Pause or
## B resumes. Pauses the tree while open.
##   ModePause.open(self, "Restart the run", "Basher Park",
##       "res://scenes/basher_select.tscn", [["Reset the car", func(): ...]])

signal closed

var _col: VBoxContainer
var _settings: SettingsMenu


static func open(owner: Node, restart_text: String, select_text: String, select_scene: String, extras: Array = []) -> ModePause:
	var m := ModePause.new()
	m.layer = 10
	m.process_mode = Node.PROCESS_MODE_ALWAYS
	owner.add_child(m)
	m._build(restart_text, select_text, select_scene, extras)
	owner.get_tree().paused = true
	return m


func _build(restart_text: String, select_text: String, select_scene: String, extras: Array) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	root.add_child(dim)
	_col = VBoxContainer.new()
	_col.position = Vector2(600, 210)
	_col.add_theme_constant_override("separation", 8)
	root.add_child(_col)
	var t := PRUI.label(_col, "PAUSED", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(400, 70)
	var resume := _add("Resume", close)
	if Tutorial.active():
		_add("Skip tutorial", func(): Tutorial.leave(get_tree(), false))   # (Nov 25: no checkmark)
	for e: Array in extras:
		var act: Callable = e[1]
		_add(str(e[0]), func():
			close()
			act.call())
	if Tutorial.active():
		_add("Restart this step", func(): Tutorial.restart_step(get_tree()))   # (Nov 25, Rauel Q25-Q31)
	else:
		_add(restart_text, func(): _leave(""))
	var settings := _add("Settings", func(): pass)
	settings.pressed.connect(func():
		_col.visible = false
		_settings = SettingsMenu.open(self)
		_settings.closed.connect(func():
			_settings = null
			_col.visible = true
			settings.grab_focus()))
	_add(select_text, func(): _leave(select_scene))
	# (Nov 9, Rauel) The game's main menu, not the mode's (a story ends).
	_add("Main menu", func():
		get_tree().paused = false
		if StoryRacing.active:
			StoryRacing.quit(true)
		elif StoryBattle.active:
			StoryBattle.quit(true)
		elif SocStory.active:
			SocStory.quit(true)
		else:
			load("res://scripts/menu.gd").call("go_main", get_tree()))
	resume.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(root)


func _add(text: String, action: Callable) -> Button:
	var b := PRUI.menu_button(_col, text, 400.0)
	b.pressed.connect(action)
	return b


## Closes the menu and lets the game run again.
func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	closed.emit()
	queue_free()


## Unpauses and goes to `scene` ("" = restart this one).
func _leave(scene: String) -> void:
	get_tree().paused = false
	if scene == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if _settings != null:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
