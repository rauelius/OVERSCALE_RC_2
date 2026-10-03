extends SceneTree
## Drives over sand, onto the high road (wood) and the main road, logging
## the detected surface and which rolling sound is loudest; plus wind level.
var main: Node
var car: RCCar
var f := 0
var seen := {}
func _initialize() -> void:
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func loudest() -> String:
	var ca: Node = car.get_node("CarAudio")
	var best := "none"
	var db := -60.0
	for n in ca.get("_roll"):
		var p: AudioStreamPlayer3D = ca.get("_roll")[n]
		if p.volume_db > db:
			db = p.volume_db
			best = n
	return best
func _physics_process(_d: float) -> bool:
	f += 1
	main.get_node("RaceManager").set("state", 1)
	car.controls_enabled = true
	var ca: Node = car.get_node("CarAudio")
	if f == 3:
		# Sand: the wash floor next to the start.
		car.kill_height = -60.0
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(80, -11.5, 150)))
	if f == 5: Input.action_press("accelerate")
	if f == 120:
		var high: Path3D = main.get_node("Roads/HighRoad")
		var p := high.to_global(high.curve.sample_baked(30.0))
		var q := high.to_global(high.curve.sample_baked(31.0))
		car.warp_to(Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3(0, 0.6, 0)))
	if f == 220:
		var road: Path3D = main.get_node("Roads/MainRoad")
		var p := road.to_global(road.curve.sample_baked(100.0))
		var q := road.to_global(road.curve.sample_baked(101.0))
		car.warp_to(Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3(0, 0.6, 0)))
	if f == 300: Input.action_press("jump")
	if f == 302: Input.action_release("jump")
	if f % 20 == 0:
		var wind: AudioStreamPlayer3D = ca.get("_wind")
		print("f=%3d surface=%-8s loudest_roll=%-8s speed=%4.1f floor=%-5s wind=%5.1fdB pitch=%.2f" % [f, car.surface, loudest(), car.velocity.length(), car.is_on_floor(), wind.volume_db, wind.pitch_scale])
	return f > 340
