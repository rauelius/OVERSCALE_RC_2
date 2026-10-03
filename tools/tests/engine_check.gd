extends SceneTree
func _initialize() -> void:
	print("physics engine setting: '", ProjectSettings.get_setting("physics/3d/physics_engine"), "'")
	var s := AudioStreamMP3.load_from_file("res://assets/music/good_disasters.mp3")
	print("mp3 length: ", s.get_length() if s else -1.0)
	quit()
