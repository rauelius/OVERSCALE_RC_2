extends "res://tools/arena_kit.gd"
## Basher Park level 1: Meriden Markham Municipal Airport (Rauel's design
## doc, Oct 8). Late afternoon. The hangar fills the west half: the start
## on the cargo loader at its south end, the luggage container pyramid,
## the curved hangar-door wall ramp, the U-shaped container transition, the
## loading dock with its conveyor rail and the secret office under it. The
## open door faces the taxiway; the fuel truck, the windsock perch, the
## cargo plane (its wing a high rail, a laptop in its open cowling) and the
## control tower's spiral ramp sit out on the apron; the runway runs down
## the east side with marked seam kickers, looping back to the apron.
## Scale: the doc's 90 x 70 m, about 2.5 times over for our cars' speed
## (they roll along at 26).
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


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/airport.tscn"
	TRACK_ID = "basher_airport"
	TRACK_NAME = "Meriden Markham Airport"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.9, 0.75), "energy": 1.2, "rot": Vector3(-24, 250, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.75, "sun_el": 22.0, "min_sun": 18.0, "haze": 0.0006, "nature": true}


func _features() -> void:
	var g := _group("Airport")
	var concrete := _mat(Color(0.62, 0.61, 0.58), 0.85)
	var asphalt := _mat(Color(0.26, 0.27, 0.29), 0.9)
	var grass := _mat(Color(0.36, 0.52, 0.24), 0.95)
	# Ground: concrete in the hangar and on the apron, asphalt taxiway and
	# runway, grass round the edges (slower).
	_floor("Grass", Rect2(-200, -170, 400, 340), -0.02, grass, g, "grass")
	_floor("HangarFloor", Rect2(HX0, -HZ, HX1 - HX0, HZ * 2.0), 0.0, concrete, g, "concrete")
	_floor("Apron", Rect2(HX1, -80, 110, 160), 0.0, concrete, g, "concrete")
	_floor("Runway", Rect2(90, -140, 34, 280), 0.01, asphalt, g, "asphalt")
	_floor("TurnPadN", Rect2(60, -140, 64, 26), 0.005, asphalt, g, "asphalt")
	_floor("TurnPadS", Rect2(60, 114, 64, 26), 0.005, asphalt, g, "asphalt")
	_floor("Taxiway", Rect2(HX1, -12, 110, 24), 0.008, asphalt, g, "asphalt")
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
	_collectibles(g)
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
		"level_id": "airport", "level_name": "Meriden Markham Airport", "target_score": 10000,
		"music_track": "i84", "start_path": NodePath("../Start"), "kill_height": -30.0 * K})


# ---------------------------------------------------------------- markings
func _markings(g0: Node) -> void:
	var g := _group("Markings", g0)
	var yellow := _mat(Color(0.98, 0.78, 0.12), 0.6, 0.0, 0.2)
	var white := _mat(Color(0.95, 0.95, 0.92), 0.6)
	var dash: Array = []
	var x := HX1 + 4.0
	while x < 88.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(4.0, 0.02, 0.4)), Vector3(x, 0.03, 0)))
		x += 7.0
	_scatter("TaxiLine", _box(Vector3.ONE), yellow, dash, [], g, false)
	# Lead-in lines curving to the fuel apron and the plane.
	var lead: Array = []
	for k in 16:
		var a := float(k) / 15.0 * PI * 0.5
		lead.append(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(2.4, 0.02, 0.35)), Vector3(10.0 + sin(a) * 26.0, 0.03, 26.0 - cos(a) * 26.0 + 0.0)))
		lead.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(2.4, 0.02, 0.35)), Vector3(20.0 + sin(a) * 26.0, 0.03, -26.0 + cos(a) * 26.0)))
	_scatter("LeadLines", _box(Vector3.ONE), yellow, lead, [], g, false)
	var rw: Array = []
	var z := -132.0
	while z < 132.0:
		rw.append(Transform3D(Basis.from_scale(Vector3(0.9, 0.02, 6.0)), Vector3(107, 0.03, z)))
		z += 14.0
	for s: float in [-1.0, 1.0]:
		rw.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.02, 276.0)), Vector3(107.0 + s * 15.5, 0.03, 0)))
		for k in 8:
			rw.append(Transform3D(Basis.from_scale(Vector3(1.3, 0.02, 9.0)), Vector3(97.5 + k * 2.7, 0.03, s * 122.0)))
	_scatter("RunwayLines", _box(Vector3.ONE), white, rw, [], g, false)
	# Oil stains and expansion joints on the hangar floor.
	var joints: Array = []
	var jx := HX0 + 10.0
	while jx < HX1:
		joints.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.02, HZ * 2.0)), Vector3(jx, 0.02, 0)))
		jx += 10.0
	var jz := -HZ + 10.0
	while jz < HZ:
		joints.append(Transform3D(Basis.from_scale(Vector3(HX1 - HX0, 0.02, 0.12)), Vector3((HX0 + HX1) * 0.5, 0.02, jz)))
		jz += 10.0
	_scatter("Joints", _box(Vector3.ONE), _mat(Color(0.48, 0.47, 0.45), 0.9), joints, [], g, false)
	var stains: Array = []
	for i in 26:
		var p := Vector3(rng.randf_range(HX0 + 8, HX1 - 4), 0.015, rng.randf_range(-HZ + 8, HZ - 8))
		var r := rng.randf_range(0.8, 2.6)
		stains.append(Transform3D(Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.6, 1.2))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.3, 0.3, 0.3, 0.5), 0.3, 0.2), stains, [], g, false)


# ---------------------------------------------------------------- the hangar
func _hangar(g0: Node) -> void:
	var g := _group("Hangar", g0)
	var wall := _mat(Color(0.7, 0.72, 0.74), 0.6, 0.4)
	var steel := _mat(Color(0.32, 0.34, 0.37), 0.5, 0.7)
	var cx := (HX0 + HX1) * 0.5
	_solid_box("WallW", Vector3(1.5, HH, HZ * 2.0), Transform3D(Basis.IDENTITY, Vector3(HX0 - 0.75, HH * 0.5, 0)), wall, g, "metal")
	_solid_box("WallN", Vector3(HX1 - HX0 + 3.0, HH, 1.5), Transform3D(Basis.IDENTITY, Vector3(cx, HH * 0.5, -HZ - 0.75)), wall, g, "metal")
	_solid_box("WallS", Vector3(HX1 - HX0 + 3.0, HH, 1.5), Transform3D(Basis.IDENTITY, Vector3(cx, HH * 0.5, HZ + 0.75)), wall, g, "metal")
	# East wall: the big open door in the middle.
	for s: float in [-1.0, 1.0]:
		var zc := s * (DOOR + (HZ - DOOR) * 0.5)
		_solid_box("WallE", Vector3(1.5, HH, HZ - DOOR), Transform3D(Basis.IDENTITY, Vector3(HX1 + 0.75, HH * 0.5, zc)), wall, g, "metal")
	_solid_box("DoorHeader", Vector3(1.5, 6.0, DOOR * 2.0), Transform3D(Basis.IDENTITY, Vector3(HX1 + 0.75, HH - 3.0, 0)), wall, g, "metal")
	# The roof: a shallow arch of panels on trusses (light comes in the door).
	# (Oct 9: the arch now spans the whole hangar, wall to wall — it only
	# covered the middle half, and you could fly out over the side bays.)
	var rr := (HZ + 1.5) / sin(0.35)
	for i in 14:
		var a := lerpf(-0.35, 0.35, float(i) / 13.0)
		var z := sin(a) * rr
		var y := HH + rr * (cos(a) - cos(0.35))
		# (Solid: Rauel, Oct 9 — you could fly out through it.)
		_solid_box("Roof", Vector3(HX1 - HX0 + 3.0, 1.0, 2.0 * rr * sin(0.35 / 13.0) + 1.2), Transform3D(Basis(Vector3.RIGHT, -a), Vector3(cx, y, z)), wall, g, "metal")
		# The gable ends above the end walls.
		if y > HH + 0.3:
			for xw: float in [HX0 - 0.75, HX1 + 0.75]:
				_solid_box("Gable", Vector3(1.5, y - HH + 0.4, 2.0 * rr * sin(0.35 / 13.0) + 0.4), Transform3D(Basis.IDENTITY, Vector3(xw, (HH + y) * 0.5, z)), wall, g, "metal")
	var trusses: Array = []
	var x := HX0 + 6.0
	while x < HX1:
		trusses.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.9, HZ * 2.0)), Vector3(x, HH - 1.5, 0)))
		x += 10.0
	_scatter("Trusses", _box(Vector3.ONE), steel, trusses, [], g)
	# Cool work lights inside.
	var lamps: Array = []
	x = HX0 + 16.0
	while x < HX1 - 4.0:
		for z: float in [-36.0, 0.0, 36.0]:
			lamps.append(Transform3D(Basis.from_scale(Vector3(2.2, 0.3, 1.2)), Vector3(x, HH - 2.6, z)))
			if int(x) % 2 == 0 or z == 0.0:
				_light("WorkLight", Vector3(x, HH - 4.0, z), Color(0.85, 0.92, 1.0), 1.6, 30.0, g)
		x += 24.0
	_scatter("WorkLamps", _box(Vector3.ONE), _mat(Color(0.9, 0.95, 1.0), 0.3, 0.0, 3.0), lamps, [], g, false)
	_label("MERIDEN MARKHAM", Vector3(HX1 + 1.6, HH - 1.5, 0), Vector3(1, 0, 0), 520, Color(0.12, 0.2, 0.4), g)
	_label("HANGAR 2", Vector3(HX1 + 1.6, HH - 5.0, 18), Vector3(1, 0, 0), 260, Color(0.9, 0.3, 0.15), g)
	_audio_zone("HangarEcho", Vector3(cx, 10, 0), Vector3(HX1 - HX0, 22, HZ * 2.0), ["echo"], g)


## The start: the elevated cargo loader at the south end, a broad metal
## ramp down to the floor, pallets for a little left launch, the baggage
## cart rail along the right.
func _loader(g0: Node) -> void:
	var g := _group("Loader", g0)
	var steel := _mat(Color(0.8, 0.55, 0.15), 0.5, 0.5)
	var plate := _mat(Color(0.55, 0.57, 0.6), 0.45, 0.7)
	# Platform 5 up, x -104..-80, z 46..62 (laptop 3 is in a recess under it).
	_solid_box("LoaderDeck", Vector3(24, 1.0, 16), Transform3D(Basis.IDENTITY, Vector3(-92, 4.5, 54)), plate, g, "metal")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_box("LoaderLeg", Vector3(1.0, 4.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(-92 + sx * 11.0, 2.0, 54 + sz * 7.0)), steel, g, "metal")
	_own(_mi("LoaderRail", _box(Vector3(24, 0.2, 0.2)), steel, Transform3D(Basis.IDENTITY, Vector3(-92, 6.1, 61.6))), g)
	# The broad ramp down to the floor, heading north.
	_kicker("LoaderRamp", Vector3(-92, 0, 26), PI, 20.0, 18.0, 5.0, plate, g, 0.0, "metal")
	# Pallets: a small kicker to the left of the ramp foot.
	var wood := _mat(Color(0.66, 0.5, 0.3), 0.9)
	_kicker("PalletKicker", Vector3(-108, 0, 18), 0.0, 5.0, 6.0, 1.4, wood, g, 1.5, "wood")
	for k in 3:
		_solid_box("Pallet", Vector3(3.2, 0.5 + k * 0.5, 3.2), Transform3D(Basis(Vector3.UP, 0.1 * k), Vector3(-113 + k * 0.2, 0.25 + k * 0.25, 12 - k * 3.4)), wood, g, "wood")
	# The baggage cart train, its rail along the top (P sits on it).
	for k in 4:
		var c := Vector3(-76, 0, 14 - k * 7.5)
		_solid_box("Cart%d" % k, Vector3(3.4, 1.2, 6.4), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.9, 0)), _mat(Color(0.2, 0.45, 0.75), 0.6, 0.3), g, "metal")
		for s: float in [-1.0, 1.0]:
			_own(_mi("Wheel", _cyl(0.35, 0.3, -1.0, 10), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), c + Vector3(s * 1.6, 0.35, 2.0))), g)
	_kicker("CartRamp", Vector3(-76, 0, 22), 0.0, 5.0, 3.6, 1.6, plate, g, 0.0, "metal")
	_stunt_rail("BaggageRail", "baggage", "BAGGAGE CART RAIL", [Vector3(-76, 1.75, 17.5), Vector3(-76, 1.75, -9.5)], g, 1.5)
	_recovery("RecoverHangar", Vector3(-92, 0, 10), PI * 0.0, g)


## Three luggage containers in a pyramid in the middle of the hangar: ramps
## up both sides, a handrail across the top (C).
func _containers(g0: Node) -> void:
	var g := _group("ContainerPyramid", g0)
	var c := Vector3(-60, 0, -8)
	_container("ULD_A", c + Vector3(-4.2, 2.5, 0), 0.0, Vector3(8, 5, 12), Color(0.78, 0.8, 0.82), g)
	_container("ULD_B", c + Vector3(4.2, 2.5, 0), 0.0, Vector3(8, 5, 12), Color(0.85, 0.55, 0.2), g)
	_container("ULD_C", c + Vector3(0, 7.5, 0), 0.0, Vector3(8, 5, 12), Color(0.25, 0.5, 0.8), g)
	var plate := _mat(Color(0.5, 0.52, 0.55), 0.45, 0.7)
	# Ramps onto the lower pair from east and west, and up onto the top one.
	# West: one long ramp right up to the top; east: onto the lower pair.
	_kicker("RampW", c + Vector3(-30, 0, 0), -PI * 0.5, 26.0, 8.0, 10.0, plate, g, 0.0, "metal")
	_kicker("RampE", c + Vector3(22, 0, 0), PI * 0.5, 14.0, 10.0, 5.0, plate, g, 0.0, "metal")
	_stunt_rail("ContainerRail", "container", "CONTAINER HANDRAIL", [c + Vector3(-3.6, 10.6, -5.2), c + Vector3(3.6, 10.6, -5.2)], g, 10.0)
	_stunt_rail("ContainerRail2", "container2", "CONTAINER HANDRAIL", [c + Vector3(-3.6, 10.6, 5.2), c + Vector3(3.6, 10.6, 5.2)], g, 10.0)


## The retired hangar door: a long curved wall ramp along the west wall.
func _door_ramp(g0: Node) -> void:
	var g := _group("DoorRamp", g0)
	var qp := _quarter_pipe("HangarDoor", Vector3(HX0 + 9.0, 0, 0), PI * 0.5, 7.0, 70.0, _mat(Color(0.55, 0.62, 0.68), 0.5, 0.6), g, 80.0, 1.5, "metal")
	_lip("DoorLip", "door", "HANGAR DOOR LIP", qp[1], qp[2], qp[3], g)


## Two curved cargo containers facing each other: a U-shaped transition on
## the right side of the hangar (O inside it).
func _u_transition(g0: Node) -> void:
	var g := _group("UTransition", g0)
	var mat := _mat(Color(0.72, 0.36, 0.2), 0.6, 0.3)
	var z0 := 30.0
	var a := _quarter_pipe("U_North", Vector3(-44, 0, z0 - 7.0), 0.0, 5.0, 16.0, mat, g, 75.0, 2.0, "metal")
	var b := _quarter_pipe("U_South", Vector3(-44, 0, z0 + 7.0), PI, 5.0, 16.0, mat, g, 75.0, 2.0, "metal")
	_lip("ULipN", "u_north", "U-PIPE LIP", a[1], a[2], a[3], g)
	_lip("ULipS", "u_south", "U-PIPE LIP", b[1], b[2], b[3], g)


## The raised rear dock with its transfer gap and conveyor-edge rail, and
## the secret office underneath it (E and laptop 1).
func _dock(g0: Node) -> void:
	var g := _group("Dock", g0)
	var conc := _mat(Color(0.56, 0.55, 0.52), 0.9)
	var dark := _mat(Color(0.16, 0.16, 0.17), 0.9)
	var y := 4.0
	# Two dock slabs with a 7 m transfer gap between them, z -64..-46; the
	# east one is hollow at its west end: the secret office.
	_solid_box("DockW", Vector3(28, y, 18), Transform3D(Basis.IDENTITY, Vector3(-104, y * 0.5, -55)), conc, g)
	_solid_box("DockE", Vector3(22, y, 18), Transform3D(Basis.IDENTITY, Vector3(-58, y * 0.5, -55)), conc, g)
	_kicker("DockRamp", Vector3(-38, 0, -50), PI * 0.5, 12.0, 10.0, y, _mat(Color(0.5, 0.5, 0.5), 0.6, 0.5), g)
	# The conveyor along the dock's front edge: a long rail over the gap.
	var belt := _mat(Color(0.12, 0.12, 0.13), 0.7)
	_solid_box("Conveyor", Vector3(48, 1.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(-84, y + 0.5, -46.6)), belt, g, "metal")
	_stunt_rail("ConveyorRail", "conveyor", "DOCK CONVEYOR", [Vector3(-106, y + 1.15, -45.6), Vector3(-62, y + 1.15, -45.6)], g, INF)
	# The secret office: x -83..-69 under the dock, open to the hangar.
	var rx := -76.0
	_solid_box("OfficeRoof", Vector3(14, 0.6, 18), Transform3D(Basis.IDENTITY, Vector3(rx, y - 0.3, -55)), conc, g)
	for sx: float in [-1.0, 1.0]:
		_solid_box("OfficeWall", Vector3(0.5, y - 0.6, 18), Transform3D(Basis.IDENTITY, Vector3(rx + sx * 6.75, (y - 0.6) * 0.5, -55)), dark, g)
	_solid_box("OfficeBack", Vector3(14, y - 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(rx, (y - 0.6) * 0.5, -63.8)), dark, g)
	_solid_box("Desk", Vector3(3.0, 1.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(rx + 3.0, 0.5, -61)), _mat(Color(0.45, 0.3, 0.18), 0.8), g)
	_light("DeskLamp", Vector3(rx + 3.0, 2.6, -60), Color(1.0, 0.75, 0.45), 1.6, 9.0, g)
	_label("STAFF", Vector3(rx, 2.9, -45.9), Vector3(0, 0, 1), 90, Color(1, 0.85, 0.3), g)
	_recovery("RecoverDock", Vector3(-62, y, -54), PI * 0.5, g)


# ---------------------------------------------------------------- outside
func _apron(g0: Node) -> void:
	var g := _group("Apron", g0)
	# The fuel truck, a side launch up onto its roof (T on top).
	var tc := Vector3(65.5, 0, -24)
	var red := _mat(Color(0.82, 0.18, 0.15), 0.5, 0.3)
	var tank := _mat(Color(0.9, 0.9, 0.88), 0.4, 0.5)
	_solid_box("TruckCab", Vector3(4.2, 4.0, 4.0), Transform3D(Basis.IDENTITY, tc + Vector3(0, 2.4, -9.0)), red, g, "metal")
	_solid_box("TruckBed", Vector3(4.2, 1.0, 14.0), Transform3D(Basis.IDENTITY, tc + Vector3(0, 1.0, 0)), _mat(Color(0.2, 0.2, 0.22)), g, "metal")
	_solid_box("TruckTank", Vector3(4.0, 3.6, 13.0), Transform3D(Basis.IDENTITY, tc + Vector3(0, 3.3, 0.3)), tank, g, "metal")
	_label("JET A", tc + Vector3(2.05, 3.4, 0), Vector3(1, 0, 0), 160, Color(0.82, 0.18, 0.15), g)
	for s: float in [-1.0, 1.0]:
		for z: float in [-8.0, 3.0, 6.0]:
			_own(_mi("Wheel", _cyl(0.7, 0.6, -1.0, 12), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), tc + Vector3(s * 2.1, 0.7, z))), g)
	# Up its back (heading north), off its nose and onto the plane's wing.
	_kicker("TruckLaunch", tc + Vector3(0, 0, 20.0), 0.0, 10.0, 6.0, 5.1, _mat(Color(0.95, 0.8, 0.2), 0.6, 0.3), g)
	# The windsock platform: a small high perch with its own wedge.
	var wp := Vector3(28, 0, -62)
	_solid_box("Perch", Vector3(4, 3.2, 4), Transform3D(Basis.IDENTITY, wp + Vector3(0, 1.6, 0)), _mat(Color(0.95, 0.95, 0.92), 0.6), g)
	_kicker("PerchWedge", wp + Vector3(0, 0, 11.0), 0.0, 9.0, 4.0, 3.2, _mat(Color(0.95, 0.4, 0.1), 0.6), g)
	_own(_mi("SockPole", _cyl(0.12, 6.0), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, wp + Vector3(1.5, 6.2, 1.5))), g)
	_own(_mi("Sock", _cyl(0.5, 3.0, 0.25, 10), _mat(Color(1.0, 0.45, 0.1), 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), wp + Vector3(3.0, 8.8, 1.5))), g)
	# Some apron clutter: tugs, cones, a stair truck.
	for i in 10:
		var p := Vector3(rng.randf_range(-10, 80), 0, rng.randf_range(-70, 70))
		if absf(p.z) < 16.0 or p.distance_to(tc) < 22.0 or p.distance_to(wp) < 10.0 or p.distance_to(Vector3(70, 0, -45)) < 30.0:
			continue
		_own(_mi("Cone", _cyl(0.05, 0.9, 0.35, 10), _mat(Color(1.0, 0.45, 0.1), 0.6, 0.0, 0.3), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.45, 0))), g)
	_recovery("RecoverTaxiway", Vector3(-2, 0, 0), -PI * 0.5, g)
	_recovery("RecoverApron", Vector3(40, 0, 18), PI, g)


## The parked cargo plane: its wing a high rail (from the truck roof), its
## open engine cowling a shelter with laptop 2.
func _plane(g0: Node) -> void:
	var g := _group("CargoPlane", g0)
	var c := Vector3(70, 0, -46)
	var white := _mat(Color(0.94, 0.95, 0.96), 0.4, 0.3)
	var blue := _mat(Color(0.15, 0.3, 0.6), 0.4, 0.3)
	# Fuselage along x.
	_solid_cyl("Fuselage", 3.6, 40.0, c + Vector3(0, 5.2, 0), white, g)
	(g.get_node("Fuselage") as Node3D).rotation = Vector3(0, 0, PI * 0.5)
	_own(_mi("Nose", _sphere(3.6, 16), white, Transform3D(Basis.from_scale(Vector3(1.6, 1.0, 1.0)), c + Vector3(-20, 5.2, 0))), g)
	_own(_mi("Stripe", _box(Vector3(40, 0.8, 7.3)), blue, Transform3D(Basis.IDENTITY, c + Vector3(0, 5.6, 0))), g)
	_own(_mi("Tail", _box(Vector3(6, 9, 0.6)), blue, Transform3D(Basis.IDENTITY, c + Vector3(19, 11.5, 0))), g)
	_own(_mi("TailPlane", _box(Vector3(5, 0.4, 14)), white, Transform3D(Basis.IDENTITY, c + Vector3(19, 7.5, 0))), g)
	# Wings, high: a solid slab you can land on, its leading edge a rail.
	for s: float in [-1.0, 1.0]:
		_solid_box("Wing", Vector3(7.0, 0.5, 22.0), Transform3D(Basis.IDENTITY, c + Vector3(-1, 7.2, s * 14.5)), white, g, "metal")
	_stunt_rail("WingRail", "wing", "CARGO PLANE WING", [c + Vector3(-4.5, 7.6, 25.0), c + Vector3(-4.5, 7.6, -25.0)], g, INF, false, _mat(Color(0.85, 0.87, 0.9), 0.3, 0.8))
	# Engines under the wings; the near one's cowling open with a shelf.
	for s: float in [-1.0, 1.0]:
		var e := c + Vector3(-2, 4.6, s * 10.0)
		var cow := _cyl(1.6, 5.0, -1.0, 18)
		cow.cap_top = false
		cow.cap_bottom = false
		var m := _mat(Color(0.7, 0.72, 0.75), 0.4, 0.7)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own(_mi("Cowling", cow, m, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), e)), g)
		_own(_mi("Pylon", _box(Vector3(2, 2.2, 0.6)), m, Transform3D(Basis.IDENTITY, e + Vector3(0, 1.8, 0))), g)
	_solid_box("CowlingShelf", Vector3(4.8, 0.3, 2.4), Transform3D(Basis.IDENTITY, c + Vector3(-2, 3.2, 10.0)), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.6), g, "metal")
	_kicker("CowlingStep", c + Vector3(-10, 0, 10.0), -PI * 0.5, 6.0, 2.6, 3.0, _mat(Color(0.95, 0.8, 0.2), 0.6), g)
	# Landing gear (so it doesn't float).
	for p: Vector3 in [Vector3(-15, 0, 0), Vector3(2, 0, -4), Vector3(2, 0, 4)]:
		_solid_cyl("Gear", 0.25, 2.0, c + p + Vector3(0, 1.0, 0), _mat(Color(0.3, 0.3, 0.3), 0.5, 0.6), g)
		_own(_mi("Tyre", _cyl(0.8, 0.6, -1.0, 12), _mat(Color(0.08, 0.08, 0.08)), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + p + Vector3(0, 0.8, 0))), g)


## The control tower with a spiral service ramp up to its ledge (K).
func _tower(g0: Node) -> void:
	var g := _group("Tower", g0)
	var c := Vector3(62, 0, 64)
	var conc := _mat(Color(0.82, 0.8, 0.76), 0.8)
	_solid_cyl("TowerShaft", 4.0, 26.0, c + Vector3(0, 13.0, 0), conc, g)
	_own(_mi("Cab", _cyl(6.5, 4.5, 5.5, 16), _mat(Color(0.25, 0.45, 0.6, 0.6), 0.1, 0.4), Transform3D(Basis.IDENTITY, c + Vector3(0, 28.2, 0))), g)
	_own(_mi("CabRoof", _cyl(0.4, 1.0, 7.0, 16), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.5), Transform3D(Basis.IDENTITY, c + Vector3(0, 31.0, 0))), g)
	# The ledge round it at 12, and a spiral ramp (a ring of wedges) up to it.
	_solid_cyl("Ledge", 9.5, 0.8, c + Vector3(0, 11.6, 0), _mat(Color(0.6, 0.6, 0.58), 0.8), g)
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
		_solid_box("Spiral%d" % i, Vector3(5.0, 0.6, d.length() + 0.5), Transform3D(b, (p0 + p1) * 0.5 - b.y * 0.3), _mat(Color(0.65, 0.65, 0.63), 0.8), g)
	_solid_box("SpiralTop", Vector3(5, 0.6, 8), Transform3D(Basis.IDENTITY, c + Vector3(r - 2.5, 11.7, -2)), _mat(Color(0.65, 0.65, 0.63), 0.8), g)
	_stunt_rail("TowerRail", "tower", "TOWER LEDGE", [c + Vector3(-9.0, 12.9, -2.0), c + Vector3(-6.4, 12.9, -6.4), c + Vector3(-2.0, 12.9, -9.0), c + Vector3(2.0, 12.9, -9.0)], g, 12.0)


## The runway down the east side: seam kickers (marked), turn pads at the
## ends back to the apron.
func _runway(g0: Node) -> void:
	var g := _group("Runway", g0)
	var mat := _mat(Color(0.98, 0.82, 0.2), 0.6, 0.0, 0.3)
	for k in 5:
		var z := 100.0 - k * 50.0
		# A hump, both ways (you can come down the runway either way).
		_kicker("SeamN%d" % k, Vector3(107, 0.01, z + 6.5), 0.0, 6.0, 14.0, 1.8, mat, g, 0.0, "asphalt")
		_kicker("SeamS%d" % k, Vector3(107, 0.01, z - 6.5), PI, 6.0, 14.0, 1.8, mat, g, 0.0, "asphalt")
		_solid_box("SeamTop%d" % k, Vector3(14, 1.8, 1.0), Transform3D(Basis.IDENTITY, Vector3(107, 0.9, z)), mat, g, "asphalt")
	_recovery("RecoverRunway", Vector3(95, 0.0, 0), PI, g)   # (clear of the middle seam hump: at x 100 it sat in its edge)


## The arena's edge: a fence round the airfield; the closed field beyond.
func _edges(g0: Node) -> void:
	var g := _group("Fence", g0)
	var pts := [Vector3(-135, 0, -150), Vector3(130, 0, -150), Vector3(130, 0, 150), Vector3(-135, 0, 150)]
	for i in 4:
		_fence_line("Fence%d" % i, pts[i], pts[(i + 1) % 4], 3.0, g)
	# Pines and hangars beyond.
	var trees: Array = []
	for i in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(175, 300)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(10, 18)), Vector3(cos(a) * r, 0, sin(a) * r)))
	_kit_scatter("Pines", KIT_PINES, trees, [], g, 1.0, true)
	for i in 4:
		_own(_mi("FarHangar", _box(Vector3(60, 18, 40)), _mat(Color(0.68, 0.7, 0.72), 0.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(-80 + i * 70, 9, -200))), g)


func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	_pickup("letter", "P", Vector3(-76, 2.0, 6), g)              # on the baggage cart rail
	_pickup("letter", "O", Vector3(-44, 0.6, 30), g)            # inside the U transition
	_pickup("letter", "C", Vector3(-60, 11.0, -13.2), g)        # on the container handrail
	_pickup("letter", "K", Vector3(55, 12.6, 58), g)            # on the tower ledge
	_pickup("letter", "E", Vector3(-77, 0.6, -56), g)           # in the secret office
	_pickup("letter", "T", Vector3(65.5, 5.8, -20), g)           # on the fuel truck
	_pickup("laptop", "1", Vector3(-73, 1.1, -61), g)           # secret office desk
	_pickup("laptop", "2", Vector3(68, 3.5, -36), g)            # in the cargo plane's cowling
	_pickup("laptop", "3", Vector3(-92, 0.2, 54), g)            # under the cargo loader
