extends SceneTree
## (Nov 18, Rauel's Phase 4) Race difficulty, quick check in an Arcade race:
## every AI gets the level; Freakin Hard picks one rival (tagged, its
## attacks for you, its speed set from the gap to you); Tuff-E has none;
## the results say the difficulty. Also: the picker opens over the track
## select and a pick is remembered.
## Run: godot --headless -s tools/tests/difficulty_test.gd -- [0|1|2]
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var lv := 2
var go_f := -1
var was_level := 0
var left := false

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: lv = int(a[0])
	was_level = RaceDifficulty.level()
	RaceDifficulty.set_level(lv)
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func done() -> void:
	RaceDifficulty.set_level(was_level)
	print("DIFFICULTY_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)

func _process(_d: float) -> bool:
	f += 1
	if not left and car == null:
		car = rm.get("car")
		return false
	if f == 5:
		check(int(rm.get("_diff")) == lv, "the race runs at %s" % RaceDifficulty.NAMES[lv])
		var bots := 0
		var levels_ok := true
		var rivals := 0
		for r in rm.get("racers"):
			var ai := (r.car as Node).get_node_or_null("AIDriver")
			if ai:
				bots += 1
				levels_ok = levels_ok and int(ai.level) == lv
				if bool(ai.rival):
					rivals += 1
		check(bots > 0 and levels_ok, "every AI racer has the level (%d bots)" % bots)
		var rival: RCCar = rm.get("_rival")
		if lv == 2:
			check(rivals == 1 and rival != null, "one rival")
			check(rival != null and rival.get_node_or_null("RivalTag") != null, "the rival has its red tag")
			check(rival != null and rival.has_meta("race_rival"), "the rival is marked for the minimap")
		else:
			check(rivals == 0 and rival == null, "no rival")
	if go_f < 0 and not left:
		if int(rm.get("state")) == RaceManager.State.COUNTDOWN:
			return false
		go_f = f
	if f == go_f + 600:
		var rival: RCCar = rm.get("_rival")
		if lv == 2 and rival:
			var b: Vector2 = rm.get("_bot_base")[rival]
			check(absf(rival.max_speed - b.x) > 0.5, "the rival's speed follows the gap to you (%.1f vs %.1f)" % [rival.max_speed, b.x])
		var lines: Array = rm.call("_standings_lines")
		check(str(lines[lines.size() - 1]) == "DIFFICULTY: %s" % RaceDifficulty.NAMES[lv], "results say the difficulty")
		if lv == 2:
			check(" ".join(lines).contains("(RIVAL)"), "results mark the rival")
		# The picker over the track select.
		left = true
		main.queue_free()
		var ls: Control = load("res://scenes/level_select.tscn").instantiate()
		root.add_child(ls)
	if f == go_f + 610:
		var pk: DifficultyPicker = null
		for n in root.find_children("*", "DifficultyPicker", true, false):
			pk = n
		check(pk != null, "the difficulty picker opens over the track select")
		if pk:
			var foc := pk.get_viewport().gui_get_focus_owner()
			check(foc != null and pk.is_ancestor_of(foc), "the picker has the focus")
			pk.call("_pick", 1)
			check(RaceDifficulty.level() == 1, "a pick is remembered")
	if f == go_f + 620:
		var left := root.find_children("*", "DifficultyPicker", true, false).size()
		check(left == 0, "the picker closes after the pick")
		done()
	return false
