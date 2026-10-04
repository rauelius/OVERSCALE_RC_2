extends SceneTree
## Screenshots: item boxes, your item on the HUD, a dart in flight, the
## shield bubble and a puddle.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/weapon_shots/"
var main: Node
var car: RCCar
var f := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _physics_process(_d: float) -> bool:
	f += 1
	if f > 180:
		Input.action_press("accelerate")
	if f == 236:
		car.set_item("dart")
	if f == 238: save("01_boxes_and_item")
	if f == 240: Input.action_press("use_item")
	if f == 241: Input.action_release("use_item")
	if f == 246: save("02_dart")
	if f == 250:
		car.set_item("shield")
		Input.action_press("use_item")
	if f == 251: Input.action_release("use_item")
	if f == 258: save("03_shield")
	if f == 262:
		car.set_item("balloon")
		Input.action_press("use_item")
	if f == 263: Input.action_release("use_item")
	if f == 268: save("04_balloon")
	if f == 300: save("05_puddle_ahead")
	if f == 301: return true
	return false
