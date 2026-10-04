extends SceneTree
## Screenshot of the Settings screen (opened from the main menu).
var f := 0
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var m = load("res://scripts/settings_menu.gd").open(current_scene)
		print("opened ", m, " in ", current_scene, " size ", m.size)
	if f == 29: print("children ", current_scene.get_child_count(), " last ", current_scene.get_child(current_scene.get_child_count()-1), " vis ", current_scene.get_child(current_scene.get_child_count()-1).visible)
	if f == 30:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/settings.png")
		return true
	return false
