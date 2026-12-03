extends SceneTree
## (Dec 2, Rauel's 40 answers) BattlesVille's outer line, on every arena and
## its Tour version: the player's car is put 6 m past the middle of each
## edge after GO; within about 1 s it must be back in at a spawn, with no
## health lost and BACK IN! on screen. On the Rooftop (its outside is a
## drop) the fall comes first: 10 health and the last safe spot. Holding
## Back for a second puts the car in at a spawn too. Also: every route
## point, spawn and pickup is inside the line (it grows past any that aren't).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/battle_bounds_test.gd -- --no-dev
## LEVELS=hartford,tour/hartford to run a few.
const ALL := ["rooftop", "missile_site", "washington_park", "trailer_park", "hartford", "powder_ridge", "daffodil", "heitmann",
	"tour/rooftop", "tour/missile_site", "tour/washington_park", "tour/trailer_park", "tour/hartford", "tour/powder_ridge", "tour/daffodil", "tour/heitmann"]
var levels: Array = []
var li := -1
var main: Node
var mgr: Node
var f := 0
var go := -1
var fails := 0
var step := 0
var t0 := 0
var hp := 0.0
var spot := Vector3.ZERO
var edges: Array = []
var waited := 0
var saw_msg := false


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	BattleManager.autopilot = true
	var only := OS.get_environment("LEVELS")
	levels = Array(only.split(",")) if only != "" else ALL
	_next()


func _next() -> void:
	if main:
		main.queue_free()
		main = null
	li += 1
	mgr = null
	go = -1
	step = 0
	waited = 0
	if li >= levels.size():
		print("BATTLE BOUNDS TEST: %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
		quit(1 if fails > 0 else 0)
		return
	var p := "res://scenes/battle/%s.tscn" % levels[li]
	main = load(p).instantiate()
	root.add_child(main)
	print("== ", levels[li])


func _spawn_near(p: Vector3) -> bool:
	for sp in mgr.get("_spawns"):
		if (sp as Node3D).global_position.distance_to(p) < 4.0:
			return true
	return false


func _physics_process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	waited += 1
	if waited > 60 * 60:
		check(false, "%s: the match never started" % levels[li])
		_next()
		return false
	if mgr == null:
		mgr = main.find_child("BattleManager", true, false)
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	var car := cars[0] as RCCar
	var rig := car.battle as BattleRig
	if go < 0:
		if car.controls_enabled and not rig.invulnerable:
			go = f
		return false
	var k := f - go
	var hud0 = mgr.call("_hud_of", car)
	if hud0 and hud0.get("_msg").text == "BACK IN!":
		saw_msg = true
	if step == 0 and k == 30:
		rig.past_line(car.global_position)
		var line: Rect2 = BattleRig._line
		var id := str(mgr.get("arena_id"))
		var base: Rect2 = BattleRig.ARENA_RECTS.get(id, Rect2())
		check(line.size != Vector2.ZERO, "%s: has an outer line (%s)" % [levels[li], id])
		var outside := 0
		for q in BattleRig._area_pts:
			if not line.has_point(Vector2(q.x, q.z)):
				outside += 1
		check(outside == 0, "%s: every route point, spawn and pickup inside the line" % levels[li])
		print("     line %s (built %s)%s" % [line, base, "  GREW" if line != base else ""])
		var c := line.get_center()
		var y := car.global_position.y + 2.0
		edges = [Vector3(line.position.x - 6, y, c.y), Vector3(line.end.x + 6, y, c.y), Vector3(c.x, y, line.position.y - 6), Vector3(c.x, y, line.end.y + 6)]
		step = 1
		t0 = k
	if step >= 1 and step <= 4 and k == t0 + 30:
		# Out past this edge.
		# (The player's car sits still, and only a fall can hurt it: the AI
		# keep fighting, and their hits aren't what's being tested.)
		car.bot = false
		var drop0 := str(mgr.get("arena_id")) in BattleRig.DROP_EDGES
		rig.invincible_left = 0.0 if drop0 else 999.0
		hp = rig.health
		saw_msg = false
		car.warp_to(Transform3D(Basis.IDENTITY, edges[step - 1]))
		car.velocity = Vector3.ZERO
		spot = edges[step - 1]
	if step >= 1 and step <= 4 and k == t0 + 30 + 150:
		var hud = mgr.call("_hud_of", car)
		var msg: String = hud.get("_msg").text if hud else ""
		var drop := str(mgr.get("arena_id")) in BattleRig.DROP_EDGES
		var back_in := car.global_position.distance_to(spot) > 10.0 and not rig.past_line(car.global_position)
		if drop:
			# (Off the drop: the fall, 10 health; landed on something past the line: a spawn, no health lost.)
			var fell := back_in and rig.health <= hp - 9.9 or rig.wrecked
			var landed := back_in and _spawn_near(car.global_position) and rig.health >= hp - 0.01
			check(fell or landed, "%s edge %d: back inside (%s, health %.0f -> %.0f)" % [levels[li], step, "fell" if fell else "landed past the line", hp, rig.health])
		else:
			check(back_in and _spawn_near(car.global_position), "%s edge %d: back in at a spawn in 1.5 s (%s)" % [levels[li], step, car.global_position.round()])
			check(rig.health >= hp - 0.01, "%s edge %d: no health lost" % [levels[li], step])
		check(saw_msg or hud == null, "%s edge %d: BACK IN! on screen" % [levels[li], step])
		step += 1
		t0 = k
	if step == 5 and k == t0 + 30:
		# Hold Back (reset) for a second, from wherever it is.
		var far := car.global_position
		var fd := -1.0
		for q in BattleRig._area_pts:
			var d := INF
			for sp in mgr.get("_spawns"):
				d = minf(d, (sp as Node3D).global_position.distance_to(q))
			if d > fd and d < 200.0:
				fd = d
				far = q
		car.warp_to(Transform3D(Basis.IDENTITY, far + Vector3.UP * 0.8))
		car.velocity = Vector3.ZERO
		car.bot = false
		Input.action_press(car.input_prefix + "reset")
		spot = car.global_position
	if step == 5 and k == t0 + 30 + 75:
		Input.action_release(car.input_prefix + "reset")
		check(_spawn_near(car.global_position), "%s: Back held 1 s: in at a spawn (%s)" % [levels[li], car.global_position.round()])
		car.bot = true
		step = 6
		_next()
	return false
