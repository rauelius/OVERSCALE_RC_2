extends SceneTree
var f := 0
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 40:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/menu_demo.png")
		return true
	return false
