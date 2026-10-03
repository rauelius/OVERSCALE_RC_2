extends SceneTree
var car: RCCar
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3: car.warp_to(Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(-60, 0.5, 110)))
	if f == 5: Input.action_press("accelerate")
	if f == 95 or f == 100:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/shots/tunnel_floor_%d.png" % f)
	return f > 100
