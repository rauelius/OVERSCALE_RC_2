class_name Ufo
extends Node3D
## Captain Kidd's long straight gets a visitor. On lap 2 a flying saucer
## drops out of the sky and hangs over the straight, humming. On lap 3 it
## switches on its tractor beam and chases cars down the straight. Caught in
## the beam (Oct 8: a narrower beam, but it grabs at once), you're lifted off
## the road toward the saucer; only shaking left and right breaks free
## (RCCar.beam_hold); hang on too long and it takes you (and you're put back
## at the last checkpoint).

## The straight it patrols (world points, ground level).
@export var a := Vector3.ZERO
@export var b := Vector3.ZERO
@export var height := 20.0
@export var arrive_lap := 2
@export var beam_lap := 3
## How fast it chases (cars are held to `held_speed` in the beam; boosting
## beats both).
@export var chase_speed := 30.0
@export var beam_radius := 4.2
## Seconds in the beam before you're taken.
@export var abduct_time := 3.0

var _arrive_t := -1.0
var _hover := Vector3.ZERO
var _from := Vector3.ZERO
var _saucer: Node3D
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _beam_snd: AudioStreamPlayer3D
var _meter := {}          # car -> msec it can be caught again
var _caught := {}         # cars in the beam now
var _taking: RCCar
var _take_t := 0.0
var _take_from := Vector3.ZERO
var _t := 0.0
# Lap 3 (Oct 11, Rauel): first a low pass over the pirate ship, then the
# chase. -1 = not started, -2 = done or no ship.
var _flyover := -1.0
var _fly_path: Array[Vector3] = []


func _ready() -> void:
	_saucer = Node3D.new()
	add_child(_saucer)
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.62, 0.66, 0.72)
	hull.metallic = 0.8
	hull.roughness = 0.25
	var disc := SphereMesh.new()
	disc.radius = 7.5
	disc.height = 3.4
	_part(disc, hull, Transform3D.IDENTITY)
	var dome := SphereMesh.new()
	dome.radius = 3.0
	dome.height = 3.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.4, 1.0, 0.6, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.3, 1.0, 0.5)
	glass.emission_energy_multiplier = 1.5
	_part(dome, glass, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)))
	for i in 12:
		var ang := TAU * i / 12.0
		var lamp := SphereMesh.new()
		lamp.radius = 0.45
		lamp.height = 0.9
		var lm := StandardMaterial3D.new()
		var col := Color.from_hsv(float(i) / 12.0, 0.8, 1.0)
		lm.albedo_color = col
		lm.emission_enabled = true
		lm.emission = col
		lm.emission_energy_multiplier = 4.0
		_part(lamp, lm, Transform3D(Basis.IDENTITY, Vector3(cos(ang) * 6.6, -0.3, sin(ang) * 6.6)))
	var under := OmniLight3D.new()
	under.light_color = Color(0.5, 1.0, 0.6)
	under.light_energy = 2.0
	under.omni_range = 26.0
	under.position = Vector3(0, -2.0, 0)
	_saucer.add_child(under)
	# The beam: a pale green cone down to the ground.
	var cone := CylinderMesh.new()
	cone.top_radius = 1.2
	cone.bottom_radius = beam_radius
	cone.height = height
	cone.cap_top = false
	cone.cap_bottom = false
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_color = Color(0.5, 1.0, 0.6, 0.22)
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam = MeshInstance3D.new()
	_beam.mesh = cone
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(0, -height * 0.5, 0)
	_beam.visible = false
	add_child(_beam)
	_hum = _sound("ufo_hum_loop", 0.0, 40.0)
	_beam_snd = _sound("ufo_beam_loop", -2.0, 22.0)
	visible = false
	_hover = a + Vector3.UP * height


func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	_saucer.add_child(mi)


func _sound(nm: String, db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.volume_db = db
	p.unit_size = unit
	var path := "res://assets/sfx/%s.wav" % nm
	if ResourceLoader.exists(path):
		p.stream = load(path)
	add_child(p)
	return p


func _physics_process(delta: float) -> void:
	_t += delta
	var lap := Weapons.race_lap(get_tree())
	if lap < arrive_lap:
		return
	if _arrive_t < 0.0:
		# Drop in out of the sky, far off, and swing over the straight.
		_arrive_t = 0.0
		_from = a + (a - b).normalized() * 260.0 + Vector3.UP * 160.0
		global_position = _from
		visible = true
		_hum.play()
	if _arrive_t < 6.0:
		_arrive_t += delta
		var k := smoothstep(0.0, 1.0, _arrive_t / 6.0)
		global_position = _from.lerp(_hover, k)
		_spin(delta)
		return
	_spin(delta)
	if _taking:
		_play_take(delta)
		return
	if lap >= beam_lap and _flyover > -2.0:
		_fly_over_ship(delta)
		return
	var beaming := lap >= beam_lap
	var target := _target()
	var want := _hover
	if target:
		want = _on_straight(target.global_position) + Vector3.UP * height
	var spd := chase_speed if beaming else 5.0
	var flat := Vector3(want.x - global_position.x, 0.0, want.z - global_position.z)
	var step := flat.limit_length(spd * delta)
	global_position += step
	global_position.y = lerpf(global_position.y, want.y + sin(_t * 1.3) * 0.8, 1.0 - exp(-2.0 * delta))
	_hover = global_position
	_beam.visible = beaming and target != null
	if _beam.visible and not _beam_snd.playing:
		_beam_snd.play()
	elif not _beam.visible and _beam_snd.playing:
		_beam_snd.stop()
	if not _beam.visible:
		return
	_beam_mat.albedo_color.a = 0.1 + 0.05 * sin(_t * 9.0)
	var now := Time.get_ticks_msec()
	for c: RCCar in _caught.keys():
		if is_instance_valid(c) and c.in_beam():
			c.beam_point = global_position + Vector3.DOWN * 2.6
	for node in get_tree().get_nodes_in_group("cars"):
		var c := node as RCCar
		if c == null or not c.controls_enabled or c.held_left > 0.0 or c.in_beam() or _caught.has(c):
			continue
		if int(_meter.get(c, 0)) > now:
			continue   # (just broke free)
		var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
		if d < beam_radius and c.global_position.y < global_position.y and not c.is_sus():
			_caught[c] = true
			c.beam_hold(abduct_time, global_position + Vector3.DOWN * 2.6, "ufo")
			c.beam_ended.connect(_on_beam_ended.bind(c), CONNECT_ONE_SHOT)
			Weapons.play_at(get_parent(), c.global_position, "zap", -4.0)


func _on_beam_ended(escaped: bool, c: RCCar) -> void:
	_caught.erase(c)
	if not is_instance_valid(c):
		return
	if escaped:
		_meter[c] = Time.get_ticks_msec() + 2500   # a moment to get clear
	elif _taking == null:
		_start_take(c)
	else:
		c.respawn()


## Who it's after: you if you're on the straight, else whoever is.
func _target() -> RCCar:
	var best: RCCar = null
	var bd := INF
	for node in get_tree().get_nodes_in_group("cars"):
		var c := node as RCCar
		if c == null:
			continue
		var p := c.global_position
		var on := _on_straight(p)
		var off := Vector2(p.x - on.x, p.z - on.z).length()
		if off > 26.0 or absf(p.y - on.y) > 12.0:
			continue
		var score := off + (0.0 if not c.bot else 40.0) + Vector2(p.x - global_position.x, p.z - global_position.z).length() * 0.2
		if score < bd:
			bd = score
			best = c
	return best


func _on_straight(p: Vector3) -> Vector3:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return a + ab * t


func _spin(delta: float) -> void:
	_saucer.rotate_y(delta * 0.8)
	_saucer.rotation.z = sin(_t * 0.9) * 0.06


func _start_take(c: RCCar) -> void:
	_taking = c
	_take_t = 0.0
	_take_from = c.global_position
	c.hold(3.0)
	Weapons.play_at(get_parent(), c.global_position, "zap", 0.0)


func _play_take(delta: float) -> void:
	_take_t += delta
	var c := _taking
	if not is_instance_valid(c):
		_taking = null
		return
	_beam.visible = true
	var k := smoothstep(0.0, 1.0, _take_t / 1.5)
	c.global_position = _take_from.lerp(global_position + Vector3.DOWN * 1.0, k)
	c.rotate_y(delta * 6.0)
	if _take_t >= 1.6:
		_taking = null
		c.respawn()


## Lap 3's low pass over the galleon: out to the ship's stern, low along
## the deck over the masts, up and back to the straight (about 9 s).
func _fly_over_ship(delta: float) -> void:
	if _flyover == -1.0:
		var g := get_tree().current_scene.find_child("Galleon", true, false) if get_tree().current_scene else null
		var keel := g.find_child("Keel", true, false) as Node3D if g else null
		if keel == null:
			_flyover = -2.0
			return
		var ship := keel.global_position
		var along := (ship - global_position)
		along.y = 0.0
		along = along.normalized() if along.length() > 1.0 else Vector3.FORWARD
		# (the mast tops are at y 40.5, ~41 m above the keel: skim just over them)
		_fly_path = [global_position, ship - along * 45.0 + Vector3.UP * 54.0, ship + Vector3.UP * 47.0,
			ship + along * 45.0 + Vector3.UP * 54.0, _hover]
		_flyover = 0.0
	_flyover += delta
	_spin(delta)
	_beam.visible = false
	if _beam_snd.playing:
		_beam_snd.stop()
	var legs := [2.6, 1.6, 1.6, 3.2]
	var t := _flyover
	for i in legs.size():
		if t <= float(legs[i]):
			var k := smoothstep(0.0, 1.0, t / float(legs[i])) if i in [0, 3] else t / float(legs[i])
			global_position = _fly_path[i].lerp(_fly_path[i + 1], k)
			return
		t -= float(legs[i])
	global_position = _hover
	_flyover = -2.0

