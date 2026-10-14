class_name OWWorld
extends Node3D
## Story Mode's open-world TEST map (job 1, Oct 14, 2026; branch open-world,
## not in the game yet). Connecticut at 1/18 from public-domain data
## (OWMap), at one of two scales (OWMap.SCALES), driven as in Racing: the
## player's own car, the chase camera and the race HUD.
##
## What's here:
##   - the ground, roads and water streamed round the car (OWTerrain, OWRoads,
##     OWWater)
##   - the world shift: when the car gets SHIFT_AT from the origin, everything
##     moves back by a whole number of SHIFT_STEP so the car stays near it
##     (floats lose precision far out: the full-size map is ~75,000 across)
##   - a drive timer between towns (top of the screen) and town names
##   - a loading tunnel on I-91 that loads Meriden while you drive through it
##     (OWTunnel, OWTown)
## Open it from Settings > Open World (dev builds) or run this scene with the
## environment variable OW_SCALE=full or short.

const SHIFT_AT := 1536.0
const SHIFT_STEP := 2048.0      ## a whole number of the ground shader's noise repeats
const CFG := {
	"story": {"chunk": 384.0, "spacing": 8.0, "view": 3000.0, "road_step": 8.0, "smooth": 90.0, "trees": 12.0, "forest": 600.0},
	"full": {"chunk": 512.0, "spacing": 16.0, "view": 4200.0, "road_step": 12.0, "smooth": 160.0, "trees": 16.0, "forest": 1500.0},
	"short": {"chunk": 192.0, "spacing": 3.0, "view": 1500.0, "road_step": 4.0, "smooth": 40.0, "trees": 8.0, "forest": 250.0},
}
## The drive starts here (a town) heading for `START_TOWARD`, on the nearest
## stretch of this highway.
const START_TOWN := "Wallingford"
const START_TOWARD := "Meriden"
const START_ROAD := "I- 91"

## Which scale the next load uses (set by the menu before opening the scene).
static var next_scale := "story"

var map: OWMap
var roads: OWRoads
var routes: OWRoutes             ## the highway network (timed drives, the tunnel)
var terrain: OWTerrain
var water: OWWater
var places: Node3D               ## town names, the tunnel, loaded towns
var car: RCCar
var camera: Camera3D            ## the chase camera (scripts/chase_camera.gd)
var hud: Node
var origin := Vector2.ZERO       ## where local (0, 0) is on the map (absolute units)
var cfg: Dictionary
var ready_to_drive := false
var shifts := 0
var _spawn := Transform3D.IDENTITY
var _save_t := 0.0
var _timer_label: Label
var _status_label: Label
var _town := ""                  ## the town the car is in ("" between towns)
var _left_town := ""
var _left_at := 0.0
var _clock := 0.0
var drives: Array = []           ## [[from, to, seconds]] (for the tests)
## The road the drive starts on: [road index, point index, +1 or -1 (the
## way toward START_TOWARD)]; the tunnel goes on it.
var start_road: Array = []


func _ready() -> void:
	var scale := OS.get_environment("OW_SCALE") if OS.get_environment("OW_SCALE") != "" else next_scale
	var t0 := Time.get_ticks_msec()
	map = OWMap.open(scale)
	cfg = CFG[map.scale_name]
	roads = OWRoads.new()
	roads.setup(map, cfg.chunk, cfg.road_step, cfg.smooth)
	routes = OWRoutes.new()
	routes.setup(roads)
	print("OW: %s map loaded in %d ms (%d roads%s)" % [map.scale_name, Time.get_ticks_msec() - t0, roads.roads.size(), ", SYNTHETIC data" if map.synthetic else ""])
	_environment()
	terrain = OWTerrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.setup(map, roads, cfg)
	water = OWWater.new()
	water.name = "Water"
	add_child(water)
	water.setup(map)
	places = Node3D.new()
	places.name = "Places"
	add_child(places)
	_town_names()
	# Where the drive starts.
	var start := _start_transform()
	origin = Vector2(snappedf(start.origin.x, SHIFT_STEP), snappedf(start.origin.z, SHIFT_STEP))
	_apply_origin_to_world()
	_spawn = Transform3D(start.basis, start.origin - Vector3(origin.x, 0, origin.y))
	terrain.set_focus(Vector2(start.origin.x, start.origin.z))
	water.set_focus(Vector2(start.origin.x, start.origin.z))
	# The car, camera and HUD, as on a track.
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.name = "Car"
	car.kill_height = minf(map.height_at(start.origin.x, start.origin.z), 0.0) - 300.0
	car.transform = _spawn
	add_child(car)
	car.set_physics_process(false)
	car.visible = false
	camera = (load("res://scripts/chase_camera.gd") as Script).new() as Camera3D
	camera.name = "ChaseCamera"
	camera.set("target", car)
	camera.far = cfg.view * 1.25
	add_child(camera)
	hud = (load("res://scenes/hud.tscn") as PackedScene).instantiate()
	hud.set("car", car)
	add_child(hud)
	_make_labels()
	if ResourceLoader.exists("res://scripts/openworld/ow_tunnel.gd"):
		var tunnel = load("res://scripts/openworld/ow_tunnel.gd").new()
		tunnel.name = "Tunnel"
		places.add_child(tunnel)
		tunnel.call("setup", self)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("race")


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.32, 0.52, 0.86)
	ps.sky_horizon_color = Color(0.72, 0.8, 0.9)
	ps.ground_horizon_color = Color(0.72, 0.8, 0.9)
	ps.ground_bottom_color = Color(0.3, 0.33, 0.3)
	sky.sky_material = ps
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.72, 0.8, 0.9)
	e.fog_depth_begin = cfg.view * 0.45
	e.fog_depth_end = cfg.view * 0.95
	e.fog_depth_curve = 1.0
	e.fog_sky_affect = 0.0
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)


## Start on START_ROAD near START_TOWN, facing START_TOWARD.
func _start_transform() -> Transform3D:
	var from := map.town_at(START_TOWN)
	var to := map.town_at(START_TOWARD)
	if from == Vector2.INF:
		from = Vector2.ZERO
	if to == Vector2.INF:
		to = from + Vector2(0, -100)
	var best: Array = []
	var bd := INF
	for ri in roads.roads.size():
		var r: Dictionary = roads.roads[ri]
		if not str(r.n).begins_with(START_ROAD):
			continue
		var pts: PackedVector3Array = r.pts
		for i in range(0, pts.size() - 1):
			var d := Vector2(pts[i].x, pts[i].z).distance_to(from)
			if d < bd:
				bd = d
				best = [ri, i]
	if best.is_empty():
		var y := map.height_at(from.x, from.y) + 2.0
		return Transform3D(Basis.looking_at(Vector3(to.x - from.x, 0, to.y - from.y).normalized(), Vector3.UP), Vector3(from.x, y, from.y))
	var pts2: PackedVector3Array = roads.roads[best[0]].pts
	var i0: int = best[1]
	var p := pts2[i0]
	var q := pts2[mini(i0 + 1, pts2.size() - 1)]
	var dir := Vector3(q.x - p.x, 0, q.z - p.z).normalized()
	var sgn := 1
	if dir.dot(Vector3(to.x - p.x, 0, to.y - p.z)) < 0.0:
		dir = -dir
		sgn = -1
	start_road = [best[0], i0, sgn]
	return Transform3D(Basis.looking_at(dir, Vector3.UP), p + Vector3(0, 0.7, 0))


func _town_names() -> void:
	for t in map.towns:
		var c: Vector2 = (t.c as Vector2) * map.h
		var l := Label3D.new()
		l.name = "Name_" + str(t.n).replace(" ", "_")
		l.text = str(t.n).to_upper()
		l.font_size = 256
		l.pixel_size = {"full": 0.12, "story": 0.08}.get(map.scale_name, 0.05)
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.outline_size = 48
		l.modulate = Color(1, 0.85, 0.3)
		l.no_depth_test = false
		l.position = Vector3(c.x, map.height_at(c.x, c.y) + ({"full": 80.0, "story": 60.0}.get(map.scale_name, 30.0) as float), c.y)
		l.visibility_range_end = cfg.view * 1.1
		places.add_child(l)


func _make_labels() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_timer_label = Label.new()
	_timer_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_timer_label.position.y = 18
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 30)
	_timer_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_timer_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_timer_label)
	_status_label = Label.new()
	_status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 36)
	_status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_status_label.add_theme_constant_override("outline_size", 10)
	_status_label.text = "Building the map round you..."
	layer.add_child(_status_label)
	var scale_label := Label.new()
	scale_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	scale_label.position = Vector2(16, -40)
	scale_label.add_theme_font_size_override("font_size", 16)
	scale_label.text = "OPEN WORLD TEST · %s%s" % [OWMap.SCALES[map.scale_name].label, " · SYNTHETIC DATA" if map.synthetic else ""]
	layer.add_child(scale_label)


## Status text in the middle of the screen ("" hides it). The tunnel uses it.
func status(text: String) -> void:
	_status_label.text = text


## The car's position on the map (absolute game units).
func car_map_position() -> Vector3:
	return car.global_position + Vector3(origin.x, 0, origin.y)


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if not ready_to_drive:
		var s := Vector2(_spawn.origin.x + origin.x, _spawn.origin.z + origin.y)
		if terrain.solid_at(s):
			ready_to_drive = true
			car.visible = true
			car.set_physics_process(true)
			car.warp_to(_spawn)
			camera.call("snap_to_target")
			status("")
		return
	_clock += delta
	var p := car_map_position()
	terrain.set_focus(Vector2(p.x, p.z))
	water.set_focus(Vector2(p.x, p.z))
	water.set_underground(p.y < map.height_at(p.x, p.z) - 4.0)
	var local := car.global_position
	if absf(local.x) > SHIFT_AT or absf(local.z) > SHIFT_AT:
		shift(Vector2(snappedf(local.x, SHIFT_STEP), snappedf(local.z, SHIFT_STEP)))
	# A fresh respawn point every second on the ground, upright and moving.
	_save_t -= delta
	if _save_t <= 0.0 and car.is_on_floor() and car.global_basis.y.y > 0.85 and car.velocity.length() > 3.0:
		_save_t = 1.0
		car.set_respawn_point(Transform3D(Basis.looking_at(Vector3(car.velocity.x, 0, car.velocity.z).normalized(), Vector3.UP), car.global_position + Vector3.UP * 0.4))
	_update_drive(Vector2(p.x, p.z))


## Moves everything back by `d` (game units) so the car stays near the
## origin. The world keeps its true map position in `origin`.
func shift(d: Vector2) -> void:
	if d == Vector2.ZERO:
		return
	origin += d
	shifts += 1
	_apply_origin_to_world()
	var d3 := Vector3(d.x, 0, d.y)
	car.global_position -= d3
	var rp := car.respawn_point()
	rp.origin -= d3
	car.set_respawn_point(rp)
	car.reset_physics_interpolation()
	camera.global_position -= d3
	camera.set("_pos", (camera.get("_pos") as Vector3) - d3)
	camera.reset_physics_interpolation()


## Puts the car somewhere else on the map (`at` in map units): the world
## shifts there, and the car waits until the ground under it is built.
func teleport(at: Transform3D) -> void:
	var snap := Vector2(snappedf(at.origin.x, SHIFT_STEP), snappedf(at.origin.z, SHIFT_STEP))
	shift(snap - origin)
	_spawn = Transform3D(at.basis, at.origin - Vector3(origin.x, 0, origin.y))
	terrain.set_focus(Vector2(at.origin.x, at.origin.z))
	water.set_focus(Vector2(at.origin.x, at.origin.z))
	ready_to_drive = false
	car.set_physics_process(false)
	car.visible = false
	_town = ""
	_left_town = ""
	status("Building the map round you...")


func _apply_origin_to_world() -> void:
	var o := Vector3(-origin.x, 0, -origin.y)
	for n in [terrain, water, places]:
		if n:
			n.position = o


# ------------------------------------------------------------ drive timer

func _update_drive(p: Vector2) -> void:
	var here := ""
	for t in map.towns:
		var c: Vector2 = (t.c as Vector2) * map.h
		if c.distance_to(p) < town_radius():
			here = t.n
			break
	if here != _town:
		if _town != "" and here == "":
			_left_town = _town
			_left_at = _clock
		elif here != "" and _left_town != "" and here != _left_town:
			var secs := _clock - _left_at
			drives.append([_left_town, here, secs])
			print("OW DRIVE %s -> %s: %s (%s scale)" % [_left_town, here, clock_text(secs), map.scale_name])
		_town = here
	if _town != "":
		_timer_label.text = _town.to_upper()
		if drives.size() > 0 and _clock - _left_at - float(drives[-1][2]) < 6.0 and drives[-1][1] == _town:
			_timer_label.text = "%s → %s  %s" % [drives[-1][0], drives[-1][1], clock_text(drives[-1][2])]
	elif _left_town != "":
		_timer_label.text = "%s →  %s" % [_left_town, clock_text(_clock - _left_at)]
	else:
		_timer_label.text = ""


## How close to a town's centre counts as "in" it (game units).
func town_radius() -> float:
	return maxf(1500.0 * map.h, 90.0)


static func clock_text(secs: float) -> String:
	return "%d:%02d" % [int(secs) / 60, int(secs) % 60]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
