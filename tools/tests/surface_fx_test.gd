extends SceneTree
## (Dec 8, Rauel's effects answers, game-answers-dec8-effects-40q.md in
## Overscale RC; RC 2's own: claude/rc2-answers-dec8-effects-group1-40q.md)
## Grind sparks, ground spray, mud splats, muddy cars, win confetti, lens
## drops (dormant in RC 2: no weather yet, so "rain" is the test switch).
## Run: godot --headless --path . --script tools/tests/surface_fx_test.gd
## Env CASE = dry (default) | rain.

var fails := 0
var main: Node
var f := 0
var case_name := "dry"


func ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	case_name = OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "dry"
	OS.set_environment("NO_REPLAY", "1")
	OS.set_environment("INTRO", "0")
	RaceSetup.mode = "race"
	RaceWeather.test_rain = case_name == "rain"
	main = load("res://scenes/tracks/dirt_stadium.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	if f == 120:
		_check()
		main.queue_free()
		main = null
		_after.call_deferred()
	return false


func _after() -> void:
	await process_frame
	quit(1 if fails else 0)


func _check() -> void:
	var car := main.get_node("Car") as RCCar
	var fx: CarEffects = car.get_node("Effects")
	var sfx := fx.surface_fx
	var rain := case_name == "rain"
	ok(sfx != null, "every car has its SurfaceFx")
	ok(RaceWeather.raining() == rain, "raining() is %s" % rain)
	sfx._phone = false
	# What each ground throws (Q14-Q27, rain fixes Q17-Q22).
	var want_dry := {"sand": "dust", "mud": "mud", "thick_mud": "mud", "snow": "snow", "powder": "snow",
		"leaf": "leaf", "water": "water", "soft_sand": "sand", "wet_sand": "sand", "asphalt": "", "ice": "", "tile": ""}
	var want_rain := {"sand": "mud", "mud": "mud", "snow": "snow", "leaf": "leaf", "water": "water",
		"soft_sand": "water", "asphalt": "water", "tile": "water", "ice": ""}
	var want: Dictionary = want_rain if rain else want_dry
	for g: String in want:
		ok(sfx._kind(g) == want[g], "%s ground throws '%s' (got '%s')" % [g, want[g], sfx._kind(g)])
	# Phones: no dust, mud, leaves, snow or streaks (Q20, rain fixes Q8/Q29).
	sfx._phone = true
	ok(["sand", "mud", "snow", "leaf", "water", "asphalt"].all(func(g): return sfx._kind(g) == ""), "phones: no ground spray")
	sfx._phone = false
	# The spray: one emitter per rear tire, made when first needed.
	sfx._near = true
	car.speed = 20.0
	var kind := "mud" if rain else "dust"
	sfx._update_spray(kind, 0.1)
	ok(sfx._spray.has(kind) and (sfx._spray[kind] as Array).size() == 2, "%s spray off each rear tire" % kind)
	for k in ["water", "leaf", "snow", "sand", "mud"]:
		sfx._update_spray(k, 0.05)
	ok(sfx._spray.size() >= 5, "every kind builds (%s)" % str(sfx._spray.keys()))
	var s0: CPUParticles3D = sfx._spray["water"][0]
	ok(s0.particle_flag_align_y and (s0.mesh as QuadMesh).material is ShaderMaterial, "streaks point along their flight")
	sfx._update_spray("", 0.1)
	ok(sfx._spray.values().all(func(a): return (a as Array).all(func(p): return not (p as CPUParticles3D).emitting)), "nothing thrown on plain ground")
	car.speed = 3.0
	car.is_drifting = false
	sfx._land_t = 0.0
	sfx._update_spray("leaf", 0.1)
	ok(not (sfx._spray["leaf"][0] as CPUParticles3D).emitting, "nothing below the set speed (Q16/Q19)")
	# Splats where mud lands (Q24).
	car.speed = 20.0
	sfx._splat_t = 0.0
	sfx._update_spray("mud", 0.1)
	var splats := main.find_children("MudSplat", "MeshInstance3D", true, false)
	ok(splats.size() >= 1, "a mud splat on the ground (%d)" % splats.size())
	# Grind sparks (Q1-Q7).
	car.is_grinding = true
	car.grind_balance = 0.0
	sfx._update_grind(0.016)
	ok(sfx._grind != null and sfx._grind_burst != null, "grind sparks and the on/off burst")
	ok(sfx._grind_burst.emitting, "a burst getting on the rail")
	ok(sfx._grind_glow != null, "a small glow on PC")
	# (RC 2, Rauel's pick B) The kit's 3D streaks point along their flight.
	ok(sfx._grind.particle_flag_align_y and (sfx._grind.mesh as BoxMesh) != null and sfx._grind.mesh.material is ShaderMaterial, "grind sparks are the kit's streaks")
	ok((sfx._grind.mesh.material as ShaderMaterial).get_shader_parameter("glow") == null or float((sfx._grind.mesh.material as ShaderMaterial).get_shader_parameter("glow")) == 1.0, "spark glow stays at 1.0")
	ok(sfx._grind_burst.particle_flag_align_y and sfx._grind_burst.mesh is BoxMesh, "the on/off burst too")
	car.is_grinding = false
	sfx._update_grind(0.016)
	ok(sfx._grind_burst.emitting and not sfx._grind.emitting, "a burst getting off, the stream stops")
	# Muddy cars (Q30-Q32, rain fixes Q20-Q28).
	car.speed = 20.0
	if rain:
		sfx._update_mud("sand", true, 10.0)
		ok(sfx.mud > 0.1, "dirt in the rain: muddy (%.2f)" % sfx.mud)
		var m0 := sfx.mud
		sfx._update_mud("asphalt", true, 5.0)
		ok(sfx.mud < m0, "the rain washes it off slowly on other roads (%.2f -> %.2f)" % [m0, sfx.mud])
	else:
		sfx._update_mud("sand", true, 10.0)
		ok(sfx.dust > 0.1 and sfx.mud == 0.0, "dry dirt: a dust film, no mud (%.2f)" % sfx.dust)
		sfx._update_mud("mud", true, 10.0)
		ok(sfx.mud > 0.1, "mud ground: muddy in any weather (%.2f)" % sfx.mud)
		var m1 := sfx.mud
		sfx._update_mud("asphalt", true, 10.0)
		ok(sfx.mud == m1, "no washing without rain")
	# (RC 2, Q27) The beach's soft sand leaves the light film too.
	if not rain:
		sfx.dust = 0.0
		sfx._update_mud("soft_sand", true, 10.0)
		ok(sfx.dust > 0.1 and sfx.mud <= 1.0, "beach soft sand: the dust film too (%.2f)" % sfx.dust)
	for i in 200:
		sfx._update_mud("mud", true, 1.0)
	ok(sfx.mud == 1.0, "can end up fully caked")
	ok(sfx._mud_mat != null and car.has_meta("mud_overlay") and car.get_meta("mud_overlay") == sfx._mud_mat, "the mud layer is on the car")
	var parts := sfx._mud_meshes
	ok(parts.size() > 0 and parts.all(func(g): return (g as MeshInstance3D).material_overlay == sfx._mud_mat), "on the body's parts (%d; tiny bits left clean)" % parts.size())
	sfx._show_mud(false)
	ok(parts.all(func(g): return (g as MeshInstance3D).material_overlay == null), "not drawn far from the cameras")
	sfx._show_mud(true)
	car._set_sus_overlay(true)
	car._set_sus_overlay(false)
	ok(parts[0].material_overlay == sfx._mud_mat, "Track-Sus puts the mud back when done")
	# Replays: the ground under the car from a ray.
	car.set_physics_process(false)
	ok(sfx._replaying(), "a replayed car is seen as replaying")
	sfx._ray_down()
	ok(sfx._ray_grounded, "the ray finds the ground (%s)" % sfx._ray_ground)
	var before := sfx.mud
	sfx._process(1.0)
	ok(sfx.mud == before, "the replay keeps the mud from the finish")
	car.set_physics_process(true)
	# Win confetti (Q9-Q13, Q37).
	var c := WinConfetti.burst(main, car.global_position)
	ok(c != null and c.one_shot and c.emitting and c.lifetime >= 3.5, "a confetti burst at the car")
	# Lens drops (Q28, dormant in RC 2: no weather node yet, nothing makes them).
	var cam := root.get_viewport().get_camera_3d()
	ok(cam == null or not cam.has_meta("lens_drops"), "no lens drops made in RC 2 (dormant until the weather job)")
	var ld := LensDrops.new()
	ld.camera = cam
	main.add_child(ld)
	ok(ld._close_behind() == false, "with no weather node the drops never start")
	ld.queue_free()
	# RC 2 answers.
	# Q9: Dudleytown's leaf colours; Q10: leaf spray follows the extras switch.
	ok(sfx._leaf_palette() == SurfaceFx.LEAF_GREEN, "a track that isn't Dudleytown or autumn: green leaves")
	ok(SurfaceFx.LEAF_DUDLEYTOWN.size() == 3, "Dudleytown has its own leaf colours")
	var S := root.get_node("Settings")
	var was: bool = S.track_effects
	S.track_effects = false
	ok(sfx._kind("leaf") == "", "extras switch off: no leaf spray")
	S.track_effects = true
	ok(sfx._kind("leaf") == "leaf", "extras switch on: leaf spray")
	S.track_effects = was
	# Q39: the tuning.cfg switch exists and is on by default.
	ok(SurfaceFx.enabled(), "the ground_fx switch is on with no tuning.cfg line")
	# Q30: the ghost never carries a mud or glow layer.
	var ghost := GhostCar.new()
	main.add_child(ghost)
	ghost.setup_from(car)
	var all_clear := ghost.find_children("*", "MeshInstance3D", true, false).all(func(m): return (m as MeshInstance3D).material_overlay == null)
	ok(all_clear, "the ghost car has no overlay layer on any part")
	ghost.queue_free()
	# Q25: Captain Kidd's hook is off like the other two mud fields.
	for t in ["captain_kidd", "dudleytown", "jeremy_swamp_road"]:
		var tscn := load("res://scenes/tracks/%s.tscn" % t) as PackedScene
		var st := tscn.get_state()
		var bog_off := false
		for ni in st.get_node_count():
			if st.get_node_name(ni) == "MudField":
				for pi in st.get_node_property_count(ni):
					if st.get_node_property_name(ni, pi) == "bog" and not bool(st.get_node_property_value(ni, pi)):
						bog_off = true
		ok(bog_off, "%s: the mud field does not bog or grab" % t)
