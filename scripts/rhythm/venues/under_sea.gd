extends RhythmVenue
## Under the Sea (Nov 22, Rauel: "like a reverse aquarium with the fish on the
## outside"; design/nov22-lounge-stages.md Q24-Q27): a dry glass dome on the
## sea floor with the band inside under warm stage lights. Outside, the
## Finale's sea life: whales, turtles, squid, manta rays, eels, dolphins,
## fish schools, kelp and coral, in blue-green water with light rays coming
## down. The fish crowd closer to the glass as you play well.

const LIFE := "res://assets/models/finale/"
const CENTRE := Vector3(0.0, 0.0, -3.6)
const DOME_R := 9.2

var _schools: Array = []      # [Swimmers, base radii per fish]
var _bubbles: Array[MeshInstance3D] = []
var _rng := RandomNumberGenerator.new()
var _close := 0.0


func _init() -> void:
	walkers = 0
	cheers = false   # (the fish are the crowd)
	ambience = "res://assets/sfx/underwater_loop.wav"
	ambience_db = -15.0
	haze = 0.01
	card_cam = [Vector3(2.2, 1.9, 3.0), Vector3(-0.6, 2.4, -6.0)]
	_rng.seed = 1112


func build(stage: Node3D) -> void:
	st = stage
	_water()
	_seabed()
	_dome()
	_stage_floor()
	_life()
	_fish()
	_bubbles_up()


func update(delta: float, _beat: float, mood: float, hype: float, playing: bool) -> void:
	# Playing well (the show's mood, and cheers) draws the fish in.
	var want := clampf(mood * 0.9 + hype * 0.4, 0.0, 1.0) if playing else 0.0
	_close = lerpf(_close, want, 1.0 - exp(-0.6 * delta))
	for s: Array in _schools:
		var sw: Node3D = s[0]
		var base: Array = s[1]
		var i := 0
		for f in sw.get_children():
			var b: Vector2 = base[i]
			var k := lerpf(1.0, (DOME_R + 1.2) / maxf(b.x, b.y), _close)
			f.set_meta("rx", b.x * k)
			f.set_meta("rz", b.y * k)
			i += 1
	for b in _bubbles:
		b.position.y += delta * (0.8 + fmod(b.position.x * 7.3, 0.6))
		b.position.x += sin(b.position.y * 1.7) * delta * 0.2
		if b.position.y > 26.0:
			b.position.y = 0.2


# ------------------------------------------------------------ the water
func _water() -> void:
	var e := environment(Color(0.02, 0.17, 0.24), Color(0.35, 0.55, 0.65), 0.7)
	e.fog_enabled = true
	e.fog_light_color = Color(0.04, 0.27, 0.36)
	e.fog_light_energy = 1.0
	e.fog_density = 0.028
	e.fog_sky_affect = 1.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-72.0, 20.0, 0.0)
	sun.light_color = Color(0.55, 0.85, 0.95)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	st.add_child(sun)
	# Light rays coming down from the surface.
	var sh := load("res://shaders/light_shaft.gdshader")
	for i in 12:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("color", Color(0.6, 0.95, 1.0))
		m.set_shader_parameter("strength", 0.06)
		var c := CylinderMesh.new()
		c.top_radius = _rng.randf_range(1.0, 2.2)
		c.bottom_radius = c.top_radius * 1.8
		c.height = 1.0
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(11.0, 32.0)
		var mi := mesh(c, Vector3(cos(a) * d, 15.0, CENTRE.z + sin(a) * d), m)
		mi.scale = Vector3(1, 34.0, 1)
		mi.rotation = Vector3(0.18, 0, 0.1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _seabed() -> void:
	var sand := mat("us_sand", Color(0.62, 0.58, 0.44), 0.95)
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	mesh(plane, Vector3(0, -0.02, 0), sand)
	var kelp := mat("us_kelp", Color(0.2, 0.42, 0.18), 0.8)
	var corals := [Color(0.95, 0.4, 0.45), Color(0.98, 0.65, 0.25), Color(0.6, 0.35, 0.85), Color(0.3, 0.8, 0.75)]
	var rock := mat("us_rock", Color(0.35, 0.36, 0.38), 0.95)
	for i in 260:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(DOME_R + 1.5, 70.0)
		var p := Vector3(cos(a) * d, 0, CENTRE.z + sin(a) * d)
		if i % 3 == 0:
			var h := _rng.randf_range(3.0, 11.0)
			var k := box(Vector3(0.35, 1.0, 0.12), p + Vector3(0, h * 0.5, 0), kelp, _rng.randf() * TAU)
			k.scale = Vector3(1, h, 1)
		elif i % 3 == 1:
			var r := _rng.randf_range(0.4, 1.4)
			var c := sphere(1.0, p + Vector3(0, r * 0.3, 0), mat("us_coral_%d" % (i % 4), corals[i % 4], 0.7))
			c.scale = Vector3(r, r * 0.7, r)
		else:
			var r := _rng.randf_range(0.6, 2.4)
			var c := sphere(1.0, p + Vector3(0, r * 0.25, 0), rock)
			c.scale = Vector3(r, r * 0.6, r)


# ------------------------------------------------------------ the dome
func _dome() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.92, 1.0, 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.2
	glass.rim_enabled = true
	glass.rim = 0.6
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := SphereMesh.new()
	s.radius = DOME_R
	s.height = DOME_R * 2.0
	s.is_hemisphere = true
	s.radial_segments = 64
	s.rings = 24
	var d := mesh(s, CENTRE, glass)
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The frame: ribs over the top and rings round it, brass-coloured.
	var frame := mat("us_frame", Color(0.6, 0.48, 0.3), 0.35, 0.85)
	for i in 6:
		_rib(float(i) / 6.0 * PI, frame)
	for h in [0.0, 0.45, 0.8]:
		var y: float = DOME_R * sin(h * PI * 0.5) if h > 0.0 else 0.15
		var r := sqrt(maxf(DOME_R * DOME_R - y * y, 0.0))
		var t := TorusMesh.new()
		t.inner_radius = r - 0.09
		t.outer_radius = r + 0.09
		t.rings = 96
		mesh(t, CENTRE + Vector3(0, y, 0), frame)
	# The base: a heavy ring on the sand. (Nov 29, Rauel: the band's feet were
	# sunk to the ankles. It was a solid 0.5 m disc over the whole floor, 10 cm
	# above the stage; now a real ring round the dome's edge only.)
	var base := TorusMesh.new()
	base.inner_radius = DOME_R - 0.1
	base.outer_radius = DOME_R + 0.35
	base.rings = 96
	var bm := mesh(base, CENTRE + Vector3(0, 0.25, 0), mat("us_base", Color(0.3, 0.32, 0.34), 0.5, 0.7))
	bm.scale.y = 0.5 / (base.outer_radius - base.inner_radius)


## Half a great circle over the top of the dome, at angle `a` round it.
func _rib(a: float, m: Material) -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 40
	var sides := 6
	var r := 0.07
	var dir := Vector3(cos(a), 0, sin(a))
	var rings: Array = []
	for i in segs + 1:
		var t := PI * float(i) / segs
		var p := dir * cos(t) * DOME_R + Vector3.UP * sin(t) * DOME_R
		var tan := (-dir * sin(t) + Vector3.UP * cos(t)).normalized()
		var n1 := p.normalized()
		var n2 := tan.cross(n1).normalized()
		var ring: Array = []
		for k in sides:
			var b := TAU * float(k) / sides
			var n := (n1 * cos(b) + n2 * sin(b)).normalized()
			ring.append([p + n * r, n])
		rings.append(ring)
	for i in segs:
		for k in sides:
			var k2 := (k + 1) % sides
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k], rings[i + 1][k2], rings[i][k2]]:
				sf.set_normal(v[1])
				sf.add_vertex(v[0])
	mesh(sf.commit(), CENTRE, m)


func _stage_floor() -> void:
	var y := RhythmStage3D.FLOOR_Y
	# The dome's dry floor, and the stage on it (the same shape as the cafe's,
	# so the edge lights line up).
	cyl(DOME_R - 0.05, 0.12, CENTRE + Vector3(0, 0.06, 0), mat("us_floor", Color(0.32, 0.27, 0.22), 0.6))
	var s := RhythmStage3D.STAGE
	# (Nov 29: its top at FLOOR_Y, where the band stands; it was 6 cm higher.)
	box(Vector3(s.size.x, y, s.size.y), Vector3(s.position.x + s.size.x * 0.5, y * 0.5, s.position.y + s.size.y * 0.5), mat("us_stage", Color(0.16, 0.17, 0.2), 0.4, 0.6))
	# Warm lamps inside the glass.
	for p in [Vector3(-5.5, 2.6, -1.0), Vector3(5.5, 2.6, -1.0), Vector3(0.0, 5.5, -3.0)]:
		var o := OmniLight3D.new()
		o.position = p
		o.light_color = Color(1.0, 0.75, 0.45)
		o.light_energy = 2.2
		o.omni_range = 8.0
		st.add_child(o)


# ------------------------------------------------------------ sea life
func _creature(file: String, at: Vector3, props: Dictionary) -> Node3D:
	if not ResourceLoader.exists(LIFE + file):
		return null
	var n := Node3D.new()
	n.set_script(load("res://scripts/story/finale_creature.gd"))
	n.set("model", load(LIFE + file))
	for k in props:
		n.set(k, props[k])
	n.position = at
	st.add_child(n)
	return n


func _life() -> void:
	var c := CENTRE
	_creature("whale.glb", c + Vector3(0, 15.0, 0), {"length": 14.0, "anim": "Swim", "anim_speed": 0.5, "radius": 38.0, "speed": 3.2, "bob": 1.0, "bank": 6.0, "phase": 0.6})
	_creature("whale.glb", c + Vector3(8, 19.0, -10), {"length": 12.0, "anim": "Swim", "anim_speed": 0.5, "radius": 52.0, "speed": 3.0, "clockwise": true, "bob": 1.2, "bank": 6.0, "phase": 3.4})
	for i in 4:
		_creature("turtle.glb", c + Vector3(0, _rng.randf_range(3.0, 8.0), 0), {"length": _rng.randf_range(1.8, 2.8), "radius": _rng.randf_range(13.0, 22.0),
			"speed": _rng.randf_range(1.2, 1.8), "clockwise": i % 2 == 0, "bob": 0.6, "bank": 10.0, "phase": _rng.randf() * TAU})
	_creature("giant_squid.glb", c + Vector3(0, 11.0, 0), {"length": 8.0, "face": 180.0, "radius": 28.0, "speed": 1.6, "clockwise": true, "bob": 1.2, "phase": 1.0})
	for i in 3:
		_creature("manta_ray.glb", c + Vector3(0, _rng.randf_range(5.0, 11.0), 0), {"length": _rng.randf_range(4.0, 5.5), "anim": "Swim", "anim_speed": 0.7,
			"radius": _rng.randf_range(16.0, 26.0), "speed": 2.4, "clockwise": i % 2 == 1, "bob": 1.0, "bank": 14.0, "phase": _rng.randf() * TAU})
	for i in 2:
		_creature("eel.glb", c + Vector3(0, 0.8, 0), {"length": 4.0, "radius": _rng.randf_range(12.0, 16.0), "speed": 1.8, "clockwise": i == 1, "bob": 0.3, "phase": _rng.randf() * TAU})
	for i in 2:
		_creature("dolphin.glb", c + Vector3(0, _rng.randf_range(6.0, 9.0), 0), {"length": 3.2, "radius": _rng.randf_range(15.0, 19.0), "speed": 4.5,
			"clockwise": i == 0, "bob": 1.5, "bank": 12.0, "phase": _rng.randf() * TAU})


## Schools of little fish going round the dome (Swimmers), each remembering
## its own loop so they can come in close.
func _fish() -> void:
	var cols := [Color(0.95, 0.75, 0.2), Color(0.4, 0.6, 0.85), Color(0.9, 0.45, 0.3), Color(0.85, 0.85, 0.9), Color(0.3, 0.8, 0.7)]
	var body := SphereMesh.new()
	body.radius = 0.5
	body.height = 1.0
	body.radial_segments = 8
	body.rings = 4
	for school in 5:
		var sw := Node3D.new()
		sw.set_script(load("res://scripts/swimmers.gd"))
		sw.position = CENTRE
		st.add_child(sw)
		var base: Array = []
		var speed := _rng.randf_range(0.18, 0.32) * (1.0 if school % 2 else -1.0)
		var ph := _rng.randf() * TAU
		var r0 := _rng.randf_range(12.0, 17.0)
		var y0 := _rng.randf_range(1.5, 7.0)
		var m := mat("us_fish_%d" % school, cols[school % cols.size()], 0.5, 0.2)
		for i in 14:
			var f := Node3D.new()
			var fm := MeshInstance3D.new()
			fm.mesh = body
			fm.material_override = m
			fm.scale = Vector3(0.16, 0.2, 0.46)
			f.add_child(fm)
			var r := Vector2(r0 + _rng.randf_range(-0.8, 0.8), r0 + _rng.randf_range(-0.8, 0.8))
			f.set_meta("rx", r.x)
			f.set_meta("rz", r.y)
			f.set_meta("speed", speed * _rng.randf_range(0.95, 1.05))
			f.set_meta("y", y0 + _rng.randf_range(-0.6, 0.6))
			f.set_meta("bob", 0.4)
			f.set_meta("phase", ph + _rng.randf_range(-0.12, 0.12))
			sw.add_child(f)
			base.append(r)
		_schools.append([sw, base])


func _bubbles_up() -> void:
	var b := mat("us_bubble", Color(0.85, 0.95, 1.0, 0.5), 0.1, 0.0, 0.4)
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 40:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(DOME_R + 0.8, 24.0)
		_bubbles.append(sphere(_rng.randf_range(0.04, 0.12), Vector3(cos(a) * d, _rng.randf_range(0.2, 26.0), CENTRE.z + sin(a) * d), b))
