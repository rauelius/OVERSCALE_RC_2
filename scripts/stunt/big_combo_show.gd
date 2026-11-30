class_name BigComboShow
extends Node3D
## (Nov 20, Rauel: design/basher-big-combo-nov20.md, Q5-Q20) A Basher Park
## combo whose running total passes 25,000: Grey's drone flies in (high,
## ahead, to one side) with a whir and a rising hum, and a glowing ring
## pulses on the ground under the car. Landed clean: Grey cheers, 3-5
## firework shells burst from the drone, the ground quakes out from the car
## (~15 m; QuakeRipple, Nov 21), fireworks + the big crowd cheer. A bail: Grey flies off, the ring
## fizzles. Every 25,000+ combo, each player their own (one per manager).
## In the last 10 s the counting drone does it and goes back to counting.

const THRESHOLD := 25000
const WAVE_RADIUS := 15.0
const ORANGE := Color(1.0, 0.55, 0.12)

var car: RCCar
var armed := false
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _hum: AudioStreamPlayer
var _t := 0.0
var _fizzle := -1.0
var _total := 0
var _entry := false
var _side_sign := 1.0
static var _hum_wav: AudioStreamWAV


func _ready() -> void:
	var S := get_node_or_null("/root/Settings")
	_entry = S != null and S.entry()
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.5
	tor.outer_radius = 1.9
	tor.rings = 48
	tor.ring_segments = 6
	_ring.mesh = tor
	_ring.scale = Vector3(1, 0.08, 1)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(ORANGE.r * 2.0, ORANGE.g * 2.0, ORANGE.b * 2.0, 0.0)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_hum = AudioStreamPlayer.new()
	_hum.stream = _hum_stream()
	_hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_hum.volume_db = -14.0
	add_child(_hum)


## The combo's running total (base x multiplier) changed.
func combo(total: int) -> void:
	_total = total
	if not armed and total >= THRESHOLD:
		_arm()
	elif armed:
		var d := _drone()
		if d and d._mode == "watch":
			d.set_sign(StuntHUD._commas(total))
		_hum.pitch_scale = clampf(1.0 + float(total - THRESHOLD) / 50000.0, 1.0, 1.8)


func _arm() -> void:
	armed = true
	_fizzle = -1.0
	_t = 0.0
	_ring.visible = true
	_ring.scale = Vector3(1, 0.08, 1)
	var d := _drone()
	if d == null or d._mode != "final":
		d = RaceDrone.show_watch(car, StuntHUD._commas(_total))
		d.lift = StuntManager.DRONE_LIFT
		d.basher = true   # (Nov 22: farther out, in view)
	_hum.pitch_scale = 1.0
	_hum.play()


func _drone() -> RaceDrone:
	var d: Variant = car.get_meta("race_drone") if car and car.has_meta("race_drone") else null
	return d as RaceDrone if d and is_instance_valid(d) else null


## Landed clean: the show.
func landed() -> void:
	if not armed:
		return
	armed = false
	_hum.stop()
	var d := _drone()
	if d:
		d.cheer()
		if d._mode == "cheer":
			get_tree().create_timer(2.8).timeout.connect(func():
				if is_instance_valid(d) and d._mode == "cheer":
					d.leave())
	# The shells leave from the drone as it comes down (in view), from 0.4 s.
	var shells := 2 if _entry else randi_range(3, 5)
	for i in shells:
		get_tree().create_timer(0.4 + 0.3 * i).timeout.connect(_shell.bind(d))
	_wave(_ground_below(car.global_position))
	_sound("res://assets/sfx/fireworks.wav", -4.0)
	_sound("res://assets/sfx/crowd_cheer_big.ogg", -6.0)


## A bail after 25,000: Grey flies off, the ring fizzles.
func lost() -> void:
	if not armed:
		return
	armed = false
	_hum.stop()
	_fizzle = 0.5
	var d := _drone()
	if d and d._mode == "watch":
		d.leave()


func _physics_process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	_t += delta
	if armed or _fizzle > 0.0:
		_ring.global_position = _ground_below(car.global_position) + Vector3.UP * 0.06
		var pulse := 0.5 + 0.5 * sin(_t * 9.0)
		var a := 0.55 + 0.35 * pulse
		if _fizzle > 0.0:
			_fizzle -= delta
			a *= maxf(_fizzle / 0.5, 0.0)
			if _fizzle <= 0.0:
				_ring.visible = false
		_ring_mat.albedo_color.a = a
		_ring.scale = Vector3(1.0 + 0.08 * pulse, 0.08, 1.0 + 0.08 * pulse)


func _ground_below(p: Vector3) -> Vector3:
	var space := car.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 30.0)
	q.exclude = [car.get_rid()]
	var hit := space.intersect_ray(q)
	return hit.position if hit else p


## The ring rolls out as a shockwave (Q10). (Nov 21, Rauel: "just a yellow
## circle, not very intense") Now the ground itself quakes: QuakeRipple.
func _wave(at: Vector3) -> void:
	_ring.visible = false
	var cam := get_viewport().get_camera_3d()
	QuakeRipple.spawn(car.get_parent(), at, cam, _entry)


## (The old ring shockwave, kept for reference; not used since Nov 21.)
func _ring_wave(at: Vector3) -> void:
	var w := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.92
	tor.outer_radius = 1.0
	tor.rings = 64
	tor.ring_segments = 6
	w.mesh = tor
	var m := _ring_mat.duplicate() as StandardMaterial3D
	m.albedo_color = Color(ORANGE.r * 2.4, ORANGE.g * 2.4, ORANGE.b * 2.4, 1.0)
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.top_level = true
	add_child(w)
	w.global_position = at + Vector3.UP * 0.08
	w.scale = Vector3(1.9, 0.1, 1.9)
	_ring.visible = false
	var tw := w.create_tween().set_parallel()
	tw.tween_property(w, "scale", Vector3(WAVE_RADIUS, 0.1 if _entry else 0.35, WAVE_RADIUS), 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(w.queue_free)


## One shell: out of the drone, a short way up and to the side, then a
## burst of colour (Q9), kept low enough to stay on screen.
func _shell(d: RaceDrone) -> void:
	if not is_inside_tree() or car == null or not is_instance_valid(car):
		return
	var from := d.global_position if d and is_instance_valid(d) else car.global_position + _fwd() * 7.0 + Vector3.UP * 3.2
	var colors := [Color(0.15, 0.75, 1.0), Color(1.0, 0.2, 0.75), Color(0.45, 1.0, 0.3), Color(1.0, 0.9, 0.2), Color(0.7, 0.35, 1.0)]
	var col: Color = colors.pick_random()
	# Out of the drone and down to the car's left and right (alternating),
	# bursting 3-5 m above the ground in clear view, under roofs too.
	_side_sign = -_side_sign
	var side := car.global_basis.x * _side_sign * randf_range(3.0, 5.0)
	var top := car.global_position + _fwd() * randf_range(5.0, 8.0) + side + Vector3.UP * randf_range(3.0, 5.0)
	var spark := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	spark.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(col.r * 3, col.g * 3, col.b * 3)
	spark.material_override = mm
	spark.top_level = true
	add_child(spark)
	spark.global_position = from
	var tw := spark.create_tween()
	tw.tween_property(spark, "global_position", top, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		_burst(top, col)
		spark.queue_free())


func _burst(at: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 50 if _entry else 110
	p.lifetime = 1.2
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	# Solid round sparks (mixed, not added), so they read on bright skies
	# and lit roofs too; strong colours with a white-hot start.
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot_tex()
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -4.0, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.3))
	p.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.add_point(0.15, Color(col.r, col.g, col.b, 1))
	fade.set_color(fade.get_point_count() - 1, Color(col.r, col.g, col.b, 0))
	p.color_ramp = fade
	p.top_level = true
	p.emitting = false   # (one-shot: placed first, then fired)
	add_child(p)
	p.global_position = at
	p.restart()
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 0.0 if _entry else 6.0
	light.omni_range = 14.0
	light.top_level = true
	add_child(light)
	light.global_position = at
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.7)
	tw.tween_callback(light.queue_free)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


func _fwd() -> Vector3:
	var f := -car.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _sound(path: String, db: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(path)
	a.volume_db = db
	a.bus = _hum.bus
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


static var _dot: Texture2D


## A soft round dot for the sparks (made once, in code).
static func _dot_tex() -> Texture2D:
	if _dot:
		return _dot
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.45, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	_dot = t
	return _dot


## A drone's whir: a buzzy loop made in code (no new file).
static func _hum_stream() -> AudioStreamWAV:
	if _hum_wav:
		return _hum_wav
	var rate := 22050
	var n := rate / 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v := 0.45 * sin(TAU * 220.0 * t) + 0.25 * sin(TAU * 440.0 * t) + 0.15 * sin(TAU * 660.0 * t + 0.4 * sin(TAU * 8.0 * t))
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 9000.0))
	_hum_wav = AudioStreamWAV.new()
	_hum_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_hum_wav.mix_rate = rate
	_hum_wav.data = data
	_hum_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hum_wav.loop_end = n
	return _hum_wav
