extends SceneTree
## Screenshots of the reaction HUD in each state, in a real race.
## Env: TRACK, DRIVER (roster id). Saves views/react_<n>.png.
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var f := 0
var stage := -1
var t0 := 0
const STAGES := ["normal", "happy", "hit", "triple", "invincible", "defeat"]

func _initialize() -> void:
	RaceSetup.mode = "race"
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
		var pool := Garage.pool_for(Roster.current())
		Garage.selected = pool[0]
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "berlin_turnpike"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")

func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if f == 4 and rm and rm.has_method("_go"):
		rm.call("_go")
	if f < 20:
		return false
	if stage < 0:
		stage = 0
		t0 = f
	var hud: RaceHUD = rm.hud
	var r := hud.reaction
	var local := f - t0
	if local == 1:
		match STAGES[stage]:
			"happy": r.show_happy()
			"hit": r.show_hit()
			"triple": car.is_hyper = true; car.hyper_changed.emit(true)
			"invincible":
				car.hyper_changed.emit(false)
				car.is_hyper = false
				car.boost = 100.0
				car.start_track_sus()
			"defeat":
				hud.show_race_finish(["1. Somebody", "..."], 7, true)
				hud.show_defeat(car.driver_id)
	var at := 8 if STAGES[stage] == "hit" else (14 if STAGES[stage] == "happy" else 40)
	if local == at:
		root.get_texture().get_image().save_png(DIR + "react_%d.png" % stage)
		stage += 1
		t0 = f
		if stage >= STAGES.size():
			quit()
			return true
	return false
