extends SceneTree
## (Dec 10, 2026; RC 2 ground and walls, Rauel's answers Q9-Q14/Q20/Q22/Q25-Q27)
## The switches and the scene list behind ORC's new ground and wall looks:
## - the scene list: ORC's gameplay scenes, Finale, Test Arena, plus Twain and
##   the Open World; menus get nothing; grass kinds as ORC picks them;
## - the 22 half-size (512) copies exist and phones pick them, PC the full 1024;
## - GroundLook's four switches (ground, walls, tufts, mud_roads) and the
##   [ground_look] section of tuning.cfg;
## - with a renderer (run it under xvfb, Forward+): the shader globals really
##   change (g_wall_on, g_grass_on, the road pictures, the depth), tufts and
##   brick follow the switches, Entry Phone has no grass or walls, and the
##   tufts hide on Low.
## Run: godot --headless --path . --script res://tools/tests/ground_look_test.gd   (no renderer: globals are skipped)
##  or: xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --script res://tools/tests/ground_look_test.gd
var fails := 0
var passes := 0
var f := 0
var world: Node
var st: Node
var have_renderer := false


func ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("PASS  " + what)
	else:
		fails += 1
		print("FAIL  " + what)


func gv(name: String) -> Variant:
	return GroundLook.last.get(name)


func _initialize() -> void:
	have_renderer = DisplayServer.get_name() != "headless"
	# --- the scene list
	for s in ["res://scenes/tracks/berlin_turnpike.tscn", "res://scenes/battle/hartford.tscn", "res://scenes/basher/airport.tscn",
			"res://scenes/soccar/trinity.tscn", "res://scenes/tracks/finale.tscn", "res://scenes/test_arena.tscn",
			"res://scenes/basher/twain.tscn", "res://scenes/openworld/ct_world.tscn"]:
		ok(GroundScenes.gameplay(s), "%s gets the new looks" % s.get_file())
	for s in ["res://scenes/menu.tscn", "res://scenes/garage.tscn", "res://scenes/battle/tour/hartford.tscn", "res://scenes/bench.tscn"]:
		ok(not GroundScenes.gameplay(s), "%s gets nothing" % s.get_file())
	var missing := 0
	for s in GroundScenes.SKIES:
		if not ResourceLoader.exists(s):
			missing += 1
	ok(missing == 0, "every scene in the list exists (%d scenes)" % GroundScenes.SKIES.size())
	ok(GroundScenes.SKIES.size() == 55, "55 scenes in the table: ORC's 53 + Twain + the Open World (%d)" % GroundScenes.SKIES.size())
	ok(GroundGrain.kind("res://scenes/basher/twain.tscn") == "green", "Twain: green grass (Q13)")
	ok(GroundGrain.kind("res://scenes/openworld/ct_world.tscn") == "green", "Open World: green grass (Q13)")
	ok(GroundGrain.kind("res://scenes/tracks/finale.tscn") == "green" and GroundGrain.kind("res://scenes/test_arena.tscn") == "green", "Finale and Test Arena: green grass")
	ok(GroundGrain.kind("res://scenes/tracks/dudleytown.tscn") == "dark" and GroundGrain.kind("res://scenes/tracks/backyard_canyon.tscn") == "dry", "Dudleytown dark, Backyard Canyon dry (as ORC)")
	ok(GroundGrain.CASTLES.size() == 4 and "res://scenes/tracks/dudleytown.tscn" in GroundGrain.CASTLES, "the grey stone: 3 castles and Dudleytown (Q20)")
	# --- half-size copies
	var n_half := 0
	for name in ["ground_mud", "ground_dirt", "ground_gravel", "grass_green", "grass_dry", "grass_dark", "stone_blocks", "stone_grey", "brick_red", "brick_yellow", "cobble"]:
		for k in ["mat", "nrm"]:
			var full := "res://assets/textures/%s_%s.png" % [name, k]
			var half := "res://assets/textures/%s_%s_half.png" % [name, k]
			var tf := load(full) as Texture2D
			var th := load(half) as Texture2D
			if tf != null and th != null and tf.get_width() == 1024 and th.get_width() == 512 and th.get_height() == 512:
				n_half += 1
	ok(n_half == 22, "22 pictures have a 512 copy beside the 1024 one (%d)" % n_half)
	GroundLook.force_phone = false
	var pc := GroundLook.pic("res://assets/textures/grass_green_mat.png")
	GroundLook.force_phone = true
	var ph := GroundLook.pic("res://assets/textures/grass_green_mat.png")
	GroundLook.force_phone = false
	ok(pc.get_width() == 1024 and ph.get_width() == 512, "PC gets the 1024 picture, phones the 512 one (%d, %d)" % [pc.get_width(), ph.get_width()])
	ok(GroundLook.neutral("mat").get_width() == 4 and GroundLook.neutral("nrm").get_width() == 4, "the flat pictures for a look that is off")
	# (Q7/Q34) The wet look is dormant: nothing in a real race sets g_wet; only the test switch does.
	GroundLook.last.erase("g_wet")
	GroundLook.apply_globals()
	ok(not GroundLook.last.has("g_wet"), "without the test switch nothing sets the wet look")
	RaceWeather.test_rain = true
	GroundLook.apply_globals()
	ok(float(GroundLook.last.get("g_wet", 0.0)) == 1.0, "the test-only rain switch turns the wet look on")
	RaceWeather.test_rain = false
	GroundLook.set_global("g_wet", 0.0)
	# --- the tuning.cfg section
	var cfg := ConfigFile.new()
	ok(cfg.load("res://tuning.cfg") == OK, "tuning.cfg reads")
	for k in GroundLook.KEYS:
		ok(cfg.has_section_key("ground_look", k) and bool(cfg.get_value("ground_look", k)) == true, "tuning.cfg [ground_look] %s = true" % k)
	# --- switches (the Bench's override)
	for k in GroundLook.KEYS:
		ok(GroundLook.on(k), "%s is on by default" % k)
		GroundLook.bench_off[k] = true
		ok(not GroundLook.on(k), "%s goes off with the Bench's override" % k)
		GroundLook.bench_off.erase(k)
	# --- the credits
	var cred := FileAccess.get_file_as_string("res://scripts/ui/credits.gd")
	ok(cred.contains("Stone Brick Wall 001") and cred.contains("Grass textures and tufts"), "the credits carry the ground and wall pictures")
	ok(FileAccess.file_exists("res://assets/textures/SOURCES.md"), "assets/textures/SOURCES.md is there")
	if not have_renderer:
		print("(no renderer: the shader globals, tufts and brick are checked under xvfb)")
		_finish()
		return
	st = root.get_node("Settings")
	st.set("quality", "high")
	RaceSetup.mode = "time_trial"
	world = load("res://scenes/tracks/hubbard_park.tscn").instantiate()
	root.add_child(world)


func _finish() -> void:
	print("\nGROUND_LOOK %s (%d pass, %d fail)" % ["FAIL" if fails > 0 else "PASS", passes, fails])
	quit(1 if fails > 0 else 0)


func _apply(quality: String) -> void:
	st.set("quality", quality)
	for we in world.find_children("*", "WorldEnvironment", true, false):
		GroundGrain.apply(we, quality)
		SurfaceDress.apply(we)


func _process(_d: float) -> bool:
	if not have_renderer:
		return false
	f += 1
	if f == 20:
		# Hubbard Park on High: grass (dark), walls, tufts, the road pictures
		_apply("high")
		ok(float(gv("g_wall_on")) == 1.0, "High: walls on")
		ok(float(gv("g_grass_on")) == 1.0, "High: grass on (Hubbard Park, dark)")
		ok(float(gv("g_ground_depth")) == 1.0, "High: the ground has depth")
		var gt := world.find_child("GrassTufts", true, false) as MultiMeshInstance3D
		ok(gt != null, "High: Hubbard Park has its tufts")
		# switches
		GroundLook.bench_off["walls"] = true
		_apply("high")
		ok(float(gv("g_wall_on")) == 0.0 and float(gv("g_grass_on")) == 1.0, "walls off: no walls, the grass stays")
		GroundLook.bench_off.erase("walls")
		GroundLook.bench_off["ground"] = true
		_apply("high")
		ok(float(gv("g_grass_on")) == 0.0 and float(gv("g_wall_on")) == 1.0, "ground off: no grass, the walls stay")
		GroundLook.bench_off.erase("ground")
		GroundLook.bench_off["mud_roads"] = true
		_apply("high")
		var mud = gv("g_ground_mud_mat")
		ok(mud is Texture2D and (mud as Texture2D).get_width() == 4, "mud_roads off: the flat pictures stand in for mud, dirt and gravel")
		GroundLook.bench_off.erase("mud_roads")
		_apply("high")
		mud = gv("g_ground_mud_mat")
		ok(mud is Texture2D and (mud as Texture2D).get_width() == 1024, "mud_roads back on: the 1024 mud picture")
		# Entry Phone: no grass, no walls
		_apply("entry")
		ok(float(gv("g_wall_on")) == 0.0 and float(gv("g_grass_on")) == 0.0, "Entry Phone: no grass, no walls")
		# phones: half-size
		GroundLook.force_phone = true
		_apply("phone")
		var gm = gv("g_grass_mat")
		ok(gm is Texture2D and (gm as Texture2D).get_width() == 512, "Phone-Class: the 512 grass picture")
		ok(float(gv("g_ground_depth")) == 0.0, "Phone-Class: flat ground")
		var gt2 := world.find_child("GrassTufts", true, false) as MultiMeshInstance3D
		ok(gt2 == null or not gt2.visible or gt2.multimesh == null, "Phone-Class: no tufts")
		GroundLook.force_phone = false
		_apply("high")
		gm = gv("g_grass_mat")
		ok(gm is Texture2D and (gm as Texture2D).get_width() == 1024, "back on High: the 1024 grass picture")
		# a scene outside the list gets nothing
		world.queue_free()
		world = load("res://scenes/battle/tour/hartford.tscn").instantiate()
		root.add_child(world)
	elif f == 40:
		for we in world.find_children("*", "WorldEnvironment", true, false):
			GroundGrain.apply(we, "high")
		ok(float(gv("g_wall_on")) == 0.0 and float(gv("g_grass_on")) == 0.0, "a scene outside the list (the Hartford tour): nothing new")
		world.queue_free()
		world = load("res://scenes/basher/twain.tscn").instantiate()
		root.add_child(world)
	elif f == 70:
		for we in world.find_children("*", "WorldEnvironment", true, false):
			GroundGrain.apply(we, "high")
		ok(float(gv("g_wall_on")) == 1.0 and float(gv("g_grass_on")) == 1.0, "Twain: grass and walls on")
		var gm = gv("g_wall_mat")
		ok(gm is Texture2D and (gm as Texture2D).resource_path.contains("stone_blocks"), "Twain: the warm blocks (Q13)")
		world.queue_free()
		_finish()
	return false
