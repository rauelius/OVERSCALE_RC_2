extends SceneTree
## Screenshot of a menu scene. Env: SCENE (res path), OUT (png), PLAYERS
## (fake split-screen players), PICKING (driver select: whose turn).
var f := 0


func _initialize() -> void:
	var pl := root.get_node("Players")
	pl.call("_ready")
	if OS.has_environment("PICKING"):
		pl.set("picking", int(OS.get_environment("PICKING")))
	change_scene_to_file.call_deferred(OS.get_environment("SCENE"))


func _process(_d: float) -> bool:
	f += 1
	if f == 40:
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		print("saved ", OS.get_environment("OUT"))
		quit()
	return false
