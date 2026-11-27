extends "res://tools/track_kit.gd"
## Track: Falcon Field (Meriden, CT), from the Connecticut track bible
## part 2. The vertical track. Off the hangar roof, down onto the runway,
## the long run to the launch ramp → up onto the first giant drone (rotor
## wash on its deck, down the cargo hatch into its red-lit insides) → the
## drone chain: the cable walkway, the cargo drone's crate maze, the bare
## maintenance beam, round the maintenance drone's scaffolding, the hanging
## bridge → through the airliner flying in formation (nose door, cargo
## hold, up into the empty cabin, out the tail) → the racing drone's deck,
## the medical drone's tight white corridors, the open-frame drone's bare
## girders in the strongest wind → the long descent back onto the hangar
## roof, which is the finish.
## Concept pass (M7c, Oct 9; design/concepts/falcon_field.jpg): a sunny
## airport: a terminal with curved glass roofs and jet bridges, airliners at
## the gates, baggage trains and service trucks, the control tower dressed,
## yellow chevrons up the launch run; the drones with red-and-white rims,
## amber corner lights and glowing blue thrusters; a skyline on the horizon.
## Run: godot --headless --path . --script res://tools/build_falcon_field.gd

const ROOF := 22.0
const CP := preload("res://tools/concept_parts.gd")
const HANGAR := Rect2(-45, -2, 90, 64)
const AIRPORT := Rect2(-90, -300, 300, 420)
# Drone hulls: centre, size.
const D1 := [Vector3(135, 110, -520), Vector3(80, 22, 90)]
const D2 := [Vector3(-5, 102, -590), Vector3(70, 18, 60)]
const D3 := [Vector3(-150, 100, -662), Vector3(60, 26, 50)]
const D5 := [Vector3(-252, 108, -300), Vector3(70, 20, 100)]
const D6 := [Vector3(-200, 112, -170), Vector3(70, 18, 70)]
const PX := -260.0          # the airliner's centreline (x)
const P_NOSE := -629.0
const P_TAIL := -444.0
const P_Y := 112.0          # fuselage axis height
const P_R := 11.0
var arc_targets := {}


func _configure() -> void:
	OUT = "res://scenes/tracks/falcon_field.tscn"
	TRACK_ID = "falcon_field"
	TRACK_NAME = "Falcon Field"
	MUSIC = "falcon"
	KILL_HEIGHT = -10.0
	GRID_X0 = -440.0
	GRID_Z0 = -840.0
	GRID_X1 = 330.0
	GRID_Z1 = 260.0
	CELL = 6.0
	TERRAIN_SURFACE = "asphalt"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(AIRPORT.position.x, AIRPORT.position.y, AIRPORT.end.x, AIRPORT.end.y),
		"gravel": Color(0.6, 0.61, 0.6)}   # (Oct 9: a pale apron, not brown)
	SKY = {"top": Color(0.18, 0.42, 0.88), "horizon": Color(0.75, 0.86, 0.97), "ground": Color(0.3, 0.38, 0.25)}
	SUN = {"color": Color(1.0, 0.97, 0.9), "energy": 1.25, "rot": Vector3(-52, 160, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.6, "saturation": 1.2, "min_sun": 30.0, "nature": true, "kerbs": true}
	FOG = {"color": Color(0.78, 0.86, 0.95), "density": 0.0002}
	CHECKPOINTS = ["start", "runway_mid", "d1_top", "d1_core", "d2_crates", "d3_north", "hold", "cabin", "d5_fast", "d6_zig", "d7_frame"]
	PADS = [["runway", 20.0, -6.0], ["runway_mid", 30.0, 6.0], ["d5_s1", 4.0, 0.0], ["c5", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.55], [2, 3, 0.6], [6, 7, 0.4], [8, 9, 0.5]]
	AMBIENCE_SPOTS = [["Airfield", Vector3(100, 0, -60)]]
	WIND_DB = -12.0
	ROAD_SIDE_COLOR = Color(0.45, 0.46, 0.5)


# ---------------------------------------------------------------- route
func _arc(from_name: String, from: Vector3, to: Vector3, t: float, w: float, steps := 10) -> void:
	arc_targets[from_name] = [to, t]
	var g := Vector3.DOWN * 30.0
	var s := from + Vector3.UP * 0.6
	var v := (to - s - 0.5 * g * t * t) / t
	for i in range(1, steps):
		var tt := t * float(i) / steps
		var q := s + v * tt + 0.5 * g * tt * tt
		if i == steps - 1:
			# The last guide point sits level with the landing, so the road's
			# curve meets the landing flat (no tilted slab poking through it).
			q.y = to.y + 0.3
		_pt(q.x, q.y, q.z, w, 24, "", 1, 0, 0)

func _route() -> void:
	# The hangar roof: the landing zone, the start/finish, the way down.
	_pt(-32, ROOF + 0.02, 30, 34, 13, "roof_land", 0, 0, 0)
	_pt(-5, ROOF + 0.02, 30, 24, 13, "start", 0, 0, 0)
	_pt(22, ROOF + 0.02, 30, 18, 13, "roof_east", 0, 0, 0)
	_pt(46, ROOF - 0.4, 30, 14, 13, "ramp_top", 0, 1, 3)
	_pt(80, 12.5, 34, 14, 13, "", 0, 1, 3)
	_pt(110, 4.0, 46, 14, 13, "", 0, 1, 3)
	# Sector 1: taxiway, then the runway: the longest straight in the game.
	_pt(130, 0.0, 28, 16, 0, "taxi", 0, 1, 0)
	_pt(136, 0, -20, 24, 0, "runway", 0, 1, 0)
	_pt(136, 0, -140, 24, 0, "runway_mid", 0, 1, 0)
	_pt(136, 0, -262, 24, 24, "runway_end", 0, 1, 3)
	_pt(136, 3.5, -300, 20, 24, "launch1", 1, 0, 0)
	_arc("launch1", Vector3(136, 3.5, -300), Vector3(135, 121.62, -486), 4.5, 14.0)
	# Sector 2: the first drone, the Aegis air fortress (Oct 12, Rauel's
	# model): land on its south apron, straight through between its twin
	# hulls under the three gateways, off the north apron. (Its own curbs
	# and hulls are the barriers; the road runs kerb to kerb, 14 wide.)
	var top: float = D1[0].y + D1[1].y * 0.5 + 0.02
	_pt(135, top, -486, 14, 24, "d1_land", 0, 0, 0)
	_pt(135, top, -506, 14, 24, "d1_top", 0, 0, 0)
	_pt(135, top, -530, 14, 24, "d1_core", 0, 0, 0)
	_pt(135, top, -556, 14, 24, "d1_in", 0, 0, 0)
	_pt(135, top, -576, 12, 24, "d1_exit", 0, 0, 3)
	# Sector 3: the drone chain. Off the north apron, round to the west and
	# down the cable walkway to the cargo drone.
	_pt(133, top - 0.6, -590, 10, 25, "", 0, 0, 3)
	_pt(121, 119.6, -600, 9, 25, "", 0, 0, 3)
	_pt(98, 116.5, -603, 8, 25, "c1", 0, 0, 3)
	_pt(70, 112, -598, 8, 25, "", 0, 0, 3)
	_pt(45, 107.5, -589, 8, 25, "", 0, 0, 3)
	_pt(26, 104.02, -579, 16, 24, "d2_in", 0, 0, 3)
	_pt(8, 104.02, -588, 20, 24, "d2_crates", 0, 0, 3)
	_pt(-12, 104.02, -596, 20, 24, "", 0, 0, 3)
	_pt(-30, 104.02, -603, 18, 24, "", 0, 0, 3)
	_pt(-44, 104.0, -607, 12, 24, "d2_exit", 0, 0, 3)
	# The bare maintenance beam: no rails.
	_pt(-70, 103.5, -618, 7, 25, "c2", 0, 0, 0)
	_pt(-98, 103, -632, 7, 25, "", 0, 0, 0)
	# Round the outside of the maintenance drone on its scaffolding.
	_pt(-114, 102.5, -644, 8, 25, "d3_scaffold", 0, 0, 3)
	_pt(-114.5, 102.5, -662, 8, 25, "", 0, 0, 3)
	_pt(-115.5, 103, -681, 8, 25, "", 0, 0, 3)
	_pt(-124, 103.5, -692.5, 8, 25, "d3_north", 0, 0, 3)
	_pt(-150, 104, -693, 8, 25, "", 0, 0, 3)
	_pt(-176, 104.5, -692.5, 8, 25, "", 0, 0, 3)
	_pt(-185.5, 104.5, -681, 8, 25, "d3_west", 0, 0, 3)
	_pt(-188, 104.8, -668, 8, 25, "", 0, 0, 3)
	# The hanging bridge to the airliner's dock.
	_pt(-200, 105, -662, 8, 25, "c3a", 1, 0, 0)
	_pt(-236, 106, -652, 8, 25, "c3b", 0, 0, 3)
	_pt(-254, 106.02, -646, 11, 24, "nose_dock", 0, 0, 3)
	# Sector 4: the airliner (its own floors; it flies in at the start).
	_pt(PX, 106.0, -628, 10, 24, "plane_in", 1, 0, 0)
	_pt(PX, 106.0, -600, 10, 24, "", 1, 0, 0)
	_pt(PX, 106.0, -575, 10, 24, "hold", 1, 0, 0)
	_pt(PX, 106.0, -553, 10, 24, "hold_end", 1, 0, 0)
	_pt(PX, 113.0, -523, 10, 24, "cabin_ramp", 1, 0, 0)
	_pt(PX, 113.0, -500, 9, 24, "cabin", 1, 0, 0)
	_pt(PX, 113.0, -476, 9, 24, "", 1, 0, 0)
	_pt(PX, 113.0, -456, 9, 24, "tail", 1, 0, 0)
	_pt(PX, 113.3, -447, 11, 24, "launch2", 1, 0, 0)
	var d5_top: float = D5[0].y + D5[1].y * 0.5 + 0.02
	_arc("launch2", Vector3(PX, 113.3, -447), Vector3(-256, d5_top + 0.6, -342), 1.8, 12.0, 8)
	# Sector 5: the racing drone's deck: fast, wind across it.
	_pt(-256, d5_top, -342, 20, 24, "d5_land", 0, 0, 3)
	_pt(-246, d5_top, -318, 18, 24, "d5_s1", 0, 0, 3)
	_pt(-232, d5_top, -296, 18, 24, "d5_fast", 0, 0, 3)
	_pt(-238, d5_top, -272, 18, 24, "", 0, 0, 3)
	_pt(-250, d5_top, -258, 16, 24, "d5_end", 0, 0, 3)
	_pt(-246, 117, -236, 11, 25, "c4", 0, 0, 3)
	_pt(-232, 115.5, -220, 11, 25, "", 0, 0, 3)
	# The medical drone: tight, bright, angular corridors.
	_pt(-218, 114.02, -198, 11, 24, "d6_in", 0, 0, 3)
	_pt(-217, 114.02, -186, 11, 24, "", 0, 0, 3)
	_pt(-196, 114.02, -183, 11, 24, "d6_zig", 0, 0, 3)
	_pt(-190, 114.02, -172, 11, 24, "", 0, 0, 3)
	_pt(-212, 114.02, -166, 11, 24, "d6_zag", 0, 0, 3)
	_pt(-213, 114.02, -153, 11, 24, "", 0, 0, 3)
	_pt(-191, 114.02, -146, 11, 24, "", 0, 0, 3)
	_pt(-184, 114.02, -128, 11, 24, "d6_exit", 0, 0, 3)
	_pt(-170, 118, -110, 11, 25, "c5", 0, 0, 3)
	_pt(-155, 123, -95, 11, 25, "", 0, 0, 3)
	# (Nov 21, Rauel: "almost impossible to finish that part") From the end
	# of the racing drone's deck to the last launch: at least 11 m wide (was
	# 7-10 m).
	# Sector 5b: the open-frame drone: bare girders, the strongest wind.
	_pt(-140, 127, -82, 11, 25, "d7", 0, 0, 0)
	_pt(-125, 131, -70, 11, 25, "", 0, 0, 0)
	_pt(-112, 134, -56, 11, 25, "d7_frame", 0, 0, 0)
	_pt(-108, 137, -42, 11, 25, "", 0, 0, 0)
	_pt(-100, 139, -31, 11, 24, "d7_lip", 0, 0, 3)
	_pt(-92, 140, -23, 11, 24, "launch3", 1, 0, 0)
	# Sector 6: the descent onto the hangar roof.
	_arc("launch3", Vector3(-92, 140, -23), Vector3(-34, ROOF + 0.62, 30), 3.0, 20.0, 12)
	_close()


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	return 1.0 + _noise(x * 0.5, z * 0.5) * 6.0 * smoothstep(100.0, 400.0, _rect_dist(x, z, AIRPORT))

func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	# The airfield is dead flat, flush with its open-edged roads.
	var dev := _rect_dist(x, z, AIRPORT)
	return lerpf(-0.15, maxf(h, 0.6), smoothstep(0.0, 40.0, dev))

func _edge_y(_x: float, _z: float) -> float:
	return 1.0


# ---------------------------------------------------------------- features
func _features() -> void:
	# (Nov 21, Rauel) A fall off the climb or the last jump: back to the
	# bottom of the climb (the medical drone's exit), a run-up to the ramp.
	RACE_EXTRA["rescue_sections"] = PackedVector3Array([Vector3(_nd("d6_exit"), road_len + 10.0, _nd("d6_exit"))])
	print("FALCON rescue section from %.0f, road %.0f" % [_nd("d6_exit"), road_len])
	_airfield()
	_hangar()
	_launch_ramp()
	_drone1()
	_connector_c1()
	_drone2()
	_beam_c2()
	_drone3()
	_airliner()
	_drone5()
	_drone6()
	_drone7()
	_sky_dressing()
	_launchers()
	_catches()
	_concept()


func _steel() -> StandardMaterial3D:
	return _mat(Color(0.55, 0.57, 0.6), 0.4, 0.7)


## Four arms out to rotor pods with spinning rotors and their wash.
## An open-ended tube (no end caps), for the airliner's fuselage.
func _tube(radius: float, height: float, segs := 16) -> CylinderMesh:
	var c := _cyl(radius, height, -1.0, segs)
	c.cap_top = false
	c.cap_bottom = false
	return c


func _rotors(spec: Array, parent: Node, reach := 24.0, pod_r := 9.0, col := Color(0.25, 0.25, 0.28)) -> Array:
	var c: Vector3 = spec[0]
	var s: Vector3 = spec[1]
	var y1 := c.y + s.y * 0.5
	var pods: Array = []
	var arm_mat := _mat(col, 0.5, 0.5)
	var blade_mat := _mat(Color(0.12, 0.12, 0.14), 0.6, 0.3)
	var disc_mat := _mat(Color(0.8, 0.85, 0.9, 0.12), 0.2)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner := Vector3(c.x + sx * s.x * 0.5, y1 - 3.0, c.z + sz * s.z * 0.5)
			var pod := corner + Vector3(sx, 0, sz).normalized() * reach + Vector3(0, 2.0, 0)
			var mid := (corner + pod) * 0.5
			var flat := pod - corner
			# Never with a pod, rotor or arm hanging in a road.
			var arm_xf := Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), mid)
			if not _box_clear(Transform3D(Basis.IDENTITY, pod + Vector3(0, 2.0, 0)), Vector3(pod_r * 2.0 + 2.0, 9.0, pod_r * 2.0 + 2.0), 1.0) \
					or not _box_clear(arm_xf, Vector3(3.0, 2.5, flat.length() + 4.0), 1.0):
				continue
			_own(_mi("Arm", _box(Vector3(3.0, 2.5, flat.length() + 4.0)), arm_mat, Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), mid)), parent)
			_own(_mi("Pod", _cyl(3.0, 7.0, 2.4, 12), arm_mat, Transform3D(Basis.IDENTITY, pod)), parent)
			_own(_mi("Ring", _cyl(pod_r + 1.0, 1.4, -1.0, 24), _mat(Color(0.9, 0.5, 0.1), 0.5, 0.3), Transform3D(Basis.IDENTITY, pod + Vector3(0, 3.0, 0))), parent)
			var rotor := Node3D.new()
			rotor.name = "Rotor"
			rotor.set_script(load("res://scripts/spinner.gd"))
			rotor.set("axis", Vector3.UP)
			rotor.set("speed", 2.5 * sx * sz)
			rotor.position = pod + Vector3(0, 4.2, 0)
			for k in 3:
				rotor.add_child(_mi("Blade", _box(Vector3(pod_r * 2.0, 0.25, 1.4)), blade_mat, Transform3D(Basis(Vector3.UP, k * PI / 3.0), Vector3.ZERO)))
			rotor.add_child(_mi("Disc", _cyl(pod_r, 0.1, -1.0, 24), disc_mat))
			_own(rotor, parent)
			pods.append(pod)
	_loop_at("RotorHum", "res://assets/sfx/rotor_loop.wav", c + Vector3(0, s.y * 0.5 + 6.0, 0), -4.0, 30.0, parent)
	return pods


func _loop_at(node_name: String, file: String, pos: Vector3, db: float, unit: float, parent: Node) -> void:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.stream = load(file)
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = unit * 6.0
	p.autoplay = true
	p.position = pos
	_own(p, parent)


func _wind(node_name: String, center: Vector3, size: Vector3, dir: Vector3, strength: float, parent: Node, radial := false, gust := 0.0) -> void:
	var w := Area3D.new()
	w.name = node_name
	w.set_script(load("res://scripts/wind_zone.gd"))
	w.set("size", size)
	w.set("direction", dir)
	w.set("radial", radial)
	w.set("strength", strength)
	w.set("gust", gust)
	w.position = center
	_own(w, parent)


func _dark(center: Vector3, size: Vector3, parent: Node, amb := 0.1) -> void:
	var z := Area3D.new()
	z.name = "Dark"
	z.set_script(load("res://scripts/dark_zone.gd"))
	z.set("size", size)
	z.set("ambient", amb)
	z.set("sun", 0.05)
	z.position = center
	_own(z, parent)


func _lights_along(node_name: String, d0: float, d1: float, every: float, lift: float, color: Color, energy: float, rng_m: float, parent: Node) -> void:
	var d := d0
	var k := 0
	while d < d1:
		_light("%s%d" % [node_name, k], _xform_on(d, 0.0, lift).origin, color, energy, rng_m, parent)
		d += every
		k += 1


# ---- Sector 1: the airfield
func _airfield() -> void:
	var g := _group("Airfield")
	var paint := _mat(Color(0.92, 0.92, 0.9), 0.8)
	# Threshold "piano keys" at both ends, runway numbers, edge lights.
	for spec in [["runway", 6.0, "02"], ["runway_end", -16.0, "20"]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		for k in 8:
			var lat := -10.0 + k * 2.85
			_own(_mi("Key", _box(Vector3(1.6, 0.03, 9.0)), paint, Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + (f[2] as Vector3) * lat + Vector3(0, 0.02, 0))), g)
		var fwd: Vector3 = f[1] if spec[2] == "02" else -(f[1] as Vector3)
		var l := _label(spec[2], (f[0] as Vector3) + fwd * 10.0 + Vector3(0, 0.05, 0), Vector3(0, 0, 1), 600, Color(0.95, 0.95, 0.92), g)
		l.transform = Transform3D(Basis.looking_at(Vector3.DOWN, fwd), l.transform.origin)
	var lamp := _mat(Color(1.0, 0.95, 0.75), 0.3, 0.0, 3.0)
	var blue := _mat(Color(0.3, 0.5, 1.0), 0.3, 0.0, 3.0)
	var d := _nd("runway", -10.0)
	while d < _nd("runway_end", -4.0):
		for s: float in [-1.0, 1.0]:
			_own(_mi("EdgeLight", _cyl(0.25, 0.6, -1.0, 6), lamp, _xform_on(d, s * (_width_at(d) * 0.5 + 1.2), 0.3)), g)
		d += 12.0
	d = _nd("ramp_top", 30.0)
	while d < _nd("runway", -6.0):
		for s: float in [-1.0, 1.0]:
			_own(_mi("TaxiLight", _cyl(0.2, 0.5, -1.0, 6), blue, _xform_on(d, s * (_width_at(d) * 0.5 + 1.0), 0.25)), g)
		d += 8.0
	# The windsock.
	var ws := _beside("runway_mid", -40.0, -30.0)
	_solid_cyl("SockPole", 0.25, 9.0, ws + Vector3(0, 4.5, 0), _mat(Color(0.8, 0.8, 0.8)), g)
	for k in 4:
		_own(_mi("Sock%d" % k, _cyl(1.0 - k * 0.15, 1.4, 0.85 - k * 0.15, 10), _mat(Color(1.0, 0.45, 0.1) if k % 2 == 0 else Color(0.95, 0.95, 0.95)), Transform3D(Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.UP, 0.6), ws + Vector3(0.8 + k * 1.35, 8.6, 0).rotated(Vector3.UP, 0.6))), g)
	# The control tower.
	var tw := Vector3(30, 0, -140)
	_solid_cyl("Tower", 4.0, 34.0, tw + Vector3(0, 17, 0), _mat(Color(0.85, 0.83, 0.78)), g)
	_own(_mi("TowerCab", _cyl(7.0, 5.0, 6.0, 12), _mat(Color(0.3, 0.45, 0.55, 0.85), 0.05, 0.4), Transform3D(Basis.IDENTITY, tw + Vector3(0, 36.5, 0))), g)
	_own(_mi("TowerRoof", _cyl(7.6, 1.0, -1.0, 12), _mat(Color(0.25, 0.25, 0.28)), Transform3D(Basis.IDENTITY, tw + Vector3(0, 39.5, 0))), g)
	_own(_mi("Beacon", _sphere(0.8, 8), _mat(Color(0.2, 1.0, 0.3), 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, tw + Vector3(0, 41, 0))), g)
	_label("FALCON FIELD", tw + Vector3(7.4, 33, 0), Vector3(1, 0, 0), 120, Color(0.2, 0.25, 0.35), g)
	# Other hangars, parked light aircraft, fuel truck, service vans.
	for k in 3:
		var hp := Vector3(-20.0 + k * 0.0, 0, -60.0 - k * 60.0)
		_solid_box("Hangar%d" % k, Vector3(40, 14, 40), Transform3D(Basis.IDENTITY, hp + Vector3(0, 7, 0)), _mat(Color(0.6, 0.62, 0.64), 0.6, 0.3), g)
		_own(_mi("HangarRoof%d" % k, _cyl(20.0, 40.0, -1.0, 16), _mat(Color(0.55, 0.57, 0.6), 0.5, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), hp + Vector3(0, 14, 0))), g)
	for k in 6:
		var pp := Vector3(70.0 + (k % 2) * 22.0, 0, -40.0 - k * 34.0)
		if _road_clear(pp.x, pp.z) > 12.0:
			_cessna(pp, PI * 0.5 + (k % 2) * PI, FUN[k % FUN.size()], g, k)
	_solid_box("FuelTruck", Vector3(3.4, 3.6, 10), Transform3D(Basis(Vector3.UP, 0.3), Vector3(60, 1.8, 10)), _mat(Color(0.85, 0.75, 0.2), 0.5, 0.3), g)
	_own(_mi("FuelTank", _cyl(1.6, 7.0, -1.0, 12), _mat(Color(0.9, 0.9, 0.88), 0.3, 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, 0.3), Vector3(60, 3.8, 10))), g)
	for k in 3:
		_solid_box("Van%d" % k, Vector3(2.4, 2.4, 5.0), Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(-60.0 + k * 9.0, 1.2, 75)), _mat([Color(0.95, 0.95, 0.95), Color(0.9, 0.5, 0.1), Color(0.2, 0.3, 0.6)][k], 0.5, 0.2), g)
	# Fields and woods round the airfield, seen from far above.
	var fields: Array = []
	var cols: Array = []
	for i in 140:
		var x := rng.randf_range(GRID_X0 + 30.0, GRID_X1 - 30.0)
		var z := rng.randf_range(GRID_Z0 + 30.0, GRID_Z1 - 30.0)
		if _rect_dist(x, z, AIRPORT) < 25.0:
			continue
		var sz := Vector3(rng.randf_range(30, 70), 1.0, rng.randf_range(30, 70))
		fields.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)).scaled(sz), Vector3(x, _ground_at(x, z) + 0.3, z)))
		cols.append([Color(0.42, 0.5, 0.22), Color(0.6, 0.55, 0.3), Color(0.32, 0.45, 0.2), Color(0.5, 0.42, 0.28)][i % 4])
	_scatter("Fields", _box(Vector3(1, 0.05, 1)), _vertex_color_mat(1.0), fields, cols, g, false)
	_trees(500, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, AIRPORT) > 20.0, g, Color(0.18, 0.36, 0.13), Color(0.3, 0.46, 0.17), 10.0, Vector2(8.0, 14.0))


func _cessna(p: Vector3, yaw: float, col: Color, parent: Node, i: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var white := _mat(Color(0.95, 0.95, 0.93), 0.4)
	_solid_box("Cessna%d" % i, Vector3(1.6, 1.6, 7.0), Transform3D(b, p + Vector3(0, 1.6, 0)), white, parent)
	_own(_mi("Wing%d" % i, _box(Vector3(11.0, 0.25, 1.6)), white, Transform3D(b, p + Vector3(0, 2.6, -0.6))), parent)
	_own(_mi("Stripe%d" % i, _box(Vector3(1.65, 0.3, 6.8)), _mat(col), Transform3D(b, p + Vector3(0, 1.5, 0))), parent)
	_own(_mi("Fin%d" % i, _box(Vector3(0.2, 1.8, 1.4)), _mat(col), Transform3D(b, p + b * Vector3(0, 2.8, 3.2))), parent)
	_own(_mi("TailPlane%d" % i, _box(Vector3(4.0, 0.2, 1.0)), white, Transform3D(b, p + b * Vector3(0, 2.0, 3.2))), parent)


func _hangar() -> void:
	var g := _group("Hangar")
	var h := HANGAR
	var c := Vector3(h.get_center().x, 0, h.get_center().y)
	var body := _mat(Color(0.62, 0.64, 0.68), 0.5, 0.4)
	_solid_box("HangarBody", Vector3(h.size.x, ROOF, h.size.y), Transform3D(Basis.IDENTITY, c + Vector3(0, ROOF * 0.5, 0)), body, g, "concrete")
	# Big doors on the south side, ribbed walls.
	_own(_mi("Doors", _box(Vector3(60, 16, 0.4)), _mat(Color(0.45, 0.5, 0.58), 0.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(c.x, 8, h.end.y + 0.2))), g)
	for k in 12:
		_own(_mi("Rib", _box(Vector3(0.4, ROOF, 0.5)), _mat(Color(0.5, 0.52, 0.55), 0.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(h.position.x + 4.0 + k * 7.5, ROOF * 0.5, h.position.y - 0.25))), g)
	_label("FALCON FIELD", Vector3(c.x, 18, h.end.y + 0.5), Vector3(0, 0, 1), 260, Color(0.15, 0.25, 0.45), g)
	# Reinforced roof: landing markings, the finish, a low parapet.
	var yellow := _mat(Color(0.95, 0.78, 0.15))
	_own(_mi("LandingH", _box(Vector3(2.0, 0.04, 14.0)), yellow, Transform3D(Basis.IDENTITY, Vector3(-34, ROOF + 0.05, 30))), g)
	_own(_mi("LandingCircle", _cyl(11.0, 0.03, -1.0, 32), _mat(Color(0.95, 0.78, 0.15, 0.5)), Transform3D(Basis.IDENTITY, Vector3(-34, ROOF + 0.04, 30))), g)
	var para := _mat(Color(0.7, 0.72, 0.75), 0.5, 0.4)
	var gap := [30.0 - _width_at(_nd("ramp_top", -1.0)) * 0.5 + 0.2, 30.0 + _width_at(_nd("ramp_top", -1.0)) * 0.5 - 0.2]
	_solid_box("ParapetN", Vector3(h.size.x, 1.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(c.x, ROOF + 0.5, h.position.y + 0.4)), para, g)
	_solid_box("ParapetS", Vector3(h.size.x, 1.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(c.x, ROOF + 0.5, h.end.y - 0.4)), para, g)
	_solid_box("ParapetW", Vector3(0.8, 1.0, h.size.y), Transform3D(Basis.IDENTITY, Vector3(h.position.x + 0.4, ROOF + 0.5, c.z)), para, g)
	_solid_box("ParapetE1", Vector3(0.8, 1.0, gap[0] - h.position.y), Transform3D(Basis.IDENTITY, Vector3(h.end.x - 0.4, ROOF + 0.5, (h.position.y + gap[0]) * 0.5)), para, g)
	_solid_box("ParapetE2", Vector3(0.8, 1.0, h.end.y - gap[1]), Transform3D(Basis.IDENTITY, Vector3(h.end.x - 0.4, ROOF + 0.5, (gap[1] + h.end.y) * 0.5)), para, g)
	# Falling off the roof edge: back to the checkpoint.
	_catch("RoofFallN", Vector3(c.x - 10.0, 3.0, h.position.y - 9.0), Vector3(h.size.x + 20.0, 6.0, 16.0), 0.0, g)
	_catch("RoofFallW", Vector3(h.position.x - 9.0, 3.0, c.z), Vector3(16.0, 6.0, h.size.y), 0.0, g)
	_catch("RoofFallS", Vector3(c.x - 10.0, 3.0, h.end.y + 9.0), Vector3(h.size.x - 10.0, 6.0, 16.0), 0.0, g)
	# Start banner across the roof.
	var sf := _frame(_nd("start"))
	_own(_mi("StartGantry", _box(Vector3(30, 1.6, 0.4)), _mat(Color(0.12, 0.15, 0.25)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 8, 0))), g)
	_label("FALCON FIELD", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.25, -(sf[1] as Vector3), 100, Color(1, 0.8, 0.2), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("GantryPole", _cyl(0.35, 8.5), _steel(), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 15.0 + Vector3(0, 4.2, 0))), g)


func _launch_ramp() -> void:
	var g := _group("LaunchRamp")
	var f := _frame(_nd("launch1"))
	_label("▲ LAUNCH ▲", (f[0] as Vector3) + Vector3(0, 9, 0), -(f[1] as Vector3), 120, Color(1.0, 0.6, 0.15), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("RampPylon", _box(Vector3(1.0, 10.0, 1.0)), _mat(Color(0.95, 0.4, 0.1), 0.5), Transform3D(Basis.IDENTITY, (f[0] as Vector3) + (f[2] as Vector3) * s * 12.0 + Vector3(0, 4, 0))), g)


# ---- Sector 2: the first drone: the Aegis air fortress
const FORTRESS := "res://assets/models/falcon/aegis_air_fortress.glb"
const FORTRESS_BOXES := "res://assets/models/falcon/aegis_collision_layout.json"
## Its colours in Falcon Field's palette (the drones' grey hulls, red and
## white rims, amber and blue lights). Keyed by the model's material names.
const FORTRESS_PAINT := {
	"Slate armour": [Color(0.5, 0.52, 0.56), 0.5, 0.5, 0.0],
	"Pale armour panels": [Color(0.96, 0.96, 0.95), 0.5, 0.0, 0.0],
	"Titanium edge plating": [Color(0.88, 0.15, 0.12), 0.5, 0.0, 0.0],
	"Dark mechanical structure": [Color(0.25, 0.25, 0.28), 0.6, 0.4, 0.0],
	"Cyan power conduits": [Color(0.35, 0.7, 1.0), 0.3, 0.0, 5.0],
	"Amber navigation lights": [Color(1.0, 0.7, 0.2), 0.4, 0.0, 4.0],
	"Bridge windows": [Color(0.06, 0.1, 0.14), 0.15, 0.3, 0.0],
}


func _drone1() -> void:
	var g := _group("Drone1")
	var top: float = D1[0].y + D1[1].y * 0.5
	var origin := Vector3(135, top, -526)   # the model's origin: the middle of its road
	var inst := (load(FORTRESS) as PackedScene).instantiate() as Node3D
	inst.name = "AegisFortress"
	inst.scene_file_path = ""   # saved into the track, so the new colours stay
	inst.position = origin
	_own(inst, g)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var key := src.resource_name if src else ""
			if key == "Roadway asphalt" or key == "Lane markings":
				m.visible = false   # (the track's own road runs through)
			elif FORTRESS_PAINT.has(key):
				var p: Array = FORTRESS_PAINT[key]
				m.set_surface_override_material(i, _mat(p[0], p[1], p[2], p[3]))
	var k := 0
	for fan in inst.find_children("LiftFan_*", "", true, false):
		fan.set_script(load("res://scripts/spinner.gd"))
		fan.set("axis", Vector3.UP)
		fan.set("speed", 0.6 if k % 2 == 0 else -0.6)
		k += 1
	# Collision: the model's own layout of boxes. Its road slab stays, 2 cm
	# under the track's road: a thin road alone lets a car landing hard off
	# the launch ramp punch through (the old drone's solid hull caught it).
	var body := StaticBody3D.new()
	body.name = "FortressBody"
	body.position = origin
	_own(body, g)
	var boxes: Array = JSON.parse_string(FileAccess.get_file_as_string(FORTRESS_BOXES))
	var n := 0
	for e: Dictionary in boxes:
		var cs := CollisionShape3D.new()
		cs.name = "%s%d" % [str(e.name).replace(" ", ""), n]
		var sh := BoxShape3D.new()
		sh.size = Vector3(e.size[0], e.size[1], e.size[2])
		cs.shape = sh
		cs.position = Vector3(e.position[0], e.position[1], e.position[2])
		_own(cs, body)
		n += 1
	# Its name on both hulls' south ends, facing the launch ramp.
	for sx: float in [-12.0, 12.0]:
		_label("FALCON-1", origin + Vector3(sx, -4.6, 36.4), Vector3(0, 0, 1), 150, Color(1.0, 0.55, 0.15), g)
	# The lift fans' wash blows across the road between the hulls.
	_wind("DeckWash", _frame(_nd("d1_top"))[0] + Vector3(0, 3.0, 0), Vector3(14, 8, 18), Vector3(-1, 0, 0), 26.0, g, false, 0.5)
	_label("◀ ROTOR WASH", _frame(_nd("d1_land"))[0] + Vector3(0, 5.0, 0), Vector3(0, 0, 1), 60, Color(1, 1, 1), g)
	# Under the gateways: the engines' hum and the deck shaking.
	_audio_zone("D1Inside", _frame(_nd("d1_core"))[0] + Vector3(0, 4, 0), Vector3(14, 9, 60), ["echo"], g)
	_loop_at("D1Hum", "res://assets/sfx/hum_loop.wav", _frame(_nd("d1_core"))[0] + Vector3(0, 3, 0), -2.0, 14.0, g)
	_rumble("D1Vibration", _xform_on(_nd("d1_core"), 0.0, 0.5), Vector3(12, 3, 40), g, 0.5)


func _connector_c1() -> void:
	var g := _group("CableWalkway")
	# Cables up to a hanger beam slung between the two drones.
	var a: Vector3 = _frame(_nd("d1_exit", 2.0))[0]
	var b: Vector3 = _frame(_nd("d2_in", -4.0))[0]
	var steel := _steel()
	var d := _nd("d1_exit", 4.0)
	while d < _nd("d2_in", -6.0):
		for s: float in [-1.0, 1.0]:
			var p := _xform_on(d, s * (_width_at(d) * 0.5 + 0.4), 0.0).origin
			var top := Vector3(p.x, 128.0, p.z)
			_own(_mi("Cable", _box(Vector3(0.12, top.y - p.y, 0.12)), steel, Transform3D(Basis.IDENTITY, (p + top) * 0.5)), g)
		d += 6.0
	_own(_mi("HangerBeam", _box(Vector3(1.0, 1.0, a.distance_to(b))), steel, Transform3D(Basis.looking_at(Vector3(b.x - a.x, 0, b.z - a.z).normalized(), Vector3.UP), Vector3((a.x + b.x) * 0.5, 128.0, (a.z + b.z) * 0.5))), g)
	var f := _frame(_nd("c1"))
	_wind("WalkwayGusts", (f[0] as Vector3) + Vector3(0, 3, 0), Vector3(16, 8, 30), Vector3(0, 0, 1), 18.0, g, false, 0.8)
	_loop_at("WalkwayWind", "res://assets/sfx/wind_loop.wav", f[0], -6.0, 20.0, g)


func _drone2() -> void:
	var g := _group("Drone2Cargo")
	var hull := _mat(Color(0.85, 0.65, 0.15), 0.6, 0.3)
	_hull("Hull", D2, hull, g, [], 7.5)
	_rotors(D2, g, 22.0, 8.0)
	_label("CARGO", Vector3(D2[0].x, D2[0].y + 3, D2[0].z + D2[1].z * 0.5 + 0.6), Vector3(0, 0, 1), 360, Color(0.15, 0.12, 0.1), g)
	var inner := _mat(Color(0.35, 0.33, 0.3), 0.7, 0.3)
	var d0 := _nd("d2_in", -6.0)
	var d1 := _nd("d2_exit", -1.0)
	_corridor("D2Walls", d0, d1, 6.5, inner, g)
	_ceiling("D2Ceiling", d0, d1, 6.5, inner, g, 1.5)
	_lights_along("Sodium", d0 + 4.0, d1, 11.0, 6.0, Color(1.0, 0.75, 0.4), 2.0, 16.0, g)
	# Crate stacks and pallets in the hold: they make the line.
	var wood := _mat(Color(0.55, 0.4, 0.22), 0.9)
	var k := 0
	for spec in [[8.0, 4.5], [20.0, -4.5], [32.0, 4.0], [44.0, -4.0], [54.0, 3.5]]:
		var dd := _nd("d2_in", float(spec[0]))
		if dd > d1 - 4.0:
			continue
		var xf := _xform_on(dd, float(spec[1]), 0.0)
		_solid_box("Crates%d" % k, Vector3(4.0, 3.2, 3.6), Transform3D(xf.basis, xf.origin + Vector3(0, 1.6, 0)), wood, g)
		_own(_mi("CrateTop%d" % k, _box(Vector3(2.4, 1.6, 2.2)), _mat(Color(0.3, 0.45, 0.6), 0.7), Transform3D(xf.basis, xf.origin + Vector3(0.4, 4.0, 0.2))), g)
		var post := Node3D.new()
		post.name = "CratePost%d" % k
		post.set_script(load("res://scripts/road_post.gd"))
		post.set("half_width", 2.2)
		post.position = xf.origin
		_own(post, g)
		k += 1
	_dark(D2[0] + Vector3(0, 3, 0), Vector3(D2[1].x - 3, 10, D2[1].z - 3), g, 0.14)
	_audio_zone("D2Inside", D2[0] + Vector3(0, 3, 0), D2[1], ["echo", "hush"], g)
	_loop_at("D2Hum", "res://assets/sfx/hum_loop.wav", D2[0] + Vector3(0, 3, 0), -4.0, 14.0, g)


func _beam_c2() -> void:
	var g := _group("MaintenanceBeam")
	# A bare I-beam: the road is its top flange. Girder web under it.
	var d0 := _nd("d2_exit", 1.0)
	var d1 := _nd("d3_scaffold", -1.0)
	var d := d0
	while d < d1:
		var dn := minf(d + 3.0, d1)
		var f := _frame((d + dn) * 0.5)
		_own(_mi("Web", _box(Vector3(0.8, 4.0, dn - d + 0.2)), _mat(Color(0.75, 0.3, 0.1), 0.6, 0.4), Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, -3.0, 0))), g)
		d = dn
	var f := _frame(_nd("c2", 12.0))
	_wind("BeamGusts", (f[0] as Vector3) + Vector3(0, 3, 0), Vector3(30, 8, 40), Vector3(-0.3, 0, 1).normalized(), 16.0, g, false, 1.0)
	_label("NO RAILS", (_frame(_nd("c2", -6.0))[0] as Vector3) + Vector3(0, 4, 0), -(_frame(_nd("c2", -6.0))[1] as Vector3), 50, Color(1, 0.8, 0.2), g)


func _drone3() -> void:
	var g := _group("Drone3Maintenance")
	var hull := _mat(Color(0.3, 0.42, 0.32), 0.6, 0.4)
	_hull("Hull", D3, hull, g, [], 7.0)
	_rotors(D3, g, 20.0, 8.0, Color(0.35, 0.38, 0.3))
	# Scaffolding: tube uprights under the walkway, cross bracing, a
	# repair platform with a crane, exposed machinery on the hull.
	var steel := _mat(Color(0.75, 0.75, 0.72), 0.4, 0.7)
	var d := _nd("d3_scaffold", -2.0)
	var k := 0
	while d < _nd("c3a"):
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.2)
			_own(_mi("Tube%d" % k, _cyl(0.2, 14.0, -1.0, 6), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, -7.0, 0))), g)
		d += 5.0
		k += 1
	for i in 5:
		var mp := Vector3(D3[0].x - 20.0 + i * 10.0, D3[0].y + D3[1].y * 0.5 + 2.0, D3[0].z)
		_own(_mi("Machine%d" % i, _box(Vector3(5, 4, 8)), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.6), Transform3D(Basis.IDENTITY, mp)), g)
	_own(_mi("CraneMast", _box(Vector3(1.4, 18, 1.4)), _mat(Color(0.95, 0.75, 0.1), 0.5), Transform3D(Basis.IDENTITY, Vector3(D3[0].x + 20, D3[0].y + D3[1].y * 0.5 + 9.0, D3[0].z - 18))), g)
	_own(_mi("CraneJib", _box(Vector3(26, 1.2, 1.2)), _mat(Color(0.95, 0.75, 0.1), 0.5), Transform3D(Basis.IDENTITY, Vector3(D3[0].x + 10, D3[0].y + D3[1].y * 0.5 + 17.5, D3[0].z - 18))), g)
	_lights_along("WorkLamp", _nd("d3_scaffold"), _nd("c3a"), 14.0, 5.0, Color(1.0, 0.92, 0.75), 1.6, 14.0, g)
	_label("MAINTENANCE", Vector3(D3[0].x + D3[1].x * 0.5 + 0.6, D3[0].y + 6, D3[0].z), Vector3(1, 0, 0), 220, Color(0.95, 0.85, 0.3), g)
	# The hanging bridge to the dock, and the dock slung from a small drone.
	_rope_bridge("HangingBridge", "c3a", "c3b", "shake", g)
	var dock: Vector3 = _frame(_nd("nose_dock"))[0]
	var lifter := dock + Vector3(0, 16, 0)
	_own(_mi("LifterBody", _box(Vector3(8, 3, 8)), _mat(Color(0.9, 0.5, 0.1), 0.5, 0.3), Transform3D(Basis.IDENTITY, lifter)), g)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var rotor := Node3D.new()
			rotor.name = "LifterRotor"
			rotor.set_script(load("res://scripts/spinner.gd"))
			rotor.set("axis", Vector3.UP)
			rotor.set("speed", 4.0)
			rotor.position = lifter + Vector3(sx * 7, 1.8, sz * 7)
			rotor.add_child(_mi("Blade", _box(Vector3(7, 0.15, 0.8)), _mat(Color(0.1, 0.1, 0.1))))
			_own(rotor, g)
			_own(_mi("Cable", _box(Vector3(0.12, 15.0, 0.12)), steel, Transform3D(Basis.IDENTITY, dock + Vector3(sx * 5.5, 8.0, sz * 4.0))), g)
	_label("DOCK ▼", dock + Vector3(0, 7, 0), Vector3(0, 0, -1), 70, Color(1, 0.85, 0.3), g)


# ---- Sector 4: the airliner
func _airliner() -> void:
	var plane := Node3D.new()
	plane.name = "Airliner"
	plane.set_script(load("res://scripts/airliner.gd"))
	plane.set("arrive_from", Vector3(0, 220, 1650))
	plane.set("arrive_time", 18.0)
	_own(plane, _root)
	var bob := Node3D.new()
	bob.name = "Bob"
	_own(bob, plane)
	var white := _mat(Color(0.95, 0.95, 0.96), 0.35, 0.2)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var blue := _mat(Color(0.12, 0.28, 0.6), 0.4)
	var grey := _mat(Color(0.7, 0.72, 0.75), 0.4, 0.5)
	var length := P_TAIL - P_NOSE
	var mid := (P_NOSE + P_TAIL) * 0.5
	# Fuselage (seen from inside too), the raised nose door, the tail cone.
	_own(_mi("Fuselage", _tube(P_R, length, 28), white, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(PX, P_Y, mid))), bob)
	var lining := _mat(Color(0.92, 0.9, 0.84), 0.6, 0.0, 0.35)
	lining.cull_mode = BaseMaterial3D.CULL_FRONT
	_own(_mi("Lining", _tube(P_R - 0.3, length - 0.5, 28), lining, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(PX, P_Y, mid))), bob)
	_own(_mi("Belly", _tube(P_R + 0.05, length - 2.0, 28), blue, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 0.2)), Vector3(PX, P_Y - 9.0, mid))), bob)
	var nose := _mi("NoseDoor", _cyl(P_R, 22.0, 2.0, 24), white, Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(PX, P_Y + 14.0, P_NOSE - 6.0)))
	_own(nose, bob)
	_own(_mi("Cockpit", _box(Vector3(10, 2.0, 3.0)), _mat(Color(0.15, 0.2, 0.3), 0.1, 0.4), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(PX, P_Y + 20.5, P_NOSE - 12.0))), bob)
	# (No tail cone: the cars launch out of the open tail, so the fin sits on
	# the roof ahead of it and the tailplane goes through below the cabin.)
	_own(_mi("Fin", _box(Vector3(1.2, 24.0, 22.0)), blue, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(PX, P_Y + P_R + 10.0, P_TAIL - 16.0))), bob)
	_own(_mi("Stabiliser", _box(Vector3(56.0, 1.2, 12.0)), white, Transform3D(Basis.IDENTITY, Vector3(PX, P_Y - 4.0, P_TAIL - 10.0))), bob)
	_own(_mi("TailRim", _tube(P_R + 0.4, 1.2, 28), blue, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(PX, P_Y, P_TAIL - 0.4))), bob)
	# Low wings under the hold floor, four engines.
	for s: float in [-1.0, 1.0]:
		_own(_mi("Wing", _box(Vector3(78.0, 1.6, 30.0)), white, Transform3D(Basis(Vector3.UP, s * 0.35), Vector3(PX + s * 46.0, P_Y - 8.5, mid - 4.0 + 12.0))), bob)
		_own(_mi("Winglet", _box(Vector3(1.0, 9.0, 6.0)), blue, Transform3D(Basis.IDENTITY, Vector3(PX + s * 84.0, P_Y - 4.0, mid + 20.0))), bob)
	var fans := Node3D.new()
	fans.name = "Fans"
	_own(fans, plane)
	for s: float in [-1.0, 1.0]:
		for e in 2:
			var ex := PX + s * (24.0 + e * 24.0)
			var ez := mid - 14.0 + e * 8.0
			var ep := Vector3(ex, P_Y - 13.0, ez)
			_own(_mi("Engine", _cyl(4.2, 16.0, 3.6, 18), grey, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ep)), bob)
			var fan := Node3D.new()
			fan.name = "Fan"
			fan.transform = Transform3D(Basis.IDENTITY, ep + Vector3(0, 0, -8.1))
			for k in 4:
				fan.add_child(_mi("Blade", _box(Vector3(7.6, 0.6, 0.2)), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), Transform3D(Basis(Vector3.FORWARD, k * PI / 4.0), Vector3.ZERO)))
			_own(fan, fans)
			var trail := CPUParticles3D.new()
			trail.amount = 30
			trail.lifetime = 1.5
			trail.direction = Vector3(0, 0, 1)
			trail.spread = 3.0
			trail.initial_velocity_min = 60.0
			trail.initial_velocity_max = 70.0
			trail.gravity = Vector3.ZERO
			var tm := SphereMesh.new()
			tm.radius = 1.2
			tm.height = 2.4
			tm.material = _mat(Color(1, 1, 1, 0.25), 1.0)
			trail.mesh = tm
			trail.scale_amount_min = 1.0
			trail.scale_amount_max = 2.0
			_emitter("Contrail", trail, ep + Vector3(0, 0, 9.0), plane)
	# Cabin windows (both sides), the livery.
	var win := _mat(Color(0.75, 0.88, 1.0), 0.1, 0.0, 0.8)
	var z := P_NOSE + 8.0
	while z < P_TAIL - 4.0:
		for s: float in [-1.0, 1.0]:
			_own(_mi("Window", _box(Vector3(1.4, 1.6, 1.2)), win, Transform3D(Basis.IDENTITY, Vector3(PX + s * (P_R - 0.6), P_Y + 4.4, z))), bob)
		z += 4.0
	# The cheatline: a stripe down each side. (It used to be a squashed tube,
	# which made a flat blue sheet right through the cabin at car height.)
	for s2: float in [-1.0, 1.0]:
		_own(_mi("Cheatline", _box(Vector3(0.12, 1.3, length - 4.0)), blue, Transform3D(Basis.IDENTITY, Vector3(PX + s2 * (sqrt(P_R * P_R - 2.25) + 0.05), P_Y + 1.5, mid))), bob)
	for s: float in [-1.0, 1.0]:
		_label("CHESTNUT AIR", Vector3(PX + s * (P_R + 0.3), P_Y + 7.5, mid - 30.0), Vector3(s, 0, 0), 500, Color(0.12, 0.28, 0.6), bob)
	# Floors, walls and ceilings the cars drive in (they fly in with it).
	var metal := _mat(Color(0.45, 0.46, 0.48), 0.5, 0.5)
	var carpet := _mat(Color(0.2, 0.25, 0.45), 1.0)
	var hold_end := -553.0
	var ramp_end := -523.0
	_solid_box("HoldFloor", Vector3(18.0, 1.0, hold_end - P_NOSE + 1.0), Transform3D(Basis.IDENTITY, Vector3(PX, 105.5, (P_NOSE + hold_end) * 0.5)), metal, plane, "metal")
	var rdir := Vector3(0, 7.0, ramp_end - hold_end)
	var rmid := Vector3(PX, 106.0 + 3.5, (hold_end + ramp_end) * 0.5)
	var rb := Basis.looking_at(rdir.normalized(), Vector3.UP)
	_solid_box("CabinRamp", Vector3(12.0, 1.0, rdir.length() + 0.6), Transform3D(rb, rmid - rb.y * 0.5), metal, plane, "metal")
	_solid_box("CabinFloor", Vector3(20.0, 1.0, P_TAIL - ramp_end + 1.0), Transform3D(Basis.IDENTITY, Vector3(PX, 112.5, (ramp_end + P_TAIL) * 0.5)), carpet, plane)
	_solid_box("HoldCeiling", Vector3(18.0, 1.0, hold_end - P_NOSE), Transform3D(Basis.IDENTITY, Vector3(PX, 112.0, (P_NOSE + hold_end) * 0.5 - 0.5)), metal, plane)
	# (The ceiling stops short of the tail so the launch has headroom.)
	_solid_box("CabinCeiling", Vector3(16.0, 1.0, P_TAIL - 12.0 - hold_end), Transform3D(Basis.IDENTITY, Vector3(PX, 120.5, (hold_end + P_TAIL - 12.0) * 0.5)), _mat(Color(0.9, 0.9, 0.88), 0.6, 0.0, 0.5), plane)
	_solid_box("Bulkhead", Vector3(20.0, 8.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(PX, 116.5, hold_end - 0.5)), _mat(Color(0.8, 0.8, 0.78)), plane)
	for s: float in [-1.0, 1.0]:
		_solid_box("HoldWall", Vector3(1.0, 6.0, hold_end - P_NOSE + 31.0), Transform3D(Basis.IDENTITY, Vector3(PX + s * 9.0, 108.5, (P_NOSE + ramp_end) * 0.5)), metal, plane)
		_solid_box("CabinWall", Vector3(1.0, 8.0, P_TAIL - ramp_end), Transform3D(Basis.IDENTITY, Vector3(PX + s * 10.5, 117.0, (ramp_end + P_TAIL) * 0.5)), _mat(Color(0.88, 0.88, 0.86)), plane)
		_solid_box("RampRail", Vector3(0.8, 2.5, rdir.length()), Transform3D(rb, rmid + rb.x * s * 6.2 + Vector3(0, 1.0, 0)), grey, plane)
	# The cargo hold: containers along the sides, luggage, tie-down rails.
	var k := 0
	z = P_NOSE + 6.0
	while z < hold_end - 4.0:
		for s: float in [-1.0, 1.0]:
			if (k + int(s)) % 5 == 0:
				continue
			var c: Color = [Color(0.75, 0.3, 0.15), Color(0.2, 0.4, 0.65), Color(0.6, 0.6, 0.62), Color(0.3, 0.55, 0.3)][(k + (1 if s > 0 else 0)) % 4]
			_solid_box("Container%d" % k, Vector3(3.0, 4.5, 4.6), Transform3D(Basis.IDENTITY, Vector3(PX + s * 7.0, 108.25, z)), _mat(c, 0.6, 0.4), plane)
		_own(_mi("TieDown%d" % k, _box(Vector3(10.0, 0.06, 0.25)), _mat(Color(0.2, 0.2, 0.2), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(PX, 106.03, z + 2.6))), plane)
		z += 5.2
		k += 1
	for i in 3:
		_prop("box", Vector3(PX + (-3.0 if i % 2 else 3.0), 106.4, P_NOSE + 20.0 + i * 14.0), Vector3(1.2, 0.8, 1.0), Color(0.5, 0.35, 0.2), plane)
	_lights_along("HoldLamp", _nd("plane_in"), _nd("hold_end"), 10.0, 5.0, Color(0.95, 0.9, 0.8), 1.6, 12.0, plane)
	# The cabin: seat banks both sides, modified seating islands in the
	# aisle to weave round, overhead bins, cabin lights.
	var seat := _mat(Color(0.25, 0.3, 0.55), 0.9)
	z = ramp_end + 3.0
	k = 0
	while z < P_TAIL - 4.0:
		for s: float in [-1.0, 1.0]:
			_solid_box("Seats%d" % k, Vector3(5.2, 1.3, 1.4), Transform3D(Basis.IDENTITY, Vector3(PX + s * 7.4, 113.65, z)), seat, plane)
			_own(_mi("SeatBack%d" % k, _box(Vector3(5.2, 1.4, 0.4)), seat, Transform3D(Basis.IDENTITY, Vector3(PX + s * 7.4, 115.0, z + 0.6))), plane)
			_own(_mi("Bin%d" % k, _box(Vector3(4.0, 1.4, 2.6)), _mat(Color(0.92, 0.92, 0.9)), Transform3D(Basis.IDENTITY, Vector3(PX + s * 7.6, 119.0, z))), plane)
		z += 2.6
		k += 1
	k = 0
	for spec in [[-505.0, 2.6], [-488.0, -2.6], [-470.0, 2.6]]:
		var ip := Vector3(PX + float(spec[1]), 113.0, float(spec[0]))
		_solid_box("SeatIsland%d" % k, Vector3(2.8, 1.3, 3.2), Transform3D(Basis.IDENTITY, ip + Vector3(0, 0.65, 0)), seat, plane)
		var post := Node3D.new()
		post.name = "IslandPost%d" % k
		post.set_script(load("res://scripts/road_post.gd"))
		post.set("half_width", 1.4)
		# (Oct 9: pass on the wide side. Left to choose, some bots went the
		# narrow way onto the seat bank and stuck there, respawning forever.)
		post.set("side", signf(float(spec[1])))
		post.position = ip
		_own(post, plane)
		k += 1
	_lights_along("CabinLamp", _nd("cabin_ramp"), _nd("launch2"), 8.0, 6.5, Color(1.0, 0.97, 0.9), 1.2, 10.0, plane)
	# Clouds streaming past the windows.
	for s: float in [-1.0, 1.0]:
		var wisp := CPUParticles3D.new()
		wisp.amount = 40
		wisp.lifetime = 3.0
		wisp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		wisp.emission_box_extents = Vector3(10, 12, 4)
		wisp.direction = Vector3(0, 0, 1)
		wisp.spread = 2.0
		wisp.initial_velocity_min = 70.0
		wisp.initial_velocity_max = 90.0
		wisp.gravity = Vector3.ZERO
		var cm := SphereMesh.new()
		cm.radius = 2.5
		cm.height = 3.0
		cm.material = _mat(Color(1, 1, 1, 0.35), 1.0)
		wisp.mesh = cm
		wisp.scale_amount_min = 1.0
		wisp.scale_amount_max = 3.0
		_emitter("Wisps", wisp, Vector3(PX + s * 26.0, P_Y + 2.0, P_NOSE - 20.0), plane)
	_audio_zone("PlaneInside", Vector3(PX, P_Y, mid), Vector3(20, 18, length), ["echo", "hush"], plane)
	_loop_at("JetRoar", "res://assets/sfx/jet_loop.wav", Vector3(PX, P_Y, mid - 10.0), 2.0, 26.0, plane)
	_loop_at("JetRoarTail", "res://assets/sfx/jet_loop.wav", Vector3(PX, P_Y, P_TAIL - 20.0), 0.0, 22.0, plane)
	_rumble("HoldShake", Transform3D(Basis.IDENTITY, Vector3(PX, 107.0, (P_NOSE + hold_end) * 0.5)), Vector3(16, 4, hold_end - P_NOSE), plane, 0.4)
	# The launcher out of the tail.
	var l := Area3D.new()
	l.name = "TailLauncher"
	l.set_script(load("res://scripts/launcher.gd"))
	l.transform = _xform_on(_nd("launch2", -2.0), 0.0, 0.0)
	l.set("target", arc_targets["launch2"][0])
	l.set("flight_time", arc_targets["launch2"][1])
	l.set("land_speed", 36.0)
	l.set("size", Vector3(12.0, 4.0, 6.0))
	_own(l, plane)


# ---- Sector 5: the racing drone and the medical drone
func _drone5() -> void:
	var g := _group("Drone5Racing")
	var hull := _mat(Color(0.85, 0.15, 0.15), 0.4, 0.4)
	_hull("Hull", D5, hull, g, [], 7.0)
	_rotors(D5, g, 26.0, 10.0, Color(0.9, 0.9, 0.92))
	var top: float = D5[0].y + D5[1].y * 0.5
	for s: float in [-1.0, 1.0]:
		_own(_mi("Stripe", _box(Vector3(4.0, 0.06, D5[1].z - 4.0)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, Vector3(D5[0].x + s * 26.0, top + 0.03, D5[0].z))), g)
	_label("RACE-5", Vector3(D5[0].x - D5[1].x * 0.5 - 0.6, D5[0].y + 2, D5[0].z), Vector3(-1, 0, 0), 400, Color(1, 1, 1), g)
	_wind("Crosswind", Vector3(D5[0].x, top + 4.0, D5[0].z), Vector3(D5[1].x, 9, D5[1].z), Vector3(1, 0, 0.2).normalized(), 26.0, g, false, 0.7)
	_loop_at("DeckWind", "res://assets/sfx/wind_loop.wav", Vector3(D5[0].x, top + 3.0, D5[0].z), -2.0, 30.0, g)
	# The retractable bridge to the medical drone, on telescoping struts.
	var d := _nd("c4", -4.0)
	while d < _nd("d6_in", -8.0):
		var p: Vector3 = _frame(d)[0]
		_own(_mi("Strut", _box(Vector3(0.6, 0.6, 7.0)), _steel(), Transform3D(Basis.looking_at((_frame(d)[1] as Vector3), Vector3.UP), p + Vector3(0, -1.2, 0))), g)
		d += 6.0


func _drone6() -> void:
	var g := _group("Drone6Medical")
	var hull := _mat(Color(0.94, 0.95, 0.96), 0.3, 0.2)
	_hull("Hull", D6, hull, g, [], 7.0)
	_rotors(D6, g, 22.0, 8.0, Color(0.85, 0.86, 0.9))
	var top: float = D6[0].y + D6[1].y * 0.5
	var red := _mat(Color(0.85, 0.1, 0.1), 0.5)
	_own(_mi("CrossA", _box(Vector3(30, 0.1, 9)), red, Transform3D(Basis.IDENTITY, Vector3(D6[0].x, top + 0.06, D6[0].z))), g)
	_own(_mi("CrossB", _box(Vector3(9, 0.1, 30)), red, Transform3D(Basis.IDENTITY, Vector3(D6[0].x, top + 0.06, D6[0].z))), g)
	_label("MED-6", Vector3(D6[0].x, D6[0].y + 3, D6[0].z + D6[1].z * 0.5 + 0.6), Vector3(0, 0, 1), 380, Color(0.85, 0.1, 0.1), g)
	var inner := _mat(Color(0.92, 0.94, 0.95), 0.3, 0.1)
	var d0 := _nd("d6_in", -7.0)
	var d1 := _nd("d6_exit", -1.0)
	_corridor("D6Walls", d0, d1, 5.5, inner, g)
	_ceiling("D6Ceiling", d0, d1, 5.5, _mat(Color(0.98, 0.98, 0.98), 0.3, 0.0, 0.3), g, 1.5)
	_lights_along("WhiteLamp", d0 + 3.0, d1, 8.0, 4.8, Color(0.92, 0.97, 1.0), 2.0, 11.0, g)
	# Equipment along the walls: cabinets, gurneys, oxygen bottles.
	var d := d0 + 6.0
	var k := 0
	while d < d1 - 3.0:
		var s := -1.0 if k % 2 == 0 else 1.0
		var p := _xform_on(d, s * (_width_at(d) * 0.5 + 0.2), 0.0)
		_own(_mi("Bottle%d" % k, _cyl(0.25, 1.4, -1.0, 8), _mat(Color(0.3, 0.7, 0.4), 0.4, 0.5), Transform3D(Basis.IDENTITY, p.origin + Vector3(0, 0.7, 0))), g)
		d += 7.0
		k += 1
	_audio_zone("D6Inside", D6[0] + Vector3(0, 4, 0), D6[1], ["echo", "hush"], g)
	_loop_at("D6Hum", "res://assets/sfx/hum_loop.wav", D6[0] + Vector3(0, 3, 0), -8.0, 12.0, g)


# ---- Sector 5b: the open-frame drone
func _drone7() -> void:
	var g := _group("Drone7OpenFrame")
	var steel := _mat(Color(0.6, 0.62, 0.66), 0.4, 0.7)
	var orange := _mat(Color(0.95, 0.45, 0.1), 0.5, 0.3)
	# Girders under the road (the road is the top chord), a lattice frame
	# around it, four rotors on outriggers.
	var d0 := _nd("d7", -6.0)
	var d1 := _nd("launch3")
	var d := d0
	var k := 0
	while d < d1:
		var dn := minf(d + 3.0, d1)
		var f := _frame((d + dn) * 0.5)
		var b := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		_own(_mi("Chord%d" % k, _box(Vector3(1.0, 3.5, dn - d + 0.2)), orange, Transform3D(b, (f[0] as Vector3) + Vector3(0, -2.6, 0))), g)
		if k % 3 == 0:
			for s: float in [-1.0, 1.0]:
				_own(_mi("Strut%d" % k, _box(Vector3(0.5, 9.0, 0.5)), steel, Transform3D(b * Basis(Vector3.FORWARD, s * 0.5), (f[0] as Vector3) + b * Vector3(s * 2.5, -6.0, 0))), g)
		d = dn
		k += 1
	var c := Vector3(-118, 128, -58)
	for i in 6:
		var a := TAU * i / 6.0
		var p := c + Vector3(cos(a) * 34.0, -8.0, sin(a) * 34.0)
		var q := c + Vector3(cos(a + TAU / 6.0) * 34.0, -8.0, sin(a + TAU / 6.0) * 34.0)
		var rxf := Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), (p + q) * 0.5)
		if _box_clear(rxf, Vector3(1.0, 1.0, p.distance_to(q)), 1.5):
			_own(_mi("Ring%d" % i, _box(Vector3(1.0, 1.0, p.distance_to(q))), steel, rxf), g)
		var sxf := Transform3D(Basis.looking_at((p - c).normalized(), Vector3.UP), (p + c) * 0.5)
		if _box_clear(sxf, Vector3(0.8, 0.8, 34.0), 1.5):
			_own(_mi("Spoke%d" % i, _box(Vector3(0.8, 0.8, 34.0)), steel, sxf), g)
	_rotors([c + Vector3(0, -6.0, 0), Vector3(50, 4, 50)], g, 14.0, 10.0, Color(0.6, 0.62, 0.66))
	_label("OPEN FRAME · HOLD ON", (_frame(_nd("d7", -10.0))[0] as Vector3) + Vector3(0, 5, 0), -(_frame(_nd("d7", -10.0))[1] as Vector3), 50, Color(1, 0.8, 0.2), g)
	# The strongest wind: two gusting crosswinds from opposite sides.
	var f1 := _frame(_nd("d7", 10.0))
	_wind("FrameWindA", (f1[0] as Vector3) + Vector3(0, 3, 0), Vector3(30, 9, 30), (f1[2] as Vector3), 24.0, g, false, 0.9)
	var f2 := _frame(_nd("d7_frame", 8.0))
	_wind("FrameWindB", (f2[0] as Vector3) + Vector3(0, 3, 0), Vector3(30, 9, 30), -(f2[2] as Vector3), 24.0, g, false, 0.9)
	_loop_at("FrameWind", "res://assets/sfx/wind_rush_loop.wav", c + Vector3(0, 6, 0), 0.0, 30.0, g)
	_label("▼ HANGAR ROOF ▼", (_frame(_nd("d7_lip"))[0] as Vector3) + Vector3(0, 7, 0), -(_frame(_nd("d7_lip"))[1] as Vector3), 70, Color(1, 0.85, 0.3), g)


# ---- sky, launchers, catches
func _sky_dressing() -> void:
	var g := _group("Sky")
	# Cloud puffs below and around the network, a few high above.
	var xs: Array = []
	for i in 70:
		var x := rng.randf_range(-420.0, 300.0)
		var z := rng.randf_range(-820.0, -60.0)
		var y := rng.randf_range(55.0, 85.0) if i % 5 else rng.randf_range(170.0, 220.0)
		var r := rng.randf_range(10.0, 22.0)
		for k in 4:
			var o := Vector3(rng.randf_range(-1.5, 1.5) * r, rng.randf_range(-0.2, 0.3) * r, rng.randf_range(-1.0, 1.0) * r)
			var sr := r * rng.randf_range(0.6, 1.0)
			xs.append(Transform3D(Basis.from_scale(Vector3(sr, sr * 0.55, sr)), Vector3(x, y, z) + o))
	var cloud := _mat(Color(1, 1, 1, 0.8), 1.0)
	cloud.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_scatter("Clouds", _sphere(1.0, 10), cloud, xs, [], g, false)


func _launchers() -> void:
	var g := _group("Launchers")
	for spec in [["launch1", 40.0], ["launch3", 34.0]]:
		var nm: String = spec[0]
		var l := Area3D.new()
		l.name = nm.capitalize().replace(" ", "")
		l.set_script(load("res://scripts/launcher.gd"))
		l.transform = _xform_on(_nd(nm, -3.0), 0.0, 0.0)
		l.set("target", arc_targets[nm][0])
		l.set("flight_time", arc_targets[nm][1])
		l.set("land_speed", float(spec[1]))
		l.set("size", Vector3(_width_at(_nd(nm, -3.0)) + 2.0, 4.0, 7.0))
		_own(l, g)


func _catches() -> void:
	var g := _group("Catches")
	# Anything that drops off the network falls through the clouds and is
	# caught well above the ground (clear of the two big flights).
	_catch("FallWest", Vector3(-132.5, 50.0, -425.0), Vector3(455.0, 20.0, 790.0), 0.0, g)
	_catch("FallEast", Vector3(177.5, 50.0, -582.5), Vector3(165.0, 20.0, 475.0), 0.0, g)


# ---------------------------------------------------------------- concept
func _concept() -> void:
	var g := _group("Concept")
	var cp: RefCounted = CP.new()
	_terminal(cp, g)
	_service_vehicles(cp)
	_tower_dress(cp)
	_chevrons_up(cp)
	for spec in [D2, D3, D5, D6]:   # (D1 is the Aegis fortress: its own rims)
		_drone_dress(cp, spec)
	_skyline(cp)
	cp.flush(g, _root)


## An airliner (parked at a gate, or anywhere): fuselage, nose, tail fin,
## wings, engines; white with a red cheatline.
func _airliner_model(cp: RefCounted, p: Vector3, yaw: float, s: float, tail_col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var white := _mat(Color(0.95, 0.95, 0.94), 0.35)
	var red := _mat(Color(0.85, 0.15, 0.12), 0.4)
	var tail := _mat(tail_col, 0.4)
	var dark := _mat(Color(0.12, 0.14, 0.18), 0.2, 0.4)
	var len := 36.0 * s
	var r := 2.4 * s
	cp.part(CP.cyl(r, len, r, 16), white, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, r + 1.5 * s, 0)))
	cp.part(CP.cyl(r * 1.005, len * 0.96, r * 1.005, 16), red, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 0.12)), p + Vector3(0, r + 1.5 * s - r * 0.15, 0)))
	var nose := SphereMesh.new()
	nose.radius = r
	nose.height = r * 3.0
	nose.radial_segments = 16
	nose.rings = 8
	cp.part(nose, white, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + b * Vector3(0, r + 1.5 * s, -len * 0.5)))
	cp.part(CP.box(Vector3(r * 1.2, r * 0.35, 0.1)), dark, Transform3D(b, p + b * Vector3(0, r * 1.45 + 1.5 * s, -len * 0.5 - r * 1.05)))
	cp.part(CP.cyl(r, len * 0.2, r * 0.25, 16), white, Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), p + b * Vector3(0, r + 1.5 * s + r * 0.3, len * 0.6)))
	var fin := PrismMesh.new()
	fin.size = Vector3(7.0 * s, 7.0 * s, 0.4 * s)   # (the triangle stood up along the fuselage)
	fin.left_to_right = 1.0
	cp.part(fin, tail, Transform3D(b * Basis(Vector3.UP, PI * 0.5), p + b * Vector3(0, r * 2.0 + 1.5 * s + 3.4 * s, len * 0.62)))
	for sx: float in [-1.0, 1.0]:
		var wing := CP.box(Vector3(16.0 * s, 0.5 * s, 5.0 * s))
		cp.part(wing, white, Transform3D(b * Basis(Vector3.UP, sx * 0.35), p + b * Vector3(sx * 9.5 * s, r * 0.6 + 1.5 * s, 0.5 * s)))
		cp.part(CP.cyl(1.0 * s, 4.0 * s, 1.0 * s, 12), white, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + b * Vector3(sx * 6.5 * s, r * 0.1 + 1.5 * s, -1.5 * s)))
		cp.part(CP.cyl(0.8 * s, 0.1, 0.8 * s, 12), dark, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + b * Vector3(sx * 6.5 * s, r * 0.1 + 1.5 * s, -3.55 * s)))
		cp.part(CP.box(Vector3(6.0 * s, 0.3 * s, 2.0 * s)), white, Transform3D(b * Basis(Vector3.UP, sx * 0.3), p + b * Vector3(sx * 3.5 * s, r * 1.6 + 1.5 * s, len * 0.62)))
	# Gear.
	for gz: float in [-len * 0.38, 2.0 * s]:
		cp.part(CP.cyl(0.18 * s, 1.6 * s, 0.18 * s, 6), _mat(Color(0.6, 0.6, 0.62), 0.4, 0.6), Transform3D(Basis.IDENTITY, p + b * Vector3(0, 0.8 * s, gz)))
		cp.part(CP.cyl(0.6 * s, 0.5 * s, 0.6 * s, 10), dark, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), p + b * Vector3(0, 0.6 * s, gz)))


## The terminal east of the runway: glass vault roofs on a cream base,
## jet bridges out to airliners at the gates.
func _terminal(cp: RefCounted, g: Node) -> void:
	var cream := _mat(Color(0.9, 0.88, 0.82), 0.6)
	var glass := _mat(Color(0.55, 0.72, 0.85, 0.75), 0.05, 0.4)
	var frame := _mat(Color(0.75, 0.77, 0.8), 0.3, 0.7)
	var warm := _mat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 0.8)
	var tx := 225.0
	var z0 := -230.0
	var z1 := -30.0
	var xf := Transform3D(Basis.IDENTITY, Vector3(tx, 6.0, (z0 + z1) * 0.5))
	if not _box_clear(xf, Vector3(26.0, 12.0, z1 - z0), 2.0):
		return
	_solid_box("Terminal", Vector3(26.0, 12.0, z1 - z0), xf, cream, g)
	cp.part(CP.box(Vector3(0.1, 3.0, z1 - z0 - 4.0)), warm, Transform3D(Basis.IDENTITY, Vector3(tx - 13.06, 3.0, (z0 + z1) * 0.5)))
	cp.part(CP.box(Vector3(0.1, 2.0, z1 - z0 - 4.0)), _mat(Color(0.35, 0.5, 0.62), 0.1, 0.4), Transform3D(Basis.IDENTITY, Vector3(tx - 13.06, 8.0, (z0 + z1) * 0.5)))
	# Glass vaults along the roof.
	var z := z0 + 12.0
	while z < z1 - 8.0:
		cp.part(CP.cyl(11.0, 22.0, 11.0, 20), glass, Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(tx, 12.0, z)))
		for k in 5:
			var a := PI * (k + 0.5) / 5.0
			cp.part(CP.box(Vector3(0.3, 0.3, 22.0)), frame, Transform3D(Basis.IDENTITY, Vector3(tx - cos(a) * 11.05, 12.0 + sin(a) * 6.1, z)))
		cp.part(CP.box(Vector3(22.4, 0.4, 0.4)), frame, Transform3D(Basis.IDENTITY, Vector3(tx, 12.2, z - 11.0)))
		z += 24.0
	# Gates: jet bridges and airliners nose-in.
	var k := 0
	z = z0 + 30.0
	while z < z1 - 20.0:
		var bridge_end := Vector3(tx - 30.0, 0, z)
		if _box_clear(Transform3D(Basis.IDENTITY, Vector3(tx - 22.0, 5.0, z)), Vector3(18.0, 4.0, 3.0), 1.0):
			cp.part(CP.box(Vector3(18.0, 3.0, 3.0)), _mat(Color(0.8, 0.82, 0.84), 0.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(tx - 22.0, 5.5, z)))
			cp.part(CP.box(Vector3(1.0, 4.0, 1.0)), frame, Transform3D(Basis.IDENTITY, Vector3(tx - 28.0, 2.0, z)))
			var plane_p := bridge_end + Vector3(-22.0, 0, 0)
			if _box_clear(Transform3D(Basis.IDENTITY, plane_p + Vector3(0, 5.0, 0)), Vector3(40.0, 10.0, 36.0), 2.0):
				_airliner_model(cp, plane_p, -PI * 0.5, 1.0, [Color(0.85, 0.15, 0.12), Color(0.15, 0.35, 0.8), Color(0.95, 0.7, 0.15)][k % 3])
		z += 46.0
		k += 1
	_label("FALCON FIELD · TERMINAL", Vector3(tx - 13.2, 10.5, (z0 + z1) * 0.5), Vector3(-1, 0, 0), 200, Color(0.2, 0.3, 0.5), g)


## Baggage tugs pulling carts, a stair truck and a catering truck by the
## terminal.
func _service_vehicles(cp: RefCounted) -> void:
	var cols := [Color(0.95, 0.75, 0.1), Color(0.9, 0.9, 0.88), Color(0.2, 0.4, 0.75), Color(0.85, 0.2, 0.15)]
	var dark := _mat(Color(0.08, 0.08, 0.08), 0.6)
	var n := 0
	for _tries in 300:
		if n >= 9:
			break
		var p := Vector3(rng.randf_range(155.0, 182.0), 0, rng.randf_range(-230.0, -30.0))
		if not _box_clear(Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)), Vector3(14.0, 3.0, 4.0), 1.5):
			continue
		var b := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + (PI * 0.5 if n % 2 else 0.0))
		var col: Color = cols[n % cols.size()]
		if n % 3 == 2:
			# A catering truck: box body raised on a scissor lift.
			cp.part(CP.box(Vector3(2.4, 2.0, 3.0)), _mat(col, 0.5), Transform3D(b, p + b * Vector3(0, 1.3, -3.0)))
			cp.part(CP.box(Vector3(2.6, 2.6, 5.0)), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(b, p + b * Vector3(0, 3.6, 1.0)))
			cp.part(CP.box(Vector3(2.4, 1.6, 5.0)), _mat(Color(0.4, 0.42, 0.45), 0.5, 0.5), Transform3D(b, p + b * Vector3(0, 1.4, 1.0)))
		else:
			cp.part(CP.box(Vector3(1.8, 1.2, 2.6)), _mat(col, 0.5), Transform3D(b, p + b * Vector3(0, 0.9, -4.0)))
			cp.part(CP.box(Vector3(1.6, 0.8, 1.0)), _mat(Color(0.2, 0.25, 0.3), 0.2, 0.4), Transform3D(b, p + b * Vector3(0, 1.85, -4.3)))
			for c in 3:
				var cpz := -1.0 + c * 3.0
				cp.part(CP.box(Vector3(1.8, 1.4, 2.4)), _mat(cols[(n + c + 1) % cols.size()].darkened(0.1), 0.6), Transform3D(b, p + b * Vector3(0, 1.2, cpz)))
				for wx: float in [-0.8, 0.8]:
					cp.part(CP.cyl(0.35, 0.3, 0.35, 8), dark, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), p + b * Vector3(wx, 0.35, cpz)))
		n += 1


## The control tower: a gallery round the cab, window frames, red and
## white antenna mast.
func _tower_dress(cp: RefCounted) -> void:
	var tw := Vector3(30, 0, -140)
	var frame := _mat(Color(0.2, 0.22, 0.25), 0.4, 0.6)
	cp.part(CP.cyl(8.2, 0.5, 8.2, 20), _mat(Color(0.85, 0.83, 0.78), 0.6), Transform3D(Basis.IDENTITY, tw + Vector3(0, 33.8, 0)))
	for k in 12:
		var a := TAU * k / 12.0
		cp.part(CP.box(Vector3(0.25, 5.0, 0.25)), frame, Transform3D(Basis.IDENTITY, tw + Vector3(cos(a) * 6.6, 36.5, sin(a) * 6.6)))
		cp.part(CP.box(Vector3(0.12, 1.0, 0.12)), frame, Transform3D(Basis.IDENTITY, tw + Vector3(cos(a) * 8.0, 34.5, sin(a) * 8.0)))
	cp.part(CP.cyl(8.05, 0.12, 8.05, 24), frame, Transform3D(Basis.IDENTITY, tw + Vector3(0, 35.0, 0)))
	for k in 6:
		var col := _mat(Color(0.9, 0.15, 0.12) if k % 2 == 0 else Color(0.96, 0.96, 0.95), 0.5)
		cp.part(CP.cyl(0.3, 1.5, 0.3, 8), col, Transform3D(Basis.IDENTITY, tw + Vector3(2.0, 40.6 + k * 1.5, 0)))
	cp.part(CP.cyl(0.08, 4.0, 0.05, 6), frame, Transform3D(Basis.IDENTITY, tw + Vector3(-2.5, 42.0, 1.0)))


## Yellow chevrons painted up the run to the launch ramp.
func _chevrons_up(cp: RefCounted) -> void:
	var yellow := _mat(Color(1.0, 0.82, 0.15), 0.5, 0.0, 0.3)
	var d := _nd("runway_end", -60.0)
	while d < _nd("launch1", -6.0):
		var f := _frame(d)
		var b := Basis.looking_at(f[1], f[3])
		for sx: float in [-1.0, 1.0]:
			cp.part(CP.box(Vector3(5.0, 0.04, 1.4)), yellow, Transform3D(b * Basis(Vector3.UP, sx * 0.6), (f[0] as Vector3) + (f[2] as Vector3) * sx * 2.0 + (f[3] as Vector3) * 0.04 - (f[1] as Vector3) * 1.3))
		d += 10.0


## A drone hull's dressing: alternating red and white blocks round its deck
## rim, amber lights at the corners, blue thrusters glowing underneath.
func _drone_dress(cp: RefCounted, spec: Array) -> void:
	var c: Vector3 = spec[0]
	var s: Vector3 = spec[1]
	var top := c.y + s.y * 0.5
	var bot := c.y - s.y * 0.5
	var red := _mat(Color(0.88, 0.15, 0.12), 0.5)
	var white := _mat(Color(0.96, 0.96, 0.95), 0.5)
	var amber := _mat(Color(1.0, 0.7, 0.2), 0.4, 0.0, 4.0)
	var blue := _mat(Color(0.35, 0.7, 1.0), 0.3, 0.0, 5.0)
	var k := 0
	for side in 4:
		var along_x := side < 2
		var len: float = s.x if along_x else s.z
		var n := int(len / 3.0)
		for i in n:
			var u := -len * 0.5 + (i + 0.5) * len / n
			var p: Vector3
			if along_x:
				p = Vector3(c.x + u, top - 0.6, c.z + (s.z * 0.5 + 0.35) * (1.0 if side == 0 else -1.0))
			else:
				p = Vector3(c.x + (s.x * 0.5 + 0.35) * (1.0 if side == 2 else -1.0), top - 0.6, c.z + u)
			var sz := Vector3(len / n, 1.2, 0.5) if along_x else Vector3(0.5, 1.2, len / n)
			cp.part(CP.box(sz), red if k % 2 == 0 else white, Transform3D(Basis.IDENTITY, p))
			k += 1
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner := Vector3(c.x + sx * (s.x * 0.5 - 1.0), top + 0.4, c.z + sz * (s.z * 0.5 - 1.0))
			cp.part(CP.box(Vector3(0.7, 0.7, 0.7)), amber, Transform3D(Basis.IDENTITY, corner))
			var th := Vector3(c.x + sx * s.x * 0.3, bot - 0.4, c.z + sz * s.z * 0.3)
			cp.part(CP.cyl(3.2, 0.8, 2.6, 16), _mat(Color(0.3, 0.32, 0.36), 0.4, 0.6), Transform3D(Basis.IDENTITY, th))
			cp.part(CP.cyl(2.4, 0.1, 2.4, 16), blue, Transform3D(Basis.IDENTITY, th - Vector3(0, 0.45, 0)))


## A city skyline and hills on the eastern horizon.
func _skyline(cp: RefCounted) -> void:
	var mats := [_mat(Color(0.7, 0.74, 0.8), 0.3, 0.3), _mat(Color(0.82, 0.8, 0.76), 0.6), _mat(Color(0.45, 0.55, 0.65), 0.2, 0.5)]
	for i in 40:
		var x := rng.randf_range(420.0, 620.0)
		var z := rng.randf_range(-600.0, 50.0)
		var h := rng.randf_range(20.0, 90.0)
		var w := rng.randf_range(14.0, 30.0)
		cp.part(CP.box(Vector3(w, h, w)), mats[i % mats.size()], Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5 - 1.0, z)))
