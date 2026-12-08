extends SceneTree
## (Dec 7, Rauel Q1-Q40) 8-car fields with 2 fodder racers, and Mirror Mode.
## Run: godot --headless --path . --script tools/tests/eight_cars_mirror_test.gd
## Env CASE=gp|arcade|mirror|tt|story|saves (one per process; default gp).
## Prints PASS/FAIL lines; exits 1 on any FAIL.

var fails := 0
var main: Node
var rm: Node
var f := 0
var case_name := "gp"


func ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	case_name = OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "gp"
	OS.set_environment("NO_REPLAY", "1")
	OS.set_environment("INTRO", "0")
	RaceSetup.mirror = false
	match case_name:
		"gp":
			GrandPrix.start(2)
			ok(GrandPrix.field_size() == 8, "Grand Prix field is 8")
			ok(GrandPrix.field.size() == 7, "7 AI drivers in the field (got %d)" % GrandPrix.field.size())
			var fod := GrandPrix.field.filter(func(e): return bool(e.fodder))
			ok(fod.size() == 2, "2 fodder")
			ok(fod.all(func(e): return not bool(e.rival) and not bool(e.nemesis)), "fodder never a rival or the nemesis")
			ok(GrandPrix.field.filter(func(e): return bool(e.rival)).size() == 3, "3 rivals")
			var ids := GrandPrix.field.map(func(e): return str(e.id))
			ok(ids.all(func(i): return Roster.index_of(i) >= 0), "every AI is a roster driver")
			RaceSetup.mode = "grand_prix"
			_load(GrandPrix.track_id())
		"arcade":
			RaceSetup.mode = "race"
			ok(RaceSetup.opponents == 7, "Arcade default is 7 opponents")
			_load("backyard_canyon")
		"split_mirror":
			# (run with PLAYERS=2)
			RaceSetup.mode = "race"
			RaceSetup.mirror = true
			_load("backyard_canyon")
		"mirror", "tt":
			RaceSetup.mode = "race" if case_name == "mirror" else "time_trial"
			RaceSetup.mirror = true
			ok(MirrorView.unlocked(), "Mirror Mode open in the developer build")
			_load("backyard_canyon")
		"story":
			RaceSetup.mirror = true
			RaceSetup.mode = "race"
			StoryRacing.active = true
			_load("backyard_canyon")
		"saves":
			_saves()
			quit(1 if fails else 0)


func _load(track: String) -> void:
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")


func _saves() -> void:
	var cfg := ConfigFile.new()
	var had := cfg.load(GrandPrix.FILE) == OK
	var keep := ConfigFile.new()
	keep.load(GrandPrix.FILE)
	RaceSetup.mirror = true
	GrandPrix.start(0)
	ok(GrandPrix.mirror, "a cup started with MIRROR on is a Mirror cup")
	var before := GrandPrix.best_rank(0, false)
	GrandPrix.points = {"you": 999}
	GrandPrix.finish_cup()
	ok(GrandPrix.best_rank(0, true) == 1, "Mirror result saved (best_mirror)")
	ok(GrandPrix.best_rank(0, false) == before, "normal result untouched")
	RaceSetup.mirror = false
	StoryRacing.active = true
	RaceSetup.mirror = true
	GrandPrix.start(0)
	ok(not GrandPrix.mirror, "Story cups are never mirrored")
	StoryRacing.active = false
	# Put the file back as it was.
	if had:
		keep.save(GrandPrix.FILE)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GrandPrix.FILE))


func _process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	if f == 30:
		_check()
		quit(1 if fails else 0)
		return true
	return false


func _check() -> void:
	var racers: Array = rm.racers
	var player: RCCar = main.get_node("Car")
	match case_name:
		"gp", "arcade":
			ok(racers.size() == 8, "%s race has 8 cars (got %d)" % [case_name, racers.size()])
			var fods := racers.filter(func(r): return (r.car as Node).has_meta("fodder"))
			ok(fods.size() == 2, "2 fodder cars in the race")
			for r in fods:
				var c := r.car as RCCar
				var ai := c.get_node("AIDriver")
				ok(int(ai.think_every) == 2, "%s thinks every 2nd step" % r.name)
				ok(c.get_node_or_null("FodderLod") != null, "%s has its FodderLod" % r.name)
				ok(c != rm.get("_nemesis") and c != rm.get("_rival"), "%s is not the nemesis/rival" % r.name)
			# Fodder start just ahead of the player (Q15): their grid spots are
			# the two nearest in front.
			var route: Path3D = rm.main_route
			var off := func(n: Node3D) -> float:
				return route.curve.get_closest_offset(route.to_local(n.global_position))
			var me: float = off.call(player)
			var ahead: Array = []
			for r in racers:
				if r.car == player:
					continue
				var d := fposmod(float(off.call(r.car)) - me, route.curve.get_baked_length())
				if d < route.curve.get_baked_length() * 0.5:
					ahead.append([d, (r.car as Node).has_meta("fodder")])
			ahead.sort_custom(func(a, b): return a[0] < b[0])
			ok(ahead.size() >= 2 and bool(ahead[0][1]) and bool(ahead[1][1]), "the 2 cars just ahead of you are the fodder %s" % str(ahead.slice(0, 3)))
			ok(not MirrorView.on, "not mirrored with MIRROR off")
			if case_name == "gp":
				for r in fods:
					var c := r.car as RCCar
					print("   fodder %s max_speed %.1f" % [r.name, c.max_speed])
			# Far from the camera: looks off. Put the camera far away.
			var cam := get_root().get_viewport().get_camera_3d()
			if cam:
				cam.global_position += Vector3(5000, 0, 0)
			for r in fods:
				(r.car.get_node("FodderLod") as FodderLod)._t = 0.0
				(r.car.get_node("FodderLod") as FodderLod)._process(0.0)
				ok((r.car as RCCar).fodder_far, "%s: far from every camera, looks skipped" % r.name)
				var fx := (r.car as Node).get_node_or_null("Effects") as Node3D
				ok(fx == null or not fx.visible, "%s: effects hidden when far" % r.name)
		"mirror":
			ok(MirrorView.on, "Quick Race with MIRROR on is mirrored")
			ok(main.get_node_or_null("MirrorLayer") != null, "the flip layer is up")
			ok(main.get_node_or_null("MirrorTag") != null, "the MIRROR tag is up")
			ok(player.mirror_steer, "your steering is mirrored")
			player.controls_enabled = true
			Input.action_press("steer_left", 1.0)
			var s := player._axis("steer_right", "steer_left")
			Input.action_release("steer_left")
			ok(s < 0.0, "left on the stick turns the real car right (axis %.2f)" % s)
			var bots := racers.filter(func(r): return (r.car as RCCar).bot)
			ok(bots.all(func(r): return not (r.car as RCCar).mirror_steer), "the AI drives the real track")
			var mm := MiniMap.new()
			mm.size = Vector2(200, 100)
			ok(mm._m(Vector2(20, 30)) == Vector2(180, 30), "the mini-map is flipped")
			mm.free()
		"tt":
			ok(not MirrorView.on, "Time Trial is never mirrored")
		"split_mirror":
			ok(racers.size() == 8, "split screen race has 8 cars (got %d)" % racers.size())
			var split := main.get_node_or_null("SplitScreen") as SplitScreen
			ok(split != null and split.views.size() == 2, "two views")
			if split:
				for vp in split.views:
					ok(vp.get_node_or_null("MirrorLayer") != null and vp.get_node_or_null("MirrorListener") != null, "%s mirrored, with its own listener" % vp.name)
			ok(racers.filter(func(r): return int(r.get("human", -1)) >= 0).all(func(r): return (r.car as RCCar).mirror_steer), "both players steer mirrored")
		"story":
			ok(not MirrorView.on, "Story races are never mirrored")
