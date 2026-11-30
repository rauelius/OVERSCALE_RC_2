extends RhythmVenue
## Hubbard Park (Nov 22, Rauel: "close to the real one in my town as possible";
## design/nov22-lounge-stages.md Q5-Q8): the James J. Barry Bandshell in
## Meriden, built 1956 of rustic fieldstone. Two square stone towers (the
## left one taller), a stone back wall with two brown doors, a flat sloped
## canopy between them with a blank grey sign and flag bunting, a low concrete
## stage. A summer evening, the sun going down; the lawn with its path and big
## trees, Castle Craig on the hill behind; families on blankets and lawn chairs.

const TREES := ["res://assets/openworld/trees/leafy_a.res", "res://assets/openworld/trees/leafy_b.res"]

var _flies: Array[MeshInstance3D] = []
var _fly_seed: Array[Vector3] = []
var _t := 0.0


func _init() -> void:
	walkers = 3
	cheers = true
	ambience = "res://assets/sfx/park_loop.ogg"
	ambience_db = -22.0
	haze = 0.006
	spot_height = 3.72
	spot_z = -2.85
	card_cam = [Vector3(0.0, 2.3, 8.2), Vector3(0.0, 2.6, -5.0)]
	_crowd_layout()


func build(stage: Node3D) -> void:
	st = stage
	_sky()
	_ground()
	_shell()
	_trees()
	_castle_craig()
	_audience_props()
	_fireflies()


func update(delta: float, _beat: float, _mood: float, _hype: float, _playing: bool) -> void:
	_t += delta
	for i in _flies.size():
		var s := _fly_seed[i]
		var f := _flies[i]
		f.position = s + Vector3(sin(_t * 0.4 + i) * 0.8, sin(_t * 0.7 + i * 1.7) * 0.25, cos(_t * 0.33 + i * 0.6) * 0.8)
		var glow := maxf(sin(_t * 1.3 + i * 2.1), 0.0)
		f.scale = Vector3.ONE * (0.25 + glow)


# ------------------------------------------------------------ the evening
func _sky() -> void:
	var e := sky_environment(Color(0.2, 0.27, 0.52), Color(1.0, 0.6, 0.36), Color(0.12, 0.16, 0.09), Color(0.62, 0.55, 0.55), 0.55)
	e.fog_enabled = true
	e.fog_light_color = Color(0.62, 0.5, 0.55)
	e.fog_density = 0.0006
	e.fog_sky_affect = 0.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-13.0, -32.0, 0.0)   # low, from the audience's left
	sun.light_color = Color(1.0, 0.7, 0.45)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	st.add_child(sun)


func _ground() -> void:
	var lawn := shader_mat("hp_lawn", "res://shaders/lawn.gdshader", {"grass_a": Color(0.3, 0.5, 0.17), "grass_b": Color(0.22, 0.4, 0.12), "stripe": 3.0})
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	mesh(plane, Vector3(0, 0, 0), lawn)
	var conc := mat("hp_concrete", Color(0.6, 0.58, 0.54), 0.9)
	# The concrete apron along the front, and the path out across the lawn
	# (it bends off to the left, as in the photo).
	box(Vector3(15.6, 0.04, 1.4), Vector3(0, 0.02, -1.9), conc)
	box(Vector3(1.7, 0.04, 8.0), Vector3(0.4, 0.02, 2.8), conc)
	box(Vector3(1.7, 0.04, 30.0), Vector3(-3.6, 0.02, 21.0), conc, -0.26)
	# A lamp post on the right.
	var pole := mat("hp_pole", Color(0.45, 0.46, 0.48), 0.5, 0.6)
	cyl(0.07, 5.2, Vector3(8.6, 2.6, -1.2), pole)


# ------------------------------------------------------------ the band shell
func _shell() -> void:
	var stone := shader_mat("hp_stone", "res://shaders/fieldstone.gdshader", {"size": 0.2})
	var conc := mat("hp_slab", Color(0.66, 0.64, 0.6), 0.85)
	var y := RhythmStage3D.FLOOR_Y
	# The stage: a low concrete slab with two steps along the front.
	box(Vector3(9.8, y, 4.3), Vector3(0, y * 0.5, -4.75), conc)
	box(Vector3(8.6, y * 0.66, 0.32), Vector3(0, y * 0.33, -2.44), conc)
	box(Vector3(8.6, y * 0.33, 0.32), Vector3(0, y * 0.165, -2.12), conc)
	# The back wall, and two brown doors in it.
	box(Vector3(9.8, 4.0, 0.36), Vector3(0, 2.0, -7.0), stone)
	var door := mat("hp_door", Color(0.36, 0.2, 0.13), 0.7)
	for x in [-0.7, 3.5]:
		box(Vector3(0.62, 1.3, 0.05), Vector3(x, y + 0.65, -6.8), door)
		box(Vector3(0.74, 0.08, 0.06), Vector3(x, y + 1.34, -6.8), conc)
	# The two towers; the left one taller and forward, as in the photo.
	var cap := mat("hp_cap", Color(0.58, 0.55, 0.5), 0.85)
	box(Vector3(2.5, 6.5, 3.8), Vector3(-6.15, 3.25, -5.0), stone)
	box(Vector3(2.62, 0.12, 3.92), Vector3(-6.15, 6.56, -5.0), cap)
	box(Vector3(2.3, 5.5, 3.4), Vector3(6.05, 2.75, -5.3), stone)
	box(Vector3(2.42, 0.12, 3.52), Vector3(6.05, 5.56, -5.3), cap)
	# The canopy between them: a flat roof sloping down to the front, its
	# fascia with a blank grey sign (Q6).
	var roof := mat("hp_roof", Color(0.4, 0.4, 0.41), 0.7, 0.3)
	var under := mat("hp_soffit", Color(0.3, 0.29, 0.28), 0.9)
	var len := Vector2(4.2, 0.75).length()
	var slab := BoxMesh.new()
	slab.size = Vector3(9.8, 0.16, len)
	var r := mesh(slab, Vector3(0, 4.68, -4.95), roof)
	r.rotation.x = atan2(0.75, 4.2)
	var soff := BoxMesh.new()
	soff.size = Vector3(9.8, 0.02, len)
	var s := mesh(soff, Vector3(0, 4.59, -4.95), under)
	s.rotation.x = atan2(0.75, 4.2)
	box(Vector3(9.9, 0.56, 0.14), Vector3(0, 4.18, -2.82), roof)
	box(Vector3(2.4, 0.34, 0.03), Vector3(0, 4.2, -2.74), mat("hp_sign", Color(0.68, 0.68, 0.67), 0.6))
	# Flag bunting: along the fascia and on the towers' fronts.
	for x in [-3.7, -1.85, 1.85, 3.7]:
		_fan(Vector3(x, 3.9, -2.72), 0.34)
	_fan(Vector3(-6.15, 4.6, -3.08), 0.38)


## A half-round flag bunting fan hanging from `top`: blue at the top, then
## red, white, red.
func _fan(top: Vector3, r: float) -> void:
	var cols := [Color(0.12, 0.2, 0.55), Color(0.78, 0.12, 0.14), Color(0.95, 0.95, 0.93), Color(0.78, 0.12, 0.14)]
	var radii := [0.0, 0.36, 0.56, 0.76, 1.0]
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for b in 4:
		sf.set_color(cols[b])
		for k in n:
			var a0 := PI + PI * float(k) / n
			var a1 := PI + PI * float(k + 1) / n
			var d0 := Vector3(cos(a0), sin(a0), 0)
			var d1 := Vector3(cos(a1), sin(a1), 0)
			var i0: float = radii[b] * r
			var o0: float = radii[b + 1] * r
			for v in [d0 * i0, d1 * o0, d0 * o0, d0 * i0, d1 * i0, d1 * o0]:
				sf.set_normal(Vector3(0, 0, 1))
				sf.add_vertex(v)
	var m := vc_mat("hp_bunting", 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh(sf.commit(), top, m)


# ------------------------------------------------------------ trees and hill
func _trees() -> void:
	var leaf := vc_mat("hp_tree", 0.95)
	var near := [
		[Vector3(-11.5, 0, -9.0), 12.0], [Vector3(-15.0, 0, -2.0), 13.0], [Vector3(-12.0, 0, 7.0), 11.0],
		[Vector3(11.0, 0, -11.0), 13.0], [Vector3(14.5, 0, -1.5), 12.0], [Vector3(13.0, 0, 9.0), 10.0],
		[Vector3(-5.0, 0, -14.0), 11.0], [Vector3(3.0, 0, -16.0), 12.5], [Vector3(-17.0, 0, 16.0), 12.0],
		[Vector3(18.0, 0, 18.0), 11.0],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1956
	for t in near:
		var mi := mesh(load(TREES[rng.randi() % 2]), t[0], leaf)
		mi.scale = Vector3.ONE * float(t[1])
		mi.rotation.y = rng.randf() * TAU
	# The woods all round, farther off.
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = load(TREES[k])
		mm.instance_count = 70
		for i in 70:
			var a := rng.randf_range(-PI * 0.95, PI * 0.95) - PI * 0.5
			var d := rng.randf_range(32.0, 75.0)
			var p := Vector3(cos(a) * d, 0, sin(a) * d * 0.8 - 6.0)
			if p.z > 12.0 and absf(p.x) < 20.0:
				p.x += 30.0 * signf(p.x + 0.01)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(11.0, 17.0)), p))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = leaf
		st.add_child(mmi)


## Castle Craig on the Hanging Hills behind the band shell: the stone tower
## on its cliff above the woods.
func _castle_craig() -> void:
	var hill := mat("hp_hill", Color(0.12, 0.22, 0.1), 0.95)
	var cliff := mat("hp_cliff", Color(0.3, 0.26, 0.24), 0.95)
	var ridge := Vector3(-30, -45, -170)
	var h := sphere(1.0, ridge, hill)
	h.scale = Vector3(170, 100, 80)
	var h2 := sphere(1.0, Vector3(110, -45, -200), hill)
	h2.scale = Vector3(130, 85, 80)
	var top := ridge + Vector3(20, 100 - 5, 30)
	# (The trap-rock cliff: a dark knob under the tower.)
	var knob := sphere(1.0, top + Vector3(0, -6, 6), cliff)
	knob.scale = Vector3(16, 9, 12)
	var stone := shader_mat("hp_craig", "res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.58, 0.54, 0.48), "stone_b": Color(0.48, 0.45, 0.4), "joint": Color(0.34, 0.32, 0.3), "block": Vector2(1.6, 0.8), "joint_w": 0.08})
	cyl(4.2, 19.0, top + Vector3(0, 9.5, 0), stone, 3.8)
	cyl(4.9, 2.0, top + Vector3(0, 19.6, 0), stone, 4.9)
	for k in 10:
		var a := TAU * float(k) / 10.0
		box(Vector3(1.4, 1.4, 1.0), top + Vector3(cos(a) * 4.5, 21.2, sin(a) * 4.5), stone, -a)


func _fireflies() -> void:
	var glow := mat("hp_firefly", Color(1.0, 0.9, 0.4), 0.5, 0.0, 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26:
		var p := Vector3(rng.randf_range(-12, 12), rng.randf_range(0.6, 2.4), rng.randf_range(-1, 14))
		if absf(p.x) < 6.0 and p.z < 1.0:
			p.z += 4.0
		_flies.append(sphere(0.035, p, glow))
		_fly_seed.append(p)


# ------------------------------------------------------------ the audience
## Families on blankets (sitting, so lower) and on lawn chairs, leaving the
## path clear. Blankets and chairs are built in build() from the same list.
var _blankets: Array = []
var _chairs: Array = []


func _crowd_layout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	for row in 4:
		for col in 6:
			var x := -8.0 + col * 3.1 + rng.randf_range(-0.5, 0.5) + (row % 2) * 1.2
			var z := 0.4 + row * 2.4 + rng.randf_range(-0.4, 0.4)
			if absf(x - 0.4) < 1.6:
				continue   # (the path)
			if (row + col) % 3 == 2:
				_chairs.append(Vector3(x, 0, z))
				crowd_watch.append(Vector3(x - 0.35, -0.12, z))
				crowd_watch.append(Vector3(x + 0.35, -0.12, z))
			else:
				_blankets.append(Vector3(x, 0, z))
				var n := 2 + rng.randi() % 2
				for k in n:
					crowd_watch.append(Vector3(x - 0.45 + k * 0.45, -0.3, z + rng.randf_range(-0.2, 0.25)))
	# A few on their feet at the sides, and wanderers on the path.
	for p in [Vector3(-9.5, 0, -0.6), Vector3(9.4, 0, 0.2), Vector3(10.2, 0, 4.5)]:
		crowd_watch.append(p)
	crowd_spots = [Vector3(0.4, 0, 1.0), Vector3(0.2, 0, 5.5), Vector3(-1.8, 0, 9.5), Vector3(0.6, 0, 3.0), Vector3(-6.5, 0, -1.6), Vector3(6.8, 0, -1.6)]


func _audience_props() -> void:
	var cols := [Color(0.72, 0.15, 0.15), Color(0.2, 0.36, 0.62), Color(0.85, 0.7, 0.25), Color(0.3, 0.55, 0.32), Color(0.9, 0.9, 0.88)]
	var i := 0
	for p: Vector3 in _blankets:
		var b := box(Vector3(1.7, 0.02, 1.25), p + Vector3(0, 0.02, 0), mat("hp_blanket_%d" % (i % cols.size()), cols[i % cols.size()], 0.95), (i % 3 - 1) * 0.12)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i += 1
	var frame := mat("hp_chair_frame", Color(0.75, 0.76, 0.78), 0.4, 0.7)
	var cloth := [mat("hp_chair_a", Color(0.15, 0.4, 0.6), 0.9), mat("hp_chair_b", Color(0.75, 0.35, 0.15), 0.9)]
	var j := 0
	for p: Vector3 in _chairs:
		for side in [-0.35, 0.35]:
			var c := p + Vector3(side, 0, 0)
			box(Vector3(0.5, 0.05, 0.45), c + Vector3(0, 0.3, 0.05), cloth[j % 2])
			var back := box(Vector3(0.5, 0.55, 0.05), c + Vector3(0, 0.55, 0.3), cloth[j % 2])
			back.rotation.x = 0.25
			for dx in [-0.24, 0.24]:
				box(Vector3(0.03, 0.3, 0.03), c + Vector3(dx, 0.15, 0.05), frame)
		j += 1
