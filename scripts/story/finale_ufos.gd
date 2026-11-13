extends Node3D
## (Nov 12, Rauel) Over El Viento Estate at the end of the Finale: flying
## saucers circling the house, their rim lights chasing round and flashing in
## celebration colours (the look of Captain Kidd's saucer, scripts/ufo.gd,
## without its tractor beam: these only celebrate). Asleep while the camera
## is far away.

@export var count := 6
@export var radius := Vector2(70.0, 160.0)
@export var height := Vector2(45.0, 95.0)
@export var awake_range := 1400.0

const COLORS := [Color(1.0, 0.15, 0.1), Color(0.15, 0.45, 1.0), Color(1.0, 0.8, 0.1), Color(0.2, 1.0, 0.35),
	Color(1.0, 0.25, 0.9), Color(1.0, 0.5, 0.05), Color(0.8, 0.9, 1.0)]

var _ufos: Array = []      # [node, radius, height, speed, phase, lamps (materials), light, hue offset]
var _t := 0.0
var _check := 0.0
var _awake := true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	for i in count:
		_ufos.append(_make(i))


func _make(i: int) -> Array:
	var n := Node3D.new()
	n.name = "Saucer%d" % i
	add_child(n)
	var made := build(n)
	var lamps: Array = made[0]
	var light: OmniLight3D = made[1]
	n.scale = Vector3.ONE * _rng.randf_range(1.3, 2.0)
	if i < 2:
		var hum := AudioStreamPlayer3D.new()
		hum.bus = "SFX"
		hum.volume_db = -4.0
		hum.unit_size = 45.0
		hum.max_distance = 500.0
		if ResourceLoader.exists("res://assets/sfx/ufo_hum_loop.wav"):
			hum.stream = load("res://assets/sfx/ufo_hum_loop.wav")
			hum.autoplay = true
		n.add_child(hum)
	var r := _rng.randf_range(radius.x, radius.y)
	var sp := _rng.randf_range(10.0, 20.0) / r * (1.0 if i % 2 == 0 else -1.0)
	return [n, r, _rng.randf_range(height.x, height.y), sp, _rng.randf() * TAU, lamps, light, _rng.randf()]


## A saucer's parts built under `n`: returns [its rim lamps' materials, the
## light under it]. (Also used by the meteor's saucers, finale_meteor.gd.)
static func build(n: Node3D) -> Array:
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.62, 0.66, 0.72)
	hull.metallic = 0.8
	hull.roughness = 0.25
	var disc := SphereMesh.new()
	disc.radius = 7.5
	disc.height = 3.4
	_part(n, disc, hull, Transform3D.IDENTITY)
	var dome := SphereMesh.new()
	dome.radius = 3.0
	dome.height = 3.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.4, 1.0, 0.6, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.3, 1.0, 0.5)
	glass.emission_energy_multiplier = 1.5
	_part(n, dome, glass, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)))
	var lamps: Array = []
	var lamp := SphereMesh.new()
	lamp.radius = 0.55
	lamp.height = 1.1
	for k in 12:
		var ang := TAU * k / 12.0
		var lm := StandardMaterial3D.new()
		lm.emission_enabled = true
		lm.emission_energy_multiplier = 5.0
		lamps.append(lm)
		_part(n, lamp, lm, Transform3D(Basis.IDENTITY, Vector3(cos(ang) * 6.6, -0.3, sin(ang) * 6.6)))
	var light := OmniLight3D.new()
	light.light_energy = 3.0
	light.omni_range = 40.0
	light.position = Vector3(0, -3.0, 0)
	light.shadow_enabled = false
	n.add_child(light)
	return [lamps, light]


## The rim lamps' colours at time `t` (chasing round; all flashing white
## together while `flash`).
static func blink(lamps: Array, light: OmniLight3D, t: float, offset: float, flash: bool) -> void:
	var step := int(t * 10.0)
	for k in lamps.size():
		var c: Color = COLORS[(k + step + int(offset * 7.0)) % COLORS.size()]
		if flash:
			c = Color(1.0, 1.0, 1.0) if step % 2 == 0 else c
		var on := flash or (k + step) % 3 != 0
		(lamps[k] as StandardMaterial3D).albedo_color = c
		(lamps[k] as StandardMaterial3D).emission = c if on else c * 0.1
	light.light_color = COLORS[(step / 3 + int(offset * 7.0)) % COLORS.size()]


static func _part(parent: Node3D, mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var cam := get_viewport().get_camera_3d()
		var awake := cam != null and cam.global_position.distance_to(global_position) < awake_range
		if awake != _awake:
			_awake = awake
			visible = awake
	if not _awake:
		return
	_t += delta
	for u: Array in _ufos:
		var n := u[0] as Node3D
		var a := float(u[4]) + _t * float(u[3])
		n.position = Vector3(cos(a) * float(u[1]), float(u[2]) + sin(_t * 0.8 + float(u[4])) * 4.0, sin(a) * float(u[1]))
		n.rotation = Vector3(0.0, _t * 1.4, sin(_t * 1.1 + float(u[4])) * 0.12)
		# The rim lights chase round in colours and flash together now and
		# then; the light under it changes colour with them.
		blink(u[5], u[6] as OmniLight3D, _t, float(u[7]), fmod(_t + float(u[7]) * 3.0, 3.0) < 0.35)
