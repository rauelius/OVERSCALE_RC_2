extends SceneTree
## Basher Park HANG-OUT MODE (Nov 8), local split screen. PLAYERS=2..4 (env,
## read by the Players autoload) fakes that many players; PARK (default
## mall). Checks: a StuntManager, car and HUD per player (their own driver,
## car and p<n>_ buttons), the split screen's views, ghost cars, letters
## and laptops off, nothing saved, a gap credited to the player who made
## it, scores banked per player and the results ranked by score.
## SHOT=<path> saves a screenshot of the split screen (needs a window:
## xvfb-run ... --rendering-driver opengl3).
##   PLAYERS=4 godot --headless --path . --fixed-fps 60 -s res://tools/tests/basher_hangout_test.gd

var main: Node
var f := 0
var fails := 0
var mgrs: Array = []
var _save_before := ""
var _phase := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	root.get_node("Players").call("_ready")
	RaceSetup.mode = "basher_hangout"
	var park := OS.get_environment("PARK") if OS.get_environment("PARK") != "" else "mall"
	_save_before = FileAccess.get_file_as_string(StuntManager.SAVE) if FileAccess.file_exists(StuntManager.SAVE) else ""
	main = load("res://scenes/basher/%s.tscn" % park).instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	f += 1
	var n := int(root.get_node("Players").call("count"))
	if _phase == 0 and f > 30:
		mgrs = get_nodes_in_group("stunt_manager")
		var ready := mgrs.size() == n and mgrs.all(func(m): return m.car != null and m.running)
		if not ready and f < 400:
			return false
		_phase = 1
		_ok(mgrs.size() == n, "%d players: %d managers" % [n, mgrs.size()])
		var drivers := {}
		var prefixes := {}
		for m in mgrs:
			drivers[str(m.car.driver_id)] = true
			prefixes[m.car.input_prefix] = true
			_ok(m.hang_out and m.running, "seat %d hanging out and running (%s)" % [m.seat, m.car.driver_id])
		_ok(drivers.size() == n, "every player's own driver %s" % [drivers.keys()])
		if n > 1:
			_ok(prefixes.size() == n and not prefixes.has(""), "every player's own buttons %s" % [prefixes.keys()])
			var split := main.find_child("StuntSplit", true, false)
			_ok(split != null and (split.get("views") as Array).size() == n, "a split-screen view each")
			var ghosts := true
			for a in mgrs:
				for b in mgrs:
					if a != b and not (a.car as PhysicsBody3D).get_collision_exceptions().has(b.car):
						ghosts = false
			_ok(ghosts, "ghost cars: no car hits another")
			var board := main.find_child("StuntHang", true, false)
			_ok(board != null and int(board.call("count")) == n, "the hang-out has everyone")
		var shown := 0
		for pk in main.find_children("*", "StuntPickup", true, false):
			if (pk as Node3D).visible:
				shown += 1
		_ok(shown == 0, "letters and laptops off (%d showing)" % shown)
		# A gap made by the last player's car is theirs.
		var last: Node = mgrs[n - 1]
		_ok(StuntManager.for_car(self, last.car) == last, "a gap or shuttle finds the player who made it")
		# Banked combos: each player a different amount.
		for i in mgrs.size():
			mgrs[i]._on_banked(1000 * (i + 1) + 7, 1000 * (i + 1) + 7, 1, ["test"])
		_ok(int(mgrs[n - 1].score) == 1000 * n + 7 and int(mgrs[0].score) == 1007, "scores banked per player")
		_phase = 5
		f = 0
	elif _phase == 5 and f > 40:
		# Each player's place under their score (StuntHang).
		if n > 1:
			var t0: String = mgrs[0].hud._target.text
			var tl: String = mgrs[n - 1].hud._target.text
			_ok(t0 == "%s  ·  %s BEHIND" % [["1ST", "2ND", "3RD", "4TH"][n - 1], StuntHUD._commas(1000 * (n - 1))] and tl == "1ST  ·  1,000 AHEAD", "each player's place under their score (%s / %s)" % [t0, tl])
		if OS.get_environment("SHOT") != "":
			_phase = 2
			return false
		for m in mgrs:
			m.time_left = 0.2
		_phase = 3
	elif _phase == 2 and f > 160:
		var img := root.get_texture().get_image()
		img.save_png(OS.get_environment("SHOT"))
		print("shot: ", OS.get_environment("SHOT"))
		for m in mgrs:
			m.time_left = 0.2
		_phase = 3
		f = 0
	elif _phase == 3:
		var hang := main.find_child("StuntHang", true, false)
		if hang and hang.get("_results") != null:
			var order: Array = hang.call("_ranked")
			_ok(order[0] == mgrs[mgrs.size() - 1], "results: the top score first")
			_ok(mgrs.all(func(m): return not m.running), "every clock ran out together")
			var after := FileAccess.get_file_as_string(StuntManager.SAVE) if FileAccess.file_exists(StuntManager.SAVE) else ""
			_ok(after == _save_before, "nothing saved to Free Play's progress")
			if OS.get_environment("SHOT") != "":
				_phase = 4
				f = 0
				return false
			return _end()
		if f > 2000:
			_ok(false, "the results came up")
			return _end()
	elif _phase == 4 and f > 40:
		var img := root.get_texture().get_image()
		img.save_png(OS.get_environment("SHOT").replace(".png", "_results.png"))
		return _end()
	return false


func _end() -> bool:
	print("BASHER_HANGOUT_RESULT failed=%d" % fails)
	return true
