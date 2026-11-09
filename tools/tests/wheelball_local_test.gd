extends SceneTree
## Wheel-Ball local multiplayer (Nov 8, Rauel: up to 4 players, 1v1 / 2v2 /
## 3v3, each player picks a team; a team's empty spots are computer players).
## Env: PLAYERS=1..4 (read by the Players autoload), SIZE (team size, 1-3),
## TEAMS (each player's team, e.g. "0,1,0"; default the team screen's),
## ARENA (scene, default trinity), SHOT=<path> (a screenshot of the split
## screen: needs a window, xvfb-run ... --rendering-driver opengl3).
##   PLAYERS=3 SIZE=3 TEAMS=0,0,0 godot --headless --path . --fixed-fps 60 -s res://tools/tests/wheelball_local_test.gd
## Checks: the right cars on each team (players first, then computers, none
## of them a player's driver), each player's own driver, car, buttons,
## camera and HUD, the split screen, the team screen's rules, a goal by a
## player (every screen's score, that player's victory roll), a tackle shown
## on the right screens, and the results. Prints WHEELBALL_LOCAL_RESULT failed=N.

var main: Node
var mgr: SocManager
var fails := 0
var n := 1
var size := 1
var want: Array = []


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	root.get_node("Players").call("_ready")
	n = int(root.get_node("Players").call("count"))
	size = clampi(int(OS.get_environment("SIZE")) if OS.get_environment("SIZE") != "" else 2, 1, 3)
	SocManager.practice = false
	SocManager.team_size = size
	SocManager.lineup = {}
	SocManager.skill = 0.6
	if OS.get_environment("TEAMS") != "":
		for t in OS.get_environment("TEAMS").split(","):
			want.append(int(t))
	else:
		want = SocManager.default_teams(n, size, [])
	SocManager.human_teams = want.duplicate()
	var arena := OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "trinity"
	main = load("res://scenes/soccar/%s.tscn" % arena).instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(k: int) -> void:
	for i in k:
		await physics_frame


func _run() -> void:
	# The team screen's rules first (no scene needed).
	_ok(SocManager.default_teams(4, 2, []) == [0, 1, 0, 1], "team screen: P1 and P3 blue, P2 and P4 orange to start")
	_ok(SocManager.default_teams(2, 1, []) == [0, 1], "team screen: 1v1 puts the two players on different teams")
	_ok(SocManager.fits([0, 0, 0], 3) and not SocManager.fits([0, 0, 0], 2), "team screen: 3 players fit one team in 3v3, not in 2v2")
	_ok(SocManager.default_teams(3, 3, [0, 0, 0]) == [0, 0, 0], "team screen: last time's teams kept when they fit")
	await _frames(40)
	mgr = main.get_node("SocManager") as SocManager
	_ok(mgr != null and mgr.cars.size() == 2 * size, "%dv%d: %d cars" % [size, size, mgr.cars.size() if mgr else 0])
	_ok(mgr.humans.size() == n, "%d players' cars" % mgr.humans.size())
	# Each player: own driver, buttons, team; then computers fill the rest.
	var ids := {}
	var prefixes := {}
	var per_team := [0, 0]
	for i in mgr.humans.size():
		var c: RCCar = mgr.humans[i]
		ids[c.driver_id] = true
		prefixes[c.input_prefix] = true
		_ok(int(mgr.teams[c]) == int(want[i]), "P%d on %s (%s)" % [i + 1, ["blue", "orange"][int(want[i])], c.driver_id])
		_ok(not c.bot and c.player_index == i, "P%d drives (not a computer)" % (i + 1))
	for c in mgr.cars:
		per_team[int(mgr.teams[c])] += 1
		if not mgr.humans.has(c):
			_ok(c.bot and not ids.has(c.driver_id), "computer %s isn't a player's driver" % c.driver_id)
	_ok(per_team == [size, size], "both teams full (%s)" % [per_team])
	_ok(ids.size() == n, "every player's own driver %s" % [ids.keys()])
	if n > 1:
		_ok(prefixes.size() == n and not prefixes.has(""), "every player's own buttons %s" % [prefixes.keys()])
		var split := main.find_child("SocSplit", true, false)
		_ok(split != null and (split.get("views") as Array).size() == n, "a split-screen view each")
		_ok(mgr.cameras.size() == n and mgr.huds.size() == n, "a camera and HUD each")
		var cams_ok := true
		for i in n:
			if mgr.cameras[i].car != mgr.humans[i] or mgr.huds[i].car != mgr.humans[i]:
				cams_ok = false
		_ok(cams_ok, "each camera and HUD follows its own player")
	else:
		_ok(main.find_child("SocSplit", true, false) == null and mgr.cameras.size() == 1, "one player: no split screen")
	if OS.get_environment("SHOT") != "":
		await _frames(260)
		var img := root.get_texture().get_image()
		img.save_png(OS.get_environment("SHOT"))
		print("shot: ", OS.get_environment("SHOT"))
	# A goal by the last player (their team's), and their victory roll.
	await _frames(240)
	var scorer: RCCar = mgr.humans[n - 1]
	var team := int(mgr.teams[scorer])
	mgr.ball.last_touch = scorer
	mgr._goal(team, 1)
	await _frames(5)
	var scores_ok := true
	for hd in mgr.huds:
		if hd._blue.text != str(mgr.score[0]) or hd._orange.text != str(mgr.score[1]):
			scores_ok = false
	_ok(mgr.score[team] == 1 and scores_ok, "a goal by P%d counts, on every screen" % n)
	_ok(mgr.victory_car == scorer and scorer.controls_enabled, "P%d gets the victory roll" % n)
	var cel := false
	for cam in mgr.cameras:
		if cam.car == scorer:
			cel = cam.celebrate
	_ok(cel, "P%d's camera follows the victory roll" % n)
	if OS.get_environment("SHOT") != "":
		await _frames(50)
		root.get_texture().get_image().save_png(OS.get_environment("SHOT").replace(".png", "_goal.png"))
	# A tackle by a computer on P1: only the screens of those involved.
	var foe: RCCar = null
	for c in mgr.cars:
		if not mgr.humans.has(c) and int(mgr.teams[c]) != int(mgr.teams[mgr.humans[0]]):
			foe = c
	if foe:
		for hd in mgr.huds:
			hd._msg.text = ""
		mgr._tackle(mgr.humans[0], foe)
		var shown := []
		for hd in mgr.huds:
			shown.append(hd._msg.text)
		_ok(shown[0] == "TACKLED!" and shown.slice(1).all(func(t): return t == ""), "a tackle on P1 shows on P1's screen only %s" % [shown])
	# The end: everyone hands-off, a result banner.
	await _frames(240)
	mgr._end_match()
	await _frames(10)
	_ok(mgr.state == "over" and mgr.cars.all(func(c): return not c.controls_enabled), "the match ends for everyone")
	var banner := ""
	for l in mgr.find_children("*", "Label", true, false):
		if (l as Label).text.ends_with("WINS!") or (l as Label).text.ends_with("WINS"):
			banner = (l as Label).text
	var blue_won := mgr.score[0] > mgr.score[1]
	_ok(banner == ("BLUE WINS!" if blue_won else ("ORANGE WINS!" if n > 1 else "ORANGE WINS")), "the result names the winning colour (%s)" % banner)
	if OS.get_environment("SHOT") != "":
		await _frames(30)
		root.get_texture().get_image().save_png(OS.get_environment("SHOT").replace(".png", "_end.png"))
	print("WHEELBALL_LOCAL_RESULT failed=%d" % fails)
	quit(fails)
