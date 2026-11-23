class_name RhythmVenue
extends RefCounted
## (Nov 22, Rauel: design/nov22-lounge-stages.md) A Music Lounge stage: the
## place built around the band. The band always stands where RhythmStage3D
## puts it (floor at FLOOR_Y, slots around z -3.3 to -5, the audience side at
## +z), so the show's cameras, beams and backlights fit every stage. A stage
## builds its world in build(), moves it in update(), and tells the show
## (RhythmShow3D) what to use with the fields below.

## The six stages, in the stage-select order (Q1/Q31).
const LIST := [
	{"id": "summers_brew", "name": "Summers Brew", "script": "res://scripts/rhythm/venues/summers_brew.gd"},
	{"id": "hubbard_park", "name": "Hubbard Park", "script": "res://scripts/rhythm/venues/hubbard_park.gd"},
	{"id": "i91_convoy", "name": "I-91 Convoy", "script": "res://scripts/rhythm/venues/i91_convoy.gd"},
	{"id": "orangeside_cc", "name": "Orangeside Community College", "script": "res://scripts/rhythm/venues/orangeside_cc.gd"},
	{"id": "above_earth", "name": "Above the Earth", "script": "res://scripts/rhythm/venues/above_earth.gd"},
	{"id": "under_sea", "name": "Under the Sea", "script": "res://scripts/rhythm/venues/under_sea.gd"},
]
const DEFAULT := "summers_brew"
const SAVE := "user://rhythm.cfg"   # (section "stage": per save, Q32)

var st: Node3D                       # the RhythmStage3D
## The crowd (the cafe's boxy people): where they stand watching, and where
## wanderers walk between. Empty: no crowd.
var crowd_watch: Array = []
var crowd_spots: Array = []
var walkers := 0
var cheers := true                   # crowd sounds (murmur and cheers)
var ambience := ""                   # a looping sound under the song
var ambience_db := -18.0
var video_wall := false
var strips := true                   # the chasing lights on the stage's front edge
var truss := true                    # the beams' bar
var beam_spots: Array = []           # empty: the cafe's six, over the stage front
var back_spots: Array = []           # empty: the cafe's three
var haze := 0.012                    # volumetric fog density (0: none)
var spot_height := 3.5               # the four front spots' height
var spot_z := -1.6                   # and how far forward
## Band slots (empty: RhythmStage3D.SLOT).
var slots := {}
## Where the stage picker's picture is taken from: [camera, looking at]
## (tools/rhythm/render_stage_cards.gd).
var card_cam := [Vector3(0.0, 2.1, 2.4), Vector3(0.0, 1.0, -4.2)]


static func find(id: String) -> Dictionary:
	for v in LIST:
		if str(v.id) == id:
			return v
	return LIST[0]


static func make(id: String) -> RhythmVenue:
	var v: Dictionary = find(id)
	if not ResourceLoader.exists(str(v.script)):
		v = LIST[0]
	return (load(str(v.script)) as GDScript).new()


## The stage picked last on this save (Q32).
static func last_pick() -> String:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK:
		return DEFAULT
	return str(c.get_value("stage", "last", DEFAULT))


static func remember(id: String) -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value("stage", "last", id)
	c.save(SAVE)


func build(_stage: Node3D) -> void:
	pass


## Each frame: `beat` 0-1 through the beat, `mood` 0-1, `hype` 0-1 (cheers),
## `playing` once the song is under way.
func update(_delta: float, _beat: float, _mood: float, _hype: float, _playing: bool) -> void:
	pass


## The show's camera: return keys to change in a shot of `kind` ("sweep",
## "track", "high", "behind", "group_in", "pull_out", "solo", ...): from, to,
## at_from, at_to, fov. Empty: the shot as it is.
func shot(_kind: String, _s: Dictionary) -> Dictionary:
	return {}


# ------------------------------------------------------------ helpers
func box(size: Vector3, at: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	return st.call("_box", size, at, mat, rot_y)


func cyl(r: float, h: float, at: Vector3, mat: Material, r_top := -1.0) -> MeshInstance3D:
	return st.call("_cyl", r, h, at, mat, r_top)


func mat(key: String, c: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	return st.call("_mat", key, c, rough, metal, glow)


func mesh(m: Mesh, at: Vector3, material: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = at
	(parent if parent else st).add_child(mi)
	return mi


func sphere(r: float, at: Vector3, material: Material, parent: Node = null) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return mesh(s, at, material, parent)


## The open-air sky (Nov 22): a procedural sky with these colours, the
## ambient light from it.
func sky_environment(top: Color, horizon: Color, ground: Color, ambient: Color, energy: float) -> Environment:
	var e := environment(Color.BLACK, ambient, energy)
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = top
	sm.sky_horizon_color = horizon
	sm.ground_horizon_color = horizon.darkened(0.3)
	sm.ground_bottom_color = ground
	sm.sun_angle_max = 8.0
	sm.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	return e


## A mesh made in code with its colours in the vertices, lit.
func vc_mat(key: String, rough := 0.85) -> StandardMaterial3D:
	var m := mat(key, Color.WHITE, rough)
	m.vertex_color_use_as_albedo = true
	return m


## A shader material (cached per key on the stage).
func shader_mat(key: String, path: String, params := {}) -> ShaderMaterial:
	var cache: Dictionary = st.get("_mats")
	if cache.has(key):
		return cache[key]
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	cache[key] = m
	return m


func environment(bg: Color, ambient: Color, energy: float) -> Environment:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = energy
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	env.environment = e
	st.add_child(env)
	return e
