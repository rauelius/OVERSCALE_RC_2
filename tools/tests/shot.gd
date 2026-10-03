extends SceneTree
var car: CharacterBody3D
var f := 0
func _initialize() -> void:
	var main: Node = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 10: Input.action_press("accelerate")
	if f == 60: Input.action_press("steer_left"); Input.action_press("drift")
	if f == 95:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/shot1.png")
	if f == 96: Input.action_release("drift"); Input.action_release("steer_left")
	if f == 140: Input.action_press("jump")
	if f == 155:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/shot2.png")
		return true
	return false
