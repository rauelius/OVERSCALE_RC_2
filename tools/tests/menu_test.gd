extends SceneTree
var f := 0
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var music := root.get_node_or_null("Music")
		print("music autoload: ", music != null, " playing: ", music.player.playing if music else false, " stream: ", music.player.stream.resource_path if music and music.player.stream else "none")
		var focused := root.get_viewport().gui_get_focus_owner()
		print("focused button: ", focused.text if focused else "none")
		focused.emit_signal("pressed")
	if f == 40:
		print("current scene after pressing: ", current_scene.name if current_scene else "none")
		var rm := current_scene.get_node_or_null("RaceManager")
		print("race state: ", rm.state if rm else -1)
	if f == 50:
		current_scene.get_node("RaceManager").go_to_menu()
	if f == 70:
		print("back to: ", current_scene.name)
		return true
	return false
