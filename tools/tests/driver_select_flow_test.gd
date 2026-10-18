extends SceneTree
## Driver select (Oct 18): picking a driver goes straight on with their own
## car (no car pick). MODE=race|battle|... Prints the next scene, driver, car.
var f := 0
func _initialize() -> void:
	RaceSetup.mode = OS.get_environment("MODE") if OS.has_environment("MODE") else "race"
	change_scene_to_file("res://scenes/driver_select.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		var e := InputEventAction.new(); e.action = "ui_right"; e.pressed = true; Input.parse_input_event(e)
	if f == 32:
		var e := InputEventAction.new(); e.action = "ui_right"; e.pressed = false; Input.parse_input_event(e)
	if f == 40:
		var e := InputEventAction.new(); e.action = "ui_accept"; e.pressed = true; Input.parse_input_event(e)
	if f == 42:
		var e := InputEventAction.new(); e.action = "ui_accept"; e.pressed = false; Input.parse_input_event(e)
	if f == 70:
		print("scene now: ", current_scene.name, "  driver ", Roster.selected, " ", Roster.DRIVERS[Roster.selected].id, "  car ", Garage.selected, " ", Garage.CARS[Garage.selected].id)
		return true
	return false
