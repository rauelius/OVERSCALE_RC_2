extends "res://tools/arena_kit.gd"
## Battlesville arena 1: The Merry Den Mall, "Condemned" (Rauel's
## Battlesville doc, Oct 8). The condemned mall roof under an overcast sky:
##   the main deck (the open central battle lane, a weapon island)
##   west and east parking flanks (islands, light poles, speed bumps,
##     rusted abandoned cars as big cover with sloped hoods)
##   the stairwell and elevator penthouses on the north side, collapsed
##     slabs leaning on them up to their roofs, joined by the raised HVAC
##     lane (special charge in the middle)
##   HVAC units on the deck: hard cover, a sloped launch, steam, a live wire
##   the shopping-cart corrals in the southwest (a tighter lane, weapons)
##   the collapse trench splitting the south: a stable shelf you can drive
##     (in by a broken slab, out by another), the dark shaft under it lethal
##   the south perimeter ramp down to the lower roof and back up (turbo)
##   the parapet round the edge, with broken gaps over a lethal drop
## Four protected corner spawns facing in: west parking, east parking,
## cart returns, south ramp. The doc's 80 x 65 m at about 1.9x: 150 x 120.
## Run: godot --headless --path . --script res://tools/build_battle_rooftop.gd

const X0 := -75.0
const X1 := 75.0
const Z0 := -60.0
const Z1 := 60.0
const TRENCH := Rect2(-22, 20, 52, 18)     # the hole in the roof
const SHELF_Y := -3.5
const SHELF_Z := 27.0                      # the shelf: z 20..27, the shaft beyond
const TERRACE_Y := -3.0                    # the lower roof, south
const PH := 7.0                            # penthouse / HVAC lane height
## (Oct 8, Rauel: "MUCH larger, the players shouldn't feel bunched up".)
## Everything is built at the first size and the roof scaled up by K; the
## spawns, pickups and AI route points are moved out to the same places
## at their own size.
const K := 1.6

var deck_mat: Material
var concrete: Material
var rust: Material


func _configure() -> void:
	OUT = "res://scenes/battle/rooftop.tscn"
	TRACK_ID = "battle_rooftop"
	TRACK_NAME = "Merry Den Mall Rooftop"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(0.92, 0.94, 1.0), "energy": 0.8, "rot": Vector3(-50, 200, 0)}
	SKY = {"top": Color(0.52, 0.56, 0.62), "horizon": Color(0.74, 0.76, 0.79), "ground": Color(0.3, 0.3, 0.3)}
	LOOK = {"sky": "mud_road_puresky", "sky_energy": 1.4, "warmth": 0.0, "haze": 0.0011, "saturation": 0.95, "ao": 2.6, "min_sun": 40.0}


func _features() -> void:
	var g := _group("Rooftop")
	deck_mat = _tex_mat(Color(0.36, 0.36, 0.37), "asphalt", 0.1)
	concrete = _tex_mat(Color(0.62, 0.61, 0.58), "sand", 0.15, 0.95)
	rust = _mat(Color(0.48, 0.24, 0.12), 0.95, 0.3)
	_deck(g)
	_trench(g)
	_terrace(g)
	_parapet(g)
	_penthouses(g)
	_hvac(g)
	_flanks(g)
	_carts(g)
	_markings(g)
	_below(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	g.scale = Vector3.ONE * K
	for l in g.find_children("*", "Light3D", true, false):
		if l is OmniLight3D:
			(l as OmniLight3D).omni_range *= K
		elif l is SpotLight3D:
			(l as SpotLight3D).spot_range *= K
	for gn: String in ["Spawns", "Pickups", "Nav"]:
		var sub := g.get_node(gn)
		var out := _group(gn + "Placed")
		for c in sub.get_children():
			if not (c is Marker3D or c is Area3D):
				continue
			var t: Transform3D = (c as Node3D).transform
			sub.remove_child(c)
			out.add_child(c)
			c.owner = _root
			(c as Node3D).transform = Transform3D(t.basis, t.origin * K)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "rooftop", "arena_name": "Merry Den Mall Rooftop", "arena_title": "Condemned",
		"music_track": "mall", "kill_height": -9.0 * K})


# ---------------------------------------------------------------- the roof deck
func _deck(g0: Node) -> void:
	var g := _group("Deck", g0)
	var t := TRENCH
	# Round the trench: north of it, west and east of it, the rim south of it.
	_floor("DeckN", Rect2(X0, Z0, X1 - X0, t.position.y - Z0), 0.0, deck_mat, g, "asphalt")
	_floor("DeckW", Rect2(X0, t.position.y, t.position.x - X0, t.size.y), 0.0, deck_mat, g, "asphalt")
	_floor("DeckE", Rect2(t.end.x, t.position.y, X1 - t.end.x, t.size.y), 0.0, deck_mat, g, "asphalt")
	# (Nov 9, flashing) The rim stops at the wall face down to the lower
	# roof (RimFace, 0.6 deep) instead of sharing its faces.
	_floor("Rim", Rect2(-45, t.end.y, 90, 3.4), 0.0, deck_mat, g, "asphalt")
	# The flank corners south of the rim stay up at deck level.
	_floor("DeckSW", Rect2(X0, t.end.y, 30, Z1 - t.end.y), 0.0, deck_mat, g, "asphalt")
	_floor("DeckSE", Rect2(45, t.end.y, 30, Z1 - t.end.y), 0.0, deck_mat, g, "asphalt")
	# Patches, cracks and oil on the old asphalt.
	var stains: Array = []
	for i in 40:
		var p := Vector3(rng.randf_range(X0 + 4, X1 - 4), 0.012, rng.randf_range(Z0 + 4, 18))
		var r := rng.randf_range(1.0, 3.4)
		stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.5, 1.1))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.12, 0.12, 0.12, 0.45), 0.4, 0.2), stains, [], g, false)
	var patches: Array = []
	for i in 14:
		var p := Vector3(rng.randf_range(X0 + 6, X1 - 6), 0.01, rng.randf_range(Z0 + 6, 16))
		patches.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(rng.randf_range(3, 8), 0.01, rng.randf_range(2, 6))), p))
	_scatter("Patches", _box(Vector3.ONE), _mat(Color(0.24, 0.24, 0.25), 0.95), patches, [], g, false)
	# Cracked skylights (decorative: these ones hold).
	var glass := _mat(Color(0.55, 0.68, 0.72, 0.55), 0.1, 0.2)
	var frame := _mat(Color(0.3, 0.32, 0.33), 0.5, 0.7)
	for p: Vector3 in [Vector3(-14, 0, 8), Vector3(14, 0, -4), Vector3(-50, 0, -42), Vector3(50, 0, -42), Vector3(-60, 0, 14)]:
		_own(_mi("Skylight", _box(Vector3(6, 0.08, 4)), glass, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.05)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("SkyFrame", _box(Vector3(6.3, 0.14, 0.2)), frame, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.07, s * 2.0))), g)
			_own(_mi("SkyFrame", _box(Vector3(0.2, 0.14, 4.2)), frame, Transform3D(Basis.IDENTITY, p + Vector3(s * 3.0, 0.07, 0))), g)
		for k in 3:
			var a := rng.randf() * PI
			_own(_mi("Crack", _box(Vector3(rng.randf_range(1.5, 3.0), 0.02, 0.05)), _mat(Color(0.95, 0.97, 1.0, 0.8), 0.1), Transform3D(Basis(Vector3.UP, a), p + Vector3(rng.randf_range(-1.5, 1.5), 0.1, rng.randf_range(-1, 1)))), g)


# ---------------------------------------------------------------- the trench
func _trench(g0: Node) -> void:
	var g := _group("Trench", g0)
	var t := TRENCH
	var dark := _mat(Color(0.12, 0.12, 0.13), 0.95)
	var broken := _tex_mat(Color(0.55, 0.54, 0.5), "stone", 0.2)
	# The stable shelf (z 20..27) and the shaft walls going down into the dark.
	_floor("Shelf", Rect2(t.position.x, t.position.y, t.size.x, SHELF_Z - t.position.y), SHELF_Y, broken, g, "concrete", 1.2)
	# (their tops tuck under the 2 m deck slabs: no faces on the same plane)
	var deep := -40.0
	var top := -2.05
	var h := top - deep
	var cy := (top + deep) * 0.5
	_solid_box("ShaftN", Vector3(t.size.x + 2, h, 1), Transform3D(Basis.IDENTITY, Vector3(t.get_center().x, cy, t.position.y - 0.5)), dark, g)
	_solid_box("ShaftS", Vector3(t.size.x + 2, h, 1), Transform3D(Basis.IDENTITY, Vector3(t.get_center().x, cy, t.end.y + 0.5)), dark, g)
	_solid_box("ShaftW", Vector3(1, h, t.size.y), Transform3D(Basis.IDENTITY, Vector3(t.position.x - 0.5, cy, t.get_center().y)), dark, g)
	_solid_box("ShaftE", Vector3(1, h, t.size.y), Transform3D(Basis.IDENTITY, Vector3(t.end.x + 0.5, cy, t.get_center().y)), dark, g)
	_own(_mi("ShaftFloor", _box(Vector3(t.size.x, 0.5, t.size.y)), _mat(Color(0.04, 0.04, 0.045), 1.0), Transform3D(Basis.IDENTITY, Vector3(t.get_center().x, deep, t.get_center().y))), g)
	# The shaft: lethal.
	_hazard("Shaft", "lethal", Vector3(t.get_center().x, SHELF_Y - 4.5, (SHELF_Z + t.end.y) * 0.5), Vector3(t.size.x * 0.5, 3.0, (t.end.y - SHELF_Z) * 0.5), g)
	# The broken slabs in and out of the shelf (the spur in from the west,
	# out to the east).
	_kicker("SpurIn", Vector3(-8, SHELF_Y, 23.5), PI * 0.5, 14.0, 7.0, -SHELF_Y, broken, g, 0.0, "concrete")
	_kicker("SpurOut", Vector3(16, SHELF_Y, 23.5), -PI * 0.5, 14.0, 7.0, -SHELF_Y, broken, g, 0.0, "concrete")
	# A broken lip along the shelf's shaft edge (and up the slabs): it keeps
	# you on the shelf when you're driving, not when you're hit.
	var lip_mat := _tex_mat(Color(0.5, 0.49, 0.46), "stone", 0.25)
	_solid_box("ShelfLip", Vector3(24.0, 1.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(4, SHELF_Y + 0.5, SHELF_Z - 0.25)), lip_mat, g, "concrete")
	for s: float in [-1.0, 1.0]:
		var slope := atan2(-SHELF_Y, 14.0)
		var len := sqrt(14.0 * 14.0 + SHELF_Y * SHELF_Y)
		var cx := -15.0 if s < 0.0 else 23.0
		_solid_box("SpurLip", Vector3(len, 1.0, 0.5), Transform3D(Basis(Vector3.BACK, -slope if s < 0.0 else slope), Vector3(cx, SHELF_Y * 0.5 + 0.5, SHELF_Z - 0.25)), lip_mat, g, "concrete")
	# Fallen slabs in the shaft, tilted (you see them below the shelf edge).
	for i in 6:
		var p := Vector3(rng.randf_range(t.position.x + 4, t.end.x - 4), rng.randf_range(-16, -8), rng.randf_range(SHELF_Z + 2, t.end.y - 2))
		_own(_mi("FallenSlab", _box(Vector3(rng.randf_range(4, 8), 0.6, rng.randf_range(3, 5))), broken, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))), p)), g)
	# Rebar sticking out of the broken edges, and the shelf's lip.
	var rebar: Array = []
	var edges := [[Vector3(t.position.x, 0, t.position.y), Vector3(t.end.x, 0, t.position.y), Vector3(0, 0, 1)],
		[Vector3(t.position.x, 0, t.end.y), Vector3(t.end.x, 0, t.end.y), Vector3(0, 0, -1)],
		[Vector3(t.position.x, SHELF_Y, SHELF_Z), Vector3(t.end.x, SHELF_Y, SHELF_Z), Vector3(0, 0, 1)]]
	for e in edges:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var out: Vector3 = e[2]
		var n := int(a.distance_to(b) / 1.6)
		for k in n:
			var p := a.lerp(b, (k + rng.randf()) / float(n)) + Vector3(0, -0.25, 0)
			var dir := (out + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.5, 0.2), 0)).normalized()
			var l := rng.randf_range(0.8, 2.2)
			rebar.append(Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(0.06, l, 0.06)), p + dir * l * 0.5))
	_scatter("Rebar", _cyl(1.0, 1.0, -1.0, 5), rust, rebar, [], g)
	# Caution: striped curb along the deck edges of the hole and the shelf edge.
	var stripe := _mat(Color(0.95, 0.75, 0.1), 0.6)
	var black := _mat(Color(0.08, 0.08, 0.08), 0.7)
	var curbs: Array = []
	var curbs2: Array = []
	var x := t.position.x
	var k2 := 0
	while x < t.end.x:
		var xf2 := Transform3D(Basis.from_scale(Vector3(1.0, 0.04, 0.5)), Vector3(x + 0.5, SHELF_Y + 0.02, SHELF_Z - 0.4))
		if k2 % 2 == 0:
			curbs.append(xf2)
		else:
			curbs2.append(xf2)
		x += 1.0
		k2 += 1
	_scatter("CautionY", _box(Vector3.ONE), stripe, curbs, [], g, false)
	_scatter("CautionK", _box(Vector3.ONE), black, curbs2, [], g, false)
	# Barriers round the hole (the trench never opens onto the deck): in and
	# out only by the broken slabs at the shelf's ends. A big enough hit
	# still sends you over.
	_solid_box("TrenchBarrierS", Vector3(60, 1.2, 0.9), Transform3D(Basis.IDENTITY, Vector3(t.get_center().x, 0.6, t.end.y + 1.6)), concrete, g, "concrete")
	_solid_box("TrenchBarrierN", Vector3(t.size.x + 1.6, 1.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(t.get_center().x, 0.5, t.position.y - 0.4)), concrete, g, "concrete")
	for s: float in [-1.0, 1.0]:
		var ex := t.position.x - 0.4 if s < 0.0 else t.end.x + 0.4
		_solid_box("TrenchBarrierSide", Vector3(0.8, 1.0, t.end.y - SHELF_Z + 0.4), Transform3D(Basis.IDENTITY, Vector3(ex, 0.5, (SHELF_Z + t.end.y) * 0.5 + 0.2)), concrete, g, "concrete")
	var top_stripe: Array = []
	var xx := t.position.x - 0.6
	while xx < t.end.x + 0.6:
		top_stripe.append(Transform3D(Basis.from_scale(Vector3(0.9, 0.05, 0.82)), Vector3(xx + 0.45, 1.02, t.position.y - 0.4)))
		xx += 1.8
	_scatter("BarrierStripe", _box(Vector3.ONE), stripe, top_stripe, [], g, false)
	# Caution tape strung between posts at the hole's corners.
	var tape := _mat(Color(1.0, 0.85, 0.1), 0.6, 0.0, 0.2)
	for p: Vector3 in [Vector3(-8, SHELF_Y, SHELF_Z - 0.3), Vector3(16, SHELF_Y, SHELF_Z - 0.3)]:
		_solid_cyl("TapePost", 0.08, 1.1, p + Vector3.UP * 0.55, black, g)
	_own(_mi("Tape", _box(Vector3(24, 0.12, 0.02)), tape, Transform3D(Basis.IDENTITY, Vector3(4, SHELF_Y + 1.0, SHELF_Z - 0.3))), g)
	# Dust where the roof gave way.
	var dust := Weapons.puffs(Color(0.6, 0.58, 0.54, 0.35), 20, 4.0, 1.4)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0.4, 0.5, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(t.size.x * 0.5, 0.5, (t.end.y - SHELF_Z) * 0.5)
	dust.position = Vector3(t.get_center().x, -6, (SHELF_Z + t.end.y) * 0.5)
	dust.name = "ShaftDust"
	_own(dust, g)
	dust.emitting = true


# ---------------------------------------------------------------- the south ramp
func _terrace(g0: Node) -> void:
	var g := _group("SouthRamp", g0)
	var z0 := TRENCH.end.y + 4.0
	var w := Z1 - z0
	_floor("LowerRoof", Rect2(-45, z0, 90, w), TERRACE_Y, deck_mat, g, "asphalt")
	_kicker("RampW", Vector3(-30, TERRACE_Y, z0 + w * 0.5), PI * 0.5, 15.0, w, -TERRACE_Y, deck_mat, g, 0.0, "asphalt")
	_kicker("RampE", Vector3(30, TERRACE_Y, z0 + w * 0.5), -PI * 0.5, 15.0, w, -TERRACE_Y, deck_mat, g, 0.0, "asphalt")
	# The drop from the rim to the lower roof: a wall face.
	_solid_box("RimFace", Vector3(90, -TERRACE_Y, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, TERRACE_Y * 0.5, z0 - 0.3)), concrete, g, "concrete")
	# Painted arrows down the ramp.
	var white := _mat(Color(0.85, 0.85, 0.82, 0.8), 0.7)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var x := s * (24.0 - k * 7.0)
			_own(_mi("Arrow", _box(Vector3(3.0, 0.02, 0.5)), white, Transform3D(Basis(Vector3.UP, 0.6), Vector3(x - s * 0.8, TERRACE_Y + 0.02, z0 + w * 0.5 - 0.8))), g)
			_own(_mi("Arrow", _box(Vector3(3.0, 0.02, 0.5)), white, Transform3D(Basis(Vector3.UP, -0.6), Vector3(x - s * 0.8, TERRACE_Y + 0.02, z0 + w * 0.5 + 0.8))), g)


# ---------------------------------------------------------------- the edge
func _parapet(g0: Node) -> void:
	var g := _group("Parapet", g0)
	var cap := _mat(Color(0.5, 0.5, 0.48), 0.8)
	var h := 1.3
	var t := 0.8
	# [from, to, y] along each side; the gaps are the broken bits.
	var runs := [
		# west (x = X0), gap z -46..-36
		[Vector3(X0 - t * 0.5, 0, Z0), Vector3(X0 - t * 0.5, 0, -46)],
		[Vector3(X0 - t * 0.5, 0, -36), Vector3(X0 - t * 0.5, 0, Z1)],
		# east, gap z -46..-36
		[Vector3(X1 + t * 0.5, 0, Z0), Vector3(X1 + t * 0.5, 0, -46)],
		[Vector3(X1 + t * 0.5, 0, -36), Vector3(X1 + t * 0.5, 0, Z1)],
		# north, gap x -6..6
		[Vector3(X0 - t, 0, Z0 - t * 0.5), Vector3(-6, 0, Z0 - t * 0.5)],
		[Vector3(6, 0, Z0 - t * 0.5), Vector3(X1 + t, 0, Z0 - t * 0.5)],
		# south: the flank corners up top, the lower roof (gap x -8..8)
		[Vector3(X0 - t, 0, Z1 + t * 0.5), Vector3(-45, 0, Z1 + t * 0.5)],
		[Vector3(45, 0, Z1 + t * 0.5), Vector3(X1 + t, 0, Z1 + t * 0.5)],
		[Vector3(-30, TERRACE_Y, Z1 + t * 0.5), Vector3(-5, TERRACE_Y, Z1 + t * 0.5)],
		[Vector3(5, TERRACE_Y, Z1 + t * 0.5), Vector3(30, TERRACE_Y, Z1 + t * 0.5)],
	]
	# (the ramps' outer ends: a wall up from the lower roof to deck height)
	for s: float in [-1.0, 1.0]:
		_solid_box("RampEnd", Vector3(15, -TERRACE_Y + h, t), Transform3D(Basis.IDENTITY, Vector3(s * 37.5, (TERRACE_Y + h) * 0.5, Z1 + t * 0.5)), concrete, g, "concrete")
	for r in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var mid := (a + b) * 0.5
		var len := a.distance_to(b)
		var along_x := absf(b.x - a.x) > absf(b.z - a.z)
		var size := Vector3(len, h, t) if along_x else Vector3(t, h, len)
		_solid_box("Parapet", size, Transform3D(Basis.IDENTITY, mid + Vector3.UP * h * 0.5), concrete, g, "concrete")
		_own(_mi("Cap", _box(size + Vector3(0.2, -h + 0.12, 0.2)), cap, Transform3D(Basis.IDENTITY, mid + Vector3.UP * (h + 0.06))), g)
	# The broken gaps: crumbled ends, a striped curb at the drop, and the
	# lethal volume beyond.
	var stripe := _mat(Color(0.95, 0.2, 0.15), 0.6)
	var gaps := [[Vector3(X0, 0, -41), Vector3(0, 0, 5), Vector3(-1, 0, 0)],
		[Vector3(X1, 0, -41), Vector3(0, 0, 5), Vector3(1, 0, 0)],
		[Vector3(0, 0, Z0), Vector3(6, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, TERRACE_Y, Z1), Vector3(5, 0, 0), Vector3(0, 0, 1)]]
	for gp in gaps:
		var c: Vector3 = gp[0]
		var half: Vector3 = gp[1]
		var out: Vector3 = gp[2]
		var curb := Vector3(maxf(half.x * 2.0, 0.4), 0.06, maxf(half.z * 2.0, 0.4))
		_own(_mi("DropCurb", _box(curb), stripe, Transform3D(Basis.IDENTITY, c - out * 0.3 + Vector3.UP * 0.03)), g)
		var ext := Vector3(maxf(half.x, 3.0), 4.0, maxf(half.z, 3.0))
		_hazard("Drop", "lethal", c + out * 4.0 + Vector3.DOWN * 4.5, ext, g)
		for s: float in [-1.0, 1.0]:
			var side := Vector3(half.x, 0, half.z) * s
			for k in 3:
				var p := c + side + side.normalized() * k * 0.5 + Vector3(rng.randf_range(-0.2, 0.2), 0.3 + rng.randf() * 0.4, rng.randf_range(-0.2, 0.2))
				_own(_mi("Rubble", _box(Vector3.ONE * rng.randf_range(0.4, 0.8)), concrete, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), p)), g)
	# Broken fencing on top of the north parapet (the horizon frame).
	_fence_line("FenceN1", Vector3(-70, 1.3, Z0 - 0.4), Vector3(-30, 1.3, Z0 - 0.4), 2.4, g)
	_fence_line("FenceN2", Vector3(22, 1.3, Z0 - 0.4), Vector3(56, 1.3, Z0 - 0.4), 2.4, g)
	_fence_line("FenceE", Vector3(X1 + 0.4, 1.3, -30), Vector3(X1 + 0.4, 1.3, 10), 2.4, g)


# ---------------------------------------------------------------- penthouses
func _penthouses(g0: Node) -> void:
	var g := _group("Penthouses", g0)
	var brick := _tex_mat(Color(0.62, 0.52, 0.42), "stone", 0.25, 0.95)
	var roof := _tex_mat(Color(0.42, 0.42, 0.43), "asphalt", 0.15)
	var steel := _mat(Color(0.35, 0.37, 0.4), 0.5, 0.7)
	var door := _mat(Color(0.22, 0.3, 0.32), 0.6, 0.5)
	var slab := _tex_mat(Color(0.6, 0.59, 0.55), "stone", 0.2)
	for p in [["Stairwell", -32.0], ["Elevator", 32.0]]:
		var cx: float = p[1]
		_solid_box(p[0], Vector3(20, PH, 14), Transform3D(Basis.IDENTITY, Vector3(cx, PH * 0.5, -44)), brick, g, "concrete")
		_floor(p[0] + "Roof", Rect2(cx - 10.2, -51.2, 20.4, 14.4), PH + 0.15, roof, g, "asphalt", 0.3)
		# Closed doors and a sealed cap: their insides stay out of play.
		_own(_mi("Door", _box(Vector3(3.2, 4.2, 0.12)), door, Transform3D(Basis.IDENTITY, Vector3(cx - 5.0 * signf(cx), 2.1, -36.95))), g)
		_own(_mi("Sign", _box(Vector3(4.0, 0.9, 0.1)), _mat(Color(0.75, 0.15, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(cx - 5.0 * signf(cx), 4.9, -36.92))), g)
		_own(_mi("Parapet", _box(Vector3(20.4, 0.4, 0.3)), steel, Transform3D(Basis.IDENTITY, Vector3(cx, PH + 0.5, -51.1))), g)
		# The collapsed slab leaning up to the roof from the deck (south).
		var rx := cx + (-3.0 if cx < 0 else 5.0)
		_kicker(p[0] + "Slab", Vector3(rx, 0, -11), 0.0, 26.0, 9.0, PH + 0.15, slab, g, 0.0, "concrete")
		# Its broken underside: rebar under the high end.
		var rb: Array = []
		for k in 8:
			rb.append(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(0.06, rng.randf_range(1.0, 2.0), 0.06)), Vector3(rx + rng.randf_range(-4, 4), PH - 0.6, -36.5)))
		_scatter(p[0] + "SlabRebar", _cyl(1.0, 1.0, -1.0, 5), rust, rb, [], g)
	# Elevator motor housing on its roof (cover up there).
	_solid_box("MotorRoom", Vector3(7, 3.2, 5), Transform3D(Basis.IDENTITY, Vector3(36.5, PH + 0.15 + 1.6, -48.5)), brick, g, "concrete")
	# Stair vent hoods on the stairwell roof.
	_solid_box("RoofHatch", Vector3(3, 1.2, 3), Transform3D(Basis.IDENTITY, Vector3(-38, PH + 0.75, -48)), steel, g, "metal")
	# The raised HVAC lane between the roofs: a steel deck on columns, with
	# ductwork (cover) along its north side.
	var grate := _mat(Color(0.4, 0.42, 0.44), 0.55, 0.7)
	_floor("HVACLane", Rect2(-21.8, -48, 43.6, 8), PH + 0.15, grate, g, "metal", 0.5)
	for x: float in [-14.0, 0.0, 14.0]:
		for z: float in [-46.5, -41.5]:
			_solid_cyl("LaneColumn", 0.35, PH, Vector3(x, PH * 0.5, z), steel, g)
	_solid_box("Duct", Vector3(30, 1.6, 1.6), Transform3D(Basis.IDENTITY, Vector3(0, PH + 0.95, -47.2)), _mat(Color(0.7, 0.72, 0.74), 0.35, 0.8), g, "metal")
	for x: float in [-9.0, 9.0]:
		_solid_box("LaneUnit", Vector3(4, 2.4, 3), Transform3D(Basis.IDENTITY, Vector3(x, PH + 1.35, -44.5)), _mat(Color(0.78, 0.79, 0.8), 0.4, 0.6), g, "metal")


# ---------------------------------------------------------------- HVAC on the deck
func _hvac(g0: Node) -> void:
	var g := _group("HVAC", g0)
	var unit := _mat(Color(0.76, 0.77, 0.78), 0.4, 0.65)
	var grille := _mat(Color(0.2, 0.21, 0.22), 0.6, 0.6)
	var units := [[Vector3(0, 0, -30), Vector3(12, 5, 7)], [Vector3(-16, 0, -20), Vector3(6, 4, 5)], [Vector3(18, 0, -18), Vector3(8, 4.5, 6)]]
	for u in units:
		var c: Vector3 = u[0]
		var s: Vector3 = u[1]
		_solid_box("HVACUnit", s, Transform3D(Basis.IDENTITY, c + Vector3.UP * s.y * 0.5), unit, g, "metal")
		# Fan grilles on top and louvres on the sides.
		_own(_mi("Fan", _cyl(minf(s.x, s.z) * 0.3, 0.1, -1.0, 20), grille, Transform3D(Basis.IDENTITY, c + Vector3.UP * (s.y + 0.06))), g)
		var lv: Array = []
		for k in int(s.y / 0.5):
			lv.append(Transform3D(Basis.from_scale(Vector3(s.x * 0.8, 0.08, 0.08)), c + Vector3(0, 0.4 + k * 0.5, s.z * 0.5 + 0.05)))
		_scatter("Louvres", _box(Vector3.ONE), grille, lv, [], g, false)
	# A sloped launch onto the small unit (from the south).
	_kicker("HVACKicker", Vector3(-16, 0, -10.5), 0.0, 8.0, 5.96, 4.0, _tex_mat(Color(0.55, 0.55, 0.52), "stone", 0.2), g, 0.0, "metal")
	# Steam pipes along the big unit, bursting now and then.
	var pipe := _mat(Color(0.55, 0.38, 0.25), 0.6, 0.6)
	_tube("SteamPipe", [Vector3(-6, 0.5, -26.2), Vector3(6, 0.5, -26.2), Vector3(8, 0.5, -24)], 0.35, pipe, g)
	_hazard("Steam", "damage", Vector3(0, 1.5, -25.0), Vector3(5.5, 1.5, 1.2), g, {"dps": 14.0, "pulse_on": 1.4, "pulse_off": 3.2, "fx": "steam"})
	# A live cable hanging off the east unit.
	_tube("LiveCable", [Vector3(22, 4.3, -18), Vector3(23.2, 2.0, -17), Vector3(23.6, 0.2, -15.5), Vector3(24.5, 0.1, -13)], 0.1, _mat(Color(0.05, 0.05, 0.05), 0.5), g)
	_hazard("LiveWire", "damage", Vector3(24, 0.8, -14.5), Vector3(1.4, 0.9, 2.0), g, {"dps": 18.0, "pulse_on": 0.7, "pulse_off": 1.6, "fx": "sparks"})


# ---------------------------------------------------------------- parking flanks
func _flanks(g0: Node) -> void:
	var g := _group("Parking", g0)
	var curb := _tex_mat(Color(0.7, 0.69, 0.65), "stone", 0.25)
	var pole := _mat(Color(0.4, 0.42, 0.44), 0.5, 0.7)
	var lamp := _mat(Color(0.95, 0.95, 0.85), 0.4, 0.0, 0.4)
	# Islands (roll-over curbs) with light poles.
	var islands := [Vector3(-55, 0, 2), Vector3(55, 0, 16), Vector3(0, 0, 4), Vector3(-58, 0, -40), Vector3(58, 0, -40)]
	for c: Vector3 in islands:
		_curb("Island", c, 0.0, Vector3(4, 0.3, 16), curb, g, 0.9)
		_own(_mi("IslandGrass", _box(Vector3(2.0, 0.05, 13.8)), _mat(Color(0.32, 0.36, 0.22), 0.95), Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.31)), g)
		for s: float in [-1.0, 1.0]:
			var p := c + Vector3(0, 0, s * 5.0)
			_solid_cyl("LightPole", 0.22, 11.0, p + Vector3.UP * 5.5, pole, g)
			_own(_mi("LampArm", _box(Vector3(3.0, 0.25, 0.4)), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.9, 0))), g)
			for k: float in [-1.4, 1.4]:
				_own(_mi("Lamp", _box(Vector3(0.8, 0.3, 0.6)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(k, 10.65, 0))), g)
	# Speed bumps across the flank lanes.
	var bump := _mat(Color(0.85, 0.7, 0.12), 0.7)
	for c: Vector3 in [Vector3(-64, 0, -12), Vector3(-64, 0, 22), Vector3(64, 0, -22), Vector3(64, 0, 4), Vector3(-37, 0, 14), Vector3(30, 0, -2)]:
		_curb("SpeedBump", c, PI * 0.5 if absf(c.x) < 40.0 else 0.0, Vector3(10, 0.22, 1.4), bump, g, 0.6)
	# The rusted abandoned cars (massive cover at RC scale; drive up the hoods).
	var wrecks := [[Vector3(-57, 0, -25), 0.0], [Vector3(57, 0, -11), PI], [Vector3(-26, 0, 8), 1.45], [Vector3(24, 0, 12), -1.3], [Vector3(58, 0, 38), 1.1], [Vector3(-8, 0, -6), 0.4]]
	var i := 0
	for w in wrecks:
		_wreck("RustedCar%d" % i, w[0], w[1], g)
		i += 1


## One abandoned car: a sloped hood you can drive up, a roof too high to.
func _wreck(node_name: String, at: Vector3, yaw: float, parent: Node) -> void:
	var cols := [Color(0.5, 0.26, 0.14), Color(0.35, 0.36, 0.4), Color(0.45, 0.4, 0.3), Color(0.32, 0.18, 0.15)]
	var body := _mat(cols[rng.randi() % cols.size()], 0.9, 0.35)
	var g := _group(node_name, parent)
	var b := Basis(Vector3.UP, yaw)
	var hw := 2.6
	var pts := PackedVector3Array([
		Vector3(-hw, 0.4, -5.8), Vector3(hw, 0.4, -5.8), Vector3(-hw, 0.4, 5.8), Vector3(hw, 0.4, 5.8),
		Vector3(-hw, 0.55, -5.8), Vector3(hw, 0.55, -5.8),        # the nose
		Vector3(-hw, 2.7, -1.6), Vector3(hw, 2.7, -1.6),          # the hood top at the windscreen
		Vector3(-hw, 2.7, 5.8), Vector3(hw, 2.7, 5.8)])
	_hull_body("Body", pts, Transform3D(b, at), body, g, "metal")
	# The cabin: too steep to drive up.
	var cab := PackedVector3Array([
		Vector3(-hw + 0.2, 2.7, -1.6), Vector3(hw - 0.2, 2.7, -1.6), Vector3(-hw + 0.2, 2.7, 4.2), Vector3(hw - 0.2, 2.7, 4.2),
		Vector3(-hw + 0.4, 4.9, 0.0), Vector3(hw - 0.4, 4.9, 0.0), Vector3(-hw + 0.4, 4.9, 3.4), Vector3(hw - 0.4, 4.9, 3.4)])
	_hull_body("Cabin", cab, Transform3D(b, at), body, g, "metal")
	var glass := _mat(Color(0.08, 0.1, 0.11), 0.45, 0.2)
	_own(_mi("Windscreen", _box(Vector3(hw * 2.0 - 1.0, 0.06, 2.3)), glass, Transform3D(b * Basis(Vector3.RIGHT, -0.93), at + b * Vector3(0, 3.82, -0.82))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("SideGlass", _box(Vector3(0.06, 1.5, 3.6)), glass, Transform3D(b, at + b * Vector3(s * (hw - 0.27), 3.75, 1.6))), g)
	var tyre := _mat(Color(0.08, 0.08, 0.08), 0.9)
	var wheels: Array = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.8, 3.6]:
			wheels.append(Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.1, 0.7, 1.1)), at + b * Vector3(s * (hw - 0.1), 0.85, z)))
	_scatter("Wheels", _cyl(1.0, 1.0, -1.0, 14), tyre, wheels, [], g)
	# Rust patches.
	var rp: Array = []
	for k in 5:
		rp.append(Transform3D(b * Basis.from_scale(Vector3(rng.randf_range(0.8, 2.0), rng.randf_range(0.4, 1.0), 0.04)), at + b * Vector3((1 if rng.randf() < 0.5 else -1) * (hw + 0.02), rng.randf_range(1.0, 2.2), rng.randf_range(-4, 4))))
	_scatter("Rust", _box(Vector3.ONE), rust, rp, [], g, false)


# ---------------------------------------------------------------- cart returns
func _carts(g0: Node) -> void:
	var g := _group("CartReturns", g0)
	var rail := _mat(Color(0.7, 0.72, 0.74), 0.35, 0.85)
	var red := _mat(Color(0.75, 0.12, 0.1), 0.5, 0.3)
	# Corrals running east-west: rails on posts, a red end cap (west).
	for z: float in [24.0, 31.0]:
		for s: float in [-1.0, 1.0]:
			_solid_box("CorralRail", Vector3(16, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(-56, 1.05, z + s * 1.7)), rail, g, "metal")
			_solid_box("CorralLow", Vector3(16, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(-56, 0.35, z + s * 1.7)), rail, g, "metal")
			for k in 5:
				_solid_cyl("CorralPost", 0.07, 1.1, Vector3(-63.5 + k * 3.75, 0.55, z + s * 1.7), rail, g)
		# (capped both ends: the carts stay in, cars stay out)
		for cx: float in [-64.2, -47.8]:
			_solid_box("CorralCap", Vector3(0.4, 1.4, 3.8), Transform3D(Basis.IDENTITY, Vector3(cx, 0.7, z)), red, g, "metal")
		_own(_mi("CorralSign", _box(Vector3(0.1, 1.0, 2.4)), _mat(Color(0.95, 0.95, 0.92), 0.6), Transform3D(Basis.IDENTITY, Vector3(-64.45, 1.8, z))), g)
		# Carts parked in the corral (bump them, they don't go anywhere).
		for k in 4:
			_cart(Vector3(-62.0 + k * 2.6, 0, z), 0.0, g)
	# A few loose ones out on the deck, settled against wheel stops.
	var stop := _tex_mat(Color(0.7, 0.69, 0.66), "stone", 0.25)
	for c in [[Vector3(-44, 0, 36), 0.7], [Vector3(-70, 0, 10), 2.1], [Vector3(-36, 0, 22), -0.4]]:
		_cart(c[0], c[1], g)
		_curb("WheelStop", c[0] + Basis(Vector3.UP, c[1]) * Vector3(0, 0, -1.6), c[1], Vector3(2.2, 0.18, 0.4), stop, g, 0.12)


func _cart(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var wire := _mat(Color(0.75, 0.77, 0.8, 0.85), 0.35, 0.9)
	var sb := StaticBody3D.new()
	sb.name = "Cart"
	sb.transform = Transform3D(b, at)
	sb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 1.3, 2.0)
	cs.shape = bs
	cs.position.y = 0.75
	sb.add_child(cs)
	sb.add_child(_mi("Basket", _box(Vector3(1.3, 0.8, 1.9)), wire, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
	sb.add_child(_mi("Handle", _box(Vector3(1.3, 0.08, 0.08)), _mat(Color(0.75, 0.12, 0.1), 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 1.05))))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.75, 0.75]:
			sb.add_child(_mi("Wheel", _cyl(0.12, 0.08), _mat(Color(0.1, 0.1, 0.1), 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s * 0.55, 0.13, z))))
	_own(sb, parent)


# ---------------------------------------------------------------- paint
func _markings(g0: Node) -> void:
	var g := _group("Markings", g0)
	var white := _mat(Color(0.82, 0.82, 0.78, 0.75), 0.7)
	var yellow := _mat(Color(0.9, 0.72, 0.15, 0.75), 0.7)
	# Parking bays in the flanks (faded).
	var bays: Array = []
	for s: float in [-1.0, 1.0]:
		var z := -52.0
		while z < 40.0:
			for x in [s * 70.0, s * 48.0]:
				bays.append(Transform3D(Basis.from_scale(Vector3(7.0, 0.02, 0.25)), Vector3(x, 0.015, z)))
			z += 5.0
	_scatter("BayLines", _box(Vector3.ONE), white, bays, [], g, false)
	# Lane arrows and the centre line down the main deck.
	var lines: Array = []
	var x := -40.0
	while x < 40.0:
		lines.append(Transform3D(Basis.from_scale(Vector3(3.0, 0.02, 0.3)), Vector3(x, 0.016, 10.5)))
		x += 6.0
	_scatter("DeckLine", _box(Vector3.ONE), yellow, lines, [], g, false)
	for p: Vector3 in [Vector3(-20, 0, 14), Vector3(20, 0, 14), Vector3(-44, 0, -8), Vector3(44, 0, -8)]:
		var f := 1.0 if p.x < 0 else -1.0
		_own(_mi("ArrowShaft", _box(Vector3(4.0, 0.02, 0.5)), white, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.017)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("ArrowHead", _box(Vector3(1.8, 0.02, 0.45)), white, Transform3D(Basis(Vector3.UP, s * 0.7 * f), p + Vector3(f * 1.6, 0.017, s * 0.55))), g)


# ---------------------------------------------------------------- below the roof
func _below(g0: Node) -> void:
	var g := _group("Below", g0)
	var wall := _tex_mat(Color(0.7, 0.66, 0.6), "stone", 0.08)
	var band := _mat(Color(0.25, 0.27, 0.3), 0.4, 0.5)
	var ground := -42.0
	var h := -ground
	# The mall's walls going down to the parking lot, a dark window band.
	for s: float in [-1.0, 1.0]:
		# (Nov 9) The side walls stop inside the end walls (their corners
		# flashed where the two shared a face).
		_own(_mi("FacadeX", _box(Vector3(0.6, h, Z1 - Z0 + 1.6)), wall, Transform3D(Basis.IDENTITY, Vector3(s * (X1 + 1.1), ground * 0.5, 0))), g)
		if s < 0.0:
			_own(_mi("FacadeZ", _box(Vector3(X1 - X0 + 2.8, h, 0.6)), wall, Transform3D(Basis.IDENTITY, Vector3(0, ground * 0.5, s * (Z1 + 1.1)))), g)
		else:
			# (Nov 9, Rauel drove "through a wall and off the field") Along the
			# lower roof the south wall stops at the lower roof's level: up to
			# the deck it showed as a wall (with nothing solid) past the
			# parapet and the broken gap.
			for r: Vector2 in [Vector2(X0 - 1.4, -45.0), Vector2(45.0, X1 + 1.4)]:
				_own(_mi("FacadeZ", _box(Vector3(r.y - r.x, h, 0.6)), wall, Transform3D(Basis.IDENTITY, Vector3((r.x + r.y) * 0.5, ground * 0.5, Z1 + 1.1))), g)
			var lh := TERRACE_Y - ground
			_own(_mi("FacadeZLow", _box(Vector3(90.0, lh, 0.6)), wall, Transform3D(Basis.IDENTITY, Vector3(0, ground + lh * 0.5, Z1 + 1.1))), g)
		_own(_mi("BandX", _box(Vector3(0.7, 3.0, Z1 - Z0)), band, Transform3D(Basis.IDENTITY, Vector3(s * (X1 + 1.1), -8.0, 0))), g)
		_own(_mi("BandZ", _box(Vector3(X1 - X0 + 2, 3.0, 0.7)), band, Transform3D(Basis.IDENTITY, Vector3(0, -8.0, s * (Z1 + 1.1)))), g)
	_own(_mi("Lot", _box(Vector3(900, 0.5, 900)), _tex_mat(Color(0.3, 0.3, 0.31), "asphalt", 0.03), Transform3D(Basis.IDENTITY, Vector3(0, ground - 0.25, 0))), g)
	# The lot's lines, a few cars and the town around (far, small).
	var lines: Array = []
	for i in 30:
		for k in 6:
			lines.append(Transform3D(Basis.from_scale(Vector3(0.25, 0.02, 9)), Vector3(-150.0 + i * 10.0, ground + 0.02, 100.0 + k * 22.0)))
			lines.append(Transform3D(Basis.from_scale(Vector3(0.25, 0.02, 9)), Vector3(-150.0 + i * 10.0, ground + 0.02, -100.0 - k * 22.0)))
	_scatter("LotLines", _box(Vector3.ONE), _mat(Color(0.8, 0.8, 0.78), 0.7), lines, [], g, false)
	var cars: Array = []
	var ccols: Array = []
	for i in 60:
		var p := Vector3(rng.randf_range(-150, 150), ground + 1.0, rng.randf_range(90, 220) * (1 if rng.randf() < 0.5 else -1))
		cars.append(Transform3D(Basis.from_scale(Vector3(4.5, 2.0, 9.0)), p))
		ccols.append(Color.from_hsv(rng.randf(), rng.randf_range(0.0, 0.5), rng.randf_range(0.3, 0.8)))
	_scatter("LotCars", _box(Vector3.ONE), _vertex_color_mat(), cars, ccols, g)
	var bld: Array = []
	var bcols: Array = []
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(300, 420)
		var hh := rng.randf_range(20, 70)
		bld.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(rng.randf_range(30, 70), hh, rng.randf_range(30, 60))), Vector3(cos(a) * r, ground + hh * 0.5, sin(a) * r)))
		bcols.append(Color.from_hsv(0.08, rng.randf_range(0.05, 0.2), rng.randf_range(0.35, 0.6)))
	_scatter("Town", _box(Vector3.ONE), _vertex_color_mat(), bld, bcols, g)
	var trees: Array = []
	for i in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(170, 290)
		var s := rng.randf_range(9, 16)
		trees.append(Transform3D(Basis.from_scale(Vector3(s, s * 1.3, s)), Vector3(cos(a) * r, ground + s * 0.9, sin(a) * r)))
	_scatter("Trees", _sphere(1.0, 8), _mat(Color(0.25, 0.32, 0.2), 0.95), trees, [], g)


# ---------------------------------------------------------------- spawns etc
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	var wall := concrete
	# (backs to the parapet, no gap behind to get stuck in; a rusted car
	# screens each west/east bay from the other)
	var spots := [["Spawn1", Vector3(-70.6, 0, -26), Vector3(1, 0, 0)], ["Spawn2", Vector3(70.6, 0, -12), Vector3(-1, 0, 0)],
		["Spawn3", Vector3(-64, 0, 55.8), Vector3(0, 0, -1)], ["Spawn4", Vector3(64, 0, 55.8), Vector3(0, 0, -1)]]
	for s in spots:
		var p: Vector3 = s[1]
		var f: Vector3 = (s[2] as Vector3).normalized()
		_battle_spawn(s[0], p, f, g)
		# The protected bay: a low wall behind and on both sides.
		var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
		_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), wall, g, "concrete")
		for k: float in [-1.0, 1.0]:
			_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), wall, g, "concrete")
		_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.015, 0.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health on the west island and at the east penthouse
	# base, turbo on the south ramp landing, weapons on the main-deck island
	# and the cart-return exit, special charge on the HVAC lane.
	_battle_pickup("health", Vector3(-55, 0.3, 2), g)
	_battle_pickup("health", Vector3(27, 0, -33), g)
	_battle_pickup("turbo", Vector3(18, TERRACE_Y, 51), g)
	_battle_pickup("weapon", Vector3(0, 0.3, 4), g)
	_battle_pickup("weapon", Vector3(-42, 0, 27.5), g)
	_battle_pickup("special", Vector3(0, PH + 0.15, -44), g)
	# Extras on the other approaches.
	_battle_pickup("weapon", Vector3(-32, PH + 0.15, -46), g, "homing")
	_battle_pickup("weapon", Vector3(62, 0, 4), g)
	_battle_pickup("turbo", Vector3(4, SHELF_Y, 23.5), g)
	# (Oct 9, Rauel: more power-up boxes.) On the nav points, so they're
	# all on open, drivable deck.
	for p: Vector3 in [Vector3(-60, 0, -48), Vector3(60, 0, -48), Vector3(-58, 0, 51), Vector3(58, 0, 51), Vector3(-35, 0, -6), Vector3(36, 0, 2), Vector3(0, 0, -12)]:
		_battle_pickup("weapon", p, g)
	_battle_pickup("health", Vector3(66, 0, 30), g)
	_battle_pickup("health", Vector3(-66, 0, 38), g)
	_battle_pickup("turbo", Vector3(-63, 0, -30), g)
	_battle_pickup("special", Vector3(4, 0, 14), g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var Y := PH + 0.15
	var pts := {
		"w1": [Vector3(-63, 0, -30), ["w2", "nw", "cw"]],
		"nw": [Vector3(-60, 0, -48), ["w1", "rbw"]],
		"w2": [Vector3(-64, 0, 4), ["w1", "w3", "cw"]],
		"w3": [Vector3(-66, 0, 38), ["w2", "sw", "cr"]],
		"sw": [Vector3(-58, 0, 51), ["w3", "tw"]],
		"cr": [Vector3(-42, 0, 32), ["w3", "cw", "shw", "sw"]],
		"e1": [Vector3(63, 0, -30), ["e2", "ne", "ce"]],
		"ne": [Vector3(60, 0, -48), ["e1", "rbe"]],
		"e2": [Vector3(64, 0, 2), ["e1", "e3", "ce"]],
		"e3": [Vector3(66, 0, 30), ["e2", "se", "she"]],
		"se": [Vector3(58, 0, 51), ["e3", "te"]],
		"cw": [Vector3(-34, 0, 2), ["w1", "w2", "c", "rbw", "cr"]],
		"ce": [Vector3(36, 0, 2), ["e1", "e2", "c", "rbe", "she"]],
		"c": [Vector3(0, 0, -12), ["cw", "ce", "cs", "rbw", "rbe"]],
		"cs": [Vector3(4, 0, 14), ["c", "cw", "ce"]],
		"rbw": [Vector3(-35, 0, -6), ["cw", "c", "rtw"]],
		"rtw": [Vector3(-35, Y, -40), ["rbw", "rw"]],
		"rw": [Vector3(-30, Y, -46), ["rtw", "br"]],
		"br": [Vector3(0, Y, -44), ["rw", "re"]],
		"re": [Vector3(32, Y, -42), ["br", "rte"]],
		"rbe": [Vector3(37, 0, -6), ["ce", "c", "rte"]],
		"rte": [Vector3(37, Y, -40), ["rbe", "re"]],
		"tw": [Vector3(-50, 0, 51), ["sw", "t1"]],
		"t1": [Vector3(-22, TERRACE_Y, 51), ["tw", "t2"]],
		"t2": [Vector3(0, TERRACE_Y, 47), ["t1", "t3"]],
		"t3": [Vector3(22, TERRACE_Y, 51), ["t2", "te"]],
		"te": [Vector3(50, 0, 51), ["t3", "se"]],
		"shw": [Vector3(-27, 0, 23.5), ["cr", "sh1", "cw"]],
		"sh1": [Vector3(-4, SHELF_Y, 23.5), ["shw", "sh2"]],
		"sh2": [Vector3(12, SHELF_Y, 23.5), ["sh1", "she"]],
		"she": [Vector3(35, 0, 23.5), ["sh2", "e3", "ce"]],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
