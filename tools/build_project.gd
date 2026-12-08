extends SceneTree
## Build-time helper: writes project settings (input map, audio buses) and
## generates the car, HUD, test arena and menu scenes.

func _init() -> void:
	_setup_project_settings()
	DirAccess.make_dir_recursive_absolute("res://scenes/tracks")
	_save(_build_car_scene(), "res://scenes/car.tscn")
	_save(_build_hud_scene(), "res://scenes/hud.tscn")
	_save(_build_main(), "res://scenes/test_arena.tscn")
	_save(_build_menu(), "res://scenes/menu.tscn")
	_save(_build_level_select(), "res://scenes/level_select.tscn")
	for spec in [["DriverSelect", "driver_select"], ["GarageScreen", "garage"], ["RecordsScreen", "records"], ["GrandPrixSelect", "grand_prix_select"], ["GrandPrixResults", "grand_prix_results"]]:
		_save(_build_screen(spec[0], "res://scripts/ui/%s.gd" % spec[1]), "res://scenes/%s.tscn" % spec[1])
	quit()


func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	assert(err == OK)
	err = ResourceSaver.save(packed, path)
	print("saved ", path.get_file(), ": ", err)


# ---------------------------------------------------------------- settings
func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.device = -1
	return e

func _pad_button(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = -1
	return e

func _pad_axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = -1
	return e

func _action(name: String, events: Array, deadzone := 0.2) -> void:
	ProjectSettings.set_setting("input/" + name, {"deadzone": deadzone, "events": events})

func _setup_project_settings() -> void:
	ProjectSettings.set_setting("application/config/name", "Overscale RC 2")
	ProjectSettings.set_setting("application/config/description", "Arcade RC car racing: drift, boost, jump, grind.")
	ProjectSettings.set_setting("application/run/main_scene", "res://scenes/intro.tscn")
	ProjectSettings.set_setting("autoload/Music", "*res://scripts/music.gd")
	ProjectSettings.set_setting("autoload/Settings", "*res://scripts/settings.gd")
	ProjectSettings.set_setting("physics/common/physics_interpolation", true)
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", 2)
	ProjectSettings.set_setting("display/window/size/viewport_width", 1600)
	ProjectSettings.set_setting("display/window/size/viewport_height", 900)
	# Menus and HUD are laid out for 1600x900 and scale with the window.
	ProjectSettings.set_setting("display/window/stretch/mode", "canvas_items")
	ProjectSettings.set_setting("display/window/stretch/aspect", "expand")
	# The menu font everywhere (Barlow Condensed, SIL OFL).
	ProjectSettings.set_setting("gui/theme/custom_font", "res://assets/fonts/BarlowCondensed-SemiBold.ttf")

	_action("accelerate", [_key(KEY_W), _key(KEY_UP), _pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_action("brake", [_key(KEY_S), _key(KEY_DOWN), _pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_action("steer_left", [_key(KEY_A), _key(KEY_LEFT), _pad_axis(JOY_AXIS_LEFT_X, -1.0)])
	_action("steer_right", [_key(KEY_D), _key(KEY_RIGHT), _pad_axis(JOY_AXIS_LEFT_X, 1.0)])
	_action("drift", [_key(KEY_SHIFT), _pad_button(JOY_BUTTON_RIGHT_SHOULDER), _pad_button(JOY_BUTTON_LEFT_SHOULDER)])
	_action("jump", [_key(KEY_SPACE), _pad_button(JOY_BUTTON_A)])
	_action("boost", [_key(KEY_E), _key(KEY_CTRL), _pad_button(JOY_BUTTON_X)])
	_action("use_item", [_key(KEY_F), _key(KEY_Q), _pad_button(JOY_BUTTON_B)])
	# Flips in the air: left stick up = nose down, down = nose up.
	_action("pitch_down", [_key(KEY_I), _pad_axis(JOY_AXIS_LEFT_Y, -1.0)], 0.5)
	_action("pitch_up", [_key(KEY_K), _pad_axis(JOY_AXIS_LEFT_Y, 1.0)], 0.5)
	# Hold while using an item to fire it behind you (same stick-down as above).
	_action("aim_back", [_key(KEY_K), _pad_axis(JOY_AXIS_LEFT_Y, 1.0)], 0.5)
	# Reset is in the pause menu now (and the off-track watchdog does the rest).
	_action("reset", [])
	_action("dump_item", [_key(KEY_X), _pad_button(JOY_BUTTON_Y)])
	_action("look_back", [_key(KEY_C), _pad_button(JOY_BUTTON_RIGHT_STICK)])
	_action("cam_left", [_key(KEY_J), _pad_axis(JOY_AXIS_RIGHT_X, -1.0)], 0.25)
	_action("cam_right", [_key(KEY_L), _pad_axis(JOY_AXIS_RIGHT_X, 1.0)], 0.25)
	_action("cam_up", [_pad_axis(JOY_AXIS_RIGHT_Y, -1.0)], 0.25)
	_action("cam_down", [_pad_axis(JOY_AXIS_RIGHT_Y, 1.0)], 0.25)
	_action("pause", [_key(KEY_ESCAPE), _key(KEY_P), _pad_button(JOY_BUTTON_START)])
	# Menus: Godot's built-in "confirm" and "back" have no controller buttons
	# by default, so add A to confirm and B to go back.
	_action("ui_accept", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _pad_button(JOY_BUTTON_A)])
	_action("ui_cancel", [_key(KEY_ESCAPE), _pad_button(JOY_BUTTON_B)])
	ProjectSettings.set_setting("audio/buses/default_bus_layout", "res://default_bus_layout.tres")
	_setup_audio_buses()

	var err := ProjectSettings.save()
	print("saved project.godot: ", err)


func _setup_audio_buses() -> void:
	# Separate volume groups so music, effects and ambience can be balanced
	# (and later get their own sliders in an options menu).
	for bus_name in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -2.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -3.0)
	print("saved bus layout: ", ResourceSaver.save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres"))


# ---------------------------------------------------------------- scene
var _root: Node

func _own(node: Node, parent: Node) -> Node:
	parent.add_child(node)
	node.owner = _root
	for child in node.get_children():
		_set_owner_recursive(child)
	return node

## Adds an instance of another scene. Only the instance itself is owned;
## its insides stay part of the other scene file.
func _own_instance(scene_path: String, parent: Node, node_name: String) -> Node:
	var inst := (load(scene_path) as PackedScene).instantiate()
	inst.name = node_name
	parent.add_child(inst)
	inst.owner = _root
	return inst

func _set_owner_recursive(n: Node) -> void:
	n.owner = _root
	for c in n.get_children():
		_set_owner_recursive(c)

func _mat(color: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _mesh(name: String, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi

func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _static_box(name: String, size: Vector3, pos: Vector3, color: Color, rot_y_deg := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = name
	sb.position = pos
	sb.rotation_degrees.y = rot_y_deg
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mesh("Mesh", _box_mesh(size), _mat(color)))
	return sb

func _ramp(name: String, length: float, height: float, width: float, start: Vector3, facing_deg: float, color: Color) -> StaticBody3D:
	# Wedge that rises along its local -Z. "start" is the low edge's center.
	var prism := PrismMesh.new()
	prism.left_to_right = 1.0
	prism.size = Vector3(length, height, width)
	var sb := StaticBody3D.new()
	sb.name = name
	sb.position = start
	sb.rotation_degrees.y = facing_deg
	var wedge_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0, height / 2.0, -length / 2.0))
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	cs.shape = prism.create_convex_shape()
	cs.transform = wedge_xform
	sb.add_child(cs)
	var mi := _mesh("Mesh", prism, _mat(color))
	mi.transform = wedge_xform
	sb.add_child(mi)
	return sb

func _build_main() -> Node:
	_root = Node3D.new()
	_root.name = "Main"

	# Sky + light
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.55, 0.9)
	sky_mat.sky_horizon_color = Color(0.75, 0.82, 0.92)
	sky_mat.ground_horizon_color = Color(0.75, 0.82, 0.92)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.002
	env.fog_light_color = Color(0.75, 0.82, 0.92)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_own(we, _root)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	_own(sun, _root)

	# Test arena
	var arena := Node3D.new()
	arena.name = "TestArena"
	_own(arena, _root)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var gcs := CollisionShape3D.new()
	gcs.name = "Collision"
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(400, 2, 400)
	gcs.shape = gshape
	gcs.position = Vector3(0, -1, 0)
	ground.add_child(gcs)
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var grid := ShaderMaterial.new()
	grid.shader = load("res://shaders/grid.gdshader")
	ground.add_child(_mesh("Mesh", plane, grid))
	_own(ground, arena)

	var orange := Color(1.0, 0.55, 0.15)
	var teal := Color(0.15, 0.7, 0.7)
	var yellow := Color(1.0, 0.82, 0.2)
	var red := Color(0.9, 0.25, 0.25)
	var blue := Color(0.25, 0.45, 0.95)

	_own(_ramp("SmallRamp", 10, 2.5, 8, Vector3(0, 0, -30), 0, orange), arena)
	_own(_ramp("BigRamp", 22, 7, 10, Vector3(-40, 0, -50), 0, teal), arena)
	_own(_ramp("SideRamp", 12, 3.5, 8, Vector3(40, 0, -20), -90, yellow), arena)
	_own(_ramp("ReturnRamp", 12, 3.5, 8, Vector3(-10, 0, 40), 180, orange), arena)

	# A raised "workbench" you can drive up onto and launch off.
	_own(_ramp("BenchRamp", 18, 5, 10, Vector3(50, 0, 30), 0, blue), arena)
	var bench := _static_box("Workbench", Vector3(10, 5, 30), Vector3(50, 2.5, -3), Color(0.55, 0.38, 0.25))
	bench.set_meta("surface", "wood")
	_own(bench, arena)

	# Giant toy blocks to weave between (1/18 scale = everything is huge).
	var block_spots := [
		[Vector3(-20, 2, -10), red, 15.0], [Vector3(-26, 2, 5), blue, -20.0],
		[Vector3(20, 2, 10), yellow, 35.0], [Vector3(12, 2, 25), teal, 10.0],
		[Vector3(-35, 2, 20), orange, 45.0], [Vector3(25, 2, -45), red, -10.0],
	]
	var i := 1
	for spot in block_spots:
		_own(_static_box("ToyBlock%d" % i, Vector3(4, 4, 4), spot[0], spot[1], spot[2]), arena)
		i += 1

	# Arena walls
	var wall_color := Color(0.45, 0.47, 0.52)
	_own(_static_box("WallNorth", Vector3(300, 6, 2), Vector3(0, 3, -150), wall_color), arena)
	_own(_static_box("WallSouth", Vector3(300, 6, 2), Vector3(0, 3, 150), wall_color), arena)
	_own(_static_box("WallEast", Vector3(2, 6, 300), Vector3(150, 3, 0), wall_color), arena)
	_own(_static_box("WallWest", Vector3(2, 6, 300), Vector3(-150, 3, 0), wall_color), arena)

	_build_tricks(arena)

	# The car (its own scene, so every level uses the same tuned car)
	var car := _own_instance("res://scenes/car.tscn", _root, "Car") as Node3D
	car.position = Vector3(0, 0.5, 0)

	_root.set_script(load("res://scripts/test_arena.gd"))
	_root.set("car", car)
	_root.set("stations_root", _build_stations())

	var cam := Camera3D.new()
	cam.name = "ChaseCamera"
	cam.set_script(load("res://scripts/chase_camera.gd"))
	cam.position = Vector3(0, 3.5, 9)
	cam.set("target", car)
	_own(cam, _root)

	var hud := _own_instance("res://scenes/hud.tscn", _root, "HUD")
	hud.set("car", car)
	return _root


func _build_car_scene() -> Node:
	_root = null
	var car := _build_car()
	_root = car
	for c in car.get_children():
		_set_owner_recursive(c)
	return car


func _build_hud_scene() -> Node:
	_root = null
	var hud := _build_hud(null)
	_root = hud
	for c in hud.get_children():
		_set_owner_recursive(c)
	return hud


func _build_level_select() -> Node:
	var ls := Control.new()
	ls.name = "LevelSelect"
	ls.set_script(load("res://scripts/level_select.gd"))
	ls.set_anchors_preset(Control.PRESET_FULL_RECT)
	return ls


## A full-screen menu Control with its script.
func _build_screen(node_name: String, script_path: String) -> Node:
	var c := Control.new()
	c.name = node_name
	var scr := load(script_path)
	# A script that fails to load here would save an empty grey screen.
	assert(scr != null, "can't load " + script_path)
	c.set_script(scr)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


func _build_menu() -> Node:
	var menu := Control.new()
	menu.name = "Menu"
	menu.set_script(load("res://scripts/menu.gd"))
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	return menu


# ---------------------------------------------------------------- tricks
const MAGNET_COLOR := Color(0.55, 0.3, 1.0)

func _magnet_mat() -> StandardMaterial3D:
	var m := _mat(MAGNET_COLOR, 0.85, 0.0)
	m.metallic_specular = 0.2
	m.emission_enabled = true
	m.emission = MAGNET_COLOR
	m.emission_energy_multiplier = 0.08
	return m

func _add_slab(body: StaticBody3D, name: String, size: Vector3, xform: Transform3D, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	cs.name = name + "Col"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xform
	body.add_child(cs)
	var mi := _mesh(name, _box_mesh(size), mat)
	mi.transform = xform
	body.add_child(mi)

## Builds a surface by sweeping a 2D cross-section along local X.
## Points are (s, h): s = local Z, h = height. Walk the outline so the
## drivable side is on your left (the floor is walked toward +s).
func _profile_body(name: String, points: PackedVector2Array, length: float, thickness: float, closed: bool, magnetic: bool) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = name
	if magnetic:
		sb.add_to_group("magnetic", true)
	var mat := _magnet_mat() if magnetic else _mat(Color(0.6, 0.6, 0.65))
	var count := points.size() if closed else points.size() - 1
	for i in count:
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var A := Vector3(0, a.y, a.x)
		var B := Vector3(0, b.y, b.x)
		var d := (B - A).normalized()
		var n := d.cross(Vector3.RIGHT)
		var basis := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		var center := (A + B) * 0.5 - n * thickness * 0.5
		_add_slab(sb, "Slab%d" % i, Vector3(length, thickness, A.distance_to(B) * 1.04), Transform3D(basis, center), mat)
	return sb

func _arc(points: PackedVector2Array, center: Vector2, radius: float, from_deg: float, to_deg: float, steps: int) -> void:
	for i in range(1, steps + 1):
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / steps))
		points.append(center + Vector2(cos(a), sin(a)) * radius)

## A vertical loop. The entry lane is at local x = -offset/2, the exit lane at
## +offset/2, so they don't overlap. Car enters heading -Z at the origin.
func _loop(name: String, radius: float, width: float, offset: float, segments: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = name
	sb.add_to_group("magnetic", true)
	sb.set_meta("guided", true)
	var mat := _magnet_mat()
	var rail_mat := _mat(Color(0.95, 0.95, 1.0), 0.4)
	var thickness := 0.6
	var arc_len := sqrt(pow(TAU * radius, 2) + offset * offset) / segments
	for i in segments:
		var f := (i + 0.5) / segments
		var th := f * TAU
		var p := Vector3(-offset * 0.5 + offset * f, radius - radius * cos(th), -radius * sin(th))
		var n := Vector3(0, cos(th), sin(th))
		var t := Vector3(offset / TAU, radius * sin(th), -radius * cos(th)).normalized()
		var z := -t
		var x := n.cross(z).normalized()
		z = x.cross(n)
		var basis := Basis(x, n, z)
		_add_slab(sb, "Seg%d" % i, Vector3(width, thickness, arc_len * 1.08), Transform3D(basis, p - n * thickness * 0.5), mat)
		if i >= 3 and i < segments - 3:
			for side in [-1.0, 1.0]:
				var rp: Vector3 = p + x * side * (width * 0.5 + 0.15) + n * 0.4
				_add_slab(sb, "Guard%d_%d" % [i, int(side)], Vector3(0.3, 0.8, arc_len * 1.08), Transform3D(basis, rp), rail_mat)
	return sb

func _grind_rail(name: String, pts: Array) -> Path3D:
	var rail := Path3D.new()
	rail.name = name
	rail.set_script(load("res://scripts/grind_rail.gd"))
	var curve := Curve3D.new()
	for i in pts.size():
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var next: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var handle := (next - prev) * 0.2
		curve.add_point(p, -handle, handle)
	rail.curve = curve
	return rail

func _build_tricks(arena: Node3D) -> void:
	var tricks := Node3D.new()
	tricks.name = "Tricks"
	_own(tricks, arena)

	# Loop: entry lane at x = -84.5 heading -Z, exit lane at x = -75.5.
	var loop := _loop("Loop", 10.0, 7.0, 9.0, 48)
	loop.position = Vector3(-80, 0.05, -20)
	_own(loop, tricks)

	# Wall ride: a quarter-pipe that curves up into a tall magnetic wall.
	var qp := PackedVector2Array([Vector2(0, 0), Vector2(2, 0)])
	_arc(qp, Vector2(2, 6), 6.0, -90, 0, 10)
	qp.append(Vector2(8, 22))
	var wall := _profile_body("WallRide", qp, 70.0, 0.8, false, true)
	wall.position = Vector3(70, 0.05, -88)
	wall.rotation_degrees.y = 180.0
	_own(wall, tricks)

	# Tunnel: rounded box you can drive around the inside of (ceiling too).
	var tp := PackedVector2Array([Vector2(-5, 0), Vector2(5, 0)])
	_arc(tp, Vector2(5, 3), 3.0, -90, 0, 6)
	tp.append(Vector2(8, 7))
	_arc(tp, Vector2(5, 7), 3.0, 0, 90, 6)
	tp.append(Vector2(-5, 10))
	_arc(tp, Vector2(-5, 7), 3.0, 90, 180, 6)
	tp.append(Vector2(-8, 3))
	_arc(tp, Vector2(-5, 3), 3.0, 180, 270, 6)
	var tunnel := _profile_body("Tunnel", tp, 60.0, 0.6, false, true)
	tunnel.position = Vector3(0, 0.05, 110)
	_own(tunnel, tricks)

	# Thin lead-in ramps so the slightly raised tricks have no lip at the entrance.
	var lip := Color(0.55, 0.3, 1.0)
	_own(_ramp("TunnelLipWest", 1.5, 0.05, 10.4, Vector3(-31.5, 0, 110), -90, lip), tricks)
	_own(_ramp("TunnelLipEast", 1.5, 0.05, 10.4, Vector3(31.5, 0, 110), 90, lip), tricks)
	_own(_ramp("LoopLip", 1.5, 0.05, 7.0, Vector3(-84.5, 0, -18.5), 0, lip), tricks)
	_own(_ramp("WallRideLip", 1.5, 0.05, 70.0, Vector3(70, 0, -86.5), 0, lip), tricks)

	# Grind rails. Small kicker ramps launch you onto them.
	var steel := Color(0.8, 0.82, 0.88)
	_own(_ramp("RailKickerA", 6, 1.2, 4, Vector3(-12, 0, -42), 0, steel), tricks)
	_own(_grind_rail("RailStraight", [Vector3(-12, 1.6, -50), Vector3(-12, 1.6, -110)]), tricks)

	_own(_grind_rail("RailBenchHandrail", [Vector3(50, 4.9, -19), Vector3(50, 1.2, -60)]), tricks)

	_own(_ramp("RailKickerB", 6, 1.2, 4, Vector3(90, 0, 12), 180, steel), tricks)
	_own(_grind_rail("RailSCurve", [Vector3(90, 1.6, 20), Vector3(95, 3, 40), Vector3(85, 5, 60), Vector3(95, 3, 80), Vector3(90, 1.6, 100)]), tricks)


func _build_stations() -> Node3D:
	var stations := Node3D.new()
	stations.name = "TestStations"
	_own(stations, _root)
	var spots := [
		["1_Start", Vector3(0, 0.5, 0), 0.0],
		["2_Loop", Vector3(-84.5, 0.5, 60), 0.0],
		["3_Tunnel", Vector3(-70, 0.5, 110), -90.0],
		["4_WallRide", Vector3(70, 0.5, -40), 0.0],
		["5_RailStraight", Vector3(-12, 0.5, 0), 0.0],
		["6_RailHandrail", Vector3(50, 0.5, 60), 0.0],
		["7_RailSCurve", Vector3(90, 0.5, -30), 180.0],
	]
	for s in spots:
		var m := Marker3D.new()
		m.name = s[0]
		m.position = s[1]
		m.rotation_degrees.y = s[2]
		_own(m, stations)
	return stations


func _build_car() -> CharacterBody3D:
	var car := CharacterBody3D.new()
	car.name = "Car"
	car.set_script(load("res://scripts/car.gd"))
	car.position = Vector3(0, 0.5, 0)
	car.floor_snap_length = 0.5
	car.floor_max_angle = deg_to_rad(50.0)
	car.floor_constant_speed = true

	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 2.0
	cs.shape = cap
	cs.rotation_degrees.x = 90.0
	cs.position = Vector3(0, 0.4, 0)
	car.add_child(cs)

	var body := Node3D.new()
	body.name = "Body"
	car.add_child(body)

	var paint := _mat(Color(0.95, 0.3, 0.1), 0.35, 0.2)
	var dark := _mat(Color(0.08, 0.08, 0.1), 0.4)
	var rubber := _mat(Color(0.05, 0.05, 0.05), 0.9)
	body.add_child(_mesh("Chassis", _box_mesh(Vector3(1.1, 0.3, 1.9)), paint, Vector3(0, 0.42, 0)))
	body.add_child(_mesh("Cabin", _box_mesh(Vector3(0.75, 0.28, 0.85)), dark, Vector3(0, 0.71, 0.12)))
	body.add_child(_mesh("Spoiler", _box_mesh(Vector3(1.0, 0.06, 0.3)), paint, Vector3(0, 0.8, 0.85)))
	body.add_child(_mesh("SpoilerPost", _box_mesh(Vector3(0.08, 0.22, 0.08)), dark, Vector3(0, 0.66, 0.85)))

	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.3
	tire_mesh.bottom_radius = 0.3
	tire_mesh.height = 0.28
	var spots := {"WheelFL": Vector3(-0.62, 0.3, -0.65), "WheelFR": Vector3(0.62, 0.3, -0.65),
		"WheelRL": Vector3(-0.62, 0.3, 0.65), "WheelRR": Vector3(0.62, 0.3, 0.65)}
	for wheel_name in spots:
		var pivot := Node3D.new()
		pivot.name = wheel_name
		pivot.position = spots[wheel_name]
		var tire := _mesh("Tire", tire_mesh, rubber)
		tire.rotation_degrees.z = 90.0
		pivot.add_child(tire)
		body.add_child(pivot)
	# Rauel's car model (converted from STL by tools/convert_car.py).
	if ResourceLoader.exists("res://assets/models/vehicles/amelia.glb"):
		car.set("model", load("res://assets/models/vehicles/amelia.glb"))
		car.set("model_length", 2.1)
	var audio := Node3D.new()
	audio.name = "CarAudio"
	audio.set_script(load("res://scripts/car_audio.gd"))
	car.add_child(audio)
	return car


func _build_hud(car: Node) -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(load("res://scripts/hud.gd"))
	hud.set("car", car)

	var speed := Label.new()
	speed.name = "SpeedLabel"
	speed.text = "0"
	speed.add_theme_font_size_override("font_size", 64)
	speed.add_theme_color_override("font_outline_color", Color.BLACK)
	speed.add_theme_constant_override("outline_size", 10)
	speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	speed.offset_left = -260
	speed.offset_top = -130
	speed.offset_right = -40
	speed.offset_bottom = -50
	hud.add_child(speed)

	var bar := ProgressBar.new()
	bar.name = "BoostBar"
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -200
	bar.offset_right = 200
	bar.offset_top = -60
	bar.offset_bottom = -36
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.2, 0.8, 1.0)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	hud.add_child(bar)

	var state := Label.new()
	state.name = "StateLabel"
	state.add_theme_font_size_override("font_size", 32)
	state.add_theme_color_override("font_outline_color", Color.BLACK)
	state.add_theme_constant_override("outline_size", 8)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	state.offset_left = -200
	state.offset_right = 200
	state.offset_top = -110
	state.offset_bottom = -64
	hud.add_child(state)

	var meter := Panel.new()
	meter.name = "BalanceMeter"
	meter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	meter.offset_left = -160
	meter.offset_right = 160
	meter.offset_top = -150
	meter.offset_bottom = -132
	var meter_bg := StyleBoxFlat.new()
	meter_bg.bg_color = Color(0.9, 0.2, 0.2, 0.45)
	meter_bg.set_corner_radius_all(9)
	meter.add_theme_stylebox_override("panel", meter_bg)
	meter.visible = false
	var safe := ColorRect.new()
	safe.name = "SafeZone"
	safe.color = Color(0.3, 1.0, 0.4, 0.45)
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.anchor_left = 0.35
	safe.anchor_right = 0.65
	safe.offset_left = 0
	safe.offset_right = 0
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(safe)
	var needle := ColorRect.new()
	needle.name = "Needle"
	needle.color = Color(0.3, 1.0, 0.4)
	needle.size = Vector2(8, 28)
	needle.position = Vector2(156, -5)
	meter.add_child(needle)
	hud.add_child(meter)

	var help := Label.new()
	help.name = "ControlsLabel"
	help.text = "W/S or triggers: drive  |  A/D or stick: steer  |  Shift or bumper: drift (fills boost)\nE or X: boost  |  Space or A: jump, again in the air to hover (uses boost)  |  Drift in the air: slam (steer at a wall to ride it)  |  R or Y/Back: reset\nPurple = magnetic (walls, loop, tunnel)  |  Land on rails to grind, steer to balance  |  1-7 or D-pad: warp to test stations"
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 6)
	help.position = Vector2(20, 16)
	hud.add_child(help)
	return hud
