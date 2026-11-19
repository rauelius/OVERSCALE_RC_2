extends SceneTree
## (Nov 18, Rauel) Checks the Nov 18 art and the comb meter:
## - a road comb adds 25 meter (and one comb); the x5 item adds no meter;
## - Grey's pictures on the countdown drone (3, 2, 1, GO) and the lap drone;
## - the HUD's place art ("1ST" ...) and lap art (LAP + "1/3").
## Run: godot --headless -s tools/tests/nov18_art_test.gd
## With a window (xvfb) it also saves screenshots to /tmp/nov18_*.png.
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var shots := false
var seen := {}
var go_f := -1

func _initialize() -> void:
	shots = DisplayServer.get_name() != "headless"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	Roster.selected = Roster.index_of("chase")
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func shot(name: String) -> void:
	if shots:
		root.get_viewport().get_texture().get_image().save_png("/tmp/nov18_%s.png" % name)

func _screen_tex(d: RaceDrone) -> String:
	var m: StandardMaterial3D = d.get("_screen_mat")
	return m.albedo_texture.resource_path.get_file() if m and m.albedo_texture else ""

func _process(_d: float) -> bool:
	f += 1
	if car == null:
		car = rm.get("car")
		return false
	var st: int = rm.get("state")
	var drones: Array = rm.get("_count_drones")
	if st == RaceManager.State.COUNTDOWN and drones.size() > 0 and is_instance_valid(drones[0]):
		var t := _screen_tex(drones[0])
		if t != "" and not seen.has(t):
			seen[t] = f
		if seen.has(t) and f == int(seen[t]) + 20:
			shot(t.get_basename())
		return false
	if st != RaceManager.State.RACING:
		return f > 3000 and _end()
	if go_f < 0:
		go_f = f
		for n in ["grey_count_3.png", "grey_count_2.png", "grey_count_1.png"]:
			check(seen.has(n), "countdown drone shows %s" % n)
		var gd: RaceDrone = null
		for n in root.find_children("*", "RaceDrone", true, false):
			if String(n.get("_mode")) == "go":
				gd = n
		check(gd != null and _screen_tex(gd) == "grey_count_go.png", "GO shows Grey's GO picture")
		if gd:
			var fm: StandardMaterial3D = gd.get("_frame_mat")
			check(fm.emission_enabled and fm.emission.g > 0.5, "GO: the tablet frame glows green")
		return false
	if f == go_f + 3:
		shot("go")
		if OS.has_environment("COUNT_ONLY"):
			return _end()
		# The comb meter.
		car.boost = 0.0
		var combs := car.combs
		var comb: Honeycomb = null
		for c in root.find_children("*", "Honeycomb", true, false):
			if not (c as Honeycomb).dropped:
				comb = c
				break
		check(comb != null, "a comb on the track")
		if comb:
			comb.call("_on_body_entered", car)
			check(car.combs == combs + 1, "comb picked up (%d)" % car.combs)
			check(is_equal_approx(car.boost, 25.0), "a comb adds 25 meter (%.1f)" % car.boost)
			check(not car.is_hyper, "no hyper from a comb")
		car.boost = 0.0
		car.add_combs(5)
		check(is_equal_approx(car.boost, 0.0), "the x5 item's combs add no meter")
		car.lose_combs(3, false)
		check(is_equal_approx(car.boost, 0.0), "losing combs keeps the meter")
		car.boost = 90.0
		car.add_comb_meter()
		check(is_equal_approx(car.boost, 100.0), "the meter tops out at 100")
		car.boost = 0.0
		# The HUD art.
		var hud: Node = rm.get("hud")
		var pa: TextureRect = hud.get("_place_art")
		check(pa.visible and pa.texture and pa.texture.resource_path.begins_with("res://assets/ui/hud/place_"), "place art shown (%s)" % (pa.texture.resource_path if pa.texture else "none"))
		check(String((hud.get("_place") as Label).text) == "", "no place text with the art")
		var la: HBoxContainer = hud.get("_lap_art")
		check(la.visible and la.get_child_count() == 5, "lap art: LAP, gap, 1, /, 3 (%d)" % la.get_child_count())
		check(not (hud.get("_lap_label") as Label).visible, "lap text hidden")
		var d := RaceDrone.show_laps(car, 1, 3)
		check(_screen_tex(d) == "grey_lap_2of3.png", "lap drone: LAP 2/3 sign")
		return false
	if f == go_f + 60:
		shot("lap_2of3")
		var d := RaceDrone.show_laps(car, 2, 3)
		check(_screen_tex(d) == "grey_final_lap.png", "lap drone: FINAL LAP! sign")
		var hud: Node = rm.get("hud")
		hud.call("show_lap", 2, 30.0, false)
		check((hud.get("_center_art") as TextureRect).visible, "FINAL LAP! art in the middle")
		return false
	if f == go_f + 120:
		shot("final_lap")
		var d := RaceDrone.show_laps(car, 1, 5)
		check(_screen_tex(d) == "grey_lap_blank.png" and String((d.get("_sign") as Label3D).text) == "LAP 2/5", "other lap counts: blank sign + game text")
		var hud: Node = rm.get("hud")
		hud.call("set_place", 3, 6)
		check(((hud.get("_place_art") as TextureRect).texture.resource_path.get_file()) == "place_3rd.png", "place art follows the place")
		hud.call("show_player_done", 2)
		return false
	if f == go_f + 180:
		shot("blank_place")
		return _end()
	return false

func _end() -> bool:
	print("NOV18_ART %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
	return true
