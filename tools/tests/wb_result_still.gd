extends SceneTree
## (Nov 28) A still of WheelBall's end-of-match panel in Story Mode (the
## buttons): OUT (png).
var main: Node
var f := 0
func _initialize() -> void:
	SocStory.active = true
	SocManager.practice = false
	RaceSetup.mode = "soccar"
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	var sm := root.find_children("*", "SocManager", true, false)
	if f == 120 and sm.size():
		var m = sm[0]
		m.score[0] = 6
		m.score[1] = 1
		m.call("_end_match")
	if f == 200:
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
