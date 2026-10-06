extends SceneTree
## The race HUD as the player sees it: an item in the slot, boosting (speed
## lines), the mini-map. Env TRACK. Saves views/<track>_hud.png.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var go_f := -1
func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if go_f < 0:
		go_f = f
		car.set_item("magnet")
	Input.action_press("accelerate")
	car.boost = 100.0
	if f - go_f > 60:
		Input.action_press("boost")
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var tgt := route.to_global(c.sample_baked(off + 18.0))
	var ang := (-car.global_basis.z).signed_angle_to((tgt - car.global_position) * Vector3(1, 0, 1), Vector3.UP)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if ang > 0.05: Input.action_press("steer_left", clampf(ang * 2.0, 0, 1))
	elif ang < -0.05: Input.action_press("steer_right", clampf(-ang * 2.0, 0, 1))
	if f - go_f == 150:
		root.get_viewport().get_texture().get_image().save_png(OUT + "%s_hud.png" % OS.get_environment("TRACK"))
		quit()
	return false
