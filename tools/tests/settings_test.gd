extends SceneTree
## Settings: open from the main menu, change music volume, rebind boost to
## a new key (simulated key press), save, reload settings from disk, check
## the binding and bus volume stuck, then reset controls.
var f := 0
var menu: Node
var sm: Control
func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	change_scene_to_file("res://scenes/menu.tscn")
func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventKey.new()
	r.physical_keycode = code
	r.pressed = false
	Input.parse_input_event(r)
func _process(_d: float) -> bool:
	f += 1
	var S: Node = root.get_node("Settings")
	if f == 10:
		sm = load("res://scripts/settings_menu.gd").open(current_scene)
	if f == 12:
		print("boost before: kb=%s pad=%s" % [S.binding_text("boost", false), S.binding_text("boost", true)])
		S.set_volume("music", 40.0)
		print("music bus dB at 40%%: %.1f" % AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
		sm._listen("boost", false)
	if f == 40: _key(KEY_V)
	if f == 42:
		print("boost after rebind: kb=%s pad=%s" % [S.binding_text("boost", false), S.binding_text("boost", true)])
		sm.close()
	if f == 44:
		# Pretend the game restarted: reset to project defaults, then load the file.
		InputMap.load_from_project_settings()
		S.volume["music"] = 100.0
		S.load_settings()
		print("after reload: boost kb=%s, music=%d%%, V pressed counts as boost: %s" % [S.binding_text("boost", false), int(S.volume["music"]), _v_is_boost()])
		print(FileAccess.get_file_as_string("user://settings.cfg"))
		S.reset_controls()
		S.set_volume("music", 100.0)
		S.save_settings()
		print("after reset: boost kb=%s" % S.binding_text("boost", false))
		return true
	return false
func _v_is_boost() -> bool:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_V
	e.pressed = true
	return InputMap.event_is_action(e, "boost")
