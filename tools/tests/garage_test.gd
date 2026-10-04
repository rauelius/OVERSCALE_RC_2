extends SceneTree
## Menu car picker: flip through cars with right/left and A, start a race,
## and check the race car uses the picked model and color.
var f := 0
var menu: Node
func _initialize() -> void:
	Garage.choose(0)
	Garage.selected = -1
	menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
func press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)
func btn() -> Button:
	for b in menu.find_children("*", "Button", true, false):
		if (b as Button).text.contains("Car:"):
			return b
	return null
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		print("start: ", btn().text, " selected=", Garage.selected)
		press("ui_up")
	if f == 5:
		print("focus on car picker: ", root.gui_get_focus_owner() == btn())
		press("ui_right")
	if f == 7:
		print("after right: ", btn().text)
		press("ui_right")
	if f == 9:
		print("after right: ", btn().text)
		press("ui_left")
	if f == 11:
		print("after left: ", btn().text)
		press("ui_accept")
	if f == 13:
		print("after A: ", btn().text, "  saved=", Garage.load_choice())
		press("ui_down")
	if f == 15:
		press("ui_accept")
	if f == 30:
		var car = current_scene.get_node_or_null("Car") if current_scene else null
		if car == null:
			car = root.find_child("Car", true, false)
		print("race scene: ", current_scene.name, "  car model: ", car.model.resource_path, "  paint: ", car.paint_color)
		var body: MeshInstance3D = car.get_node("Body/ModelHolder").find_child("Body", true, false)
		print("body shader paint: ", body.get_surface_override_material(0).get_shader_parameter("paint_color"))
		Garage.choose(0)
		return true
	return false
