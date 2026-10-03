extends SceneTree
var car: RCCar
var main: Node
var f := 0
var phase := 0
const OUT := "/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/shots/"
func _initialize() -> void:
	seed(2)
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3: car.warp_to(Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(-60, 0.5, 110)))
	if f == 5: Input.action_press("accelerate")
	if f == 100: save("tunnel_floor_fixed")
	if f == 110: main.call("_warp", 6)
	if f > 110 and car.is_grinding and absf(car.grind_balance) > 0.55 and phase == 0:
		phase = 1
		save("grind_lean")
	if phase == 1 or f > 420:
		return true
	return false
