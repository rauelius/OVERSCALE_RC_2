class_name SkyCycle
extends Node
## Time of day lap by lap on a track with a photo sky (Elm City Spiral:
## morning, afternoon, night). Each lap has its own panorama, sun, sky
## light and haze. The change happens out of sight: when a player drives
## into `switch_area` (somewhere underground, inside a DarkZone) near the
## end of a lap, the next lap's sky goes in at once, so they come back up
## into a different time of day. If nobody passes through it (they skipped
## it somehow), the new lap's sky goes in when the lap starts.
## (Lap 1's entry should match the track's own environment.)

## One entry per lap: {"sky" (exr name in assets/skies), "exposure",
## "sky_rot" (radians), "sun_rot" (degrees), "sun_color", "sun_energy",
## "ambient", "fog", "haze", "night" (bool: shows the "night_only" group),
## and for photos with ground in them "clip", "band", "ground" (see
## shaders/sky_clip.gdshader)}.
@export var laps: Array[Dictionary] = []
## Where the switch happens (an Area3D, usually underground).
@export var switch_area: NodePath

var _env: Environment
var _pano: ShaderMaterial
var _sun: DirectionalLight3D
var _shown := 1
var _advanced := 1
var _start := {}


func _ready() -> void:
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		if _env.sky:
			_pano = _env.sky.sky_material as ShaderMaterial
	_sun = root.find_child("Sun", true, false) as DirectionalLight3D
	var a := get_node_or_null(switch_area) as Area3D
	if a:
		a.collision_layer = 0
		a.collision_mask = 1
		a.body_entered.connect(_on_switch)
	# (For looking at it: SKY_LAP=2 starts on lap 2's sky.)
	if OS.has_environment("SKY_LAP"):
		_advanced = int(OS.get_environment("SKY_LAP"))
	if not laps.is_empty():
		_start = laps[0]
		_set_night(bool(laps[0].get("night", false)))


func _exit_tree() -> void:
	# The environment is the track scene's (shared if the race restarts).
	if not _start.is_empty() and _env:
		_apply(_start)


func _on_switch(b: Node) -> void:
	if not (b is RCCar) or (b as RCCar).bot:
		return
	var rm := get_tree().get_first_node_in_group("race_manager")
	if rm == null or int(rm.get("state")) != 1:   # RACING
		return
	_advanced = maxi(_advanced, Weapons.race_lap(get_tree()) + 1)


func _process(_delta: float) -> void:
	if laps.is_empty() or _env == null:
		return
	var want := clampi(maxi(Weapons.race_lap(get_tree()), _advanced), 1, laps.size())
	if want != _shown:
		_shown = want
		_apply(laps[want - 1])


func _apply(e: Dictionary) -> void:
	if _pano and e.has("sky"):
		_pano.set_shader_parameter("source_panorama", load("res://assets/skies/%s.exr" % e.sky))
		_pano.set_shader_parameter("exposure", float(e.get("exposure", 1.0)))
		_pano.set_shader_parameter("clip_deg", float(e.get("clip", -90.0)))
		if e.has("band"):
			_pano.set_shader_parameter("band", e.band)
		if e.has("ground"):
			_pano.set_shader_parameter("ground_color", e.ground)
	_env.sky_rotation = Vector3(0, float(e.get("sky_rot", 0.0)), 0)
	_env.fog_light_color = e.get("fog", _env.fog_light_color)
	_env.fog_density = float(e.get("haze", _env.fog_density))
	var amb := float(e.get("ambient", 0.6))
	var sun_e := float(e.get("sun_energy", 1.0))
	if _sun:
		_sun.rotation_degrees = e.get("sun_rot", _sun.rotation_degrees)
		_sun.light_color = e.get("sun_color", _sun.light_color)
	# A dark zone we're in is holding the light down: tell it what to come
	# back up to instead of setting it here.
	var held := false
	for z in get_tree().get_nodes_in_group("dark_zones"):
		if z.call("rebase", amb, sun_e):
			held = true
	if not held:
		_env.ambient_light_energy = amb
		if _sun:
			_sun.light_energy = sun_e
	_set_night(bool(e.get("night", false)))


func _set_night(on: bool) -> void:
	for n in get_tree().get_nodes_in_group("night_only"):
		(n as Node3D).visible = on
	for n in get_tree().get_nodes_in_group("day_only"):
		(n as Node3D).visible = not on
