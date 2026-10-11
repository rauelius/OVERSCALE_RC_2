class_name GarageBackdrop
extends SubViewportContainer
## The 3D scene behind the menus: a car on a turntable in a garage (the
## abandoned-garage HDRI from Poly Haven, CC0), lit by it. show_car() swaps
## the car; `framing` moves the camera (the main menu wants the car big and
## right of centre, the garage wants it centred).

var spin_speed := 0.12
var _hold := 0.0
var _vp: SubViewport
var _spin: Node3D
var _car: Node3D
var _cam: Camera3D
var _paint_mat: Material
var _rig: RCRig
var _shown := ""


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
	_spin = Node3D.new()
	_vp.add_child(_spin)
	_cam = Camera3D.new()
	_cam.fov = 30
	_vp.add_child(_cam)
	_cam.current = true
	frame("menu")


## Camera placement: "menu" (big, right of centre), "garage" (centred),
## "side" (smaller, for screens with lots of UI).
func frame(kind: String) -> void:
	match kind:
		"garage":
			_cam.fov = 30
			_cam.look_at_from_position(Vector3(0.3, 0.62, -3.35), Vector3(0.22, 0.26, 0))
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


func _process(delta: float) -> void:
	if _hold > 0.0:
		_hold -= delta   # (turned by hand: the slow spin waits)
		return
	_spin.rotate_y(spin_speed * delta)


## Turn the car by hand (the garage's right stick); the auto-spin pauses.
func turn(angle: float) -> void:
	_spin.rotate_y(angle)
	_hold = 2.5
