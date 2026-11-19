extends SceneTree
## (Nov 17, Rauel's Phase 1) Drift stages and their spark colours, the
## charged launch (gas from "3" to GO) against a too-early press, the item
## slot top-left with the lap box under it, the close race camera and its
## slight fisheye, and the minimap's heads.
## Run: godot --headless -s tools/tests/race_feel_test.gd -- [charged|early]
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var how := "charged"
var saw_charge := 0.0
var go_frame := -1
var roll_phase := 0
var hold_f := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: how = a[0]
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	Roster.selected = Roster.index_of("tabitha")
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _process(_d: float) -> bool:
	f += 1
	if car == null:
		car = rm.get("car")
		return false
	var st: int = rm.get("state")
	if st == RaceManager.State.COUNTDOWN:
		var cd := float(rm.get("_countdown"))
		if how == "charged" and cd < 2.9:
			Input.action_press("accelerate")
		elif how == "early" and cd < 1.8:
			Input.action_press("accelerate")
		saw_charge = maxf(saw_charge, car.launch_charge)
		return false
	if st == RaceManager.State.RACING and go_frame < 0:
		go_frame = f
		return false
	if go_frame > 0 and f == go_frame + 2:
		var fx: CarEffects = car.get_node("Effects")
		if how == "charged":
			check(saw_charge > 0.9, "the rear wheels charged up during the countdown (%.2f)" % saw_charge)
			check(car.speed >= car.max_speed * 0.8, "charged launch: fast off the line (%.1f of %.1f)" % [car.speed, car.max_speed])
			check(car.boost >= 99.0, "charged launch: full meter")
			check(float(fx.get("_side_left")) > 1.0, "charged launch: side flames on")
			check(car.launch_charge == 0.0, "the charge is spent")
		else:
			check(saw_charge == 0.0, "pressed at 2: no charge")
			check(car.speed < car.max_speed * 0.5, "pressed at 2: no boost (too early)")
		Input.action_release("accelerate")
		# The HUD and camera.
		var hud: Node = rm.get("hud")
		var slot: Control = hud.get("_slot")
		var lap: Control = hud.get("_lap_box")
		# (Nov 18 evening) The big slot right of the small one, both top-left;
		# the lap sits low, above the boost meter.
		check(slot.visible and slot.get_global_rect().position.x < 140.0 and slot.get_global_rect().position.y < 40.0, "item slot top-left (%s)" % slot.get_global_rect())
		# (Nov 18 late) The lap moved to the top-right corner.
		var vw := float(root.get_viewport().get_visible_rect().size.x)
		check(lap.get_global_rect().position.y < 40.0 and lap.get_global_rect().end.x > vw - 40.0, "lap top-right (%s)" % lap.get_global_rect())
		var cam := root.get_viewport().get_camera_3d()
		check(cam != null and is_equal_approx(float(cam.get("distance")), 4.5), "close race camera (%s)" % (cam.get("distance") if cam else null))
		check(cam != null and float(cam.get("fisheye_base")) > 0.1, "slight fisheye on")
		# (Nov 17 fixes) The jets point out of the back.
		var jets: Array = fx.get("_side_flames")
		if how == "charged":
			check(jets.size() == 2 and (jets[0] as CPUParticles3D).direction.z > 0.9 and (jets[0] as CPUParticles3D).position.z > 0.0, "launch jets out of the back")
		root.get_node("Settings").set("race_cam", "classic")
		return false
	if go_frame > 0 and f == go_frame + 5:
		var cam := root.get_viewport().get_camera_3d()
		check(is_equal_approx(float(cam.get("distance")), 5.6) and float(cam.get("fisheye_base")) == 0.0, "classic camera when chosen")
		root.get_node("Settings").set("race_cam", "close")
		# Drift stages and spark colours.
		var fx: CarEffects = car.get_node("Effects")
		car.is_drifting = true
		car.speed = 20.0   # (the sparks show above 8 m/s)
		var want := [[0.2, 0], [0.8, 1], [1.5, 2], [2.4, 3]]
		var stages := []
		for w in want:
			car.set("_drift_time", w[0])
			stages.append(car.drift_stage())
		check(stages == [0, 1, 2, 3], "drift stages by time %s" % [stages])
		car.set("_drift_time", 0.8)
		fx._process(0.016)
		var sp: CPUParticles3D = (fx.get("_sparks") as Array)[0]
		check(sp.color.r > 1.0 and sp.color.g < 0.2, "stage 1 sparks deep red %s" % sp.color)
		car.set("_drift_time", 2.4)
		fx._process(0.016)
		check(sp.color.b > 1.0 and sp.color.r < 0.5, "stage 3 sparks blue %s" % sp.color)
		car.is_drifting = false
		# Minimap heads (the pictures need a renderer to read back).
		var h := MiniMap.head_of(car.driver_id)
		print("note: minimap head for %s: %s" % [car.driver_id, h])
		var ids := []
		for c in get_nodes_in_group("cars"):
			ids.append(str(c.get("driver_id")))
		print("note: drivers %s" % [ids])
		# (Nov 17 fixes) A new item rolls for 2 s and can't be used; gas does
		# nothing to it; the fire button stops the roll without firing.
		car.set_item("dart")
		var hud: Node = rm.get("hud")
		check(is_equal_approx(car.item_roll_left, RCCar.ITEM_ROLL_TIME) and float(hud.get("_roll_left")) > 2.0, "a new item rolls (car %.1f s, slot %.1f s)" % [car.item_roll_left, float(hud.get("_roll_left"))])
		Input.action_press("accelerate")
		roll_phase = 1
		return false
	if roll_phase == 1:
		roll_phase = 2
		Input.action_release("accelerate")
		check(car.item_roll_left > 1.5 and car.item == "dart", "gas doesn't stop the roll")
		Input.action_press("use_item")
		return false
	if roll_phase == 2:
		roll_phase = 3
		Input.action_release("use_item")
		var hud: Node = rm.get("hud")
		check(car.item_roll_left == 0.0 and car.item == "dart", "fire stops the roll and keeps the item (not fired)")
		check(float(hud.get("_roll_left")) <= 0.0, "the slot landed on it")
		return false
	if roll_phase == 3:
		roll_phase = 4
		hold_f = f
		Input.action_press("use_item")
		return false
	if roll_phase == 4:
		if f < hold_f + 12:
			return false   # (held across a few physics steps)
		Input.action_release("use_item")
		check(car.item == "", "the next press fires it")
		var bot: RCCar = null
		for c in get_nodes_in_group("cars"):
			if (c as RCCar).bot: bot = c
		bot.set_item("dart")
		check(bot.item_roll_left > 1.9, "bots' items roll too")
		print("RACE_FEEL_OK" if fails == 0 else "RACE_FEEL_FAILED %d" % fails)
		return true
	return f > 3000
