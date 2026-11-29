extends SceneTree
## (Nov 28) The main menu, then a mode's page (SUB: racing, battle, basher,
## soccar, music): a still mid-sweep (OUT_MID) and after it (OUT).
var menu: Node
var f := 0
func _initialize() -> void:
	menu = (load("res://scenes/menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
func _process(_d: float) -> bool:
	f += 1
	if f == 90:
		menu.call("_sub", OS.get_environment("SUB"), 0)
	if f == 90 + 24 and OS.get_environment("OUT_MID") != "":
		root.get_texture().get_image().save_png(OS.get_environment("OUT_MID"))
	if f == 90 + 90:
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
