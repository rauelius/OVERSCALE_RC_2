extends "res://tools/basher_kit.gd"
## Basher Park level 1: Meriden Markham Municipal Airport (Rauel's design
## doc, Oct 8). The hangar fills the west half: the start on the cargo
## loader at its south end, the luggage container pyramid, the curved
## hangar-door wall ramp, the U-shaped container transition, the loading
## dock with its conveyor rail and the secret office under it. The open door
## faces the taxiway; the fuel truck, the windsock perch, the cargo plane
## (its wing a high rail, a laptop in its open cowling) and the control
## tower's spiral ramp sit out on the apron; the runway runs down the east
## side with marked seam kickers, looping back to the apron.
## Scale: the doc's 90 x 70 m, about 2.5 times over for our cars' speed
## (they roll along at 26).
## Oct 11 (Rauel's concept art and kit sheets, tools/basher_kit.gd): sunset
## over a wet apron, corrugated hangar with red arched trusses, kit ramps
## (plywood, steel sides, coping on every grind edge), stacked shipping
## containers, red and white barriers, taxi signs, edge lights, a C-17 style
## cargo plane. Fixes: the floors meet flush (the car slipped drifting from
## grass to road), the wing passes over the fuselage now (its rail ran
## through it), and the tower's spiral has a rail up it.
## Run: godot --headless --path . --script res://tools/build_basher_airport.gd

const HX0 := -120.0     # the hangar: x -120..-20, z -64..64
const HX1 := -20.0
const HZ := 64.0
const HH := 24.0
const DOOR := 30.0      # half width of the hangar door (east wall)
## The whole level is built at the first size and then scaled up by this
## (Oct 8, Rauel: "enlarging the area to be ridiculously big would still
## work"): bigger ramps, more air, more room. The car stays the same size.
const K := 1.8
const TOWER := Vector3(62, 0, 64)
const PLANE := Vector3(70, 0, -46)

var m_red_steel: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_white: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_hazard: StandardMaterial3D
var m_tower: StandardMaterial3D
var m_glass_lit: StandardMaterial3D


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/airport.tscn"
	TRACK_ID = "basher_airport"
	TRACK_NAME = "Meriden Markham Airport"
	ARENA = true
	USE_TERRAIN = false
	# Golden hour (the concept art): a low sun from the east, straight in
	# through the hangar door, long shadows across the apron.
	SUN = {"color": Color(1.0, 0.72, 0.45), "energy": 1.2, "rot": Vector3(-12, 96, 0)}
	SKY = {"top": Color(0.35, 0.36, 0.6), "horizon": Color(1.0, 0.62, 0.4), "ground": Color(0.25, 0.2, 0.2)}
	LOOK = {"sky": "belfast_sunset_puresky", "sky_energy": 1.5, "warmth": 1.0, "sun_el": 12.0, "min_sun": 12.0, "haze": 0.0009,
		"saturation": 1.3, "sun_energy": 2.3, "ambient": 0.75}


func _mats() -> void:
	m_red_steel = _mat(Color(0.62, 0.1, 0.08), 0.45, 0.55)
	m_dark = _mat(Color(0.12, 0.12, 0.13), 0.6, 0.4)
	m_white = _mat(Color(0.93, 0.93, 0.91), 0.45, 0.2)
	m_yellow = _bp_surface("paint_yellow", 1.5)
	m_hazard = _bp_surface("hazard", 1.6)
	m_tower = _bp_surface("concrete", 5.0, 0.7, true, Color(1.05, 1.0, 0.95))
	m_glass_lit = _mat(Color(1.0, 0.78, 0.45), 0.2, 0.0, 1.6)


func _features() -> void:
	_mats()
	var g := _group("Airport")
	_ground(g)
	_markings(g)
	_hangar(g)
	_loader(g)
	_containers(g)
	_door_ramp(g)
	_u_transition(g)
	_dock(g)
	_apron(g)
	_plane(g)
	_tower(g)
	_runway(g)
	_edges(g)
	_landmarks(g)
	_collectibles(g)
	_gaps(g)
	_bp_flush()
	g.scale = Vector3.ONE * K
	for l in g.find_children("*", "Light3D", true, false):
		if l is OmniLight3D:
			(l as OmniLight3D).omni_range *= K
		elif l is SpotLight3D:
			(l as SpotLight3D).spot_range *= K
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, 0.0), Vector3(-92 * K, 4.6 * K + 0.6, 52 * K))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "airport", "bounds_polygon": PackedVector2Array([Vector2(-135, -150) * K, Vector2(130, -150) * K, Vector2(130, 150) * K, Vector2(-135, 150) * K]), "level_name": "Meriden Markham Airport", "target_score": 10000,
		"music_track": "i84", "start_path": NodePath("../Start"), "kill_height": -30.0 * K})
	_bp_sky("bp_sky_sunset", 0.25, 1.25)
	_bp_env({"glow": 0.55, "glow_bloom": 0.03, "glow_threshold": 1.2, "fog_color": Color(0.85, 0.5, 0.35), "fog_density": 0.00035, "fog_sun_scatter": 0.2,
		"ambient_color": Color(1.0, 0.66, 0.5), "sky_contribution": 0.5, "ambient": 0.65, "contrast": 1.12, "exposure": 0.92})


# ---------------------------------------------------------------- ground
## (Oct 11) One flush plane: grass round it, polished concrete in the hangar,
## wet worn concrete on the apron, asphalt taxiway, turn pads and runway (it
## used to be boxes at -0.02 / 0 / 0.005 / 0.008 / 0.01: a lip at every
## change of surface, and the car slipped crossing them mid-drift).
func _ground(g: Node) -> void:
	_bp_ground([
		["Grass", Rect2(-200, -170, 400, 340), _bp_surface("grass", 3.0), "grass"],
		["HangarFloor", Rect2(HX0, -HZ, HX1 - HX0, HZ * 2.0), _bp_surface("concrete", 7.0, 0.22, true, Color(1.0, 0.97, 0.92)), "concrete"],
		["Apron", Rect2(HX1, -80, 110, 160), _bp_surface("concrete", 9.0, 0.3, true, Color(0.82, 0.8, 0.78)), "concrete"],
		["Taxiway", Rect2(HX1, -12, 110, 24), _bp_surface("asphalt", 4.0, 0.55), "asphalt"],
		["TurnPadN", Rect2(60, -140, 64, 26), _bp_surface("asphalt", 4.0, 0.55), "asphalt"],
		["TurnPadS", Rect2(60, 114, 64, 26), _bp_surface("asphalt", 4.0, 0.55), "asphalt"],
		["Runway", Rect2(90, -140, 34, 280), _bp_surface("asphalt", 4.0, 0.58, true, Color(0.9, 0.9, 0.92)), "asphalt"],
	], g)


# ---------------------------------------------------------------- markings
func _markings(g0: Node) -> void:
	var g := _group("Markings", g0)
	var yellow := _mat(Color(0.98, 0.72, 0.1), 0.5, 0.0, 0.15)
	var white := _mat(Color(0.95, 0.95, 0.92), 0.5)
	var dash: Array = []
	var x := HX1 + 4.0
	while x < 88.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(4.0, 0.02, 0.4)), Vector3(x, 0.012, 0)))
		x += 7.0
	_scatter("TaxiLine", _box(Vector3.ONE), yellow, dash, [], g, false)
	# Lead-in lines curving to the fuel apron and the plane.
	var lead: Array = []
	for k in 16:
		var a := float(k) / 15.0 * PI * 0.5
		lead.append(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(2.4, 0.02, 0.35)), Vector3(10.0 + sin(a) * 26.0, 0.012, 26.0 - cos(a) * 26.0 + 0.0)))
		lead.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(2.4, 0.02, 0.35)), Vector3(20.0 + sin(a) * 26.0, 0.012, -26.0 + cos(a) * 26.0)))
	# Yellow lane lines out of the hangar door (the concept).
	for s: float in [-1.0, 1.0]:
		lead.append(Transform3D(Basis.from_scale(Vector3(40.0, 0.02, 0.5)), Vector3(0, 0.012, s * 16.0)))
	_scatter("LeadLines", _box(Vector3.ONE), yellow, lead, [], g, false)
	var rw: Array = []
	var z := -132.0
	while z < 132.0:
		rw.append(Transform3D(Basis.from_scale(Vector3(0.9, 0.02, 6.0)), Vector3(107, 0.012, z)))
		z += 14.0
	for s: float in [-1.0, 1.0]:
		rw.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.02, 276.0)), Vector3(107.0 + s * 15.5, 0.012, 0)))
		for k in 8:
			rw.append(Transform3D(Basis.from_scale(Vector3(1.3, 0.02, 9.0)), Vector3(97.5 + k * 2.7, 0.012, s * 122.0)))
	# Crosswalk stripes where the taxiway meets the runway.
	for k in 6:
		rw.append(Transform3D(Basis.from_scale(Vector3(1.4, 0.02, 7.0)), Vector3(80.0 - k * 2.8, 0.012, 0)))
	_scatter("RunwayLines", _box(Vector3.ONE), white, rw, [], g, false)
	for rn: Array in [["09", -112.0, 180.0], ["27", 112.0, 0.0]]:
		var lb := _label(String(rn[0]), Vector3(107, 0.03, float(rn[1])), Vector3(0, 0, 1), 600, Color(0.95, 0.95, 0.92), g)
		lb.rotation_degrees = Vector3(-90, float(rn[2]), 0)
		lb.outline_size = 0
	# A checkered start grid on the hangar floor at the loader ramp's foot.
	var ck := _bp_surface("checker", 2.4)
	_bp_box(ck, g, Vector3(-92, 0.01, 22), Vector3(16, 0.02, 4.8), Basis.IDENTITY, false)
	# Expansion joints on the hangar floor, oil stains, tyre marks.
	var joints: Array = []
	# (the apron's slabs too: 10 m concrete panels)
	var ax := HX1 + 10.0
	while ax < 90.0:
		joints.append(Transform3D(Basis.from_scale(Vector3(0.14, 0.02, 160.0)), Vector3(ax, 0.008, 0)))
		ax += 10.0
	var az := -70.0
	while az < 80.0:
		if absf(az) > 13.0:
			joints.append(Transform3D(Basis.from_scale(Vector3(110.0, 0.02, 0.14)), Vector3(35, 0.008, az)))
		az += 10.0
	var jx := HX0 + 10.0
	while jx < HX1:
		joints.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.02, HZ * 2.0)), Vector3(jx, 0.008, 0)))
		jx += 10.0
	var jz := -HZ + 10.0
	while jz < HZ:
		joints.append(Transform3D(Basis.from_scale(Vector3(HX1 - HX0, 0.02, 0.12)), Vector3((HX0 + HX1) * 0.5, 0.008, jz)))
		jz += 10.0
	_scatter("Joints", _box(Vector3.ONE), _mat(Color(0.42, 0.4, 0.38), 0.9), joints, [], g, false)
	var stains: Array = []
	for i in 26:
		var p := Vector3(rng.randf_range(HX0 + 8, HX1 - 4), 0.006, rng.randf_range(-HZ + 8, HZ - 8))
		var r := rng.randf_range(0.8, 2.6)
		stains.append(Transform3D(Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.6, 1.2))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.2, 0.2, 0.2, 0.45), 0.25, 0.2), stains, [], g, false)
	var marks: Array = []
	var tyre := _mat(Color(0.05, 0.05, 0.05, 0.35), 0.4)
	for arc: Array in [[Vector3(10, 0, 30), 22.0, 0.2], [Vector3(30, 0, -30), 18.0, 2.4], [Vector3(-60, 0, 30), 16.0, 4.0], [Vector3(-60, 0, -30), 20.0, 1.2], [Vector3(70, 0, 20), 26.0, 3.1]]:
		var c: Vector3 = arc[0]
		var rr: float = arc[1]
		var a0: float = arc[2]
		for s: float in [-0.6, 0.6]:
			for k in 14:
				var a := a0 + k * 0.09
				var p := c + Vector3(cos(a), 0, sin(a)) * (rr + s)
				marks.append(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(0.35, 0.01, rr * 0.095)), p + Vector3.UP * 0.007))
	_scatter("TyreMarks", _box(Vector3.ONE), tyre, marks, [], g, false)


# ---------------------------------------------------------------- the hangar
func _hangar(g0: Node) -> void:
	var g := _group("Hangar", g0)
	var wall := _bp_surface("corrugated", 5.0, 0.42, true, Color(0.88, 0.88, 0.9))
	var roof := _bp_surface("corrugated", 4.0, 0.55, true, Color(0.62, 0.63, 0.66))
	var cx := (HX0 + HX1) * 0.5
	_solid_box("WallW", Vector3(1.5, HH, HZ * 2.0), Transform3D(Basis.IDENTITY, Vector3(HX0 - 0.75, HH * 0.5, 0)), wall, g, "metal")
	_solid_box("WallN", Vector3(HX1 - HX0 + 3.0, HH, 1.5), Transform3D(Basis.IDENTITY, Vector3(cx, HH * 0.5, -HZ - 0.75)), wall, g, "metal")
	_solid_box("WallS", Vector3(HX1 - HX0 + 3.0, HH, 1.5), Transform3D(Basis.IDENTITY, Vector3(cx, HH * 0.5, HZ + 0.75)), wall, g, "metal")
	# East wall: the big open door in the middle.
	for s: float in [-1.0, 1.0]:
		var zc := s * (DOOR + (HZ - DOOR) * 0.5)
		_solid_box("WallE", Vector3(1.5, HH, HZ - DOOR), Transform3D(Basis.IDENTITY, Vector3(HX1 + 0.75, HH * 0.5, zc)), wall, g, "metal")
		# The door's jambs: red steel with hazard stripes at the foot.
		_bp_box(m_red_steel, g, Vector3(HX1 + 0.8, (HH - 6.0) * 0.5, s * (DOOR + 0.6)), Vector3(1.8, HH - 6.0, 1.2))
		_bp_box(m_hazard, g, Vector3(HX1 + 0.8, 2.0, s * (DOOR + 0.6)), Vector3(1.86, 4.0, 1.26))
	_solid_box("DoorHeader", Vector3(1.5, 6.0, DOOR * 2.0), Transform3D(Basis.IDENTITY, Vector3(HX1 + 0.75, HH - 3.0, 0)), wall, g, "metal")
	_bp_box(m_red_steel, g, Vector3(HX1 + 0.8, HH - 6.4, 0), Vector3(1.8, 0.9, DOOR * 2.0 + 2.4))
	_bp_box(m_hazard, g, Vector3(HX1 + 1.75, HH - 6.4, 0), Vector3(0.1, 0.7, DOOR * 2.0))
	# The roof: a shallow arch of panels (solid: Rauel, Oct 9 - you could fly
	# out through it; it spans the whole hangar, wall to wall).
	var rr := (HZ + 1.5) / sin(0.35)
	for i in 14:
		var a := lerpf(-0.35, 0.35, float(i) / 13.0)
		var z := sin(a) * rr
		var y := HH + rr * (cos(a) - cos(0.35))
		_solid_box("Roof", Vector3(HX1 - HX0 + 3.0, 1.0, 2.0 * rr * sin(0.35 / 13.0) + 1.2), Transform3D(Basis(Vector3.RIGHT, -a), Vector3(cx, y, z)), roof, g, "metal")
		if y > HH + 0.3:
			for xw: float in [HX0 - 0.75, HX1 + 0.75]:
				_solid_box("Gable", Vector3(1.5, y - HH + 0.4, 2.0 * rr * sin(0.35 / 13.0) + 0.4), Transform3D(Basis.IDENTITY, Vector3(xw, (HH + y) * 0.5, z)), wall, g, "metal")
	# Red arched trusses (the concept): a top and a bottom chord following
	# the roof, a zigzag web between, columns down the side walls.
	var x := HX0 + 6.0
	while x < HX1 - 1.0:
		var prev_t := Vector3.ZERO
		var prev_b := Vector3.ZERO
		for i in 21:
			var a := lerpf(-0.35, 0.35, float(i) / 20.0)
			var zt := sin(a) * rr * 0.985
			var yt := HH + rr * (cos(a) - cos(0.35)) - 1.0
			var top := Vector3(x, yt, zt)
			var bot := Vector3(x, yt - 2.0, zt * 0.99)
			if i > 0:
				_bp_bar(m_red_steel, g, prev_t, top, 0.5, 0.6)
				_bp_bar(m_red_steel, g, prev_b, bot, 0.4, 0.45)
				_bp_bar(m_red_steel, g, prev_t if i % 2 == 0 else prev_b, bot if i % 2 == 0 else top, 0.22, 0.22)
			prev_t = top
			prev_b = bot
		for s: float in [-1.0, 1.0]:
			_bp_bar(m_red_steel, g, Vector3(x, 0, s * (HZ - 0.5)), Vector3(x, HH - 1.0, s * (HZ - 0.5)), 0.8, 0.6)
		x += 10.0
	# Purlins along the hangar under the roof.
	var purlin := _mat(Color(0.3, 0.3, 0.32), 0.5, 0.6)
	for i in 9:
		var a := lerpf(-0.32, 0.32, float(i) / 8.0)
		var z2 := sin(a) * rr * 0.98
		var y2 := HH + rr * (cos(a) - cos(0.35)) - 0.6
		_bp_bar(purlin, g, Vector3(HX0, y2, z2), Vector3(HX1, y2, z2), 0.25, 0.3)
	# Warm high-bay lamps under the trusses.
	var lamps: Array = []
	x = HX0 + 16.0
	while x < HX1 - 4.0:
		for z: float in [-36.0, 0.0, 36.0]:
			lamps.append(Transform3D(Basis.from_scale(Vector3(2.0, 0.6, 2.0)), Vector3(x, HH - 4.2, z)))
			_light("WorkLight", Vector3(x, HH - 5.5, z), Color(1.0, 0.8, 0.55), 2.3, 34.0, g)
		x += 24.0
	_scatter("WorkLamps", _cyl(0.5, 1.0, 0.25, 16), _mat(Color(1.0, 0.86, 0.6), 0.3, 0.0, 5.0), lamps, [], g, false)
	# Strip lights along the walls (the concept's lit window band).
	for s: float in [-1.0, 1.0]:
		_bp_box(_mat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 2.2), g, Vector3(cx, HH - 7.0, s * (HZ - 0.05)), Vector3(HX1 - HX0 - 4.0, 1.4, 0.1), Basis.IDENTITY, false)
	_bp_box(_mat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 2.2), g, Vector3(HX0 + 0.05, HH - 7.0, 0), Vector3(0.1, 1.4, HZ * 2.0 - 4.0), Basis.IDENTITY, false)
	# Tyres in the corners, crates.
	# (No barriers along the inner walls: the walls are for wall rides and
	# wall jumps.)
	for p: Vector3 in [Vector3(-23, 0, 58), Vector3(-23, 0, -58), Vector3(-117, 0, 40), Vector3(-117, 0, -40), Vector3(-26, 0, 56)]:
		_bp_tyres(p, 3, g)
	var crate := _bp_mat("bp_plywood", Color(0.8, 0.7, 0.58), 2.0, 0.8)
	for p: Vector3 in [Vector3(-116, 0, 44), Vector3(-116, 0, 50), Vector3(-116, 2.4, 47), Vector3(-26, 0, 44), Vector3(-26, 0, -60), Vector3(-29, 0, -60)]:
		_solid_box("Crate", Vector3(2.6, 2.4, 2.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2, 0)), crate, g, "wood")
	_label("MERIDEN MARKHAM", Vector3(HX1 + 1.6, HH - 1.5, 0), Vector3(1, 0, 0), 520, Color(0.12, 0.2, 0.4), g)
	_label("HANGAR 2", Vector3(HX1 + 1.6, HH - 4.2, 22), Vector3(1, 0, 0), 260, Color(0.9, 0.3, 0.15), g)
	_audio_zone("HangarEcho", Vector3(cx, 10, 0), Vector3(HX1 - HX0, 22, HZ * 2.0), ["echo"], g)
	# Outside: wall lamps over the door.
	var wl: Array = []
	for z: float in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		wl.append(Vector3(HX1 + 2.0, HH - 0.4, z))
	_bp_lamps(wl, Color(1.0, 0.85, 0.6), 1.0, g, 6.0)


## The start: the elevated cargo loader at the south end, a broad metal
## ramp down to the floor, pallets for a little left launch, the baggage
## cart rail along the right.
func _loader(g0: Node) -> void:
	var g := _group("Loader", g0)
	var plate := _bp_surface("diamond", 1.6)
	# Platform 5 up, x -104..-80, z 46..62 (laptop 3 is in a recess under it).
	_solid_box("LoaderDeck", Vector3(24, 1.0, 16), Transform3D(Basis.IDENTITY, Vector3(-92, 4.5, 54)), plate, g, "metal")
	_bp_box(m_hazard, g, Vector3(-92, 4.5, 46.0), Vector3(24.05, 1.02, 0.4))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_box("LoaderLeg", Vector3(1.0, 4.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(-92 + sx * 11.0, 2.0, 54 + sz * 7.0)), m_yellow, g, "metal")
		_bp_bar(m_yellow, g, Vector3(-92 + sx * 11.0, 0.5, 47), Vector3(-92 + sx * 11.0, 3.8, 61), 0.3, 0.3)
	_bp_rail_posts([Vector3(-104, 6.1, 61.6), Vector3(-80, 6.1, 61.6)], func(_p: Vector3) -> float: return 5.0, g, 4.0)
	_tube("LoaderRail", [Vector3(-104, 6.1, 61.6), Vector3(-80, 6.1, 61.6)], 0.12, _bp_surface("steel", 1.5), g)
	# The broad ramp down to the floor, heading north.
	_bp_kicker("LoaderRamp", Vector3(-92, 0, 26), PI, 20.0, 18.0, 5.0, g, 0.0, "metal", "diamond")
	# Pallets: a small kicker to the left of the ramp foot.
	var wood := _bp_mat("bp_plywood", Color(0.82, 0.66, 0.5), 2.0, 0.85)
	_bp_kicker("PalletKicker", Vector3(-108, 0, 18), 0.0, 5.0, 6.0, 1.4, g, 1.5, "wood")
	for k in 3:
		_solid_box("Pallet", Vector3(3.2, 0.5 + k * 0.5, 3.2), Transform3D(Basis(Vector3.UP, 0.1 * k), Vector3(-113 + k * 0.2, 0.25 + k * 0.25, 12 - k * 3.4)), wood, g, "wood")
	# The baggage cart train, its rail along the top (P sits on it).
	var tarp := _bp_surface("container_blue", 2.5, -1.0, false)
	for k in 4:
		var c := Vector3(-76, 0, 14 - k * 7.5)
		_solid_box("Cart%d" % k, Vector3(3.4, 1.2, 6.4), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.9, 0)), tarp, g, "metal")
		_bp_box(m_yellow, g, c + Vector3(0, 0.32, 0), Vector3(3.5, 0.15, 6.6))
		_bp_box(m_dark, g, c + Vector3(0, 0.3, -3.6), Vector3(0.2, 0.15, 1.2))
		for s: float in [-1.0, 1.0]:
			for wz: float in [2.0, -2.0]:
				_own(_mi("Wheel", _cyl(0.35, 0.3, -1.0, 10), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), c + Vector3(s * 1.6, 0.35, wz))), g)
	_bp_kicker("CartRamp", Vector3(-76, 0, 22), 0.0, 5.0, 3.6, 1.6, g, 0.0, "metal", "diamond")
	_stunt_rail("BaggageRail", "baggage", "BAGGAGE CART RAIL", [Vector3(-76, 1.75, 17.5), Vector3(-76, 1.75, -9.5)], g, 1.5)
	_recovery("RecoverHangar", Vector3(-92, 0, 10), PI * 0.0, g)
	# The kit's checkered start arch over the start.
	_bp_start_arch(Transform3D(Basis.IDENTITY, Vector3(-92, 5.0, 49)), 14.0, g, 3.4)


## Three luggage containers in a pyramid in the middle of the hangar: ramps
## up both sides, a handrail across the top (C).
func _containers(g0: Node) -> void:
	var g := _group("ContainerPyramid", g0)
	var c := Vector3(-60, 0, -8)
	_bp_container("ULD_A", c + Vector3(-4.2, 2.5, 0), 0.0, Vector3(8, 5, 12), "corrugated", g)
	_bp_container("ULD_B", c + Vector3(4.2, 2.5, 0), 0.0, Vector3(8, 5, 12), "container_red", g)
	_bp_container("ULD_C", c + Vector3(0, 7.5, 0), 0.0, Vector3(8, 5, 12), "container_blue", g)
	# Ramps onto the lower pair from east and west, and up onto the top one.
	# West: one long ramp right up to the top; east: onto the lower pair.
	_bp_kicker("RampW", c + Vector3(-30, 0, 0), -PI * 0.5, 26.0, 8.0, 10.0, g, 0.0, "metal", "diamond")
	_bp_kicker("RampE", c + Vector3(22, 0, 0), PI * 0.5, 14.0, 10.0, 5.0, g, 0.0, "metal", "diamond")
	_stunt_rail("ContainerRail", "container", "CONTAINER HANDRAIL", [c + Vector3(-3.6, 10.6, -5.2), c + Vector3(3.6, 10.6, -5.2)], g, 10.0)
	_stunt_rail("ContainerRail2", "container2", "CONTAINER HANDRAIL", [c + Vector3(-3.6, 10.6, 5.2), c + Vector3(3.6, 10.6, 5.2)], g, 10.0)
	_bp_cutout("bp_chevron_sign", c + Vector3(-4.2, 1.0, 6.1), Vector3(0, 0, 1), 2.6, g)


## The retired hangar door: a long curved wall ramp along the west wall.
func _door_ramp(g0: Node) -> void:
	var g := _group("DoorRamp", g0)
	var qp := _bp_quarter_pipe("HangarDoor", Vector3(HX0 + 9.0, 0, 0), PI * 0.5, 7.0, 70.0, g, 80.0, 1.5, "metal")
	_lip("DoorLip", "door", "HANGAR DOOR LIP", qp[1], qp[2], qp[3], g)
	# Hazard stripes along the top (the concept), the red door frame behind.
	var top_y := 7.0 * (1.0 - cos(deg_to_rad(80.0)))
	var top_x := HX0 + 9.0 - 7.0 * sin(deg_to_rad(80.0))
	_bp_box(m_hazard, g, Vector3(top_x - 0.75, top_y + 0.012, 0), Vector3(1.5, 0.02, 69.6), Basis.IDENTITY, false)
	for z: float in [-36.0, 36.0]:
		_bp_box(m_red_steel, g, Vector3(HX0 + 0.6, HH * 0.5 - 2.0, z), Vector3(1.0, HH - 4.0, 1.4))
	_bp_box(m_red_steel, g, Vector3(HX0 + 0.6, HH - 4.0, 0), Vector3(1.0, 1.4, 73.4))


## Two curved cargo containers facing each other: a U-shaped transition on
## the right side of the hangar (O inside it).
func _u_transition(g0: Node) -> void:
	var g := _group("UTransition", g0)
	var z0 := 30.0
	var a := _bp_quarter_pipe("U_North", Vector3(-44, 0, z0 - 7.0), 0.0, 5.0, 16.0, g, 75.0, 2.0, "metal")
	var b := _bp_quarter_pipe("U_South", Vector3(-44, 0, z0 + 7.0), PI, 5.0, 16.0, g, 75.0, 2.0, "metal")
	_lip("ULipN", "u_north", "U-PIPE LIP", a[1], a[2], a[3], g)
	_lip("ULipS", "u_south", "U-PIPE LIP", b[1], b[2], b[3], g)
	_bp_box(_bp_surface("plywood", 4.0), g, Vector3(-44, 0.01, z0), Vector3(16, 0.02, 14), Basis.IDENTITY, false)


## The raised rear dock with its transfer gap and conveyor-edge rail, and
## the secret office underneath it (E and laptop 1).
func _dock(g0: Node) -> void:
	var g := _group("Dock", g0)
	var conc := _bp_surface("concrete_worn", 5.0, 0.6, true, Color(0.95, 0.93, 0.9))
	var dark := _mat(Color(0.16, 0.16, 0.17), 0.9)
	var y := 4.0
	# Two dock slabs with a 7 m transfer gap between them, z -64..-46; the
	# east one is hollow at its west end: the secret office.
	_solid_box("DockW", Vector3(28, y, 18), Transform3D(Basis.IDENTITY, Vector3(-104, y * 0.5, -55)), conc, g)
	_solid_box("DockE", Vector3(22, y, 18), Transform3D(Basis.IDENTITY, Vector3(-58, y * 0.5, -55)), conc, g)
	for r: Vector2 in [Vector2(-118, -90), Vector2(-69, -47)]:
		_bp_box(m_hazard, g, Vector3((r.x + r.y) * 0.5, y - 0.35, -45.98), Vector3(r.y - r.x, 0.7, 0.04), Basis.IDENTITY, false)
	_bp_kicker("DockRamp", Vector3(-38, 0, -50), PI * 0.5, 12.0, 10.0, y, g, 0.0, "concrete", "diamond")
	# The conveyor along the dock's front edge: a long rail over the gap.
	var belt := _mat(Color(0.1, 0.1, 0.11), 0.75)
	_solid_box("Conveyor", Vector3(48, 1.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(-84, y + 0.5, -46.6)), belt, g, "metal")
	_bp_box(m_yellow, g, Vector3(-84, y + 0.5, -45.78), Vector3(48, 0.9, 0.06))
	var rx := -106.0
	while rx < -60.0:
		_bp_box(_bp_surface("steel"), g, Vector3(rx, y + 1.0, -46.6), Vector3(0.3, 0.06, 1.5))
		rx += 1.6
	_stunt_rail("ConveyorRail", "conveyor", "DOCK CONVEYOR", [Vector3(-106, y + 1.15, -45.6), Vector3(-62, y + 1.15, -45.6)], g, INF)
	# Luggage on the conveyor and the dock (the concept's suitcases).
	var bags := [Color(0.75, 0.12, 0.12), Color(0.15, 0.3, 0.6), Color(0.9, 0.7, 0.15), Color(0.2, 0.2, 0.22), Color(0.45, 0.28, 0.18)]
	var bag_mat := _vertex_color_mat(0.55)
	var bi := 0
	for bx: float in [-115.0, -112.0, -98.0, -95.0, -66.0, -52.0, -50.0]:
		_bp_put(_bp_unit_mesh("box"), bag_mat, g, Transform3D(Basis(Vector3.UP, bi * 0.4).scaled(Vector3(1.4, 1.0, 0.6)), Vector3(bx, y + 0.5, -60.0 + (bi % 3) * 3.0)), bags[bi % bags.size()])
		bi += 1
	# The secret office: x -83..-69 under the dock, open to the hangar.
	var ox := -76.0
	_solid_box("OfficeRoof", Vector3(14, 0.6, 18), Transform3D(Basis.IDENTITY, Vector3(ox, y - 0.3, -55)), conc, g)
	for sx: float in [-1.0, 1.0]:
		_solid_box("OfficeWall", Vector3(0.5, y - 0.6, 18), Transform3D(Basis.IDENTITY, Vector3(ox + sx * 6.75, (y - 0.6) * 0.5, -55)), dark, g)
	_solid_box("OfficeBack", Vector3(14, y - 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(ox, (y - 0.6) * 0.5, -63.8)), dark, g)
	_solid_box("Desk", Vector3(3.0, 1.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(ox + 3.0, 0.5, -61)), _bp_mat("bp_plywood", Color(0.6, 0.42, 0.28), 2.0, 0.7), g)
	_light("DeskLamp", Vector3(ox + 3.0, 2.6, -60), Color(1.0, 0.75, 0.45), 1.6, 9.0, g)
	_label("STAFF", Vector3(ox, 2.9, -45.9), Vector3(0, 0, 1), 90, Color(1, 0.85, 0.3), g)
	_recovery("RecoverDock", Vector3(-62, y, -54), PI * 0.5, g)


# ---------------------------------------------------------------- outside
func _apron(g0: Node) -> void:
	var g := _group("Apron", g0)
	# The fuel truck (the props sheet: white cab, a silver tank with a red
	# band), a side launch up onto its roof (T on top).
	var tc := Vector3(65.5, 0, -24)
	# (Oct 24, 3D models pack 1) The Tripo fuel truck, cab north: scaled
	# evenly so its flat roof is the old tank top (5.1 m, level with the
	# kicker's top, under the wing tip), its back where the old one's was
	# (z -17). It's 11 m long (the boxes were 18), so the roof is shorter.
	# Solid: one hull round the model.
	var txf := Transform3D(Basis.from_scale(Vector3.ONE * TRUCK_SCALE), tc + Vector3(0, 0, 7.0 - TRUCK_SCALE * 0.5))
	_tripo_put("fuel_truck", txf, g, "FuelTruck")
	_tripo_hull("Truck", "fuel_truck", txf, func(_p: Vector3) -> bool: return true, g)
	_bp_lamps([txf * Vector3(-0.12, 0.47, -0.42), txf * Vector3(0.12, 0.47, -0.42)], Color(1.0, 0.6, 0.1), 0.35, g)
	# Up its back (heading north), off its nose and onto the plane's wing:
	# the concept's dark steel kicker with yellow chevrons.
	_bp_kicker("TruckLaunch", tc + Vector3(0, 0, 20.0), 0.0, 10.0, 6.0, 5.1, g, 0.0, "metal", "diamond", "hazard")
	_chevrons_on(tc + Vector3(0, 0, 20.0), 0.0, 10.0, 5.1, 2, g)
	# The windsock platform: a small high perch with its own wedge.
	var wp := Vector3(28, 0, -62)
	_solid_box("Perch", Vector3(4, 3.2, 4), Transform3D(Basis.IDENTITY, wp + Vector3(0, 1.6, 0)), _bp_surface("concrete", 2.0, -1.0, false), g)
	_bp_box(m_hazard, g, wp + Vector3(0, 2.9, 0), Vector3(4.04, 0.6, 4.04))
	_bp_kicker("PerchWedge", wp + Vector3(0, 0, 11.0), 0.0, 9.0, 4.0, 3.2, g, 0.0, "concrete", "diamond", "hazard")
	_own(_mi("SockPole", _cyl(0.12, 6.0), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, wp + Vector3(1.5, 6.2, 1.5))), g)
	for k in 5:
		var col := Color(1.0, 0.3, 0.1) if k % 2 == 0 else Color(0.96, 0.96, 0.94)
		var r0 := 0.5 - k * 0.05
		_own(_mi("Sock", _cyl(r0, 0.6, r0 - 0.05, 10), _mat(col, 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), wp + Vector3(1.8 + k * 0.6, 8.8, 1.5))), g)
	# Apron clutter: cones, tugs, baggage carts, tyre stacks.
	var cones: Array = []
	for i in 14:
		var p := Vector3(rng.randf_range(-10, 80), 0, rng.randf_range(-70, 70))
		if absf(p.z) < 16.0 or p.distance_to(tc) < 22.0 or p.distance_to(wp) < 12.0 or p.distance_to(Vector3(70, 0, -45)) < 32.0 or p.distance_to(TOWER) < 22.0 \
				or p.distance_to(Vector3(14, 0, 52)) < 14.0 or p.distance_to(Vector3(-2, 0, -68)) < 14.0:
			continue
		cones.append(p)
	_bp_cones(cones, g, 1.0)
	_tug(Vector3(44, 0, -40), 0.6, g)
	_tug(Vector3(8, 0, 66), -0.3, g)
	for p: Vector3 in [Vector3(-12, 0, -40), Vector3(-12, 0, -44), Vector3(-15, 0, -42), Vector3(84, 0, 40), Vector3(84, 0, 44)]:
		_bp_tyres(p, 3, g)
	# (Oct 22) A tyre rack by the west stacks and oil drums by the east ones
	# (Designersoup, CC0), solid.
	var rack := Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.5), Vector3(-17.5, 0, -42))
	_bp_put(_ds_mesh("tire_rack"), _ds_mesh("tire_rack").surface_get_material(0), g, rack)
	_solid_box("TyreRack", Vector3(1.5, 2.5, 3.1), Transform3D(Basis.IDENTITY, Vector3(-17.5, 1.25, -42)), null, g, "metal").get_node("Mesh").free()
	var drum := _ds_mesh("oildrum")
	for d: Vector3 in [Vector3(86.6, 0, 41.2), Vector3(87.8, 0, 42.4), Vector3(86.4, 0, 42.8)]:
		_bp_put(drum, drum.surface_get_material(0), g, Transform3D(Basis(Vector3.UP, d.z) * Basis.from_scale(Vector3.ONE * 1.4), d))
		_solid_cyl("Drum", 0.45, 1.3, d + Vector3.UP * 0.65, null, g).get_node("Mesh").free()
	_recovery("RecoverTaxiway", Vector3(-2, 0, 0), -PI * 0.5, g)
	_recovery("RecoverApron", Vector3(40, 0, 18), PI, g)


## Yellow chevrons painted up a kicker's slope (pointing up it).
func _chevrons_on(at: Vector3, yaw: float, length: float, height: float, n: int, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var ang := atan2(height, length)
	var nrm := b * Basis(Vector3.RIGHT, ang) * Vector3.UP
	var fwd := (b * Vector3(0, height, -length)).normalized()
	var side := b.x
	if not _bp_mat_cache.has("chevron_paint"):
		_bp_mat_cache["chevron_paint"] = _mat(Color(1.0, 0.75, 0.1), 0.5, 0.0, 0.25)
	var yel: Material = _bp_mat_cache["chevron_paint"]
	for i in n:
		var t := (i + 1.0) / (n + 1.0)
		var c := at + b * Vector3(0, height * t, -length * t) + nrm * 0.02
		for s: float in [-1.0, 1.0]:
			_bp_bar(yel, g, c + side * s * 1.5 - fwd * 0.6, c + fwd * 0.7, 0.55, 0.02, nrm, false)


## A baggage tug (solid, from the props sheet: white, hazard bumper).
func _tug(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Tug", Vector3(3.2, 1.6, 5.0), Transform3D(b, p + Vector3(0, 1.1, 0)), m_white, g, "metal")
	_bp_box(m_white, g, p + b * Vector3(0, 2.6, 1.2), Vector3(2.8, 1.4, 2.0), b)
	_bp_box(_mat(Color(0.15, 0.2, 0.26), 0.1, 0.5), g, p + b * Vector3(0, 2.7, 0.18), Vector3(2.6, 0.9, 0.05), b)
	_bp_box(m_hazard, g, p + b * Vector3(0, 0.55, -2.55), Vector3(3.3, 0.5, 0.15), b)
	_bp_lamps([p + b * Vector3(0, 3.45, 1.2)], Color(1.0, 0.55, 0.1), 0.3, g)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.6, 1.6]:
			_bp_put(_bp_unit_mesh("cyl16"), _bp_mat_cache.get("tyre", m_dark) as Material, g, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(1.3, 0.5, 1.3)), p + b * Vector3(sx * 1.6, 0.65, sz)))


## The parked cargo plane (the concept's grey C-17 style lifter): a high
## wing over the fuselage (its leading edge a rail from the truck roof), four
## engines, a T-tail; the near inner engine's cowling a shelter with laptop
## 2. (Oct 11: the fuselage is lowered so the wing passes over it - the
## wing rail used to run through the fuselage, so you "ground through" it.)
## (Oct 24, 3D models pack 1) Now the Tripo cargo plane, nose west: as wide
## and as long as before (52 m), its height squashed to 0.7 so the wing's
## top is the old one's (7.45 m). Its wings are swept back, so it's parked
## turned 11 degrees: the truck-side wing's leading edge (the rail) runs
## north-south over the truck's lane as before. Solid: hulls round the
## model's fuselage, wing (its tips droop) and tail. The rail follows the
## leading edge and rises over the fuselage's back. Laptop 2's shelf is now
## a service stand under the near engine.
func _plane(g0: Node) -> void:
	var g := _group("CargoPlane", g0)
	var b := Basis(Vector3.UP, PLANE_YAW)
	var dark_grey := _mat(Color(0.42, 0.44, 0.46), 0.5, 0.4)
	var pxf := _plane_xf()
	_tripo_put("cargo_plane", pxf, g, "PlaneModel")
	# The model's own space: x across (its left wing is our south), z along
	# (nose -z), y up. The fuselage, then the tail cone, fin and tail plane.
	_tripo_hull("Fuselage", "cargo_plane", pxf, func(p: Vector3) -> bool: return absf(p.x) < 0.1 and p.z < 0.25, g)
	_tripo_hull("TailCone", "cargo_plane", pxf, func(p: Vector3) -> bool: return absf(p.x) < 0.1 and p.z >= 0.24 and p.y < 0.25, g)
	_tripo_hull("Fin", "cargo_plane", pxf, func(p: Vector3) -> bool: return absf(p.x) < 0.03 and p.z >= 0.24 and p.y >= 0.22, g)
	_tripo_hull("TailPlane", "cargo_plane", pxf, func(p: Vector3) -> bool: return absf(p.x) >= 0.03 and p.z > 0.33 and p.y > 0.3, g)
	_tripo_hull("Wing", "cargo_plane", pxf, func(p: Vector3) -> bool: return absf(p.x) > 0.085 and p.y > 0.17 and p.z > -0.16 and p.z < 0.08, g)
	# The rail along the wing's leading edge (it used to be straight at x
	# -4.5 from the middle), 0.15 m over the wing's top, straight over the
	# fuselage's back in the middle. The edge, measured on the
	# model (its engines' intakes stick out ahead of it, so it's a table).
	var rail: Array = []
	var pts := _tripo_points("cargo_plane")
	var edge := [[0.12, -0.126], [0.2, -0.114], [0.28, -0.102], [0.32, -0.093], [0.36, -0.084], [0.4, -0.078], [0.44, -0.069], [0.48, -0.057]]
	var k := -0.48
	while k <= 0.481:
		var le := -0.126
		for i in range(1, edge.size()):
			if absf(k) <= edge[i][0] + 0.001:
				le = lerpf(edge[i - 1][1], edge[i][1], clampf((absf(k) - edge[i - 1][0]) / (edge[i][0] - edge[i - 1][0]), 0.0, 1.0))
				break
		var top := -1.0
		for p: Vector3 in pts:
			if absf(p.x - k) < 0.02 and absf(p.z - (le + 0.008)) < 0.012:
				top = maxf(top, p.y)
		if top > 0.0:
			rail.append(pxf * Vector3(k, top, le + 0.008) + Vector3.UP * 0.15)
		k += 0.04
	# Smooth out the mesh's little bumps in height.
	for _pass in 2:
		var ys: Array = rail.map(func(v: Vector3) -> float: return v.y)
		for i in range(1, rail.size() - 1):
			rail[i] = Vector3(rail[i].x, (ys[i - 1] + 2.0 * ys[i] + ys[i + 1]) * 0.25, rail[i].z)
	_stunt_rail("WingRail", "wing", "CARGO PLANE WING", rail, g, INF, false, _bp_surface("steel", 1.5))
	# Laptop 2's service stand under the near inner engine (the old
	# cowling's shelf and its step), on four legs.
	_solid_box("CowlingShelf", Vector3(4.8, 0.3, 2.4), Transform3D(b, _plane_pos(Vector3(-2, 3.2, 10.0))), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.6), g, "metal")
	for lx: float in [-4.2, 0.2]:
		for lz: float in [8.95, 11.05]:
			_own(_mi("StandLeg", _box(Vector3(0.18, 3.05, 0.18)), dark_grey, Transform3D(b, _plane_pos(Vector3(lx, 1.525, lz)))), g)
	_bp_kicker("CowlingStep", _plane_pos(Vector3(-10, 0, 10.0)), -PI * 0.5 + PLANE_YAW, 6.0, 2.6, 3.0, g, 0.0, "metal", "diamond", "hazard")
	# (Oct 15: a made-up carrier, nothing like a real airline's name.) On
	# the fuselage's sides, ahead of the wing.
	var half := 0.0
	for p: Vector3 in pts:
		if p.z > -0.2 and p.z < -0.14 and p.y > 0.11 and p.y < 0.15 and absf(p.x) < 0.12:
			half = maxf(half, absf(p.x))
	var ly := 0.13 * PLANE_SIZE.y
	_label("MARKHAM AIR FREIGHT", _plane_pos(Vector3(-9, ly, half * PLANE_SIZE.z + 0.06)), b * Vector3(0, 0, 1), 115, Color(0.25, 0.28, 0.32), g)
	_label("MARKHAM AIR FREIGHT", _plane_pos(Vector3(-9, ly, -half * PLANE_SIZE.z - 0.06)), b * Vector3(0, 0, -1), 115, Color(0.25, 0.28, 0.32), g)
	# Nav lamps on the wing tips and the top of the tail.
	var tips := [Vector3(-0.49, 0.0, -0.02), Vector3(0.49, 0.0, -0.02)]
	var nav: Array = []
	for t: Vector3 in tips:
		var top := 0.0
		for p: Vector3 in pts:
			if absf(p.x - t.x) < 0.015:
				top = maxf(top, p.y)
		nav.append(pxf * Vector3(t.x, top + 0.004, t.z))
	var tail := Vector3.ZERO
	for p: Vector3 in pts:
		if p.y > tail.y:
			tail = p
	nav.append(pxf * (tail + Vector3(0, 0.006, 0)))
	_bp_lamps(nav, Color(1.0, 0.95, 0.85), 0.25, g, 8.0)


## The cargo plane's size (x across, y up, z along, metres) and placement:
## its middle and its turn (PLANE was the old middle).
const PLANE_SIZE := Vector3(52.0, 36.0, 52.0)
const PLANE_AT := Vector3(72.7, 0, -45.03)
const PLANE_YAW := -0.1894
const TRUCK_SCALE := 11.0

func _plane_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PLANE_YAW + PI * 0.5) * Basis.from_scale(PLANE_SIZE), PLANE_AT)


## A point given from the plane's middle as it was laid out before it was
## turned (+x toward the tail, +z the truck side).
func _plane_pos(rel: Vector3) -> Vector3:
	return PLANE_AT + Basis(Vector3.UP, PLANE_YAW) * rel


## (Oct 24) A Tripo model (assets/models/tripo/game/, made by
## tools/tripo/make_tripo.gd) placed by `xf`.
const TRIPO_SCN := "res://assets/models/tripo/game/%s.scn"
var _tripo_cache := {}

func _tripo_put(model: String, xf: Transform3D, parent: Node, node_name: String) -> Node3D:
	var inst := _instance(TRIPO_SCN % model, parent, node_name) as Node3D
	inst.transform = xf
	return inst


## The model's vertices, in its own space.
func _tripo_points(model: String) -> PackedVector3Array:
	if not _tripo_cache.has(model):
		var inst := (load(TRIPO_SCN % model) as PackedScene).instantiate()
		var out := PackedVector3Array()
		_tripo_collect(inst, Transform3D.IDENTITY, out)
		inst.free()
		_tripo_cache[model] = out
	return _tripo_cache[model]


func _tripo_collect(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		for s in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				out.append(xf * v)
	for ch in n.get_children():
		_tripo_collect(ch, xf, out)


## A solid, unseen convex hull round the model's vertices that pass `keep`
## (tested in the model's own space), placed by `xf`.
func _tripo_hull(node_name: String, model: String, xf: Transform3D, keep: Callable, parent: Node, surface := "metal") -> StaticBody3D:
	var sel := PackedVector3Array()
	for p: Vector3 in _tripo_points(model):
		if keep.call(p):
			sel.append(xf * p)
	while sel.size() % 3 != 0:
		sel.append(sel[0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = sel
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	cs.shape = am.create_convex_shape(true, false)
	sb.add_child(cs)
	_own(sb, parent)
	return sb


## The control tower with a spiral service ramp up to its ledge (K).
## (Oct 11, Rauel: "the tower with the spiral stairs going up should have a
## railing to grind on to go up it": a rail up the ramp's outer edge, caught
## from the ground before the ramp's foot, round the ledge at the top to
## just short of the TOWER LEDGE rail.)
func _tower(g0: Node) -> void:
	var g := _group("Tower", g0)
	var c := TOWER
	_solid_cyl("TowerShaft", 4.0, 26.0, c + Vector3(0, 13.0, 0), m_tower, g)
	for y: float in [4.0, 9.0, 16.0, 21.0]:
		_own(_mi("TowerBand", _cyl(4.05, 0.5, -1.0, 24), _mat(Color(0.55, 0.53, 0.5), 0.7), Transform3D(Basis.IDENTITY, c + Vector3(0, y, 0))), g)
	for i in 8:
		var a := TAU * i / 8.0
		_bp_box(_mat(Color(0.12, 0.15, 0.2), 0.15, 0.5), g, c + Vector3(cos(a) * 4.02, 18.5, sin(a) * 4.02), Vector3(0.05, 2.0, 1.2), Basis(Vector3.UP, -a))
	# The cab: a lit glass ring, a gallery, a dark roof, antennas.
	_own(_mi("CabBase", _cyl(6.0, 1.2, 5.0, 24), m_tower, Transform3D(Basis.IDENTITY, c + Vector3(0, 26.0, 0))), g)
	_own(_mi("Cab", _cyl(6.6, 3.8, 5.8, 24), _mat(Color(0.95, 0.72, 0.42, 0.75), 0.08, 0.3, 0.9), Transform3D(Basis.IDENTITY, c + Vector3(0, 28.5, 0))), g)
	for i in 12:
		var a := TAU * i / 12.0
		_bp_bar(m_dark, g, c + Vector3(cos(a) * 6.6, 26.6, sin(a) * 6.6), c + Vector3(cos(a) * 5.8, 30.4, sin(a) * 5.8), 0.25, 0.25)
	_own(_mi("CabRoof", _cyl(0.6, 1.2, 7.4, 24), _mat(Color(0.25, 0.25, 0.27), 0.5, 0.5), Transform3D(Basis.IDENTITY, c + Vector3(0, 31.0, 0))), g)
	_light("TowerCab", c + Vector3(0, 28.5, 0), Color(1.0, 0.75, 0.45), 1.6, 18.0, g)
	for a: Vector3 in [Vector3(1.5, 0, 0), Vector3(-1.2, 0, 1.0), Vector3(0, 0, -1.5)]:
		_bp_bar(m_dark, g, c + a + Vector3(0, 31.5, 0), c + a + Vector3(0, 35.5, 0), 0.12, 0.12)
	_bp_lamps([c + Vector3(1.5, 35.6, 0), c + Vector3(-1.2, 35.6, 1.0)], Color(1.0, 0.2, 0.15), 0.3, g, 8.0)
	# The ledge round it at 12, and a spiral ramp (a ring of wedges) up to it.
	_solid_cyl("Ledge", 9.5, 0.8, c + Vector3(0, 11.6, 0), _bp_surface("concrete", 3.0, -1.0, false), g)
	var deck := _bp_surface("asphalt", 3.0, 0.5)
	var steps := 20
	var r := 13.0
	for i in steps:
		var a0 := TAU * 1.0 * float(i) / steps
		var a1 := TAU * 1.0 * float(i + 1) / steps
		var y0 := 12.0 * float(i) / steps
		var y1 := 12.0 * float(i + 1) / steps
		var p0 := c + Vector3(cos(a0) * r, y0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, y1, sin(a1) * r)
		var d := p1 - p0
		var flat := Vector3(d.x, 0, d.z)
		var b := Basis.looking_at(flat.normalized(), Vector3.UP)
		b = b * Basis(Vector3.RIGHT, atan2(d.y, flat.length()))
		_solid_box("Spiral%d" % i, Vector3(5.0, 0.6, d.length() + 0.5), Transform3D(b, (p0 + p1) * 0.5 - b.y * 0.3), deck, g, "asphalt")
		# Hazard curbs painted along both edges, the steel edge under them.
		for s: float in [-1.0, 1.0]:
			_bp_box(m_hazard, g, (p0 + p1) * 0.5 + b.x * s * 2.3 + b.y * 0.012, Vector3(0.4, 0.02, d.length() + 0.4), b, false)
			_bp_box(_bp_surface("steel_side", 2.0), g, (p0 + p1) * 0.5 + b.x * s * 2.52 - b.y * 0.3, Vector3(0.06, 0.66, d.length() + 0.5), b)
	_solid_box("SpiralTop", Vector3(5, 0.6, 8), Transform3D(Basis.IDENTITY, c + Vector3(r - 2.5, 11.7, -2)), deck, g, "asphalt")
	_stunt_rail("TowerRail", "tower", "TOWER LEDGE", [c + Vector3(-9.0, 12.9, -2.0), c + Vector3(-6.4, 12.9, -6.4), c + Vector3(-2.0, 12.9, -9.0), c + Vector3(2.0, 12.9, -9.0)], g, 12.0)
	# The spiral rail: on the ramp's outer edge (r 15, 1 above the deck), its
	# foot low on the apron before the ramp starts (so you can catch it from
	# the ground), one turn up, in over the top and round the ledge.
	var rr := 15.0
	var pts: Array = []
	var a := -0.44
	while a < TAU + 0.6:
		var deck_y := 12.0 * clampf(a / TAU, 0.0, 1.0)
		var h := lerpf(0.4, 1.0, clampf((a + 0.44) / 0.9, 0.0, 1.0))
		var rad := rr if a <= TAU else lerpf(rr, 9.2, smoothstep(TAU, TAU + 0.6, a))
		pts.append(c + Vector3(cos(a) * rad, deck_y + h, sin(a) * rad))
		a += 0.12
	a = 0.72
	while a < deg_to_rad(186.0):
		pts.append(c + Vector3(cos(a) * 9.2, 12.9, sin(a) * 9.2))
		a += 0.12
	pts.append(c + Vector3(cos(deg_to_rad(186.0)) * 9.2, 12.9, sin(deg_to_rad(186.0)) * 9.2))
	_stunt_rail("SpiralRail", "tower_spiral", "TOWER SPIRAL RAIL", pts, g, INF)
	# Posts: on the ledge down to it, on the ramp down to its deck (the rail
	# is 1 over it), none where it swings in over the top.
	var tc := c
	var floor_y := func(p: Vector3) -> float:
		var q := p - tc
		var rad2 := Vector2(q.x, q.z).length()
		if rad2 < 9.6:
			return tc.y + 12.0
		if q.y > 12.2 and rad2 < 14.9:
			return p.y
		return p.y - 1.0
	_bp_rail_posts(pts, floor_y, g, 3.0)
	# Amber edge lamps up the ramp and chevron boards on its outer face.
	var studs: Array = []
	for i in steps * 2:
		var a2 := TAU * float(i) / (steps * 2)
		studs.append(c + Vector3(cos(a2) * 15.25, 12.0 * float(i) / (steps * 2) + 0.1, sin(a2) * 15.25))
	_bp_lamps(studs, Color(1.0, 0.65, 0.15), 0.22, g, 6.0)
	for i in [3, 8, 13, 17]:
		var a3 := TAU * (float(i) + 0.5) / steps
		var p3 := c + Vector3(cos(a3) * 15.6, 12.0 * (float(i) + 0.5) / steps - 2.4, sin(a3) * 15.6)
		if p3.y > 0.5:
			_bp_cutout("bp_chevron_sign", p3, Vector3(cos(a3), 0, sin(a3)), 2.0, g)
	_recovery("RecoverTower", c + Vector3(19, 0, -8), PI, g)


## The runway down the east side: seam kickers (marked), turn pads at the
## ends back to the apron, edge lights.
func _runway(g0: Node) -> void:
	var g := _group("Runway", g0)
	for k in 5:
		var z := 100.0 - k * 50.0
		# A hump, both ways (you can come down the runway either way): the
		# concept's dark steel kickers with hazard sides and chevrons.
		_bp_kicker("SeamN%d" % k, Vector3(107, 0.0, z + 6.5), 0.0, 6.0, 14.0, 1.8, g, 0.0, "asphalt", "diamond", "hazard")
		_bp_kicker("SeamS%d" % k, Vector3(107, 0.0, z - 6.5), PI, 6.0, 14.0, 1.8, g, 0.0, "asphalt", "diamond", "hazard")
		_chevrons_on(Vector3(107, 0, z + 6.5), 0.0, 6.0, 1.8, 1, g)
		_chevrons_on(Vector3(107, 0, z - 6.5), PI, 6.0, 1.8, 1, g)
		_solid_box("SeamTop%d" % k, Vector3(14, 1.8, 1.0), Transform3D(Basis.IDENTITY, Vector3(107, 0.9, z)), m_hazard, g, "asphalt")
	_recovery("RecoverRunway", Vector3(95, 0.0, 0), PI, g)
	# Edge lights on short posts: amber along the runway, blue on the taxiway.
	var amber: Array = []
	var blue: Array = []
	var z2 := -136.0
	while z2 <= 136.0:
		for x: float in [88.6, 125.4]:
			amber.append(Vector3(x, 0.55, z2))
			_bp_box(m_dark, g, Vector3(x, 0.25, z2), Vector3(0.3, 0.5, 0.3), Basis.IDENTITY, false)
		z2 += 12.0
	var x2 := HX1 + 6.0
	while x2 < 88.0:
		for s: float in [-1.0, 1.0]:
			if absf(x2 - 10.0) > 2.0:
				blue.append(Vector3(x2, 0.12, s * 12.6))
		x2 += 10.0
	_bp_lamps(amber, Color(1.0, 0.7, 0.2), 0.35, g, 7.0)
	_bp_lamps(blue, Color(0.3, 0.5, 1.0), 0.3, g, 7.0)
	# Taxi signs on the grass (the props sheet).
	_bp_cutout("bp_sign_0927", Vector3(86.0, 0, 92.0), Vector3(-1, 0, 0), 2.4, g, true)
	_bp_cutout("bp_sign_279", Vector3(86.0, 0, -92.0), Vector3(-1, 0, 0), 2.4, g, true)
	_bp_cutout("bp_sign_a2", Vector3(48.0, 0, -84.0), Vector3(0, 0, 1), 2.4, g, true)
	_bp_cutout("bp_sign_apron", Vector3(66.0, 0, 110.0), Vector3(0, 0, -1), 2.4, g, true)
	_bp_cutout("bp_sign_b3", Vector3(70.0, 0, -110.0), Vector3(0, 0, 1), 2.4, g, true)
	_bp_cutout("bp_sign_c1", Vector3(-6.0, 0, 84.0), Vector3(0, 0, -1), 2.4, g, true)
	_bp_cutout("bp_sign_fuel", Vector3(60.0, 0, -84.0), Vector3(0, 0, 1), 2.4, g, true)


## The arena's edge: a fence round the airfield; the closed field beyond.
func _edges(g0: Node) -> void:
	var g := _group("Fence", g0)
	var pts := [Vector3(-135, 0, -150), Vector3(130, 0, -150), Vector3(130, 0, 150), Vector3(-135, 0, 150)]
	for i in 4:
		_fence_line("Fence%d" % i, pts[i], pts[(i + 1) % 4], 3.0, g)
	# Pines and hangars beyond, a terminal with lit windows, parked planes,
	# purple mountains on the horizon (the concept's sunset ridge).
	var trees: Array = []
	for i in 140:
		var a := rng.randf() * TAU
		var r := rng.randf_range(175, 300)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(10, 18)), Vector3(cos(a) * r, 0, sin(a) * r)))
	_kit_scatter("Pines", KIT_PINES, trees, [], g, 1.0, true)
	var shed := _bp_surface("corrugated", 6.0, 0.5, true, Color(0.85, 0.85, 0.88))
	for i in 4:
		_own(_mi("FarHangar", _box(Vector3(60, 18, 40)), shed, Transform3D(Basis.IDENTITY, Vector3(-80 + i * 70, 9, -200))), g)
	var term := Vector3(170, 0, -60)
	_own(_mi("Terminal", _box(Vector3(30, 14, 120)), _mat(Color(0.82, 0.8, 0.76), 0.7), Transform3D(Basis.IDENTITY, term + Vector3(0, 7, 0))), g)
	_own(_mi("TerminalGlass", _box(Vector3(0.2, 6, 110)), m_glass_lit, Transform3D(Basis.IDENTITY, term + Vector3(-15.1, 8, 0))), g)
	for p: Vector3 in [Vector3(160, 0, 40), Vector3(160, 0, 80), Vector3(-170, 0, 60)]:
		_far_plane(p, g)
	# (the mountains are in the sky panorama, bp_sky_sunset)


## A parked airliner in the distance (looks only).
func _far_plane(p: Vector3, g: Node) -> void:
	_own(_mi("FarPlane", _cyl(2.4, 34.0, -1.0, 12), m_white, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 4, 0))), g)
	_own(_mi("FarWing", _box(Vector3(6, 0.4, 36)), m_white, Transform3D(Basis.IDENTITY, p + Vector3(1, 3.0, 0))), g)
	_own(_mi("FarFin", _box(Vector3(5, 7, 0.4)), _mat(Color(0.2, 0.45, 0.8), 0.5), Transform3D(Basis.IDENTITY, p + Vector3(15, 8.5, 0))), g)


## The concept's landmarks round the apron (scenery that doesn't cross a
## line): stacked shipping containers (their top edges grind), red and white
## barriers along the grass, floodlight masts.
func _landmarks(g0: Node) -> void:
	var g := _group("Landmarks", g0)
	var cols := ["container_red", "container_blue", "container_green", "container_yellow"]
	var k := 0
	for stack: Array in [[Vector3(14, 0, 52), 0.0], [Vector3(-2, 0, -68), 0.0]]:
		var c: Vector3 = stack[0]
		var yaw: float = stack[1]
		for lvl in 3:
			for j in (3 - lvl):
				var p := c + Vector3((j - (2 - lvl) * 0.5) * 6.0, 2.75 + lvl * 5.5, 0)
				_bp_container("Stack%d" % k, p, yaw, Vector3(5.8, 5.5, 14.0), cols[(k * 3 + lvl) % cols.size()], g)
				k += 1
		_bp_cutout("bp_chevron_sign", c + Vector3(0, 6.0, 7.08), Vector3(0, 0, 1), 3.0, g, false, 0.4)
	# (short runs with wide gaps: the grass round the apron stays open)
	for seg: Array in [[Vector3(-14, 0, -78.5), Vector3(8, 0, -78.5)], [Vector3(-14, 0, 78.5), Vector3(4, 0, 78.5)],
			[Vector3(-18.5, 0, 34), Vector3(-18.5, 0, 76)], [Vector3(-18.5, 0, -34), Vector3(-18.5, 0, -76)]]:
		_bp_barrier_line("Barriers", seg[0], seg[1], g)
	# Floodlight masts at the apron's corners (their light warm, aimed in).
	for p: Vector3 in [Vector3(-14, 0, -86), Vector3(84, 0, -86), Vector3(-14, 0, 86), Vector3(84, 0, 86)]:
		_solid_cyl("Mast", 0.4, 20.0, p + Vector3(0, 10, 0), _mat(Color(0.35, 0.36, 0.38), 0.5, 0.6), g)
		var to_c := (Vector3(35, 0, 0) - p)
		to_c.y = 0
		var lb := Basis.looking_at(to_c.normalized(), Vector3.UP)
		_bp_box(m_dark, g, p + Vector3(0, 20.3, 0), Vector3(4.2, 2.0, 0.5), lb)
		for i in 2:
			for j in 2:
				_bp_box(_mat(Color(1.0, 0.88, 0.62), 0.3, 0.0, 6.0), g, p + Vector3(0, 19.8 + i * 1.0, 0) + lb * Vector3(-1.0 + j * 2.0, 0, -0.3), Vector3(1.6, 0.8, 0.1), lb, false)
		var sl := SpotLight3D.new()
		sl.name = "Floodlight"
		sl.light_color = Color(1.0, 0.82, 0.58)
		sl.light_energy = 2.2
		sl.spot_range = 90.0
		sl.spot_angle = 40.0
		sl.transform = Transform3D(Basis.looking_at((Vector3(35, 0, 0) - (p + Vector3(0, 20, 0))).normalized(), Vector3.UP), p + Vector3(0, 19.5, 0))
		_own(sl, g)
		# (Oct 23: concrete with a hazard band; the checkered base read as
		# a missing texture.)
		_bp_box(_bp_surface("concrete", 2.0), g, p + Vector3(0, 0.8, 0), Vector3(2.4, 1.6, 2.4))
		_bp_box(_bp_surface("hazard", 2.0), g, p + Vector3(0, 1.8, 0), Vector3(2.44, 0.4, 2.44))


func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	# (Oct 24, Rauel: S-C-A-L-E, was P-O-C-K-E-T: P's spot dropped, O -> S, K -> A, T -> L.)
	_pickup("letter", "S", Vector3(-44, 0.6, 30), g)            # inside the U transition
	_pickup("letter", "C", Vector3(-60, 11.0, -13.2), g)        # on the container handrail
	_pickup("letter", "A", Vector3(55, 12.6, 58), g)            # on the tower ledge
	_pickup("letter", "E", Vector3(-77, 0.6, -56), g)           # in the secret office
	_pickup("letter", "L", Vector3(65.5, 5.8, -20), g)           # on the fuel truck
	_pickup("laptop", "1", Vector3(-73, 1.1, -61), g)           # secret office desk
	_pickup("laptop", "2", _plane_pos(Vector3(-2, 3.5, 10)), g)  # on the stand under the cargo plane's engine
	_pickup("laptop", "3", Vector3(-92, 0.2, 54), g)            # under the cargo loader
	# (Oct 15, the career: the doc's five objects here ARE the five laptops.)
	_pickup("laptop", "4", Vector3(-86.5, 5.3, -46.6), g)       # on the dock conveyor, over the dock gap
	_pickup("laptop", "5", Vector3(-118.7, 6.1, -32.0), g)      # on the hangar-door wall ramp's top deck, north end
	# The Hidden Hard Drive (career runs only): on the cargo plane's back,
	# aft of the wing - up the truck launch, onto the wing, then along the
	# fuselage's spine toward the tail.
	# (Oct 24: the Tripo plane's back is 7.9 m up and its tail starts
	# rising 12 m aft of its middle, so the drive moved 4 m forward, 1.5 m
	# over the back.)
	_pickup("hard_drive", "HD", _plane_pos(Vector3(12.0, 9.4, 0.0)), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"


## (Oct 15, the career) A named gap (scripts/stunt/stunt_gap.gd, scores in
## every run): leave `take` in the air (or grinding) and land, or grind, in
## `land` within `max_s` seconds. The boxes are in the parent's space (the
## park's group: they scale with it).
func _gap(node_name: String, gap_name: String, points: int, take: AABB, land: AABB, parent: Node, max_s := 3.0) -> void:
	var gp := Node3D.new()
	gp.name = node_name
	gp.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gp.set("gap_name", gap_name)
	gp.set("points", points)
	gp.set("max_seconds", max_s)
	gp.set("takeoff", take)
	gp.set("landing", land)
	_own(gp, parent)


## An AABB from its bounds.
func _ab(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _gaps(g0: Node) -> void:
	var g := _group("Gaps", g0)
	# Over the 7 m gap in the rear dock (between the west slab and the
	# office roof), either way. (Jumping it, not rolling the conveyor.)
	_gap("GapDockWest", "Loading Dock Gap", 1000, _ab(-86.5, -74.0, 3.6, 6.4, -64.0, -47.5), _ab(-118.0, -90.2, 3.6, 6.6, -64.0, -45.5), g)
	_gap("GapDockEast", "Loading Dock Gap", 1000, _ab(-99.0, -86.5, 3.6, 6.4, -64.0, -47.5), _ab(-82.8, -47.0, 3.6, 6.6, -64.0, -45.5), g)
	# Off the fuel truck's roof up onto the cargo plane's wing (or its rail).
	_gap("GapJetFuel", "Jet Fuel Jump", 1500, _ab(62.6, 68.4, 3.9, 6.85, -36.0, -14.0), _ab(64.6, 73.2, 6.95, 10.5, -72.0, -20.0), g)
	# Off the top of the container pyramid, east, clearing the lower
	# container: down onto the east ramp or the floor past it.
	_gap("GapContainerDrop", "Container Drop", 750, _ab(-60.0, -52.5, 9.6, 13.5, -14.0, -2.0), _ab(-51.8, -20.0, -0.5, 6.0, -16.0, 0.0), g)
