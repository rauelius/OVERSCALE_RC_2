class_name Honeycomb
extends Area3D
## (Nov 17, Rauel) A golden honeycomb: polygonal, standing up and spinning
## above the road. Drive through it to collect it: each comb a car holds
## raises its top speed 1% (up to RaceDifficulty.COMB_CAPS: 10 / 25 / 50). Rows of
## them are laid along the track (RaceManager._place_combs) and grow back
## after a while. Combs knocked out of a car when it's hit by an item drop
## on the road for anyone to grab (they don't grow back; they fade after a
## while, and the car that lost them can't take them back straight away).

const RESPAWN := 10.0
const DROPPED_LIFE := 12.0
const RADIUS := 0.42

var dropped := false
## (Nov 20, Basher Park: design/basher-big-combo-nov20.md, Q25-Q32) Basher's
## combs grow back after 20 s and only fill the boost gauge (no top-speed
## combs); during a combo each adds +10 to it (StuntRig.on_comb).
var respawn_time := RESPAWN
var speed_combs := true
## (Nov 19) Online: which comb this is, the same on every computer: a track
## comb's number (RaceManager._place_combs), or a dropped one's key.
var net_index := -1
var net_key := ""
static var _drop_seq := 0
var _from_car: Node = null
var _no_take := 0.0        # (dropped: the owner can't grab them right back)
var _gone := 0.0           # > 0: taken, growing back
var _life := 0.0
var _t := 0.0
var _vis: Node3D
var _arc_from := Vector3.ZERO
var _arc_to := Vector3.ZERO
var _arc_t := 1.0

static var _mesh_outer: Mesh
static var _mesh_inner: Mesh
static var _mat_gold: StandardMaterial3D
static var _mat_honey: StandardMaterial3D
static var _ding: AudioStreamWAV


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	shape.shape = sphere
	add_child(shape)
	_build()
	body_entered.connect(_on_body_entered)
	add_to_group("honeycombs")
	_t = randf() * TAU


## A few combs knocked out of `car` (hit by an item): they pop out around
## it and land on the road.
static func drop_from(car: RCCar, count: int, spots: Array = [], keys: Array = []) -> void:
	var world := car.get_parent()
	# (Nov 19) Online: our car's drop lands for everyone (where it landed
	# here); another computer's drop comes with its spots.
	var send := spots.is_empty() and not car.net_puppet and NetRace.racing()
	var sent_spots := []
	var sent_keys := []
	for i in count:
		var c := Honeycomb.new()
		c.dropped = true
		c._from_car = car
		c._no_take = 1.0
		world.add_child(c)
		var ang := TAU * (float(i) / maxf(count, 1)) + randf() * 0.6
		var side := Vector3(cos(ang), 0.0, sin(ang)) * randf_range(2.2, 3.4)
		c._arc_from = car.global_position + Vector3.UP * 0.6
		c._arc_to = car.global_position + side + Vector3.UP * 0.75
		# Find the road under where it lands.
		var space := car.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(c._arc_to + Vector3.UP * 3.0, c._arc_to + Vector3.DOWN * 6.0)
		q.exclude = [car.get_rid()]
		var hit := space.intersect_ray(q)
		if hit:
			c._arc_to = (hit.position as Vector3) + Vector3.UP * 0.75
		if i < spots.size():
			c._arc_to = spots[i]
			c.net_key = str(keys[i]) if i < keys.size() else ""
		elif send:
			_drop_seq += 1
			c.net_key = "%d:%d" % [int(car.get_meta("net_id", -1)), _drop_seq]
			sent_spots.append(c._arc_to)
			sent_keys.append(c.net_key)
		c._arc_t = 0.0
		c.global_position = c._arc_from
	if send and not sent_spots.is_empty():
		NetRace.send_drop(car, sent_spots, sent_keys)


## (Nov 19) Online: the comb another computer's car took (a track comb by
## number, a dropped one by key) is gone here too.
static func take_remote(tree: SceneTree, index: int, key: String) -> void:
	for n in tree.get_nodes_in_group("honeycombs"):
		var c := n as Honeycomb
		if (index >= 0 and c.net_index == index) or (key != "" and c.net_key == key):
			c.taken()
			return


func _physics_process(delta: float) -> void:
	_t += delta
	_vis.rotation.y = _t * 2.6
	_vis.position.y = sin(_t * 3.0) * 0.08
	if _arc_t < 1.0:
		_arc_t = minf(_arc_t + delta / 0.45, 1.0)
		var p := _arc_from.lerp(_arc_to, _arc_t)
		p.y += sin(_arc_t * PI) * 1.6
		global_position = p
	if _no_take > 0.0:
		_no_take -= delta
	if dropped:
		_life += delta
		if _life > DROPPED_LIFE - 2.0:
			_vis.visible = fmod(_life, 0.2) < 0.12   # (blinks before it goes)
		if _life > DROPPED_LIFE:
			queue_free()
		return
	if _gone > 0.0:
		_gone -= delta
		var k := clampf(1.0 - _gone / 0.5, 0.0, 1.0) if _gone < 0.5 else 0.0
		_vis.scale = Vector3.ONE * maxf(k, 0.01)
		_vis.visible = _gone < 0.5
		if _gone <= 0.0:
			_vis.scale = Vector3.ONE
			monitoring = true


func _on_body_entered(body: Node) -> void:
	if not body is RCCar or _gone > 0.0 or _arc_t < 1.0:
		return
	if _no_take > 0.0 and body == _from_car:
		return
	var car := body as RCCar
	if car.net_puppet:
		return   # (online: the computer driving it collects for itself)
	if _carried(car):
		return   # (being carried by the rescue drone)
	if speed_combs:
		car.add_combs(1)
	car.add_comb_meter()   # (Nov 18, Rauel: road and dropped combs fill the gauge)
	if car.stunt and car.stunt.has_method("on_comb"):
		car.stunt.on_comb()
	_sound()
	if NetRace.racing():   # (Nov 19: gone for everyone)
		NetRace.send_comb(net_index, net_key)
	taken()


## Taken (here, or on another computer online): a track comb grows back, a
## dropped one goes.
func taken() -> void:
	if dropped:
		queue_free()
		return
	if _gone > 0.0:
		return
	_gone = respawn_time
	_vis.visible = false
	set_deferred("monitoring", false)


static func _carried(c: Node) -> bool:
	return c.has_meta("rescue_drone")


func _sound() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _ding_wav()
	p.bus = &"SFX"
	p.volume_db = -3.0
	p.pitch_scale = randf_range(0.97, 1.05)
	p.unit_size = 12.0
	get_parent().add_child(p)
	p.global_position = global_position
	p.play()
	p.finished.connect(p.queue_free)


## A bright two-note "ding" made in code (no sound file).
static func _ding_wav() -> AudioStreamWAV:
	if _ding:
		return _ding
	var rate := 44100
	var n := int(rate * 0.32)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var f := 1318.5 if t < 0.07 else 1975.5   # E6 then B6
		var t2 := t if t < 0.07 else t - 0.07
		var env := exp(-t2 * (30.0 if t < 0.07 else 11.0)) * minf(t2 * 3000.0, 1.0)
		var v := (sin(TAU * f * t) * 0.75 + sin(TAU * f * 2.0 * t) * 0.18) * env * 0.7
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	_ding = AudioStreamWAV.new()
	_ding.format = AudioStreamWAV.FORMAT_16_BITS
	_ding.mix_rate = rate
	_ding.data = data
	return _ding


func _build() -> void:
	if _mesh_outer == null:
		# A hexagonal plate standing on edge, with a honey-coloured hollow
		# on each face (two hex prisms, one inside the other).
		var outer := CylinderMesh.new()
		outer.top_radius = RADIUS
		outer.bottom_radius = RADIUS
		outer.height = 0.16
		outer.radial_segments = 6
		outer.rings = 1
		_mesh_outer = outer
		var inner := CylinderMesh.new()
		inner.top_radius = RADIUS * 0.68
		inner.bottom_radius = RADIUS * 0.68
		inner.height = 0.2
		inner.radial_segments = 6
		inner.rings = 1
		_mesh_inner = inner
		_mat_gold = StandardMaterial3D.new()
		_mat_gold.albedo_color = Color(1.0, 0.76, 0.18)
		_mat_gold.metallic = 0.85
		_mat_gold.roughness = 0.25
		_mat_gold.emission_enabled = true
		_mat_gold.emission = Color(1.0, 0.6, 0.1)
		_mat_gold.emission_energy_multiplier = 0.35
		_mat_honey = StandardMaterial3D.new()
		_mat_honey.albedo_color = Color(0.95, 0.5, 0.05)
		_mat_honey.metallic = 0.2
		_mat_honey.roughness = 0.15
		_mat_honey.emission_enabled = true
		_mat_honey.emission = Color(1.0, 0.45, 0.0)
		_mat_honey.emission_energy_multiplier = 0.6
	_vis = Node3D.new()
	add_child(_vis)
	var stand := Node3D.new()
	stand.rotation.x = PI * 0.5   # (standing on edge, faces to the sides)
	_vis.add_child(stand)
	for pair in [[_mesh_outer, _mat_gold], [_mesh_inner, _mat_honey]]:
		var m := MeshInstance3D.new()
		m.mesh = pair[0]
		m.material_override = pair[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stand.add_child(m)
