extends RhythmVenue
## I-91 Convoy (Nov 22, Rauel: design/nov22-lounge-stages.md Q13-Q20, Q33,
## Q37): each player on a black stage deck (railings and lights) bolted to the
## roof of a full-size version of their own signature car, rolling north on
## I-91 through Hartford at sunset. Staggered like a parade: guitar (the lead)
## and the singer in front, bass and drums behind. The skyline and the
## gold-domed capitol on the left, the Connecticut River on the right, light
## traffic; people in passing cars honk and wave, people on the overpasses
## cheer. Lucius & Jozi share one deck (they're one player).
##
## The band stands where it always does; the road is below them, and
## everything around moves past (SPEED) and wraps round.

const SPEED := 15.0                 # units a second (about 60 mph at world scale)
const CAR_LEN := 2.65               # a full-size car (4.6 m at world scale)
const DECK := Vector3(1.9, 0.08, 2.5)
const DRUM_DECK := Vector3(2.6, 0.08, 3.0)
const LANE := 2.1
const MAX_ROOF := 1.2               # the tallest roof under a deck
const PASS_SPEED := 1.8             # how fast passing cars catch up
const ROAD_L := Vector2(-5.25, 7.35)   # our side: six lanes, x
const FAR_L := Vector2(-15.2, -6.6)    # the other side
## The parade (lanes 1, 2, 4, 5; the middle one is under the note highway).
const FORMATION := {"guitar": Vector3(-2.1, 0, -3.0), "mic": Vector3(4.2, 0, -3.3),
	"bass": Vector3(-4.2, 0, -6.9), "drums": Vector3(2.1, 0, -7.2)}

var road_y := -0.9
var _movers: Array = []             # [node, speed, wrap from, wrap to]
var _road_mat: ShaderMaterial
var _scroll := 0.0
var _edge_mat: StandardMaterial3D
var _fans: Array = []               # overpass crowds: ShaderMaterials
var _passers: Array = []            # [node, arm, honked]
var _horn: AudioStreamPlayer
var _cheer: AudioStreamPlayer
var _bridges: Array[Node3D] = []
var _bridge_cheered := {}
var _t := 0.0


func _init() -> void:
	walkers = 0
	cheers = true
	strips = false
	truss = false
	haze = 0.0
	ambience = "res://assets/sfx/highway_loop.ogg"
	ambience_db = -16.0
	spot_height = 1.9
	spot_z = -0.6
	slots = FORMATION.duplicate()
	for role in FORMATION:
		var p: Vector3 = FORMATION[role]
		var back := (DRUM_DECK.z if role == "drums" else DECK.z) * 0.5 - (0.35 if role == "drums" else 0.0)
		beam_spots.append(Vector3(p.x, RhythmStage3D.FLOOR_Y + 2.0, p.z - back + 0.15))
		back_spots.append(Vector3(p.x, RhythmStage3D.FLOOR_Y + 0.9, p.z - back - 0.1))
	card_cam = [Vector3(8.5, 4.6, 5.5), Vector3(-2.5, 1.2, -7.0)]


func build(stage: Node3D) -> void:
	st = stage
	_sky()
	_band_cars()
	_road()
	_roadside()
	_overpasses()
	_traffic()
	_hartford()
	_river()
	_sounds()


func update(delta: float, beat: float, mood: float, hype: float, playing: bool) -> void:
	_t += delta
	_scroll += SPEED * delta
	_road_mat.set_shader_parameter("scroll", _scroll)
	for m: Array in _movers:
		var n: Node3D = m[0]
		n.position.z -= float(m[1]) * delta
		if n.position.z < float(m[2]):
			n.position.z += float(m[3])
	# The decks' edge lights pulse on the beat.
	_edge_mat.emission_energy_multiplier = 1.2 + beat * (1.5 + mood * 2.5)
	for f: ShaderMaterial in _fans:
		f.set_shader_parameter("beat", beat)
		f.set_shader_parameter("energy", (0.4 + mood * 0.6) if playing else 0.3)
		f.set_shader_parameter("hype", hype)
	# Passing cars: a wave out of the window, a honk as they draw level.
	for p: Array in _passers:
		var car: Node3D = p[0]
		var arm: Node3D = p[1]
		car.position.z += PASS_SPEED * delta   # (catching up, then gone ahead)
		if car.position.z > 30.0:
			car.position.z -= 140.0
		arm.rotation.z = -0.9 + sin(_t * 9.0 + car.position.z) * 0.6
		var level := car.position.z > -5.0 and car.position.z < -1.0
		if level and not p[2]:
			p[2] = true
			_honk(car.position.z)
		elif car.position.z < -20.0:
			p[2] = false
	# The overpass crowd cheers as the convoy goes under.
	for b in _bridges:
		var under := absf(b.position.z + 3.0) < 6.0
		if under and not _bridge_cheered.get(b, false):
			_bridge_cheered[b] = true
			if _cheer and _cheer.is_inside_tree():
				_cheer.play()
		elif not under:
			_bridge_cheered[b] = false


# ------------------------------------------------------------ sunset
func _sky() -> void:
	var e := sky_environment(Color(0.18, 0.22, 0.48), Color(1.0, 0.55, 0.3), Color(0.1, 0.12, 0.08), Color(0.62, 0.52, 0.55), 0.6)
	e.fog_enabled = true
	e.fog_light_color = Color(0.75, 0.55, 0.5)
	e.fog_density = 0.0018
	e.fog_sky_affect = 0.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-9.0, -78.0, 0.0)   # low in the west, on the left
	sun.light_color = Color(1.0, 0.66, 0.4)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	st.add_child(sun)


# ------------------------------------------------------------ the parade
func _band_cars() -> void:
	var plan: Dictionary = st.get("lineup_plan")
	var built: Array = []
	var top := 0.0
	for role in FORMATION:
		var id := str(plan.get(role, ""))
		var car := _car_of(id)
		if car == null:
			continue
		# (A very tall one, like the Bee Mobile, is made a little smaller so
		# the decks stay low.)
		var r := float(car.get_meta("roof"))
		if r > MAX_ROOF:
			car.scale = Vector3.ONE * (MAX_ROOF / r)
			car.set_meta("roof", MAX_ROOF)
		built.append([role, car])
		top = maxf(top, float(car.get_meta("roof")))
	# The road sits so the tallest car's deck is at the band's floor.
	road_y = RhythmStage3D.FLOOR_Y - DECK.y - top - 0.18
	var black := mat("cv_deck", Color(0.05, 0.05, 0.055), 0.5, 0.3)
	var rail := mat("cv_rail", Color(0.08, 0.08, 0.09), 0.35, 0.8)
	_edge_mat = mat("cv_edge", Color(1.0, 0.62, 0.2), 0.4, 0.0, 1.6)
	for b: Array in built:
		var role: String = b[0]
		var car: Node3D = b[1]
		var p: Vector3 = FORMATION[role]
		var size := DRUM_DECK if role == "drums" else DECK
		var cz := p.z + (0.35 if role == "drums" else 0.0)
		car.position = Vector3(p.x, road_y, cz)
		st.add_child(car)
		var roof := road_y + float(car.get_meta("roof"))
		var deck_y := RhythmStage3D.FLOOR_Y - size.y * 0.5
		box(size, Vector3(p.x, deck_y, cz), black)
		# The frame down to the roof.
		var leg_h := maxf(deck_y - size.y * 0.5 - roof, 0.02)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				box(Vector3(0.07, leg_h, 0.07), Vector3(p.x + sx * 0.38, roof + leg_h * 0.5, cz + sz * size.z * 0.3), black)
		box(Vector3(0.9, 0.06, size.z * 0.7), Vector3(p.x, roof + 0.03, cz), black)
		# Railings on the back and sides; lights along every edge.
		var y0 := RhythmStage3D.FLOOR_Y
		var hx := size.x * 0.5 - 0.04
		var hz := size.z * 0.5 - 0.04
		box(Vector3(size.x, 0.04, 0.04), Vector3(p.x, y0 + 0.52, cz - hz), rail)
		for sx in [-1.0, 1.0]:
			box(Vector3(0.04, 0.04, size.z), Vector3(p.x + sx * hx, y0 + 0.52, cz), rail)
			for k in 5:
				box(Vector3(0.035, 0.52, 0.035), Vector3(p.x + sx * hx, y0 + 0.26, cz - hz + k * (hz * 2.0) / 4.0), rail)
		for k in 4:
			box(Vector3(0.035, 0.52, 0.035), Vector3(p.x - hx + k * (hx * 2.0) / 3.0, y0 + 0.26, cz - hz), rail)
		box(Vector3(size.x, 0.03, 0.03), Vector3(p.x, y0 - 0.02, cz + size.z * 0.5), _edge_mat)
		box(Vector3(size.x, 0.03, 0.03), Vector3(p.x, y0 - 0.02, cz - size.z * 0.5), _edge_mat)
		for sx in [-1.0, 1.0]:
			box(Vector3(0.03, 0.03, size.z), Vector3(p.x + sx * size.x * 0.5, y0 - 0.02, cz), _edge_mat)
		# A light mast at the back.
		cyl(0.035, 1.95, Vector3(p.x, y0 + 0.97, cz - hz + 0.15), rail)


## A full-size copy of the driver's signature car, facing +z (the way the
## convoy goes), its roof height in meta "roof".
func _car_of(driver_id: String) -> Node3D:
	var d: Dictionary = Roster.driver(driver_id)
	var cars: Array = d.get("cars", [])
	if cars.is_empty():
		return null
	var c: Dictionary = Garage.car(str(cars[0]))
	if c.is_empty() or not ResourceLoader.exists(str(c.model)):
		return null
	var holder := Node3D.new()
	holder.name = "Car_" + driver_id
	var inst := (load(str(c.model)) as PackedScene).instantiate() as Node3D
	holder.add_child(inst)
	var rig := RCRig.attach(inst, "real", c.paint)
	var box := RCRig.bounds(inst)
	var k := CAR_LEN / maxf(maxf(box.size.x, box.size.z), 0.001)
	inst.scale = Vector3.ONE * k
	var centre := box.get_center() * k
	inst.position = Vector3(-centre.x, -box.position.y * k, -centre.z)
	RCCar.make_paintable(inst, c.paint)
	if rig:
		rig.set_paint(c.paint)
	holder.rotation.y = PI   # (the models face -z)
	# The roof: the highest point over the middle of the car (not a wing,
	# a mast or a spoiler).
	var top := 0.0
	var mid := box.get_center()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var xf := _rel(mi, inst)
		for si in mi.mesh.get_surface_count():
			var verts = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in verts:
				var w := xf * v
				if absf(w.x - mid.x) < box.size.x * 0.22 and absf(w.z - mid.z) < box.size.z * 0.18:
					top = maxf(top, w.y)
	var roof := (top - box.position.y) * k if top > 0.0 else box.size.y * k
	holder.set_meta("roof", roof)
	return holder


static func _rel(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = node
	while x != null and x != root:
		t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


# ------------------------------------------------------------ the road
const ROAD_SHADER := """
shader_type spatial;
// I-91 (Nov 22): asphalt, lane lines dashing past (scroll), edge lines.
uniform float scroll = 0.0;
uniform vec2 our_side = vec2(-5.25, 7.35);
uniform vec2 far_side = vec2(-15.2, -6.6);
uniform float lane = 2.1;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float x, float at, float w) { return 1.0 - smoothstep(w * 0.5, w * 0.5 + 0.02, abs(x - at)); }
void fragment() {
	vec2 p = vec2(wpos.x, wpos.z + scroll);
	float n = hash(floor(p * 9.0)) * 0.5 + hash(floor(p * 2.3)) * 0.5;
	vec3 col = vec3(0.2, 0.2, 0.21) * (0.85 + 0.25 * n);
	float dash = step(fract(p.y / 5.4), 0.4);
	float m = 0.0;
	float y = 0.0;
	for (int i = 1; i < 6; i++) {
		m = max(m, line(p.x, our_side.x + lane * float(i), 0.1) * dash);
	}
	for (int i = 1; i < 4; i++) {
		m = max(m, line(p.x, far_side.x + lane * float(i), 0.1) * dash);
	}
	m = max(m, line(p.x, our_side.y - 0.25, 0.12));
	m = max(m, line(p.x, far_side.x + 0.25, 0.12));
	y = max(line(p.x, our_side.x + 0.25, 0.12), line(p.x, far_side.y - 0.25, 0.12));
	col = mix(col, vec3(0.88, 0.88, 0.85), m);
	col = mix(col, vec3(0.9, 0.72, 0.15), y);
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
"""


func _road() -> void:
	_road_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = ROAD_SHADER
	_road_mat.shader = sh
	_road_mat.set_shader_parameter("our_side", ROAD_L)
	_road_mat.set_shader_parameter("far_side", FAR_L)
	var len := 900.0
	box(Vector3(ROAD_L.y - ROAD_L.x + 1.2, 0.1, len), Vector3((ROAD_L.x + ROAD_L.y) * 0.5, road_y - 0.05, 100), _road_mat)
	box(Vector3(FAR_L.y - FAR_L.x + 1.2, 0.1, len), Vector3((FAR_L.x + FAR_L.y) * 0.5, road_y - 0.05, 100), _road_mat)
	# The median and the outside: concrete barriers.
	var conc := mat("cv_barrier", Color(0.62, 0.61, 0.58), 0.9)
	box(Vector3(0.5, 0.48, len), Vector3((ROAD_L.x + FAR_L.y) * 0.5 - 0.1, road_y + 0.24, 100), conc)
	box(Vector3(0.24, 0.62, len), Vector3((ROAD_L.x + FAR_L.y) * 0.5 - 0.1, road_y + 0.31, 100), conc)
	box(Vector3(0.4, 0.48, len), Vector3(ROAD_L.y + 0.8, road_y + 0.24, 100), conc)
	box(Vector3(0.4, 0.48, len), Vector3(FAR_L.x - 0.8, road_y + 0.24, 100), conc)
	# Ground either side.
	var grass := mat("cv_grass", Color(0.2, 0.3, 0.13), 0.95)
	box(Vector3(600, 0.1, len), Vector3(-310 + FAR_L.x - 1.0, road_y - 0.4, 100), grass)


func _roadside() -> void:
	var pole := mat("cv_pole", Color(0.5, 0.51, 0.53), 0.5, 0.7)
	var lamp := mat("cv_lamp", Color(1.0, 0.85, 0.55), 0.3, 0.0, 3.0)
	var gap := 30.0
	var n := 14
	for side in [(ROAD_L.x + FAR_L.y) * 0.5 - 0.1, ROAD_L.y + 0.8]:
		for i in n:
			var g := Node3D.new()
			g.position = Vector3(side, road_y, -150.0 + i * gap + (15.0 if side > 0.0 else 0.0))
			st.add_child(g)
			var post := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.09
			cm.height = 5.6
			post.mesh = cm
			post.material_override = pole
			post.position.y = 2.8
			g.add_child(post)
			var dirs := [-1.0, 1.0] if side < 0.0 else [-1.0]
			for dx in dirs:
				var arm := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(1.6, 0.06, 0.08)
				arm.mesh = bm
				arm.material_override = pole
				arm.position = Vector3(dx * 0.8, 5.55, 0)
				g.add_child(arm)
				var head := MeshInstance3D.new()
				var hm := BoxMesh.new()
				hm.size = Vector3(0.45, 0.08, 0.2)
				head.mesh = hm
				head.material_override = lamp
				head.position = Vector3(dx * 1.55, 5.5, 0)
				g.add_child(head)
			_movers.append([g, SPEED, -150.0, n * gap])
	# A green sign gantry now and then (blank).
	var g2 := Node3D.new()
	g2.position = Vector3(0, road_y, 120.0)
	st.add_child(g2)
	var green := mat("cv_sign", Color(0.05, 0.36, 0.2), 0.6)
	var white := mat("cv_sign_edge", Color(0.9, 0.9, 0.88), 0.6)
	for x in [ROAD_L.x - 0.4, ROAD_L.y + 0.6]:
		_part(g2, Vector3(0.18, 6.4, 0.18), Vector3(x, 3.2, 0), pole)
	_part(g2, Vector3(ROAD_L.y - ROAD_L.x + 1.2, 0.3, 0.3), Vector3((ROAD_L.x + ROAD_L.y) * 0.5, 6.2, 0), pole)
	for x in [-2.6, 3.4]:
		_part(g2, Vector3(3.3, 1.6, 0.08), Vector3(x, 5.2, 0.2), white)
		_part(g2, Vector3(3.15, 1.45, 0.1), Vector3(x, 5.2, 0.2), green)
	_movers.append([g2, SPEED, -160.0, 420.0])


func _part(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------ overpasses
func _overpasses() -> void:
	var conc := mat("cv_bridge", Color(0.6, 0.58, 0.55), 0.9)
	var rail := mat("cv_bridge_rail", Color(0.35, 0.36, 0.38), 0.5, 0.6)
	var span := Vector2(FAR_L.x - 4.0, ROAD_L.y + 5.0)
	for i in 2:
		var b := Node3D.new()
		b.position = Vector3(0, road_y, 90.0 + i * 300.0)
		st.add_child(b)
		var w := span.y - span.x
		var deck_y := 4.3
		_part(b, Vector3(w, 0.6, 3.2), Vector3((span.x + span.y) * 0.5, deck_y, 0), conc)
		_part(b, Vector3(w, 0.5, 0.18), Vector3((span.x + span.y) * 0.5, deck_y + 0.55, 1.5), rail)
		_part(b, Vector3(w, 0.5, 0.18), Vector3((span.x + span.y) * 0.5, deck_y + 0.55, -1.5), rail)
		for x in [span.x + 0.5, (ROAD_L.x + FAR_L.y) * 0.5 - 0.1, span.y - 0.5]:
			_part(b, Vector3(0.9, deck_y, 1.6), Vector3(x, deck_y * 0.5, 0), conc)
		# People along the near railing, cheering (the crowd's own look).
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = RhythmShow3D._person_mesh()
		var count := 16
		mm.instance_count = count
		var rng := RandomNumberGenerator.new()
		rng.seed = 91 + i
		for k in count:
			var x := lerpf(span.x + 2.0, span.y - 2.0, (float(k) + rng.randf_range(0.0, 0.6)) / count)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.05)), Vector3(x, deck_y + 0.3, -1.25)))
			mm.set_instance_color(k, RhythmShow3D.CROWD_CLOTHES[rng.randi() % RhythmShow3D.CROWD_CLOTHES.size()])
			mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), rng.randf(), 0.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var fm := ShaderMaterial.new()
		fm.shader = load("res://shaders/crowd3d.gdshader")
		mmi.material_override = fm
		b.add_child(mmi)
		_fans.append(fm)
		_bridges.append(b)
		_movers.append([b, SPEED, -120.0, 600.0])


# ------------------------------------------------------------ traffic
func _traffic() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	var paints := [Color(0.75, 0.1, 0.1), Color(0.9, 0.9, 0.9), Color(0.1, 0.1, 0.12), Color(0.2, 0.35, 0.7), Color(0.6, 0.62, 0.65), Color(0.15, 0.4, 0.25)]
	# The other way: light traffic going south.
	for i in 6:
		var v := Node3D.new()
		var lane_x := FAR_L.x + LANE * (0.5 + float(i % 4))
		v.position = Vector3(lane_x, road_y, -60.0 + i * 95.0 + rng.randf_range(0, 40))
		TrafficLook._model(v, str(TrafficLook.CARS[rng.randi() % TrafficLook.CARS.size()]), CAR_LEN, paints[rng.randi() % paints.size()])
		st.add_child(v)
		_movers.append([v, SPEED * 2.0, -200.0, 600.0])
	# Our way, in the outside lane: they catch up slowly, honk and wave.
	for i in 2:
		var v := Node3D.new()
		v.position = Vector3(ROAD_L.y - LANE * 0.5, road_y, -40.0 - i * 60.0)
		v.rotation.y = PI
		TrafficLook._model(v, str(TrafficLook.CARS[(i * 3 + 1) % TrafficLook.CARS.size()]), CAR_LEN, paints[(i * 2 + 1) % paints.size()])
		st.add_child(v)
		# Someone leaning out of the window, waving.
		var arm := Node3D.new()
		arm.position = Vector3(-0.42, 0.78, -0.1)
		v.add_child(arm)
		var a := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.38, 0.08, 0.08)
		a.mesh = am
		a.position = Vector3(-0.19, 0, 0)
		a.material_override = mat("cv_skin", Color(0.85, 0.62, 0.48), 0.8)
		arm.add_child(a)
		_passers.append([v, arm, false])


# ------------------------------------------------------------ Hartford
func _hartford() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1636
	var win := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = WINDOWS_SHADER
	win.shader = sh
	var cols := [Color(0.55, 0.52, 0.5), Color(0.42, 0.45, 0.5), Color(0.6, 0.5, 0.4), Color(0.3, 0.34, 0.4)]
	for i in 34:
		var x := -rng.randf_range(75.0, 230.0)
		var z := rng.randf_range(-360.0, 120.0)
		var h := rng.randf_range(10.0, 42.0) * (1.4 if absf(z + 130.0) < 90.0 else 0.8)
		var w := rng.randf_range(8.0, 18.0)
		var m := win.duplicate() as ShaderMaterial
		m.set_shader_parameter("wall", cols[i % cols.size()])
		m.set_shader_parameter("seed", rng.randf() * 10.0)
		box(Vector3(w, h, rng.randf_range(8.0, 16.0)), Vector3(x, road_y + h * 0.5 - 2.0, z), m)
	# The tall tower with the pyramid top.
	var tower := win.duplicate() as ShaderMaterial
	tower.set_shader_parameter("wall", Color(0.72, 0.68, 0.6))
	var tz := -110.0
	box(Vector3(14, 66, 14), Vector3(-95, road_y + 31, tz), tower)
	var pyr := CylinderMesh.new()
	pyr.top_radius = 0.0
	pyr.bottom_radius = 9.6
	pyr.height = 14.0
	pyr.radial_segments = 4
	var pm := mesh(pyr, Vector3(-95, road_y + 71, tz), mat("cv_pyramid", Color(0.6, 0.56, 0.5), 0.7))
	pm.rotation.y = PI * 0.25
	var beacon := mat("cv_beacon", Color(1.0, 0.95, 0.8), 0.3, 0.0, 5.0)
	sphere(0.9, Vector3(-95, road_y + 78.5, tz), beacon)
	# The State Capitol: pale stone, a tall drum and the gold dome.
	var stone := mat("cv_capitol", Color(0.85, 0.82, 0.74), 0.8)
	var gold := mat("cv_gold", Color(1.0, 0.78, 0.3), 0.25, 1.0)
	var cp := Vector3(-120, road_y, -175)
	box(Vector3(56, 14, 24), cp + Vector3(0, 7, 0), stone)
	box(Vector3(12, 22, 12), cp + Vector3(-22, 11, 0), stone)
	box(Vector3(12, 22, 12), cp + Vector3(22, 11, 0), stone)
	cyl(7.5, 14.0, cp + Vector3(0, 21, 0), stone)
	for k in 12:
		var a := TAU * k / 12.0
		cyl(0.5, 10.0, cp + Vector3(cos(a) * 7.8, 21, sin(a) * 7.8), mat("cv_column", Color(0.92, 0.9, 0.84), 0.7))
	var dome := sphere(7.6, cp + Vector3(0, 28, 0), gold)
	dome.scale = Vector3(1, 1.25, 1)
	cyl(1.6, 4.0, cp + Vector3(0, 38.5, 0), gold)
	sphere(0.9, cp + Vector3(0, 41.2, 0), gold)
	# Trees along the road's edge.
	var leaf := vc_mat("cv_tree", 0.95)
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = load(["res://assets/openworld/trees/leafy_a.res", "res://assets/openworld/trees/leafy_b.res"][k])
		mm.instance_count = 40
		for i in 40:
			var p := Vector3(-rng.randf_range(20.0, 40.0), road_y - 0.4, rng.randf_range(-300.0, 200.0))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(8.0, 12.0)), p))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = leaf
		st.add_child(mmi)


const WINDOWS_SHADER := """
shader_type spatial;
// City blocks at sunset: a wall colour, rows of windows, some lit warm.
uniform vec3 wall : source_color = vec3(0.5, 0.5, 0.52);
uniform float seed = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wnrm);
	vec2 p = n.x > n.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y);
	vec2 cell = floor(p / vec2(2.2, 2.6));
	vec2 f = fract(p / vec2(2.2, 2.6));
	float glass = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.8);
	if (n.y > 0.7) { glass = 0.0; }
	float lit = step(0.72, hash(cell + seed));
	vec3 g = mix(vec3(0.12, 0.14, 0.2), vec3(0.5, 0.42, 0.35), 0.3);
	ALBEDO = mix(wall, g, glass);
	EMISSION = vec3(1.0, 0.75, 0.4) * glass * lit * 1.4;
	ROUGHNESS = mix(0.85, 0.15, glass);
	METALLIC = glass * 0.3;
}
"""


# ------------------------------------------------------------ the river
func _river() -> void:
	var water := mat("cv_water", Color(0.2, 0.28, 0.4), 0.06, 0.4)
	box(Vector3(260, 0.1, 900), Vector3(ROAD_L.y + 22.0 + 130.0, road_y - 2.2, 100), water)
	# The bank down to it.
	var bank := mat("cv_bank", Color(0.22, 0.3, 0.14), 0.95)
	var slope := box(Vector3(16, 0.2, 900), Vector3(ROAD_L.y + 9.0, road_y - 1.1, 100), bank)
	slope.rotation.z = -atan2(2.2, 14.0)
	var far := mat("cv_far_bank", Color(0.16, 0.22, 0.12), 0.95)
	box(Vector3(200, 3.0, 900), Vector3(ROAD_L.y + 280.0 + 100.0, road_y - 1.5, 100), far)
	var leaf := vc_mat("cv_tree", 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = load("res://assets/openworld/trees/leafy_a.res")
	mm.instance_count = 60
	for i in 60:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(9.0, 14.0)), Vector3(ROAD_L.y + rng.randf_range(286.0, 320.0), road_y, rng.randf_range(-350.0, 200.0))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = leaf
	st.add_child(mmi)
	# A long stone bridge across, far ahead.
	var stone := mat("cv_bridge_stone", Color(0.6, 0.55, 0.48), 0.9)
	var bz := -260.0
	box(Vector3(260, 1.6, 8), Vector3(ROAD_L.y + 150.0, road_y + 2.6, bz), stone)
	for k in 9:
		box(Vector3(3, 4.2, 8), Vector3(ROAD_L.y + 30.0 + k * 28.0, road_y - 0.2, bz), stone)


# ------------------------------------------------------------ sounds
func _sounds() -> void:
	_horn = AudioStreamPlayer.new()
	_horn.stream = _horn_stream()
	_horn.volume_db = -11.0
	_horn.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	st.add_child(_horn)
	_cheer = AudioStreamPlayer.new()
	_cheer.stream = load("res://assets/sfx/crowd_cheer.wav")
	_cheer.volume_db = -12.0
	_cheer.bus = _horn.bus
	st.add_child(_cheer)


func _honk(_z: float) -> void:
	if _horn and _horn.is_inside_tree():
		_horn.pitch_scale = randf_range(0.92, 1.08)
		_horn.play()


## A car horn made here (two tones, beep-beep): no file needed.
static func _horn_stream() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var total := int(rate * 0.62)
	data.resize(total * 2)
	for i in total:
		var t := float(i) / rate
		var on := (t < 0.2) or (t > 0.3 and t < 0.6)
		var env := 0.0
		if on:
			var t0 := t if t < 0.25 else t - 0.3
			env = minf(t0 / 0.01, 1.0) * minf(((0.2 if t < 0.25 else 0.3) - t0) / 0.02, 1.0)
		var s := 0.0
		for f in [415.0, 520.0]:
			s += signf(sin(TAU * f * t)) * 0.18 + sin(TAU * f * 2.0 * t) * 0.06
		var v := int(clampf(s * env, -1.0, 1.0) * 26000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


# ------------------------------------------------------------ cameras
## Helicopter and chase-car shots (Q19).
func shot(kind: String, _s: Dictionary) -> Dictionary:
	var side := -1.0 if randf() < 0.5 else 1.0
	match kind:
		"sweep":   # the helicopter, coming round the front
			return {"from": Vector3(-11.0 * side, 8.0, 9.0), "to": Vector3(-4.0 * side, 7.0, 12.0), "at_from": Vector3(0.0, 0.6, -4.8), "at_to": Vector3(0.5 * side, 0.8, -4.8), "fov": 50.0}
		"high":    # the helicopter, high off to the side
			return {"from": Vector3(16.0 * side, 11.0, 2.0), "to": Vector3(15.0 * side, 10.0, -8.0), "at_from": Vector3(0.0, 0.4, -4.5), "at_to": Vector3(0.0, 0.4, -5.5), "fov": 48.0}
		"track":   # the chase car alongside
			return {"from": Vector3(ROAD_L.y - LANE * 0.5, 1.15, 1.5), "to": Vector3(ROAD_L.y - LANE * 0.5, 1.2, -8.0), "at_from": Vector3(2.0, 1.2, -3.4), "at_to": Vector3(1.5, 1.2, -7.2), "fov": 50.0}
		"pull_out":   # the chase car ahead, dropping back
			return {"from": Vector3(0.0, 1.5, -0.5), "to": Vector3(0.0, 2.6, 7.0), "at_from": Vector3(0.0, 1.2, -4.6), "at_to": Vector3(0.0, 1.0, -4.8), "fov": 56.0}
	return {}
