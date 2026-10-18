class_name GarageBackdrop
extends SubViewportContainer
## The 3D scene behind the menus: a car on a turntable in a garage (the
## abandoned-garage HDRI from Poly Haven, CC0), lit by it. show_car() swaps
## the car; `framing` moves the camera (the main menu wants the car big and
## right of centre, the garage wants it centred). In the garage the car's
## driver stands beside it (show_driver(), GarageDriver; Oct 13).

var spin_speed := 0.12
var _hold := 0.0
var _vp: SubViewport
var _spin: Node3D
var _car: Node3D
var _cam: Camera3D
var _paint_mat: Material
var _rig: RCRig
var _shown := ""
var _driver: GarageDriver
var _driver_id := ""
var _loading := ""                ## a driver model loading in the background
var _platform: Array[Node3D] = []  ## the floor disc and its ring
## How tall a driver stands next to the 1.25 m car. The cars are built at
## about 4.6 m, so true to life would be 0.48 m; but the RC tyres lift every
## car well above the real thing, and at 0.48 the driver only reached its
## beltline, so they stand taller: 0.6, then 0.8 (Oct 13, Rauel: Amelia
## "looks too small"; every driver shares this height).
const DRIVER_HEIGHT := 0.8


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/ui/garage_hdri.exr")
	pano.energy_multiplier = 0.9
	sky.sky_material = pano
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.sky_rotation = Vector3(0, deg_to_rad(200), 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.background_energy_multiplier = 0.65   # the garage is a backdrop: keep it dim
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.glow_enabled = true
	e.glow_intensity = 0.4
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 30, 0)
	key.light_energy = 1.2
	key.light_color = Color(1.0, 0.92, 0.82)
	key.shadow_enabled = true
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.4, 1.2, 1.6)
	rim.light_color = Color(1.0, 0.55, 0.2)
	rim.light_energy = 1.6
	rim.omni_range = 4.0
	_vp.add_child(rim)
	# A wet-looking dark floor under the car.
	var floor := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.05
	disc.bottom_radius = 1.05
	disc.height = 0.02
	disc.radial_segments = 64
	floor.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.06, 0.06, 0.07)
	fm.metallic = 0.4
	fm.roughness = 0.18
	floor.material_override = fm
	floor.position.y = -0.011
	_vp.add_child(floor)
	_platform.append(floor)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.03
	tor.outer_radius = 1.06
	ring.mesh = tor
	var rm := StandardMaterial3D.new()
	rm.albedo_color = PRUI.ORANGE
	rm.emission_enabled = true
	rm.emission = PRUI.ORANGE
	rm.emission_energy_multiplier = 0.9
	ring.material_override = rm
	ring.scale = Vector3(1, 0.3, 1)
	_vp.add_child(ring)
	_platform.append(ring)
	_spin = Node3D.new()
	_vp.add_child(_spin)
	# A soft light from the front left for the garage's driver (their faces
	# read too dark in the garage light alone).
	var fill := OmniLight3D.new()
	fill.name = "DriverFill"
	fill.position = Vector3(1.9, 1.1, -1.4)
	fill.light_color = Color(1.0, 0.95, 0.88)
	fill.light_energy = 0.9
	fill.omni_range = 3.2
	fill.shadow_enabled = false
	_vp.add_child(fill)
	_cam = Camera3D.new()
	_cam.fov = 30
	_vp.add_child(_cam)
	_cam.current = true
	frame("menu")


## Camera placement: "menu" (big, right of centre), "garage" (centred),
## "side" (smaller, for screens with lots of UI).
func frame(kind: String) -> void:
	# The garage's platform is bigger, so the driver beside the car stands on
	# it (Oct 13, Rauel).
	var k := 1.25 if kind == "garage" else 1.0
	for n in _platform:
		n.scale.x = k   # (y stays: the ring is flattened)
		n.scale.z = k
	match kind:
		"garage":
			# (Further back since Oct 13: the turning car and its driver, who
			# stands at the turntable's edge to its left on screen, both fit
			# between the title, the cards along the bottom and the panels on
			# the right.)
			_cam.fov = 26
			_cam.look_at_from_position(Vector3(0.9, 0.9, -5.4), Vector3(0.2, 0.1, 0))
		"card":
			# (Driver select's car panel, Oct 18: wide and short, the car
			# in the middle, close; framed for the tall monster trucks too.)
			_cam.fov = 24
			_cam.look_at_from_position(Vector3(1.35, 0.8, -2.5), Vector3(0.0, 0.42, 0))
		"side":
			_cam.fov = 32
			_cam.look_at_from_position(Vector3(-0.9, 0.7, -2.6), Vector3(-0.55, 0.2, 0))
		_:
			_cam.fov = 30
			_cam.look_at_from_position(Vector3(0.95, 0.5, -3.1), Vector3(0.62, 0.3, 0))


func show_car(index: int, paint := Color(0, 0, 0, 0)) -> void:
	var c: Dictionary = Garage.CARS[posmod(index, Garage.CARS.size())]
	if c.id == _shown and _car:
		set_paint(paint if paint.a > 0.0 else c.paint)
		return
	_shown = c.id
	if _car:
		_car.queue_free()
	_car = (load(c.model) as PackedScene).instantiate() as Node3D
	_rig = RCRig.attach(_car, c.get("class", "medium"), paint if paint.a > 0.0 else c.paint)
	_paint_mat = RCCar.make_paintable(_car, paint if paint.a > 0.0 else c.paint)
	# Fit the car to about 1.25 m long, sitting on the floor.
	var box := RCRig.bounds(_car)
	var k := 1.25 / maxf(maxf(box.size.x, box.size.z), 0.001)
	_car.scale = Vector3.ONE * k
	_car.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	_spin.add_child(_car)


func set_paint(c: Color) -> void:
	RCCar.tint(_paint_mat, c)
	if _rig:
		_rig.set_paint(c)


## The driver of the car on show, beside it ("" = nobody). Loads in the
## background; the old driver stays until the new one's ready.
func show_driver(id: String) -> void:
	if id == _driver_id and (_driver != null or _loading == id):
		return
	_driver_id = id
	if id == "":
		_clear_driver()
		return
	var path := "res://assets/models/characters/%s.glb" % id
	if not ResourceLoader.exists(path):
		_clear_driver()
		return
	_loading = id
	ResourceLoader.load_threaded_request(path)


func _clear_driver() -> void:
	if _driver:
		_driver.queue_free()
	_driver = null


func _poll_driver() -> void:
	if _loading == "":
		return
	var path := "res://assets/models/characters/%s.glb" % _loading
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var id := _loading
	_loading = ""
	if st != ResourceLoader.THREAD_LOAD_LOADED:
		return
	var ps := ResourceLoader.load_threaded_get(path) as PackedScene
	if id != _driver_id or ps == null:
		return   # (moved on to another car meanwhile)
	_clear_driver()
	_driver = GarageDriver.new()
	_vp.add_child(_driver)
	_driver.setup(id, ps, DRIVER_HEIGHT)


func _process(delta: float) -> void:
	_poll_driver()
	if _hold > 0.0:
		_hold -= delta   # (turned by hand: the slow spin waits)
		return
	_spin.rotate_y(spin_speed * delta)


## Turn the car by hand (the garage's right stick); the auto-spin pauses.
func turn(angle: float) -> void:
	_spin.rotate_y(angle)
	_hold = 2.5
