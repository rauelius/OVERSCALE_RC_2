class_name FireworksShow
extends Node3D
## Fireworks over the city (Elm City Spiral's last lap, Rauel's idea): once
## the player drives into `trigger` on lap `start_lap` (the parking-garage
## spiral, where they show through the gaps between the pillars), shells go
## up all round `center` and burst in colour, one every `every` seconds,
## until the race is over. FIREWORKS=1 starts them at once (for looking).

@export var start_lap := 3
@export var trigger: NodePath
@export var center := Vector3.ZERO
## Shells burst between these distances from the centre (flat) and heights.
@export var radius := Vector2(90.0, 220.0)
@export var height := Vector2(60.0, 120.0)
@export var every := 0.32
## (Nov 12) Bigger shells for daylight (the Finale's estate): the sparks and
## how far they fly, times this.
@export var spark_scale := 1.0

const COLORS := [Color(1.0, 0.12, 0.08), Color(0.15, 0.4, 1.0), Color(1.0, 0.78, 0.08), Color(0.2, 1.0, 0.3),
	Color(1.0, 0.2, 0.85), Color(1.0, 0.45, 0.05), Color(0.75, 0.82, 1.0)]

var running := false
var _t := 0.0
var _shells: Array = []          # [node, velocity, burst_at, color]
var _rng := RandomNumberGenerator.new()
var _spark_mesh: SphereMesh
var _trail_mesh: SphereMesh
var _boom: AudioStreamPlayer3D


func _ready() -> void:
	_rng.randomize()
	var a := get_node_or_null(trigger) as Area3D
	if a:
		a.collision_layer = 0
		a.collision_mask = 1
		a.body_entered.connect(_on_enter)
	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.9 * spark_scale
	_spark_mesh.height = 1.8 * spark_scale
	_spark_mesh.radial_segments = 6
	_spark_mesh.rings = 3
	_trail_mesh = _spark_mesh.duplicate()
	if OS.get_environment("FIREWORKS") == "1":
		running = true


func _on_enter(b: Node) -> void:
	if running or not (b is RCCar) or (b as RCCar).bot:
		return
	var rm := get_tree().get_first_node_in_group("race_manager")
	# (Oct 24, Rauel: "No fireworks in the Elm City level": a race of fewer
	# than three laps never got to lap 3. The last lap, whatever the count.)
	var last := start_lap
	if rm and rm.has_method("_laps_needed"):
		last = mini(start_lap, int(rm.call("_laps_needed")))
	if rm and int(rm.get("lap")) >= last:
		running = true


func _process(delta: float) -> void:
	if not running:
		return
	_t -= delta
	if _t <= 0.0:
		_t = every * _rng.randf_range(0.6, 1.5)
		_launch()
	for i in range(_shells.size() - 1, -1, -1):
		var s: Array = _shells[i]
		var n := s[0] as Node3D
		var v: Vector3 = s[1]
		v += Vector3.DOWN * 9.0 * delta
		s[1] = v
		n.global_position += v * delta
		s[2] = float(s[2]) - delta
		if float(s[2]) <= 0.0:
			_burst(n.global_position, s[3])
			n.queue_free()
			_shells.remove_at(i)


func _launch() -> void:
	var a := _rng.randf() * TAU
	var r := _rng.randf_range(radius.x, radius.y)
	var top := center + Vector3(cos(a) * r, _rng.randf_range(height.x, height.y), sin(a) * r)
	var fuse := _rng.randf_range(1.4, 2.0)
	# Thrown so it's at `top` when the fuse runs out (gravity 9).
	var start := top - Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
	start.y = top.y - 60.0
	var v := (top - start - 0.5 * Vector3.DOWN * 9.0 * fuse * fuse) / fuse
	var col: Color = COLORS[_rng.randi() % COLORS.size()]
	# (GPU particles: CPUParticles3D in world space didn't draw here.)
	var shell := GPUParticles3D.new()
	shell.amount = 24
	shell.lifetime = 0.5
	shell.local_coords = false
	shell.visibility_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0, -2, 0)
	pm.initial_velocity_max = 0.5
	pm.scale_min = 0.35
	pm.scale_max = 0.6
	pm.scale_curve = _fade_curve(false)
	shell.process_material = pm
	var tm := _trail_mesh.duplicate() as SphereMesh
	tm.material = _glow_mat(Color(1.0, 0.85, 0.6), 4.0)
	shell.draw_pass_1 = tm
	add_child(shell)
	shell.global_position = start
	shell.emitting = true
	_shells.append([shell, v, fuse, col])


func _fade_curve(hold: bool) -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	if hold:
		curve.add_point(Vector2(0.7, 0.7))
	curve.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = curve
	return ct


func _burst(p: Vector3, col: Color) -> void:
	var b := GPUParticles3D.new()
	b.one_shot = true
	b.explosiveness = 1.0
	b.amount = _rng.randi_range(90, 160)
	b.lifetime = _rng.randf_range(1.6, 2.4)
	b.local_coords = false
	b.visibility_aabb = AABB(Vector3(-80, -80, -80) * spark_scale, Vector3(160, 160, 160) * spark_scale)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 22.0 * spark_scale
	pm.initial_velocity_max = 32.0 * spark_scale
	pm.damping_min = 6.0
	pm.damping_max = 9.0
	pm.gravity = Vector3(0, -4.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	pm.scale_curve = _fade_curve(true)
	# Two-colour shells now and then.
	var g := Gradient.new()
	var end_col: Color = (COLORS[_rng.randi() % COLORS.size()] as Color) if _rng.randf() < 0.35 else col
	# (Not past 1.0: the tone mapping turns anything brighter white.)
	g.set_color(0, col)
	g.set_color(1, Color(end_col.r * 0.8, end_col.g * 0.8, end_col.b * 0.8, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	b.process_material = pm
	var sm := _spark_mesh.duplicate() as SphereMesh
	sm.material = _glow_mat(Color.WHITE, 0.0, true)
	b.draw_pass_1 = sm
	add_child(b)
	b.global_position = p
	b.emitting = true
	b.finished.connect(b.queue_free)
	# A flash of its colour on the city.
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 6.0
	l.omni_range = 120.0
	l.shadow_enabled = false
	add_child(l)
	l.global_position = p
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.9)
	tw.tween_callback(l.queue_free)
	# The bang (the race's fireworks recording, a snippet of it).
	# (Oct 23: or a snippet of Rauel's own recording, louder, so played lower.)
	var s := AudioStreamPlayer3D.new()
	var rauel := _rng.randf() < 0.5 and ResourceLoader.exists("res://assets/sfx/fireworks_rauel.wav")
	if rauel:
		s.stream = load("res://assets/sfx/fireworks_rauel.wav")
	elif ResourceLoader.exists("res://assets/sfx/fireworks.wav"):
		s.stream = load("res://assets/sfx/fireworks.wav")
	s.bus = "SFX"
	s.unit_size = 60.0
	s.max_distance = 600.0
	s.volume_db = -13.0 if rauel else -4.0
	add_child(s)
	s.global_position = p
	s.play(_rng.randf_range(0.0, 24.0 if rauel else 6.0))
	var tw2 := s.create_tween()
	tw2.tween_interval(1.4)
	tw2.tween_property(s, "volume_db", -60.0, 0.6)
	tw2.tween_callback(s.queue_free)


func _glow_mat(c: Color, energy: float, vertex := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.vertex_color_use_as_albedo = vertex
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
	# (Sparks are solid colour, bright enough to glow; the trails add up.
	# No fog on either: far bursts otherwise fade to the haze colour.)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if vertex else BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	return m
