extends SceneTree
## Results screen: env TRACK, DRIVER, CAR, MODE (race|time_trial). Calls the
## RaceManager's _finish() after the countdown and saves views/finish.png.
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var f := 0
var main: Node
func _initialize() -> void:
	RaceSetup.mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	if OS.get_environment("CAR") != "":
		Garage.selected = Garage.index_of(OS.get_environment("CAR"))
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 280:
		main.get_node("RaceManager").call("_finish")
	if f == 300:
		root.get_viewport().get_texture().get_image().save_png(DIR + "finish.png")
	if f == 230:
		root.get_viewport().get_texture().get_image().save_png(DIR + "grid.png")
	if f > 301:
		quit()
	return false
