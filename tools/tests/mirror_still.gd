extends SceneTree
## (Dec 7) Mirror Mode stills: the same moment with MIRROR off and on.
## Env TRACK, MIRROR=1, OUT (a png path), GP=<cup> for a Grand Prix grid.
var main: Node
var car: RCCar
var f := 0
var go_f := -1
func _initialize() -> void:
	RaceSetup.mode = "race"
	RaceSetup.mirror = OS.get_environment("MIRROR") == "1"
	OS.set_environment("INTRO", "0")
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon"
	if OS.get_environment("GP") != "":
		GrandPrix.start(int(OS.get_environment("GP")))
		RaceSetup.mode = "grand_prix"
		track = GrandPrix.track_id()
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _process(_d: float) -> bool:
	f += 1
	var at := int(OS.get_environment("AT")) if OS.get_environment("AT") != "" else 40
	if f == at:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
