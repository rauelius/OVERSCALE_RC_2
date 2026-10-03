extends SceneTree
## Renders an overhead map and several in-game views of Backyard Canyon.
const OUT := "/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/track_shots/"
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var high: Path3D
var f := 0
var shots: Array = []
var idx := -1
var wait := 0
var top_cam: Camera3D

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")
	high = main.get_node("Roads/HighRoad")
	# name, path, point offset fraction or distance, lateral, extra settle frames
	shots = [
		["map", null, 0.0, 0.0],
		["01_start_line", route, "cp0:-25", 0.0],
		["02_climb_to_crest", route, "pt:11:40", 6.0],
		["03_high_road", high, "pt:1:5", 0.0],
		["04_canyon_low_road", route, "pt:14:-10", 0.0],
		["05_grind_rail", null, "rail:0.35", 0.0],
		["06_arch_bend", route, "pt:18:-45", 0.0],
		["07_party_zone", route, "pt:19:-10", 0.0],
		["08_s_curves", route, "pt:21:5", 0.0],
		["09_bucket_tunnel", route, "pt:25:-35", 0.0],
		["10_high_crossing", route, "pt:29:-30", 0.0],
		["11_big_jump", route, "pt:31:-15", 0.0],
		["12_final_turn_fan", route, "pt:4:-20", 0.0],
	]

func _offset(path: Path3D, spec: String) -> float:
	var parts := spec.split(":")
	if parts[0] == "cp0":
		var cp: Node3D = main.get_node("Race/Checkpoints/Checkpoint0")
		return path.curve.get_closest_offset(path.to_local(cp.global_position)) + float(parts[1])
	var i := int(parts[1])
	return path.curve.get_closest_offset(path.curve.get_point_position(i)) + float(parts[2])

func _place(path: Path3D, d: float, lateral: float) -> void:
	var c := path.curve
	var total := c.get_baked_length()
	var p := path.to_global(c.sample_baked(clampf(d, 0, total)))
	var a := path.to_global(c.sample_baked(clampf(d - 0.5, 0, total)))
	var b := path.to_global(c.sample_baked(clampf(d + 0.5, 0, total)))
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd)
	car.warp_to(Transform3D(Basis.looking_at(fwd, up), p + right * lateral + up * 0.6))

func _physics_process(_d: float) -> bool:
	f += 1
	if f < 5:
		return false
	rm.set("state", 1)
	car.controls_enabled = false
	if wait > 0:
		wait -= 1
		car.freeze()
		if wait == 0:
			root.get_viewport().get_texture().get_image().save_png(OUT + shots[idx][0] + ".png")
		return false
	idx += 1
	if idx >= shots.size():
		return true
	var s: Array = shots[idx]
	if s[0] == "map":
		top_cam = Camera3D.new()
		top_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		top_cam.size = 820.0
		top_cam.far = 3000.0
		root.add_child(top_cam)
		top_cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(-80, 600, -40))
		top_cam.make_current()
		main.get_node("HUD").visible = false
		main.get_node("RaceHUD").visible = false
		wait = 4
		return false
	if top_cam:
		top_cam.queue_free()
		top_cam = null
		main.get_node("ChaseCamera").make_current()
		main.get_node("HUD").visible = true
	if s[1] == null:
		var rail: Path3D = main.get_node("Race/AerialLines/CanyonRail")
		var d := rail.curve.get_baked_length() * float(String(s[2]).split(":")[1])
		var p := rail.to_global(rail.curve.sample_baked(d))
		var p2 := rail.to_global(rail.curve.sample_baked(d + 1.0))
		car.warp_to(Transform3D(Basis.looking_at((p2 - p).normalized(), Vector3.UP), p))
	else:
		_place(s[1], _offset(s[1], s[2]), s[3])
	wait = 25
	return false
