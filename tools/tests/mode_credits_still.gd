extends SceneTree
## (Nov 28) A still of a mode's credits roll MODE (racing, battle, basher,
## soccar) AT seconds in: OUT (png). Prints the song length, roll pace and
## pictures found.
var f := 0
var node: Node
func _initialize() -> void:
	ModeCredits.mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "racing"
	node = (load(ModeCredits.SCENE) as PackedScene).instantiate()
	root.add_child(node)
func _process(d: float) -> bool:
	f += 1
	if f == 20:
		print("CREDITS mode=%s len=%.1f speed=%.1f pics=%d roll=%.0f" % [ModeCredits.mode, node._len, node._speed, node._pics.size(), node._roll.size.y])
	if f == int(float(OS.get_environment("AT")) * 60.0):
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
