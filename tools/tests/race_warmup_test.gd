extends SceneTree
## (Nov 17) RaceWarmup: during a race start the items' looks are drawn once
## in front of the camera, then removed; nothing is left behind (no gum drop
## in the "gum_drops" group, no item nodes), and the tornado model is warming.
## Run: godot --headless -s tools/tests/race_warmup_test.gd
var main: Node
var f := 0
var seen := false
var fails := 0
var near_checked := false

func _initialize() -> void:
	RaceSetup.mode = "race"
	OS.set_environment("NO_REPLAY", "1")
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _process(_d: float) -> bool:
	f += 1
	var w: Node3D = null
	var g := get_nodes_in_group("race_warmup")
	if not g.is_empty(): w = g[0]
	if w and not seen:
		seen = true
		check(w.find_children("*", "GumDrop", true, false).size() + w.get_children().filter(func(c): return c is GumDrop).size() > 0, "a gum drop look is in the warm-up")
		check(get_nodes_in_group("gum_drops").is_empty(), "the warm-up gum drop is not a real gum drop")
		check(w.get_child_count() >= 7, "every look is there (%d)" % w.get_child_count())
	elif w and seen and not near_checked and f >= 3:
		near_checked = true   # (a frame later: it follows the camera in _process)
		var cam := root.get_viewport().get_camera_3d()
		check(cam != null and w.get_parent() == cam and cam.global_position.distance_to(w.global_position) < 1.0, "it rides just in front of the camera")
		var p := cam.unproject_position(w.global_position) if cam else Vector2(-1, -1)
		check(not cam.is_position_behind(w.global_position) and Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(p), "it is on screen (%s)" % p)
	if f == 30:
		check(seen, "the warm-up ran")
		check(near_checked, "the camera check ran")
		check(get_nodes_in_group("race_warmup").is_empty(), "it removed itself")
		check(get_nodes_in_group("gum_drops").is_empty(), "no gum drops left behind")
		check(SpecialModels._pending.has("whirl") or SpecialModels._cache.has("whirl"), "the tornado model is warming")
		print("RACE_WARMUP_OK" if fails == 0 else "RACE_WARMUP_FAILED %d" % fails)
		return true
	return false
