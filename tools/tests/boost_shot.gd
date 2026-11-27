extends SceneTree
## Screenshots of the boost meter at several values and states (bottom-left
## corner). Env: DRIVER. Saves views/boostm_<n>.png.
const DIR := "/tmp/views/"
var main: Node
var car: RCCar
var f := 0
var stage := 0
var t0 := 0
var STAGES: Array = []
const ALL_STAGES := [[0.0, ""], [15.0, ""], [45.0, ""], [75.0, ""], [100.0, ""], [70.0, "boost"], [100.0, "triple"], [50.0, "gain"]]

func _initialize() -> void:
	STAGES = [[100.0, "triple"]] if OS.get_environment("ONLY") == "triple" else ALL_STAGES
	RaceSetup.mode = "race"
	Roster.selected = Roster.index_of(OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else "tyrone")
	Garage.selected = Garage.pool_for(Roster.current())[0]
	main = load("res://scenes/tracks/berlin_turnpike.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")

func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if f == 4:
		rm.call("_go")
	if f < (int(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 20):
		return false
	if t0 == 0:
		t0 = f
	var local := f - t0
	var st: Array = STAGES[stage]
	Input.action_press("accelerate")
	if local == 1:
		car._set_boost(st[0] if st[1] != "gain" else 0.0)
		if st[1] == "triple":
			car.is_hyper = true
			car.hyper_changed.emit(true)
		elif car.is_hyper:
			car.end_hyper()
	if st[1] == "gain" and local == 30:
		car._set_boost(50.0)
	if st[1] == "boost":
		Input.action_press("boost")
	else:
		Input.action_release("boost")
	var at := 34 if st[1] == "gain" else 40
	if local == at:
		var img := root.get_texture().get_image()
		img.get_region(Rect2i(0, img.get_height() - 260, 780, 260)).save_png(DIR + "boostm_%d.png" % stage)
		stage += 1
		t0 = f
		if stage >= STAGES.size():
			quit()
			return true
	return false
