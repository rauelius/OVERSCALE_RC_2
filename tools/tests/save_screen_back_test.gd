extends SceneTree
## (Nov 22, Rauel: the game crashed on Linux backing out of the save screen)
## Menu -> SAVES -> B back to the menu, twice (B, then the SAVES button and
## B). Prints DONE OK; any SCRIPT ERROR is a failure. Run under xvfb with a
## window (opengl3), on a scratch copy of user:// (put back at the end).
const SS := preload("res://scripts/save_slots.gd")
var f := 0
var real := ""
var aside := ""

func _initialize() -> void:
	real = ProjectSettings.globalize_path("user://").trim_suffix("/")
	aside = real.get_base_dir().path_join("_back_crash_aside")
	DirAccess.make_dir_recursive_absolute(aside)
	for x in DirAccess.get_files_at(real):
		DirAccess.rename_absolute(real.path_join(x), aside.path_join(x))
	for d in DirAccess.get_directories_at(real):
		DirAccess.rename_absolute(real.path_join(d), aside.path_join(d))
	SS._cur = -1
	SS._migrate()
	SS.create(1, "RAUEL")
	change_scene_to_file("res://scenes/menu.tscn")

func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var u := InputEventAction.new()
	u.action = action
	u.pressed = false
	Input.parse_input_event(u)

func _process(_d: float) -> bool:
	f += 1
	if f % 20 == 0:
		print("frame ", f, " scene ", current_scene.name if current_scene else "none")
	if f == 40:
		print("-> saves")
		change_scene_to_file("res://scenes/save_screen.tscn")
	if f == 100:
		print("-> B")
		_press("ui_cancel")
	if f == 200:
		print("-> saves again via button")
		var m = current_scene
		if m and m.get("_saves"):
			m._saves.emit_signal("pressed")
	if f == 260:
		_press("ui_cancel")
	if f == 360:
		SS._cur = 0
		SS._remove_tree(real)
		DirAccess.make_dir_recursive_absolute(real)
		for x in DirAccess.get_files_at(aside):
			DirAccess.rename_absolute(aside.path_join(x), real.path_join(x))
		for d in DirAccess.get_directories_at(aside):
			DirAccess.rename_absolute(aside.path_join(d), real.path_join(d))
		DirAccess.remove_absolute(aside)
		print("DONE OK")
		return true
	return false
