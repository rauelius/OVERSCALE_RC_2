class_name CarEffects
extends Node3D
## Visual effects for a car: sparks from the rear wheels while drifting
## (Nov 17: by the slide's stage, deep red, then yellow, then blue at the
## most; Basher Park keeps orange, blue once the meter is full) and a flame from the
## exhaust while boosting. During a Battery Surge the flame turns electric
## blue, sparks crackle off the wheels and the car glows. RCCar adds this
## node to itself.

var _car: RCCar
var _sparks: Array[CPUParticles3D] = []
var _flame: CPUParticles3D        # fluttering bits off the tip
var _jet: Node3D                  # steady flame: pivots at the exhaust
var _jet_outer: MeshInstance3D
var _jet_inner: MeshInstance3D
var _jet_mats: Array[StandardMaterial3D] = []
var _jet_on := 0.0                # 0..1, eases in and out
var _exhausts: BoostExhausts      # (Nov 27) the car's own exhausts, if it has them
var _hover_jets: Array[MeshInstance3D] = []   # small downward jets while hovering
var _hover_on := 0.0
var _t := 0.0
var _spark_mat: StandardMaterial3D
var _flame_ramps: Array[Gradient] = []   # [normal, surge]
var _glow: OmniLight3D
var _surging := false
# Electric static while boosting: jagged arcs over the body, redrawn often.
var _arcs: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_t := 0.0
var _arc_on := 0.0
var _scrape_sparks: CPUParticles3D
var _scrape_amount := 0.0
## (Dec 8) Grind sparks, ground spray and muddy cars (SurfaceFx).
var surface_fx: SurfaceFx

const SPARK_HOT := Color(1.0, 0.85, 0.4)
const SPARK_ORANGE := Color(1.0, 0.45, 0.1)
const SPARK_BLUE := Color(0.35, 0.7, 1.0)
## (Nov 17) Powerslide stages: too short yet, deep red, yellow, blue.
const STAGE_COLORS := [Color(1.0, 0.9, 0.8), Color(1.4, 0.06, 0.04), Color(1.4, 1.1, 0.12), Color(0.3, 0.75, 1.6)]   # (over 1: they glow)
const STAGE_SCALE := [0.6, 1.0, 1.25, 1.5]


# (Nov 17) The charged launch: hot spots, sparks, flickering flames and a
# light at the rear wheels while it charges; big jets out the back after.
var _rev_spots: Array[MeshInstance3D] = []
var _rev_light: OmniLight3D
var _side_flames: Array[CPUParticles3D] = []
var _rev_sparks: Array[CPUParticles3D] = []
var _side_left := 0.0
var _rear_pts: Array[Vector3] = []
var _holder: Node3D
# (Nov 17-18, Rauel) Air tricks: while the car tricks it glows all over
# (an outline glow in the chain's colour) and streams sparkles; each finished
# trick fires an expanding ring of light, a sparkle burst, a bright flash
# and a whoosh; landing after tricks, a big gold ring and flash.
const TRICK_COLORS := [Color(0.3, 0.9, 1.0), Color(1.0, 0.3, 0.9), Color(1.0, 0.8, 0.15), Color(0.6, 1.0, 0.35), Color(1.0, 1.0, 1.0)]
## (Nov 20, Rauel Q1) How strong the trick look is: 1 in races, 1.5 in
## Basher Park ("as bright or BRIGHTER, more vibrant than racing").
var trick_gain := 1.0
## (Q2) Basher's chain, for racing's colour ladder (racing reads its own).
var trick_chain := 0
var _trick_light: OmniLight3D
var _trick_halo: MeshInstance3D
var _trick_halo_mat: StandardMaterial3D
var _trick_sparks: CPUParticles3D
var _trick_stream: CPUParticles3D
var _trick_ring: MeshInstance3D
var _trick_ring_mat: StandardMaterial3D
var _trick_ring_t := 1.0
var _trick_ring_max := 4.0
var _trick_glow_mat: ShaderMaterial
var _trick_glow_on := false
var _trick_flash := 0.0
var _trick_color := Color.WHITE
var _trick_snd: AudioStreamPlayer3D


## `body` is the car's visible body: the flame rides on it, so it stays on
## the exhaust while the body tilts, drifts sideways or spins.
func setup(car: RCCar, rear_left: Vector3, rear_right: Vector3, exhaust: Vector3, body: Node3D = null) -> void:
	_car = car
	for p in [rear_left, rear_right]:
		var s := _make_sparks()
		s.position = p
		add_child(s)
		_sparks.append(s)
	var holder: Node3D = body if body else self
	_holder = holder
	_rear_pts = [rear_left, rear_right]
	# The steady part: two glowing cones pointing straight back from the
	# exhaust. They pivot at the exhaust, so only the tip moves.
	_jet = Node3D.new()
	_jet.name = "BoostFlame"
	_jet.position = exhaust
	holder.add_child(_jet)
	_jet.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
	_jet_outer = _cone(0.11, 0.62, Color(1.0, 0.45, 0.08))
	_jet_inner = _cone(0.06, 0.36, Color(1.0, 0.9, 0.6))
	# The flutter: a few short-lived flecks peeling off the tip.
	_flame = _make_flame(0.045, Color(1.0, 0.75, 0.3, 0.8), Color(1.0, 0.3, 0.0, 0.0), 0.09)
	_flame.position = Vector3(0, 0, 0.5)
	_flame.amount = 16
	_flame.spread = 28.0
	_flame.initial_velocity_min = 2.0
	_flame.initial_velocity_max = 4.0
	_jet.add_child(_flame)
	# Hover: four little jets pointing down, near the wheels.
	var corners := [rear_left, rear_right, Vector3(rear_left.x, rear_left.y, -rear_left.z), Vector3(rear_right.x, rear_right.y, -rear_right.z)]
	for c in corners:
		var pivot := Node3D.new()
		pivot.position = Vector3(c.x * 0.8, 0.12, c.z * 0.85)
		holder.add_child(pivot)
		pivot.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
		var m := _cone(0.07, 0.32, Color(0.55, 0.85, 1.0), pivot)
		m.rotation_degrees.x = 180.0   # point down
		m.position = Vector3(0, -0.16, 0)
		pivot.visible = false
		_hover_jets.append(m)
	_flame_ramps = [_flame.color_ramp, _ramp(Color(0.6, 0.85, 1.0, 0.8), Color(0.2, 0.4, 1.0, 0.0))]
	# Static arcs ride on the body too.
	_arc_mesh = ImmediateMesh.new()
	_arcs = MeshInstance3D.new()
	_arcs.name = "BoostStatic"
	_arcs.mesh = _arc_mesh
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var am := ShaderMaterial.new()
	am.shader = preload("res://shaders/arc.gdshader")
	_arcs.material_override = am
	holder.add_child(_arcs)
	_arcs.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
	# Sparks where the car scrapes a wall (placed at the contact each frame).
	_scrape_sparks = _make_sparks()
	_scrape_sparks.amount = 160
	_scrape_sparks.lifetime = 0.45
	_scrape_sparks.scale_amount_min = 1.4
	_scrape_sparks.scale_amount_max = 3.0
	_scrape_sparks.spread = 50.0
	_scrape_sparks.color = SPARK_ORANGE
	_scrape_sparks.initial_velocity_min = 3.0
	_scrape_sparks.initial_velocity_max = 9.0
	add_child(_scrape_sparks)
	car.scraping.connect(_on_scraping)
	# (Dec 8, Rauel Q1-Q40) Grind sparks, ground spray and muddy cars.
	surface_fx = SurfaceFx.new()
	surface_fx.name = "SurfaceFx"
	add_child(surface_fx)
	surface_fx.setup(car, self, [rear_left, rear_right] as Array[Vector3])
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.45, 0.7, 1.0)
	_glow.light_energy = 0.0
	_glow.omni_range = 4.0
	_glow.position = Vector3(0, 0.6, 0)
	_glow.shadow_enabled = false
	add_child(_glow)


## The charged launch's look, built the first time it's needed.
func _build_launch() -> void:
	var m := _glow_material()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.albedo_color = Color(1.6, 0.55, 0.1, 0.9)
	for p in _rear_pts:
		var spot := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.16
		sph.height = 0.32
		sph.radial_segments = 10
		sph.rings = 5
		spot.mesh = sph
		spot.material_override = m
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.position = p + Vector3(0, 0.12, 0)
		spot.visible = false
		add_child(spot)
		_rev_spots.append(spot)
	_rev_light = OmniLight3D.new()
	_rev_light.light_color = Color(1.0, 0.5, 0.15)
	_rev_light.light_energy = 0.0
	_rev_light.omni_range = 3.0
	_rev_light.shadow_enabled = false
	_rev_light.position = (_rear_pts[0] + _rear_pts[1]) * 0.5 + Vector3(0, 0.35, 0)
	add_child(_rev_light)
	_build_smoke()
	# (Nov 17, Rauel: behind the car, not out of the sides.) Two jets out of
	# the back, one behind each rear wheel; they also flicker while it charges.
	var back_z: float = maxf(_rear_pts[0].z, _rear_pts[1].z) + 0.15
	for p in _rear_pts:
		var f := _make_flame(0.08, Color(1.0, 0.8, 0.35, 0.9), Color(1.0, 0.25, 0.0, 0.0), 0.26)
		f.amount = 48
		f.spread = 10.0
		f.direction = Vector3(0, 0.12, 1)   # straight out the back
		f.initial_velocity_min = 4.0
		f.initial_velocity_max = 7.0
		f.position = Vector3(p.x * 0.85, 0.28, back_z)
		_holder.add_child(f)
		f.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
		_side_flames.append(f)
	# Extra sparks off the spinning rear wheels while it charges.
	for p in _rear_pts:
		var sp := _make_sparks()
		# (Nov 19, Rauel) Only occasional tiny sparks near the rear tyres (a
		# constant shower reads as drifting or scraping).
		sp.amount = 10
		sp.lifetime = 0.25
		sp.spread = 45.0
		sp.initial_velocity_min = 2.5
		sp.initial_velocity_max = 6.0
		sp.scale_amount_min = 0.4
		sp.scale_amount_max = 0.8
		sp.color = SPARK_HOT
		sp.position = p + Vector3(0, 0.05, 0.1)
		add_child(sp)
		_rev_sparks.append(sp)


## (Nov 19) The pale tyre smoke, left behind in the world.
var _tyre_smoke: Array[CPUParticles3D] = []
var _burst_go := 0.0


func _build_smoke() -> void:
	for p in _rear_pts:
		var sm := CPUParticles3D.new()
		sm.amount = 16
		sm.lifetime = 0.55
		sm.local_coords = false   # left on the grid as the car pulls away
		var q := QuadMesh.new()
		q.size = Vector2(0.45, 0.45)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = _radial([[0.0, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
		q.material = m
		sm.mesh = q
		sm.direction = Vector3(0, 0.4, 1)
		sm.spread = 40.0
		sm.initial_velocity_min = 0.6
		sm.initial_velocity_max = 1.6
		sm.gravity = Vector3(0, 0.6, 0)   # rises a little
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.5))
		grow.add_point(Vector2(1, 1.8))
		sm.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.9))
		fade.set_color(1, Color(1, 1, 1, 0))
		sm.color_ramp = fade
		sm.position = p + Vector3(0, -0.05, 0.05)
		sm.emitting = false
		add_child(sm)
		_tyre_smoke.append(sm)


## (Nov 19, Rauel) GO: "charged": a bright flash at each exhaust (white-
## yellow core, orange edge), then a pointed flame 2-3 times the charge
## flickers' length with a fluttering tip and a few embers, narrowing into
## the normal boost flame; a grey exhaust puff; the tyre smoke runs on a
## moment. "perfect": a crisp pop, half the length, ~0.12 s. `lod`: the
## distance share (0: just the flash).
func launch_burst(kind: String, lod := 1.0) -> void:
	if _rev_spots.is_empty():
		_build_launch()
	var charged := kind == "charged"
	var back_z: float = maxf(_rear_pts[0].z, _rear_pts[1].z) + 0.15
	for p in _rear_pts:
		var at := Vector3(p.x * 0.85, 0.28, back_z)
		# The flash: a glow sprite, quick in, quick out.
		var flash := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * (0.7 if charged else 0.45)
		var fm := _glow_material()
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.vertex_color_use_as_albedo = false
		fm.albedo_texture = _radial([[0.0, Color(1.0, 0.97, 0.8, 1)], [0.35, Color(1.0, 0.85, 0.35, 0.9)], [0.7, Color(1.0, 0.45, 0.05, 0.5)], [1.0, Color(1.0, 0.3, 0.0, 0)]])
		q.material = fm
		flash.mesh = q
		flash.position = at
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_holder.add_child(flash)
		flash.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
		var tf := flash.create_tween()
		flash.scale = Vector3.ONE * 0.3
		tf.tween_property(flash, "scale", Vector3.ONE * 1.2, 0.033)
		tf.tween_property(flash, "scale", Vector3.ONE * 0.2, 0.12 if charged else 0.08)
		tf.tween_callback(flash.queue_free)
		if lod <= 0.0:
			continue   # (far away: the flash is enough)
		# The pointed flame, attached at its base.
		var pivot := Node3D.new()
		pivot.position = at
		_holder.add_child(pivot)
		pivot.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
		_cone(0.1 if charged else 0.07, 0.5, Color(1.0, 0.62, 0.15), pivot)
		_cone(0.05 if charged else 0.035, 0.42, Color(1.0, 0.95, 0.7), pivot)
		pivot.scale = Vector3(1, 1, 0.3)
		var long := 2.6 if charged else 1.3
		var tp := pivot.create_tween()
		if charged:
			tp.tween_interval(0.033)
			tp.tween_property(pivot, "scale", Vector3(1.15, 1.15, long), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tp.tween_property(pivot, "scale", Vector3(0.55, 0.55, 0.7), 0.22).set_trans(Tween.TRANS_SINE)
		else:
			tp.tween_property(pivot, "scale", Vector3(1, 1, long), 0.04)
			tp.tween_property(pivot, "scale", Vector3(0.6, 0.6, 0.4), 0.08)
		tp.tween_callback(pivot.queue_free)
		if charged:
			# A few embers off the tip, and the grey puff.
			var em := _make_sparks()
			em.one_shot = true
			em.explosiveness = 0.9
			em.amount = maxi(2, roundi(7 * lod))
			em.lifetime = 0.35
			em.color = SPARK_HOT
			em.position = at + Vector3(0, 0, 0.6)
			_holder.add_child(em)
			em.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
			em.emitting = true
			em.finished.connect(em.queue_free)
			var puff := CPUParticles3D.new()
			puff.one_shot = true
			puff.explosiveness = 0.8
			puff.amount = maxi(2, roundi(6 * lod))
			puff.lifetime = 0.9
			puff.local_coords = false
			var pq := QuadMesh.new()
			pq.size = Vector2(0.5, 0.5)
			var pm := StandardMaterial3D.new()
			pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.vertex_color_use_as_albedo = true
			pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			pm.albedo_texture = _radial([[0.0, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
			pq.material = pm
			puff.mesh = pq
			puff.direction = Vector3(0, 0.3, 1)
			puff.spread = 30.0
			puff.initial_velocity_min = 1.0
			puff.initial_velocity_max = 2.5
			puff.gravity = Vector3(0, 0.5, 0)
			var grow := Curve.new()
			grow.add_point(Vector2(0, 0.6))
			grow.add_point(Vector2(1, 2.0))
			puff.scale_amount_curve = grow
			var fade := Gradient.new()
			fade.set_color(0, Color(0.55, 0.55, 0.55, 0.55))
			fade.set_color(1, Color(0.6, 0.6, 0.6, 0.0))
			puff.color_ramp = fade
			puff.position = at
			_holder.add_child(puff)
			puff.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
			puff.emitting = true
			puff.finished.connect(puff.queue_free)
	if charged:
		_burst_go = 0.12   # (the tyre smoke runs on until the tyres grip)


## Flames out of the back for `seconds` (a charged launch fired).
func launch_flames(seconds: float) -> void:
	if _side_flames.is_empty():
		_build_launch()
	_side_left = seconds


func _radial(stops: Array) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array(stops.map(func(x): return x[0]))
	grad.colors = PackedColorArray(stops.map(func(x): return x[1]))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	return gt


func _add_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true   # (seen through the car: it's a burst of light)
	m.render_priority = 2
	return m


func _build_trick_fx() -> void:
	var mid := Vector3(0, 0.45, 0)
	_trick_light = OmniLight3D.new()
	_trick_light.omni_range = 7.0
	_trick_light.light_energy = 0.0
	_trick_light.shadow_enabled = false
	_trick_light.position = mid
	add_child(_trick_light)
	# A soft round glow behind the car.
	_trick_halo_mat = _add_mat(_radial([[0.0, Color(1, 1, 1, 0.8)], [0.4, Color(1, 1, 1, 0.3)], [1.0, Color(1, 1, 1, 0)]]))
	_trick_halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.0, 4.0)
	_trick_halo.mesh = q
	_trick_halo.material_override = _trick_halo_mat
	_trick_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trick_halo.position = mid
	_trick_halo.visible = false
	add_child(_trick_halo)
	# The ring of light each trick fires (grows and fades).
	_trick_ring_mat = _add_mat(_radial([[0.0, Color(1, 1, 1, 0)], [0.72, Color(1, 1, 1, 0)], [0.86, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]]))
	_trick_ring = MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(1.0, 1.0)
	_trick_ring.mesh = rq
	_trick_ring.material_override = _trick_ring_mat
	_trick_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trick_ring.position = mid
	_trick_ring.visible = false
	add_child(_trick_ring)
	# A burst of big sparkles per trick, and a stream while it tricks.
	_trick_sparks = _make_sparks()
	_trick_sparks.amount = 70
	_trick_sparks.lifetime = 0.7
	_trick_sparks.one_shot = true
	_trick_sparks.explosiveness = 0.95
	_trick_sparks.spread = 180.0
	_trick_sparks.initial_velocity_min = 4.0
	_trick_sparks.initial_velocity_max = 9.0
	_trick_sparks.gravity = Vector3(0, -4.0, 0)
	_trick_sparks.scale_amount_min = 2.5
	_trick_sparks.scale_amount_max = 5.0
	_trick_sparks.position = mid
	_trick_sparks.emitting = false
	add_child(_trick_sparks)
	_trick_stream = _make_sparks()
	_trick_stream.amount = 140
	_trick_stream.lifetime = 0.55
	_trick_stream.spread = 180.0
	_trick_stream.initial_velocity_min = 0.5
	_trick_stream.initial_velocity_max = 2.0
	_trick_stream.gravity = Vector3(0, -2.0, 0)
	_trick_stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trick_stream.emission_sphere_radius = 0.9
	_trick_stream.scale_amount_min = 1.5
	_trick_stream.scale_amount_max = 3.5
	_trick_stream.position = mid
	add_child(_trick_stream)
	_trick_glow_mat = ShaderMaterial.new()
	_trick_glow_mat.shader = preload("res://shaders/sus_glow.gdshader")
	_trick_snd = AudioStreamPlayer3D.new()
	_trick_snd.stream = load("res://assets/sfx/bv_rocket_whoosh.wav")
	_trick_snd.bus = &"SFX"
	_trick_snd.volume_db = -8.0
	_trick_snd.unit_size = 12.0
	add_child(_trick_snd)
	_twinkle = AudioStreamPlayer3D.new()
	_twinkle.stream = _twinkle_stream()
	_twinkle.bus = &"SFX"
	_twinkle.volume_db = 0.0
	_twinkle.unit_size = 14.0
	_twinkle.max_polyphony = 3
	add_child(_twinkle)


func _ring(size: float) -> void:
	_trick_ring_t = 0.0
	_trick_ring_max = size
	_trick_ring.visible = true


## (Nov 18, Rauel) The trick twinkle: a quick bright sparkle of bell notes,
## made in code; each trick in a row plays it a step higher (pentatonic).
static var _twinkle_wav: AudioStreamWAV
const TWINKLE_STEPS := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
var _twinkle: AudioStreamPlayer3D

static func _twinkle_stream() -> AudioStreamWAV:
	if _twinkle_wav:
		return _twinkle_wav
	var rate := 44100
	var n := int(rate * 0.55)
	var data := PackedByteArray()
	data.resize(n * 2)
	# Three quick bell notes going up (C6 E6 G6), then a shimmer on top.
	var notes := [[0.0, 1046.5], [0.045, 1318.5], [0.09, 1568.0], [0.135, 2093.0]]
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for nt in notes:
			var t0: float = nt[0]
			if t < t0:
				continue
			var tt := t - t0
			var f: float = nt[1]
			var env := exp(-tt * 9.0) * minf(tt * 4000.0, 1.0)
			v += (sin(TAU * f * tt) * 0.6 + sin(TAU * f * 2.0 * tt) * 0.25 + sin(TAU * f * 3.01 * tt) * 0.1) * env
		data.encode_s16(i * 2, int(clampf(v * 0.5, -1.0, 1.0) * 32767.0))
	_twinkle_wav = AudioStreamWAV.new()
	_twinkle_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_twinkle_wav.mix_rate = rate
	_twinkle_wav.data = data
	return _twinkle_wav


## A trick finished: ring, flash, sparkles, whoosh (pitch climbs with the chain).
func trick_flash(chain: int) -> void:
	if _trick_light == null:
		_build_trick_fx()
	_trick_flash = 1.0
	_trick_color = TRICK_COLORS[clampi(chain - 1, 0, TRICK_COLORS.size() - 1)]
	_trick_sparks.amount = 70
	_trick_sparks.color = Color(_trick_color.r * 2.0, _trick_color.g * 2.0, _trick_color.b * 2.0)
	_trick_sparks.restart()
	_ring(4.5)
	_trick_snd.pitch_scale = 1.0 + 0.08 * mini(chain - 1, 7)
	_trick_snd.play()
	var step: int = TWINKLE_STEPS[clampi(chain - 1, 0, TWINKLE_STEPS.size() - 1)]
	_twinkle.pitch_scale = pow(2.0, step / 12.0)
	_twinkle.play()


## (Nov 20, Rauel: design/basher-big-combo-nov20.md) Basher Park's tricks:
## 1.5x racing's look with racing's colour ladder as tricks chain.


func basher_trick_glow(chain: int) -> void:
	if _trick_light == null:
		_build_trick_fx()
	trick_gain = 1.5
	trick_chain = chain


## A clean landing after tricks: racing's ring, flash and sparks, brighter
## (Q3); Entry Phone keeps the glow and ring, no sparks (Q4).
func basher_trick_landing(tricks: int) -> void:
	if _trick_light == null:
		_build_trick_fx()
	trick_gain = 1.5
	_trick_flash = (1.3 + minf(tricks * 0.15, 0.9)) * 1.2
	_trick_color = TRICK_COLORS[clampi(tricks - 1, 0, TRICK_COLORS.size() - 1)]
	_ring(7.5 + minf(tricks, 6) * 0.6)
	var S := get_node_or_null("/root/Settings")
	if S and S.entry():
		return
	_trick_sparks.amount = 105
	_trick_sparks.color = Color(_trick_color.r * 2.2, _trick_color.g * 2.2, _trick_color.b * 2.2)
	_trick_sparks.restart()


## (Q5, Q31) A bad landing after a trick: a small puff of dust in the
## ground's colour (like the start's tyre smoke).
func bail_puff() -> void:
	var dirt := _car.surface in ["dirt", "grass", "sand", "gravel", "snow", "mud"]
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _radial([[0.0, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 0.4, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.8))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.color = Color(0.62, 0.5, 0.34, 0.5) if dirt else Color(0.8, 0.8, 0.8, 0.45)
	p.emitting = false   # (one-shot: placed first, then fired)
	_car.get_parent().add_child(p)
	p.global_position = _car.global_position
	p.restart()
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Down after tricks: a big gold ring and flash with the speed burst.
func trick_landing_flash(tricks: int) -> void:
	if _trick_light == null:
		_build_trick_fx()
	_trick_flash = 1.3 + minf(tricks * 0.15, 0.9)
	_trick_color = Color(1.0, 0.8, 0.2)
	_trick_sparks.amount = 70
	_trick_sparks.color = Color(2.0, 1.5, 0.4)
	_trick_sparks.restart()
	_ring(6.5 + minf(tricks, 6) * 0.5)


func _update_trick_fx(delta: float) -> void:
	var glow := _car.air_trick_glow
	if _trick_light == null:
		if glow <= 0.0:
			return
		_build_trick_fx()
	_trick_flash = maxf(_trick_flash - delta * 1.8, 0.0)
	var col := _trick_color
	if _car.air_trick != "":
		col = TRICK_COLORS[clampi(_car.air_trick_chain, 0, TRICK_COLORS.size() - 1)]
	elif trick_chain > 0 and glow > 0.0:
		col = TRICK_COLORS[clampi(trick_chain - 1, 0, TRICK_COLORS.size() - 1)]
	var k := clampf(_trick_flash, 0.0, 2.0)
	var lit := maxf(k, glow * 0.6)
	_trick_light.light_color = col
	_trick_light.light_energy = 5.0 * lit * trick_gain
	_trick_halo.visible = lit > 0.01
	_trick_halo_mat.albedo_color = Color(col.r, col.g, col.b, clampf(0.75 * lit * trick_gain, 0.0, 1.0))
	_trick_halo.scale = Vector3.ONE * (0.9 + 0.4 * minf(k, 1.0)) * (1.0 + 0.3 * (trick_gain - 1.0))
	# The ring grows and fades.
	if _trick_ring.visible:
		_trick_ring_t += delta / 0.45
		var t := minf(_trick_ring_t, 1.0)
		_trick_ring.scale = Vector3.ONE * lerpf(0.8, _trick_ring_max, 1.0 - pow(1.0 - t, 3.0))
		var rg := 1.6 * trick_gain
		_trick_ring_mat.albedo_color = Color(col.r * rg, col.g * rg, col.b * rg, 1.0 - t)
		_trick_ring.visible = t < 1.0
	_trick_stream.emitting = _car.air_trick != ""
	_trick_stream.color = Color(col.r * 1.8, col.g * 1.8, col.b * 1.8)
	# The whole car glows (Track-Sus has its own glow: it wins).
	var want := maxf(glow, minf(k, 1.0))
	var on := want > 0.02 and _car.sus_left <= 0.0
	if on:
		_trick_glow_mat.set_shader_parameter("color", col)
		_trick_glow_mat.set_shader_parameter("strength", (0.7 + 1.3 * want) * trick_gain)
	if on != _trick_glow_on:
		_trick_glow_on = on
		var body := _car.get_node_or_null("Body")
		if body:
			for mi in body.find_children("*", "MeshInstance3D", true, false):
				var g := mi as MeshInstance3D
				if on:
					g.material_overlay = _trick_glow_mat
				elif g.material_overlay == _trick_glow_mat:
					g.material_overlay = (_car.get_meta("mud_overlay") if _car.has_meta("mud_overlay") else null)   # (Dec 8: the mud stays)


func _update_launch(delta: float) -> void:
	# (Nov 19, Rauel) The charge's look builds slightly through the charge and
	# leaves a clear jump for GO: hot spots with a subtle pulse, short
	# intermittent exhaust flickers, occasional tiny sparks, pale tyre smoke
	# (dust on dirt) while the rear wheels spin. Fewer far away (LaunchFx).
	var lfx := _car.launch_fx if _car.launch_fx and is_instance_valid(_car.launch_fx) else null
	var charge := lfx.charge_fx if lfx else _car.launch_charge
	var lod := lfx.lod_fx if lfx else 1.0
	var spin := lfx.spin if lfx else charge
	if (charge > 0.0 or spin > 0.0) and _rev_spots.is_empty():
		_build_launch()
	if _rev_spots.is_empty():
		return
	var on := charge > 0.01 and lod > 0.0
	for spot in _rev_spots:
		spot.visible = on
		if on:
			spot.scale = Vector3.ONE * charge * (0.8 + 0.12 * sin(_t * 14.0))
	_rev_light.light_energy = charge * (1.1 + 0.25 * sin(_t * 14.0)) * lod if on else 0.0
	_side_left = maxf(_side_left - delta, 0.0)
	for sp in _rev_sparks:
		sp.emitting = on and charge > 0.3 and randf() < 0.12 * lod
	for f in _side_flames:
		# Full jets after GO; short flickers now and then while it charges.
		f.emitting = _side_left > 0.0 or (on and randf() < (0.12 + 0.3 * charge) * lod)
		f.speed_scale = 1.0 if _side_left > 0.0 else 0.5
		f.scale = Vector3.ONE * (1.25 if _side_left > 0.0 else 0.5 + 0.25 * charge)
	_burst_go = maxf(_burst_go - delta, 0.0)
	var smoking := (spin > 0.3 or _burst_go > 0.0) and lod > 0.0
	for sm in _tyre_smoke:
		# (Fewer far away: it puffs on and off.)
		sm.emitting = smoking and (lod >= 1.0 or randf() < lod)
		if smoking:
			var dirt := _car.surface in ["dirt", "grass", "sand", "gravel", "snow", "mud"]
			sm.color = Color(0.62, 0.5, 0.34, 0.4) if dirt else Color(0.86, 0.86, 0.86, 0.32)


func _cone(radius: float, length: float, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = length
	c.radial_segments = 12
	c.rings = 1
	c.cap_bottom = false
	c.cap_top = false
	m.mesh = c
	var mat := _glow_material()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cylinders stand on Y; lay it along +Z (backward) with its base at 0.
	m.rotation_degrees.x = 90.0
	m.position = Vector3(0, 0, length * 0.5)
	m.set_meta("color", color)
	m.set_meta("length", length)
	if parent:
		parent.add_child(m)
		return m
	_jet.add_child(m)
	_jet_mats.append(mat)
	return m


func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


func _glow_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 60
	p.lifetime = 0.3
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	_spark_mat = _glow_material()
	quad.material = _spark_mat
	p.mesh = quad
	p.direction = Vector3(0, 0.6, 1)   # backward and up, in the car's frame
	p.spread = 35.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3(0, -22, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = SPARK_ORANGE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


func _make_flame(size: float, hot: Color, edge: Color, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 28
	p.lifetime = life
	p.local_coords = true   # the flame stays attached to the exhaust
	var ft := VFX.tex("flame_puff_0")
	if ft:
		# Rauel's flame puff (Oct 11) on the bits fluttering off the jet.
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * 4.0
		var fm := _glow_material()
		fm.albedo_texture = ft
		q.material = fm
		p.mesh = q
		p.angle_min = 0.0
		p.angle_max = 360.0
	else:
		var sphere := SphereMesh.new()
		sphere.radius = size
		sphere.height = size * 2.0
		sphere.radial_segments = 8
		sphere.rings = 4
		sphere.material = _glow_material()
		p.mesh = sphere
	p.direction = Vector3(0, 0.05, 1)   # straight out the back
	p.spread = 8.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3.ZERO
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, hot)
	ramp.set_color(1, edge)
	p.color_ramp = ramp
	return p


## (Nov 23, Rauel Q26) The replay's speed: the effects run with it (held
## fast-forward makes them faster too).
var time_k := 1.0


func set_time_k(k: float) -> void:
	if is_equal_approx(k, time_k):
		return
	time_k = k
	for p in find_children("*", "CPUParticles3D", true, false):
		(p as CPUParticles3D).speed_scale = k
	if _holder and _holder != self:
		for p in _holder.find_children("*", "CPUParticles3D", true, false):
			(p as CPUParticles3D).speed_scale = k


func _process(delta: float) -> void:
	if _car == null:
		return
	delta *= time_k
	_t += delta
	var surge := _car.is_surging()
	var drifting := _car.is_drifting and _car.is_on_floor() and _car.speed > 8.0
	var full := _car.boost >= 99.9 or surge
	var stage := _car.drift_stage()
	_update_launch(delta)
	_update_trick_fx(delta)
	var revving := false   # (Nov 19: the charge has its own few sparks now)
	for s in _sparks:
		s.emitting = drifting or (surge and _car.is_on_floor()) or revving
		if revving and not drifting:
			s.color = SPARK_HOT
			s.scale_amount_min = 0.6
			s.scale_amount_max = 1.4
		elif surge or stage < 0 or not drifting:
			s.color = SPARK_BLUE if full else SPARK_ORANGE
			s.scale_amount_min = 0.6
			s.scale_amount_max = 1.4
		else:
			s.color = STAGE_COLORS[stage]
			s.scale_amount_min = 0.6 * STAGE_SCALE[stage]
			s.scale_amount_max = 1.4 * STAGE_SCALE[stage]
	if surge != _surging:
		_surging = surge
		_flame.color_ramp = _flame_ramps[1 if surge else 0]
		var outer: Color = Color(0.3, 0.6, 1.0) if surge else _jet_outer.get_meta("color")
		var inner: Color = Color(0.85, 0.95, 1.0) if surge else _jet_inner.get_meta("color")
		_jet_mats[0].albedo_color = Color(outer.r, outer.g, outer.b, 0.85)
		_jet_mats[1].albedo_color = Color(inner.r, inner.g, inner.b, 0.85)
	var turbo := _car.is_turbo()
	_update_arcs(turbo, delta)
	if surge:
		_glow.light_energy = 1.6 + 0.8 * sin(Time.get_ticks_msec() * 0.05)
	else:
		_glow.light_energy = _arc_on * (0.5 + 0.9 * randf()) * (1.6 if _car.is_hyper else 1.0)
	if _exhausts:
		_exhausts.tick(turbo, surge, delta)
	else:
		_flame.emitting = turbo
		_update_jet(turbo, delta)
	_hover_on = move_toward(_hover_on, 1.0 if _car.is_hovering else 0.0, delta * 8.0)
	for m in _hover_jets:
		m.get_parent().visible = _hover_on > 0.01
		var k := _hover_on * (0.8 + 0.2 * sin(_t * 60.0 + m.get_index()))
		m.scale = Vector3(1.0, k, 1.0)
		m.position.y = -0.16 * k


## (Nov 27, Rauel) Boost out of this car's own exhausts (BoostExhausts)
## instead of the one flame in the middle of the back, if it has them.
func use_exhausts(car_id: String) -> void:
	if not BoostExhausts.has_spots(car_id) or _holder == null:
		return
	_exhausts = BoostExhausts.new()
	_holder.add_child(_exhausts)
	_exhausts.set_meta("car_fx", true)   # (not the car's shape: Car._is_effect)
	_exhausts.build(self, _car, car_id)
	_jet.visible = false
	_flame.emitting = false


## The steady flame: grows in when boosting, stays centered on the exhaust,
## and only its tip flickers and sways.
func _update_jet(on: bool, delta: float) -> void:
	_jet_on = move_toward(_jet_on, 1.0 if on else 0.0, delta * (8.0 if on else 5.0))
	_jet.visible = _jet_on > 0.01
	if not _jet.visible:
		return
	var flicker := 0.85 + 0.12 * sin(_t * 47.0) + 0.08 * sin(_t * 83.0 + 1.3)
	for m in [_jet_outer, _jet_inner]:
		var length: float = m.get_meta("length")
		var k: float = _jet_on * flicker * (1.15 if _surging else 1.0)
		m.scale = Vector3(1.0, k, 1.0)   # the cone's height is its local Y
		m.position.z = length * 0.5 * k
	# Sway the tip a little; the base stays put because it's the pivot.
	_jet.rotation = Vector3(0.05 * sin(_t * 23.0), 0.07 * sin(_t * 31.0 + 0.7), 0.0)


func _on_scraping(amount: float, point: Vector3, normal: Vector3) -> void:
	_scrape_amount = amount
	_scrape_sparks.emitting = amount > 0.05 and _car.speed > 4.0
	if not _scrape_sparks.emitting:
		return
	_scrape_sparks.global_position = point
	# Backward along the car, up, and away from the wall (in the car's frame).
	var away := _car.global_basis.inverse() * normal
	_scrape_sparks.direction = (Vector3(0, 0.3, 1.0 if _car.speed >= 0.0 else -1.0) + away * 0.6).normalized()
	_scrape_sparks.speed_scale = 0.7 + 0.6 * amount


## Electric static while boosting: a few jagged arcs crawling over the body
## and trailing off the back, redrawn every few hundredths of a second.
func _update_arcs(on: bool, delta: float) -> void:
	_arc_on = move_toward(_arc_on, 1.0 if on else 0.0, delta * (10.0 if on else 4.0))
	_arc_t -= delta
	if _arc_on <= 0.01:
		if _arc_t > -1.0:
			_arc_mesh.clear_surfaces()
			_arc_t = -2.0
		return
	if _arc_t > 0.0:
		return
	_arc_t = 0.035
	_arc_mesh.clear_surfaces()
	var L := _car.model_length
	var lift: float = _car._shell_lift
	var hw := L * 0.25
	var top := L * 0.27 + lift
	var bottom := lift * 0.6 + L * 0.04
	var hyper := _car.is_hyper
	var count := maxi(int(round((7.0 if not hyper else 11.0) * _arc_on)), 1)
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var c := Color(0.55, 0.8, 1.0) if randf() < 0.7 else Color(0.85, 0.7, 1.0)
		if hyper and randf() < 0.5:
			c = Color(0.75, 0.55, 1.0)
		c *= 0.9 + randf() * 0.6
		var a: Vector3
		var b: Vector3
		var r := randf()
		if r < 0.45:
			# Over the body: from a point on the roof/sides toward the back.
			a = Vector3(randf_range(-hw, hw), randf_range(bottom + (top - bottom) * 0.4, top), randf_range(-L * 0.45, L * 0.3))
			b = a + Vector3(randf_range(-0.25, 0.25), randf_range(-0.15, 0.1), randf_range(0.2, 0.6)) * L * 0.5
		elif r < 0.8:
			# Down a side, toward the wheels.
			var sx := -1.0 if randf() < 0.5 else 1.0
			a = Vector3(sx * hw * randf_range(0.8, 1.05), randf_range(bottom, top), randf_range(-L * 0.45, L * 0.45))
			b = a + Vector3(sx * randf_range(0.0, 0.15), -randf_range(0.15, 0.4), randf_range(-0.1, 0.35)) * L * 0.5
		else:
			# Trailing off the back.
			a = Vector3(randf_range(-hw, hw) * 0.7, randf_range(bottom, top * 0.8), L * 0.48)
			b = a + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.25), randf_range(0.4, 0.9)) * L * 0.6
		_bolt(a, b, L * 0.018 * (1.4 if hyper else 1.0), c)
	_arc_mesh.surface_end()


func _bolt(a: Vector3, b: Vector3, width: float, c: Color) -> void:
	var n := 7
	var dir := b - a
	var len := dir.length()
	if len < 0.01:
		return
	dir /= len
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.1:
		side = dir.cross(Vector3.RIGHT)
	side = side.normalized()
	var other := dir.cross(side).normalized()
	var pts: Array[Vector3] = [a]
	for k in range(1, n):
		var t := float(k) / n
		var jitter := side * randf_range(-1, 1) + other * randf_range(-1, 1)
		pts.append(a + dir * len * t + jitter * len * 0.12)
	pts.append(b)
	for k in n:
		var p := pts[k]
		var q := pts[k + 1]
		var w := width * (1.0 - float(k) / n * 0.6)
		for axis in [side, other]:
			# Two crossed ribbons, so the arc reads from any angle.
			var o: Vector3 = axis * w
			for v in [p - o, p + o, q + o, p - o, q + o, q - o]:
				_arc_mesh.surface_set_color(c)
				_arc_mesh.surface_add_vertex(v)
