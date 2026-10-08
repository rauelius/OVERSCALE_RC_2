extends SceneTree
## Screenshots: Gum Drops (trailing, thrown ahead, driven into: gummed) and
## Battery Surge, at the start of a race. Run with INTRO=0.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/weapon2_shots/"
var main: Node
var car: RCCar
var f := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "race"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
	print("shot ", n)
func _physics_process(_d: float) -> bool:
	f += 1
	if f > 240:
		Input.action_press("accelerate", 0.55)
	if f == 300:
		car.set_item("gum")
	if f == 302: save("01_gum_item")
	if f == 304: Input.action_press("use_item")
	if f == 305: Input.action_release("use_item")
	if f == 340: save("02_gum_trail")
	if f == 342: Input.action_press("use_item")
	if f == 343: Input.action_release("use_item")
	if f == 356: save("03_gum_thrown")
	if f > 343 and f < 400 and car.is_gummed() and not has_meta("g"):
		set_meta("g", f)
		print("drove into own gum at f=", f)
	if f == 400 and not car.is_gummed():
		car.get_gummed(GumDrop.COLORS[1])
	if f == 412: save("04_gummed")
	if f == 413 and OS.get_environment("SURGE") == "": return true
	if f == 470:
		car.set_item("surge")
		Input.action_press("use_item")
	if f == 471: Input.action_release("use_item")
	if f == 486: save("05_surge")
	if f == 487: return true
	return false
