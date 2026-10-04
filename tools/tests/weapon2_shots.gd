extends SceneTree
## Screenshots: Magnet tow beam and Battery Surge, at the start of a race.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/weapon2_shots/"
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
	if f == 300:
		car.set_item("magnet")
	if f == 302: save("01_magnet_item")
	if f == 304: Input.action_press("use_item")
	if f == 305: Input.action_release("use_item")
	if f == 316: save("02_magnet_tow")
	if f == 340:
		car.set_item("surge")
		Input.action_press("use_item")
	if f == 341: Input.action_release("use_item")
	if f == 356: save("04_surge")
	if f == 380: save("05_surge_later")
	if f == 381: return true
	return false
