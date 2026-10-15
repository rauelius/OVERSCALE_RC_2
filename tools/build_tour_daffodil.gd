extends "res://tools/build_battle_daffodil.gd"
## Connecticut Tour, Level 7: the Meriden Daffodil Festival, "Field of
## Screams" (Rauel's CT Tour doc, Oct 14, Level 7; the doc's subtitle there
## is "Good Thymes", the game's is the arena's). The Battlesville arena
## (build_battle_daffodil.gd: everything there is here too) plus, by the
## doc's five zones (on the arena's districts):
##   Daffodil Field (the hill and the east field): flower planters; five
##     tall golden flowers round a buried irrigation vault (Flower Power:
##     break them in the order on the gardening sign behind the bandshell
##     and the vault comes up: the Pollen Apocalypse inside)
##   Carnival Midway (the carnival): the Ferris wheel turns (its deck has a
##     sealed maintenance tunnel; four support fixtures round its feet: the
##     Ferris Wheel of Misfortune), its control booth (a loose wall panel,
##     the maintenance switch: Around and Around: an empty car comes down,
##     ride it to the top, off onto the maintenance platform behind the
##     WELCOME banner: plate 7/8 and three missiles), a miniature train
##     round the hay pyramid (it knocks cars aside) and its station (a
##     ribbon under it), ride control panels, the fireworks control station
##     behind the midway
##   Food Court (the vendor lanes): food stalls, picnic tables, trash cans,
##     lemonade dispensers (slippery spills), festival tents, the giant
##     popcorn machine marked S.V. (Pop Goes the Weasel: three electrical
##     connections, then its switch: the Kernel Panic)
##   Bandshell (the stage): speaker cabinets (shockwaves), the bandshell's
##     canopy on its main support (it comes down on the stage), a ribbon
##     behind it, the gardening sign on its back wall
##   Craft Fair (the storage lane): craft tents, display cases (one holds a
##     ribbon, one a full-health kit), barricades making a maze
##   the Best in Show booth (the parking's south-east corner): bring it the
##     three ribbons: Myra Rackham's Bloom & Doom, hers once you win
##   The Grand Finale: three electrical control boxes (behind the bandshell,
##     in the west food court, by the Ferris wheel) and the fireworks control
##     station; six marked launch points round the festival
## 114 breakables: 12 tent supports, 16 planters, 10 food stalls, 12 picnic
## tables, 10 barricades, 12 balloon stands, 10 trash cans, 8 speaker
## cabinets, 6 ride control panels, 8 craft cases, 4 lemonade dispensers,
## 4 Ferris wheel supports, the fireworks station, the bandshell support.
## The events and secrets run in scripts/battle/tour/daffodil_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_daffodil.gd

const TUN := Rect2(0, -31, 6, 9)                 # the tunnel under the Ferris deck (x 0..6, z -31..-22)
const TUN_H := 2.8
const PIVOT := Vector3(3, 4, -24.6)              # the wheel's south feet line (it falls about this)
const AXLE_L := Vector3(0, 20, -4.4)             # the axle, from PIVOT
const WHEEL_R := 14.0
const LIFT_HANG := 3.6                           # the lift's floor below its pivot
const MAINT := Rect2(0.4, -40.0, 5.2, 9.25)      # the maintenance platform (x 0.4..5.6, z -40..-30.75)
const MAINT_Y := 34.4                            # its deck (24 + 14 - LIFT_HANG)
const BOOTH := Rect2(8.2, -32.8, 2.8, 3.4)       # the wheel's control booth on the deck (x 8.2..11, z -32.8..-29.4)
const WRECK_C := Vector3(3, 0, -6)               # where the wheel ends up
const TRAIN_C := Vector2(0, -4)
const TRAIN_R := Vector2(17, 14.5)
const STATION := Rect2(-6, 12, 12, 3)
const STATION_Y := 2.4
const FLOWERS_C := Vector2(109, -68)
const FLOWERS_R := 6.0
const POPCORN := Vector3(-55, 0, 3)
const FW_STATION := Vector3(-26, 0, -40)
const SHOW := Vector3(-30, 0, 86)
const LAUNCH := [Vector3(-92, 0, -10), Vector3(-20, 0, 6), Vector3(88, 0, -10), Vector3(78, 0, 23), Vector3(-92, 0, 36), Vector3(90, 0, -40)]
const FIRE_SPOTS := [Vector3(-104, 0, -14), Vector3(94, 0, -6), Vector3(44, 0, 20)]

var gf: Node3D        # (the tour's own groups)
var m_steel2: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_soil: StandardMaterial3D
var m_gold: StandardMaterial3D
var _n := 0


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/daffodil.tscn"
	TRACK_ID = "tour_daffodil"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	super._features()
	gf = _group("Tour")
	m_steel2 = _mat(Color(0.55, 0.57, 0.6), 0.45, 0.7)
	m_glass = _mat(Color(0.75, 0.88, 0.95, 0.35), 0.05, 0.2)
	m_soil = _mat(Color(0.28, 0.19, 0.12), 0.95)
	m_gold = _mat(Color(1.0, 0.78, 0.15), 0.3, 0.7, 0.6)
	_tents()
	_stalls()
	_picnics()
	_barricades()
	_balloon_stands()
	_trash_cans()
	_planters()
	_bandshell()
	_ride_panels()
	_craft_cases()
	_lemonade()
	_fireworks()
	_popcorn()
	_golden_flowers()
	_show_booth()
	_train()
	_items()
	_tour_navs()
	var lv := Node.new()
	lv.name = "DaffodilTour"
	lv.set_script(load("res://scripts/battle/tour/daffodil_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (Meshes added to the breakables after they were owned: own those too.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root


# ================================================================ helpers
## A breakable (scripts/battle/tour/tour_prop.gd): its box collision sits
## on `at` (size.y up), its look is added with _put.
func _tp(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0, surface := "wood") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", kind)
	sb.set("radius", radius)
	for key in settings:
		sb.set(key, settings[key])
	sb.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	_own(sb, parent)
	return sb


func _put(p: Node, mesh: Mesh, mat: Material, pos: Vector3, b := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "M%d" % p.get_child_count()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(b, pos)
	p.add_child(mi)
	return mi


func _name(base: String) -> String:
	_n += 1
	return "%s%d" % [base, _n]


func _small_label(text: String, pos: Vector3, facing: Vector3, size: int, color: Color, parent: Node) -> Label3D:
	var l := _label(text, pos, facing, size, color, parent)
	l.double_sided = false
	l.outline_size = 6
	return l


# ================================================================ the deck, the wheel
## The arena's Ferris wheel, rebuilt so it can turn and fall: its loading
## deck (the same, with a sealed tunnel inside it), the ramps; the wheel and
## its A-frames on one node (FerrisRig, at the south feet: the level's script
## turns the wheel, hangs the cars, tips it over); the lift car (the
## lowest car: it carries a car); the control booth; the four support
## fixtures; the maintenance platform behind the WELCOME banner; the wreck
## it leaves (hidden till then).
func _ferris(g0: Node) -> void:
	var g := _group("FerrisWheel", g0)
	var c := FERRIS
	var px0 := c.x - 8.0
	var px1 := c.x + 8.0
	var pz0 := SZ1
	var pz1 := SZ1 + 12.0
	var deck := _tex_mat(Color(0.5, 0.52, 0.56), "asphalt", 0.5, 0.5, 0.6)
	_blk("FerrisDeckW", px0, TUN.position.x, -0.5, DECK_Y, pz0, pz1, deck, g, "metal")
	_blk("FerrisDeckE", TUN.end.x, px1, -0.5, DECK_Y, pz0, pz1, deck, g, "metal")
	_blk("FerrisDeckN", TUN.position.x, TUN.end.x, -0.5, DECK_Y, pz0, TUN.position.y, deck, g, "metal")
	_blk("FerrisDeckRoof", TUN.position.x, TUN.end.x, TUN_H, DECK_Y, TUN.position.y, pz1, deck, g, "metal")
	_kicker("FerrisRampW", Vector3(px0 - 18.0, 0, (pz0 + pz1) * 0.5), -PI * 0.5, 18.0, pz1 - pz0, DECK_Y, deck, g, 0.0, "metal")
	_kicker("FerrisRampE", Vector3(px1 + 18.0, 0, (pz0 + pz1) * 0.5), PI * 0.5, 18.0, pz1 - pz0, DECK_Y, deck, g, 0.0, "metal")
	for k in 16:
		_bx(Vector3(1.0, 0.04, 0.4), yellow if k % 2 == 0 else black, _at(Vector3(px0 + 0.5 + k, DECK_Y + 0.02, pz1 - 0.3)))
	_sign("FERRIS WHEEL", Vector3(c.x, DECK_Y + 2.6, pz1 + 0.05), Vector3(0, 0, 1), 100, Color(1, 0.85, 0.4), g)
	# The sealed tunnel: a steel door flush with the deck's face; inside, a
	# light and some old crates.
	var door := _solid_box("TunnelDoor", Vector3(TUN.size.x, TUN_H, 0.3), Transform3D(Basis.IDENTITY, Vector3(TUN.get_center().x, TUN_H * 0.5, pz1 - 0.15)), deck, g, "metal")
	door.add_to_group("tour_tunnel_door", true)
	_put(door, _box(Vector3(TUN.size.x - 0.6, 0.2, 0.05)), yellow, Vector3(0, 0.6, 0.17))
	_light("TunnelLight", Vector3(TUN.get_center().x, TUN_H - 0.4, TUN.get_center().y), Color(1.0, 0.75, 0.45), 1.2, 9.0, g)
	for p: Vector3 in [Vector3(0.9, 0, -30.2), Vector3(5.2, 0, -29.6)]:
		_own(_mi("TunnelCrate", _box(Vector3(1.2, 1.0, 1.2)), wood, _at(p + Vector3.UP * 0.5, 0.3)), g)
	# ---- the rig: the A-frames, the wheel (Spin), the cars
	var rig := Node3D.new()
	rig.name = "FerrisRig"
	rig.position = PIVOT
	rig.add_to_group("tour_ferris_rig", true)
	_own(rig, g)
	var keep = parts
	parts = CP.new()
	var frame := _mat(Color(0.88, 0.88, 0.9), 0.4, 0.6)
	for s: float in [-1.0, 1.0]:
		for e: float in [-4.5, 4.5]:
			var foot := Vector3(e, 0, -4.4 + s * 4.4)
			var top := AXLE_L + Vector3(0, 0, s * 1.6)
			_beam(foot, top, 0.35, frame, 8)
			var d := top - foot
			var bs := Basis(Quaternion(Vector3.UP, d.normalized()))
			var leg := _col_box("FerrisLeg", Vector3(0.8, d.length(), 0.8), Transform3D(bs, (foot + top) * 0.5), rig, "metal")
			leg.add_to_group("tour_ferris_leg", true)
		_beam(Vector3(-4.5, 6.0, AXLE_L.z + s * 3.2), Vector3(4.5, 6.0, AXLE_L.z + s * 3.2), 0.18, frame, 6)
	parts.flush(rig, _root)
	var spin := Node3D.new()
	spin.name = "Spin"
	spin.position = AXLE_L
	_own(spin, rig)
	parts = CP.new()
	var n := 36
	for s: float in [-1.2, 1.2]:
		var prev := Vector3.ZERO
		for i in n + 1:
			var a := TAU * i / n
			var p := Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, s)
			if i > 0:
				_beam(prev, p, 0.18, frame, 6)
			prev = p
		for i in 12:
			var a := TAU * i / 12.0
			_beam(Vector3(0, 0, s), Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, s), 0.12, frame, 5)
	_cy(1.2, 3.4, steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), -1.0, 16)
	for i in 72:
		var a := TAU * i / 72.0
		for s: float in [-1.4, 1.4]:
			_ball(0.22, _glow(Color(1.0, 0.35, 0.7) if i % 2 == 0 else Color(1.0, 0.8, 0.3), 3.0), _at(Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, s)), 6)
	for i in 12:
		var a := TAU * i / 12.0
		for k in 5:
			_ball(0.15, _glow(Color(0.7, 0.5, 1.0), 2.6), _at(Vector3(cos(a), sin(a), 0) * (WHEEL_R * (k + 1) / 6.0) + Vector3(0, 0, 1.4)), 6)
	parts.flush(spin, _root)
	parts = keep
	# The cars: a pivot each (the script moves them round with the wheel).
	var gcols := [Color(0.85, 0.15, 0.2), Color(0.25, 0.55, 0.9), Color(1.0, 0.75, 0.15), Color(0.5, 0.25, 0.75), Color(0.25, 0.75, 0.5), Color(1.0, 0.5, 0.15)]
	for i in 12:
		var a := TAU * i / 12.0 - PI * 0.5
		var pivot := AXLE_L + Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, 0)
		var col: Color = gcols[i % gcols.size()]
		if i == 0:
			_lift(rig, pivot, a, col)
			continue
		var gd := Node3D.new()
		gd.name = "Gondola%d" % i
		gd.position = pivot
		gd.set_meta("angle", a)
		gd.add_to_group("tour_gondola", true)
		gd.add_child(_mi("Hanger", _cyl(0.08, 1.4, -1.0, 4), iron, _at(Vector3.DOWN * 0.7)))
		gd.add_child(_mi("Cab", _cyl(1.6, 2.4, 1.3, 12), _mat(col, 0.5, 0.2), _at(Vector3.DOWN * 2.6)))
		gd.add_child(_mi("Roof", _cyl(0.2, 0.8, 1.8, 12), white, _at(Vector3.DOWN * 1.0)))
		gd.add_child(_mi("Window", _box(Vector3(2.2, 0.8, 0.06)), _glow(Color(1.0, 0.8, 0.5), 0.9), _at(Vector3(0, -2.4, 1.38))))
		_own(gd, rig)
	# ---- the support fixtures round the feet (the Ferris Wheel of Misfortune)
	var k := 0
	for p: Vector3 in [Vector3(-1.5, DECK_Y, -23.4), Vector3(7.5, DECK_Y, -23.4), Vector3(-1.5, DECK_Y, -32.1), Vector3(7.5, DECK_Y, -32.1)]:
		k += 1
		var sp := _tp("FerrisSupport%d" % k, "ferris_support", p, Vector3(1.2, 1.6, 1.2), 1.0, g, {"hp": 70.0, "debris": 10, "debris_color": Color(0.75, 0.75, 0.8), "debris_size": 0.5}, 0.0, "metal")
		sp.add_to_group("tour_ferris_support", true)
		_put(sp, _box(Vector3(1.2, 1.6, 1.2)), m_steel2, Vector3(0, 0.8, 0))
		for b in 3:
			_put(sp, _box(Vector3(1.26, 0.22, 1.26)), red if b % 2 == 0 else white, Vector3(0, 0.3 + b * 0.5, 0))
		for bx: float in [-0.45, 0.45]:
			for bz: float in [-0.45, 0.45]:
				_put(sp, _cyl(0.1, 0.2, -1.0, 6), iron, Vector3(bx, 1.7, bz))
		_small_label("SUPPORT", Vector3(0, 1.05, 0.64), Vector3(0, 0, 1), 18, Color(0.1, 0.1, 0.1), sp)
	_booth_ctrl(g)
	_maintenance(g)
	_wreck(g)


## The lift car: an open car on a frame (AnimatableBody3D: it carries you),
## its floor `LIFT_HANG` under the pivot; a gate on its north side (the
## script opens it at the top). It hangs as the wheel's lowest car.
func _lift(rig: Node3D, pivot: Vector3, a: float, col: Color) -> void:
	var lift := AnimatableBody3D.new()
	lift.name = "FerrisLift"
	lift.sync_to_physics = true
	lift.position = pivot + Vector3.DOWN * LIFT_HANG
	lift.set_meta("angle", a)
	lift.set_meta("surface", "metal")
	lift.add_to_group("tour_ferris_lift", true)
	var shapes := [["Floor", Vector3(3.2, 0.3, 3.2), Vector3(0, -0.15, 0)],
		["RailW", Vector3(0.16, 0.7, 3.2), Vector3(-1.52, 0.35, 0)],
		["RailE", Vector3(0.16, 0.7, 3.2), Vector3(1.52, 0.35, 0)],
		["Gate", Vector3(3.2, 0.7, 0.16), Vector3(0, 0.35, -1.52)]]
	for s in shapes:
		var cs := CollisionShape3D.new()
		cs.name = str(s[0])
		var bs := BoxShape3D.new()
		bs.size = s[1]
		cs.shape = bs
		cs.position = s[2]
		lift.add_child(cs)
	var body := _mat(col, 0.5, 0.25)
	lift.add_child(_mi("FloorMesh", _box(Vector3(3.2, 0.3, 3.2)), _mat(Color(0.35, 0.36, 0.4), 0.6, 0.5), _at(Vector3(0, -0.15, 0))))
	lift.add_child(_mi("RailWMesh", _box(Vector3(0.16, 0.7, 3.2)), body, _at(Vector3(-1.52, 0.35, 0))))
	lift.add_child(_mi("RailEMesh", _box(Vector3(0.16, 0.7, 3.2)), body, _at(Vector3(1.52, 0.35, 0))))
	lift.add_child(_mi("GateMesh", _box(Vector3(3.2, 0.7, 0.16)), body, _at(Vector3(0, 0.35, -1.52))))
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.5, 1.5]:
			lift.add_child(_mi("Post", _cyl(0.06, 2.6, -1.0, 4), iron, _at(Vector3(x, 1.3, z))))
	lift.add_child(_mi("Canopy", _cyl(0.3, 0.5, 2.3, 12), white, _at(Vector3(0, 2.75, 0))))
	# The hanger rod up to the pivot (the script stretches it).
	var rod := _mi("Rod", _cyl(0.08, 1.0, -1.0, 4), iron, _at(Vector3(0, 3.0 + (LIFT_HANG - 3.0) * 0.5, 0)))
	rod.scale = Vector3(1, LIFT_HANG - 3.0, 1)
	lift.add_child(rod)
	_own(lift, rig)
	_small_label("EMPTY", Vector3(0, 0.9, 1.62), Vector3(0, 0, 1), 26, Color(1, 0.9, 0.6), lift)


## The wheel's control booth on the deck's north-east corner: steel walls,
## a loose wall panel in its south face (a breakable), the maintenance
## switch inside.
func _booth_ctrl(g: Node) -> void:
	var b := BOOTH
	var y := DECK_Y
	var h := 2.8
	var m := _mat(Color(0.32, 0.45, 0.6), 0.6, 0.4)
	_solid_box("BoothWallW", Vector3(0.2, h, b.size.y), _at(Vector3(b.position.x + 0.1, y + h * 0.5, b.get_center().y)), m, g, "metal")
	_solid_box("BoothWallE", Vector3(0.2, h, b.size.y), _at(Vector3(b.end.x - 0.1, y + h * 0.5, b.get_center().y)), m, g, "metal")
	_solid_box("BoothRoof", Vector3(b.size.x + 0.4, 0.25, b.size.y + 0.4), _at(Vector3(b.get_center().x, y + h + 0.12, b.get_center().y)), white, g, "metal")
	var panel := _tp("BoothPanel", "booth_panel", Vector3(b.get_center().x, y, b.end.y - 0.1), Vector3(b.size.x - 0.42, h, 0.2), 1.4, g, {"hp": 18.0, "ram_damage": 4.0, "debris": 8, "debris_color": Color(0.32, 0.45, 0.6), "debris_size": 0.4}, 0.0, "metal")
	panel.add_to_group("tour_booth_panel", true)
	_put(panel, _box(Vector3(b.size.x - 0.42, h, 0.2)), m, Vector3(0, h * 0.5, 0))
	_put(panel, _box(Vector3(0.9, 0.05, 0.22)), black, Vector3(-0.6, 1.8, 0), Basis(Vector3.BACK, 0.5))
	_put(panel, _box(Vector3(0.7, 0.05, 0.22)), black, Vector3(0.5, 0.9, 0), Basis(Vector3.BACK, -0.4))
	_small_label("RIDE CONTROL", Vector3(0, 2.3, 0.12), Vector3(0, 0, 1), 20, Color(1, 0.95, 0.8), panel)
	# The switch: a lever on a pedestal (the script throws it, a light
	# shows which way).
	var sw := Node3D.new()
	sw.name = "MaintenanceSwitch"
	sw.position = Vector3(b.get_center().x, y, b.position.y + 0.6)
	sw.add_to_group("tour_maint_switch", true)
	sw.add_child(_mi("Pedestal", _box(Vector3(1.2, 1.0, 0.6)), _mat(Color(0.2, 0.2, 0.22), 0.6, 0.5), _at(Vector3(0, 0.5, 0))))
	var lever := _mi("Lever", _box(Vector3(0.12, 0.8, 0.12)), red, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 1.3, 0)))
	sw.add_child(lever)
	sw.add_child(_mi("Lamp", _sphere(0.16, 8), _mat(Color(0.2, 1.0, 0.3), 0.5, 0.0, 2.0), _at(Vector3(0.4, 1.1, 0.3))))
	_own(sw, g)
	_light("BoothLight", Vector3(b.get_center().x, y + 2.2, b.get_center().y), Color(0.7, 0.85, 1.0), 0.8, 4.0, g)


## The maintenance platform up behind the wheel at the height of its top
## car, on a steel tower on the hill; the WELCOME banner hangs under its
## front edge (it hides it from the ground).
func _maintenance(g: Node) -> void:
	var r := MAINT
	var y := MAINT_Y
	var steel_m := _mat(Color(0.45, 0.47, 0.5), 0.5, 0.7)
	var grate := _mat(Color(0.3, 0.32, 0.35), 0.6, 0.6)
	_solid_box("MaintDeck", Vector3(r.size.x, 0.3, r.size.y), _at(Vector3(r.get_center().x, y - 0.15, r.get_center().y)), grate, g, "metal")
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		_solid_box("MaintRail", Vector3(0.2, 0.8, r.size.y), _at(Vector3(x, y + 0.4, r.get_center().y)), yellow, g, "metal")
	_solid_box("MaintRailN", Vector3(r.size.x, 0.8, 0.2), _at(Vector3(r.get_center().x, y + 0.4, r.position.y + 0.1)), yellow, g, "metal")
	# The tower down to the hill.
	for x: float in [r.position.x + 0.6, r.end.x - 0.6]:
		for z: float in [-38.8, -34.6]:
			var gy := _sy(x)
			_solid_box("MaintLeg", Vector3(0.5, y - gy, 0.5), _at(Vector3(x, (y + gy) * 0.5 - 0.3, z)), steel_m, g, "metal")
	for k in 6:
		var yy := 12.0 + k * 3.7
		_own(_mi("MaintBrace", _box(Vector3(r.size.x - 1.0, 0.15, 0.15)), steel_m, _at(Vector3(r.get_center().x, yy, -38.8))), g)
		_own(_mi("MaintBrace", _box(Vector3(0.15, 0.15, 4.4)), steel_m, _at(Vector3(r.position.x + 0.6, yy, -36.7))), g)
		_own(_mi("MaintBrace", _box(Vector3(0.15, 0.15, 4.4)), steel_m, _at(Vector3(r.end.x - 0.6, yy, -36.7))), g)
	_light("MaintLight", Vector3(r.get_center().x, y + 2.0, -35.0), Color(1.0, 0.85, 0.6), 1.4, 9.0, g)
	# The banner (looks only), on two tall poles on the hill and the deck's
	# front edge.
	var banner := Node3D.new()
	banner.name = "WelcomeBanner"
	banner.add_to_group("tour_banner", true)
	_own(banner, g)
	var bz := -31.15
	banner.add_child(_mi("Cloth", _box(Vector3(24.0, 5.4, 0.1)), _mat(Color(1.0, 0.85, 0.18), 0.85), _at(Vector3(3.0, y - 3.2, bz))))
	banner.add_child(_mi("Trim", _box(Vector3(24.2, 0.3, 0.14)), _mat(Color(0.45, 0.15, 0.55), 0.7), _at(Vector3(3.0, y - 0.55, bz))))
	banner.add_child(_mi("Trim2", _box(Vector3(24.2, 0.3, 0.14)), _mat(Color(0.45, 0.15, 0.55), 0.7), _at(Vector3(3.0, y - 5.85, bz))))
	var l := Label3D.new()
	l.name = "Words"
	l.text = "WELCOME TO THE\nDAFFODIL FESTIVAL!"
	l.font_size = 160
	l.pixel_size = 0.014
	l.outline_size = 0
	l.modulate = Color(0.4, 0.1, 0.5)
	l.double_sided = false
	l.position = Vector3(3.0, y - 3.2, bz + 0.07)
	banner.add_child(l)
	for x: float in [-9.4, 15.4]:
		var gy := _sy(x)
		_solid_cyl("BannerPole", 0.3, y - gy + 0.5, Vector3(x, (y + gy) * 0.5, -36.0), steel_m, g)
		_own(_mi("BannerRope", _cyl(0.04, 5.3, -1.0, 4), black, Transform3D(Basis(Vector3.RIGHT, 1.48), Vector3(x, y - 0.5, -33.6))), g)
	# (A marker where it catches fire at the start.)
	for x: float in [-4.0, 3.0, 10.0]:
		var m := Marker3D.new()
		m.name = "BannerFire"
		m.position = Vector3(x, y - 3.0, bz + 0.4)
		m.add_to_group("tour_banner_fire", true)
		_own(m, g)


## What the wheel leaves when it's down: a ring of twisted rim round
## WRECK_C (solid, hidden till then) with three gaps (west, east, and
## north to the tunnel), crushed cars.
func _wreck(g: Node) -> void:
	var w := _group("FerrisWreck", g)
	w.visible = false
	w.add_to_group("tour_wheel_wreck", true)
	var segs := 28
	var gaps := [PI, 0.0, -PI * 0.5]
	var mat := _mat(Color(0.82, 0.82, 0.85), 0.45, 0.6)
	for k in segs:
		var a := TAU * (k + 0.5) / segs
		var skip := false
		for ga: float in gaps:
			if absf(wrapf(a - ga, -PI, PI)) < 0.2:
				skip = true
		if skip:
			continue
		var p := WRECK_C + Vector3(cos(a), 0, sin(a)) * WHEEL_R
		var seg_len := TAU * WHEEL_R / segs + 0.25
		var sb := StaticBody3D.new()
		sb.name = "WreckRim%d" % k
		sb.transform = Transform3D(Basis(Vector3.UP, -a), p + Vector3.UP * 1.3)
		sb.set_meta("surface", "metal")
		sb.collision_layer = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 2.6, seg_len)
		cs.shape = bs
		sb.add_child(cs)
		_own(sb, w)
		if k % 3 == 0:
			sb.add_child(_mi("Bent", _box(Vector3(0.3, 0.3, seg_len)), mat, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), Vector3(0, rng.randf_range(-0.6, 0.8), 0))))
	# Bent ends at the gaps, crushed hay.
	for ga: float in gaps:
		for s: float in [-1.0, 1.0]:
			var a: float = ga + s * 0.24
			var p := WRECK_C + Vector3(cos(a), 0, sin(a)) * WHEEL_R
			_own(_mi("BentEnd", _box(Vector3(0.35, 0.35, 3.0)), mat, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.6 * s), p + Vector3.UP * 1.2)), w)
	var hay := _group("HayFlattened", g)
	hay.visible = false
	hay.add_to_group("tour_hay_after", true)
	for i in 26:
		var p := Vector3(HAY.x + rng.randf_range(-11, 11), 0.3, HAY.y + rng.randf_range(-9, 9))
		if Vector2(p.x - WRECK_C.x, p.z - WRECK_C.z).length() > WHEEL_R - 1.5:
			continue
		_own(_mi("Bale", _box(Vector3(2.1, 0.6, 1.2)), straw, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)), hay)


## The hay pyramid (the arena's), on a node of its own: the wheel lands on
## it (the script hides it and shows the flattened hay).
func _hay(g0: Node) -> void:
	var holder := _group("HayHolder", g0)
	holder.add_to_group("tour_hay", true)
	var keep = parts
	parts = CP.new()
	super._hay(holder)
	parts.flush(holder, _root)
	parts = keep


# ================================================================ tents
## Six festival tents (open canopies: you drive under): two of each one's
## four poles are its supports (breakables, red and white); one down and the
## canopy comes down (the script).
func _tents() -> void:
	var g := _group("FestivalTents", gf)
	var tents := [["FoodTentW", Vector3(-116, 0, -10), Color(0.85, 0.15, 0.2)], ["FoodTentM", Vector3(-72, 0, -11), Color(0.95, 0.55, 0.1)],
		["FoodTentE", Vector3(116, 0, -10), Color(0.2, 0.55, 0.85)], ["CraftTent1", Vector3(-120, 0, -45), Color(0.55, 0.25, 0.75)],
		["CraftTent2", Vector3(-82, 0, -45), Color(0.25, 0.65, 0.4)], ["CraftTent3", Vector3(-40, 0, -46), Color(0.9, 0.3, 0.55)]]
	for t in tents:
		var at: Vector3 = t[1]
		var col: Color = t[2]
		var tg := _group(str(t[0]), g)
		tg.position = at
		tg.add_to_group("tour_tent", true)
		var h := 4.6
		var hw := 4.0
		var k := 0
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var p := Vector3(sx * (hw - 0.3), 0, sz * (hw - 0.3))
				k += 1
				if (k == 1 or k == 4):
					var sp := _tp("Support%d" % k, "tent_support", p, Vector3(0.5, h, 0.5), 0.6, tg, {"hp": 20.0, "ram_damage": 3.0, "debris": 5, "debris_color": Color(0.85, 0.2, 0.2), "debris_size": 0.35}, 0.0, "metal")
					sp.add_to_group("tour_tent_support", true)
					for b in 5:
						_put(sp, _cyl(0.2, h / 5.0, -1.0, 8), red if b % 2 == 0 else white, Vector3(0, h / 10.0 + b * h / 5.0, 0))
				else:
					_col_cyl("Pole", 0.22, h, p + Vector3.UP * h * 0.5, tg)
					_own(_mi("PoleMesh", _cyl(0.14, h, -1.0, 6), steel, _at(p + Vector3.UP * h * 0.5)), tg)
		var canopy := Node3D.new()
		canopy.name = "Canopy"
		var ca := _mat(col, 0.85)
		ca.cull_mode = BaseMaterial3D.CULL_DISABLED
		var top := Vector3(0, h + 1.8, 0)
		var corners := [Vector3(-hw, h, -hw), Vector3(hw, h, -hw), Vector3(hw, h, hw), Vector3(-hw, h, hw)]
		for i in 4:
			var c0: Vector3 = corners[i]
			var c1: Vector3 = corners[(i + 1) % 4]
			for j in 2:
				var u0 := float(j) / 2.0
				var u1 := float(j + 1) / 2.0
				var pts := PackedVector3Array([c0.lerp(c1, u0), c0.lerp(c1, u1), top, c0.lerp(c1, u0) + Vector3.DOWN * 0.06, c0.lerp(c1, u1) + Vector3.DOWN * 0.06])
				canopy.add_child(_mi("Panel", _hull_mesh(pts), ca if (i + j) % 2 == 0 else white))
			for j in 4:
				var p := c0.lerp(c1, (j + 0.5) / 4.0)
				canopy.add_child(_mi("Flap", _box(Vector3(hw * 0.5 - 0.1, 0.6, 0.06) if i % 2 == 0 else Vector3(0.06, 0.6, hw * 0.5 - 0.1)), white if j % 2 == 0 else ca, _at(p + Vector3.DOWN * 0.3)))
		_own(canopy, tg)


# ================================================================ food court
func _stalls() -> void:
	var g := _group("FoodStalls", gf)
	var s := [[Vector3(-117, 0, -20.5), PI, Color(0.95, 0.75, 0.15), "CORN", ""], [Vector3(-87, 0, -20.5), PI, Color(0.85, 0.2, 0.25), "BBQ", ""],
		[Vector3(-66, 0, -20.5), PI, Color(0.95, 0.5, 0.1), "FRIES", "sparks"], [Vector3(82, 0, -20.5), PI, Color(0.3, 0.6, 0.9), "SNO-CONES", ""],
		[Vector3(124, 0, -20.5), PI, Color(0.6, 0.3, 0.75), "PIEROGI", ""], [Vector3(104, 0, 4), 0.0, Color(0.25, 0.7, 0.45), "TACOS", ""],
		[Vector3(127, 0, 4), 0.0, Color(0.95, 0.4, 0.6), "COTTON CANDY", ""], [Vector3(90.5, 0, 3), 0.0, Color(0.9, 0.35, 0.15), "FUNNEL CAKE", "sparks"],
		[Vector3(61.5, 0, 18.5), 0.0, Color(1.0, 0.85, 0.3), "KETTLE CORN", ""], [Vector3(108, 0, 18), 0.0, Color(0.35, 0.45, 0.85), "CLAM CAKES", ""]]
	var i := 0
	for e in s:
		i += 1
		var col: Color = e[2]
		var sb := _tp("FoodStall%d" % i, "stall", e[0], Vector3(4.0, 3.2, 3.0), 2.2, g, {"hp": 35.0, "ram_damage": 2.0, "drop": "random", "drop_chance": 0.85, "effect": e[4], "debris": 9, "debris_color": col, "debris_size": 0.6}, e[1])
		sb.add_to_group("tour_stall", true)
		_put(sb, _box(Vector3(4.0, 1.3, 2.4)), wood, Vector3(0, 0.65, 0.3))
		_put(sb, _box(Vector3(4.1, 0.14, 2.7)), _mat(Color(0.95, 0.93, 0.88), 0.6), Vector3(0, 1.37, 0.15))
		for x: float in [-1.9, 1.9]:
			for z: float in [-1.35, 1.35]:
				_put(sb, _box(Vector3(0.12, 3.0, 0.12)), steel, Vector3(x, 1.5, z))
		for k in 6:
			_put(sb, _box(Vector3(4.2 / 6.0, 0.1, 3.3)), _mat(col, 0.8) if k % 2 == 0 else white, Vector3(-2.1 + (k + 0.5) * 0.7, 3.05, 0), Basis(Vector3.RIGHT, 0.16))
		_put(sb, _box(Vector3(3.6, 0.6, 0.08)), _mat(col.darkened(0.3), 0.7), Vector3(0, 2.6, -1.42))
		_small_label(str(e[3]), Vector3(0, 2.6, -1.47), Vector3(0, 0, -1), 30, Color(1, 0.95, 0.8), sb)
		# A cooler and some cups on the counter.
		_put(sb, _box(Vector3(0.9, 0.6, 0.6)), _mat(Color(0.2, 0.45, 0.85), 0.5), Vector3(1.2, 1.74, 0.3))
		for k in 3:
			_put(sb, _cyl(0.12, 0.3, -1.0, 6), white, Vector3(-1.4 + k * 0.35, 1.6, -0.5))


func _picnics() -> void:
	var g := _group("PicnicTables", gf)
	var spots := [[Vector3(-96, 0, -5), 0.1], [Vector3(-96, 0, -15), -0.15], [Vector3(-62, 0, -5), 0.2], [Vector3(72, 0, -5), 0.0],
		[Vector3(106, 0, -4), -0.2], [Vector3(130, 0, -16), 0.15], [Vector3(-40, 0, 2), 0.3], [Vector3(20, 0, 0.5), -0.25],
		[Vector3(-110, 0, 46), 0.0], [Vector3(-102, 0, 46), 0.0], [Vector3(-106, 0, 51), 0.1], [Vector3(-76, 0, 46), -0.3]]
	var i := 0
	for e in spots:
		i += 1
		var sb := _tp("PicnicTable%d" % i, "picnic", e[0], Vector3(3.6, 1.3, 3.0), 1.8, g, {"hp": 30.0, "ram_damage": 2.5, "debris": 9, "debris_color": Color(0.5, 0.36, 0.24), "debris_size": 0.6}, e[1])
		sb.add_to_group("tour_picnic", true)
		_put(sb, _box(Vector3(3.6, 0.14, 1.3)), wood, Vector3(0, 1.22, 0))
		for s: float in [-1.0, 1.0]:
			_put(sb, _box(Vector3(3.6, 0.12, 0.5)), wood, Vector3(0, 0.7, s * 1.2))
			for e2: float in [-1.4, 1.4]:
				_put(sb, _box(Vector3(0.12, 1.4, 0.12)), wood, Vector3(e2, 0.62, s * 0.7), Basis(Vector3.RIGHT, s * 0.55))
		_put(sb, _box(Vector3(1.0, 0.06, 0.8)), _mat(Color(0.9, 0.2, 0.2), 0.7), Vector3(0.4, 1.31, 0))


func _barricades() -> void:
	var g := _group("Barricades", gf)
	var spots := [[Vector3(-87, 0, -27), 0.0, 7.5, false], [Vector3(-66, 0, -26.5), 0.0, 5.6, false], [Vector3(82.2, 0, -27), 0.0, 9.5, false],
		[Vector3(126, 0, -27), 0.0, 9.0, false], [Vector3(-102, 0, -50.5), 0.0, 8.0, false], [Vector3(-70, 0, -39.5), 0.0, 8.0, false],
		[Vector3(-64, 0, -51), 0.0, 8.0, false], [Vector3(-112, 0, -39.3), 0.0, 8.0, false], [Vector3(42, 0, -20.5), 0.0, 6.0, true],
		[Vector3(24, 0, -14), 0.4, 6.0, true]]
	var i := 0
	for e in spots:
		i += 1
		var l: float = e[2]
		var sb := _tp("Barricade%d" % i, "barricade", e[0], Vector3(l, 1.4, 0.5), l * 0.5, g, {"hp": 45.0, "ram_damage": 3.0, "debris": 8, "debris_color": Color(0.9, 0.9, 0.9), "debris_size": 0.5}, e[1], "metal")
		sb.add_to_group("tour_barricade", true)
		if e[3]:
			sb.add_to_group("tour_midway_barricade", true)
		for y: float in [0.5, 1.15]:
			var n := int(l / 1.0)
			for k in n:
				_put(sb, _box(Vector3(l / n, 0.25, 0.12)), red if (k + int(y * 2.0)) % 2 == 0 else white, Vector3(-l * 0.5 + (k + 0.5) * l / n, y, 0))
		for x: float in [-l * 0.5 + 0.2, 0.0, l * 0.5 - 0.2]:
			_put(sb, _box(Vector3(0.14, 1.4, 0.5)), _mat(Color(0.3, 0.3, 0.32), 0.6, 0.4), Vector3(x, 0.7, 0))


func _balloon_stands() -> void:
	var g := _group("BalloonStands", gf)
	var spots := [Vector3(-44, 0, -24), Vector3(-22, 0, 2), Vector3(30, 0, -19), Vector3(50, 0, 8), Vector3(40, 0, 22), Vector3(8, 0, 22),
		Vector3(-125, 0, 0), Vector3(-52, 0, -6), Vector3(70, 0, -15), Vector3(124, 0, -15.5), Vector3(-130, 0, 44), Vector3(-80, 0, 43)]
	var cols := [Color(0.95, 0.2, 0.3), Color(0.6, 0.3, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.85, 0.6), Color(1.0, 0.5, 0.1)]
	var i := 0
	for p: Vector3 in spots:
		i += 1
		var sb := _tp("BalloonStand%d" % i, "balloons", p, Vector3(0.9, 3.4, 0.9), 0.8, g, {"hp": 6.0, "ram_damage": 5.0, "debris": 3, "debris_color": Color(0.9, 0.9, 0.9), "debris_size": 0.3})
		sb.add_to_group("tour_balloons", true)
		_put(sb, _cyl(0.45, 0.25, -1.0, 10), _mat(Color(0.3, 0.3, 0.32), 0.6), Vector3(0, 0.12, 0))
		_put(sb, _cyl(0.06, 3.0, -1.0, 5), white, Vector3(0, 1.6, 0))
		var bunch := Node3D.new()
		bunch.name = "Bunch"
		bunch.position = Vector3(0, 3.4, 0)
		sb.add_child(bunch)
		for k in 6:
			var q := Vector3(cos(k * 1.05) * 0.6, 0.4 + (k % 3) * 0.45, sin(k * 1.05) * 0.6)
			_put(bunch, _sphere(0.42, 10), _mat(cols[(i + k) % cols.size()], 0.25, 0.0, 0.3), q, Basis.from_scale(Vector3(1, 1.2, 1)))


func _trash_cans() -> void:
	var g := _group("TrashCans", gf)
	var spots := [Vector3(-91.5, 0, -2), Vector3(-111, 0, -16), Vector3(-63, 0, -17), Vector3(78, 0, -16), Vector3(93, 0, -17),
		Vector3(134, 0, 4), Vector3(-35.5, 0, 2), Vector3(-100, 0, 42), Vector3(100, 0, 14.5), Vector3(-26, 0, 60)]
	var i := 0
	for p: Vector3 in spots:
		i += 1
		var sb := _tp("TrashCan%d" % i, "trash", p, Vector3(1.2, 1.8, 1.2), 0.8, g, {"hp": 12.0, "ram_damage": 4.0, "drop": "random", "drop_chance": 0.3, "effect": "cans", "debris": 4, "debris_color": Color(0.18, 0.35, 0.22), "debris_size": 0.4}, 0.0, "metal")
		sb.add_to_group("tour_trash", true)
		_put(sb, _cyl(0.6, 1.7, 0.65, 12), _mat(Color(0.18, 0.35, 0.22), 0.6, 0.3), Vector3(0, 0.85, 0))
		_put(sb, _cyl(0.7, 0.15, 0.5, 12), _mat(Color(0.12, 0.25, 0.15), 0.6, 0.3), Vector3(0, 1.78, 0))
		for k in 3:
			_put(sb, _box(Vector3(0.3, 0.25, 0.2)), _mat(Color.from_hsv(randf(), 0.6, 0.9), 0.7), Vector3(rng.randf_range(-0.3, 0.3), 1.9, rng.randf_range(-0.3, 0.3)), Basis(Vector3.UP, rng.randf() * TAU))


func _lemonade() -> void:
	var g := _group("LemonadeDispensers", gf)
	var i := 0
	for p: Vector3 in [Vector3(69.5, 0, -2.6), Vector3(79.5, 0, -2.6), Vector3(-75, 0, -1.5), Vector3(-59, 0, 0)]:
		i += 1
		var sb := _tp("Lemonade%d" % i, "lemonade", p, Vector3(1.6, 2.6, 1.6), 1.0, g, {"hp": 30.0, "ram_damage": 2.0, "debris": 6, "debris_color": Color(1.0, 0.9, 0.3), "debris_size": 0.4}, 0.0, "metal")
		sb.add_to_group("tour_lemonade", true)
		_put(sb, _box(Vector3(1.4, 0.9, 1.4)), _mat(Color(0.9, 0.9, 0.88), 0.4, 0.5), Vector3(0, 0.45, 0))
		_put(sb, _cyl(0.68, 1.5, -1.0, 16), _mat(Color(1.0, 0.92, 0.3, 0.75), 0.1, 0.0, 0.4), Vector3(0, 1.65, 0))
		_put(sb, _cyl(0.72, 0.15, -1.0, 16), _mat(Color(0.95, 0.85, 0.2), 0.4, 0.4), Vector3(0, 2.48, 0))
		_put(sb, _sphere(0.25, 8), _mat(Color(1.0, 0.95, 0.3), 0.5, 0.0, 0.5), Vector3(0.3, 1.9, 0.2))
		_put(sb, _box(Vector3(0.15, 0.25, 0.2)), black, Vector3(0, 0.95, -0.75))
		_small_label("LEMONADE", Vector3(0, 0.55, -0.72), Vector3(0, 0, -1), 22, Color(0.15, 0.12, 0.05), sb)


func _planters() -> void:
	var g := _group("FlowerPlanters", gf)
	var spots := [[Vector3(15.5, 0, 6.5), 0.8], [Vector3(130, 0, -62), -0.8], [Vector3(15.5, 0, 23.5), -0.8], [Vector3(32.5, 0, 23.5), 0.8],
		[Vector3(-12, 0, 24.5), 0.0], [Vector3(4, 0, 24.5), 0.0], [Vector3(80, 0, -70), 0.3], [Vector3(86, 0, -50), -0.2],
		[Vector3(122, 0, -48), 0.5], [Vector3(120, 0, -84), 0.0], [Vector3(88, 0, -86), 0.2], [Vector3(60, 0, -48), 1.2],
		[Vector3(-60, 0, 18), 0.0], [Vector3(-118, 0, 15.5), 0.1], [Vector3(-106, 0, 41.5), 0.0], [Vector3(-46, 0, 76), 0.4]]
	var petal := _mat(Color(1.0, 0.86, 0.18), 0.55, 0.0, 0.35)
	var stem := _mat(Color(0.22, 0.48, 0.16), 0.8)
	var i := 0
	for e in spots:
		i += 1
		var sb := _tp("Planter%d" % i, "planter", e[0], Vector3(3.0, 1.0, 1.4), 1.6, g, {"hp": 25.0, "ram_damage": 2.0, "debris": 10, "debris_color": Color(0.35, 0.25, 0.16), "debris_size": 0.45}, e[1], "concrete")
		sb.add_to_group("tour_planter", true)
		_put(sb, _box(Vector3(3.0, 0.9, 1.4)), stone, Vector3(0, 0.45, 0))
		_put(sb, _box(Vector3(2.8, 0.1, 1.2)), m_soil, Vector3(0, 0.92, 0))
		for k in 7:
			var x := -1.2 + k * 0.4
			var z := 0.3 if k % 2 == 0 else -0.3
			_put(sb, _cyl(0.04, 0.9, -1.0, 4), stem, Vector3(x, 1.4, z))
			_put(sb, _cyl(0.22, 0.05, -1.0, 6), petal, Vector3(x, 1.86, z), Basis(Vector3.RIGHT, 0.4))


# ================================================================ bandshell
## Speaker cabinets round the stage (shockwaves), the bandshell canopy over
## the back of the stage on its main support, the gardening sign on the
## stage's back wall, the electrical box behind it.
func _bandshell() -> void:
	var g := _group("Bandshell", gf)
	var y := STAGE_Y
	var spots := [[Vector3(-124.6, y, 57.5), 0.0], [Vector3(-87.4, y, 57.5), 0.0], [Vector3(-98, y, 72.2), PI], [Vector3(-118, y, 72.2), PI],
		[Vector3(-130, 0, 50), 0.4], [Vector3(-82, 0, 53), -0.4], [Vector3(-129, 0, 70), 0.6], [Vector3(-83, 0, 76.5), PI]]
	var i := 0
	for e in spots:
		i += 1
		var sb := _tp("Speaker%d" % i, "speaker", e[0], Vector3(2.2, 3.0, 2.0), 1.4, g, {"hp": 45.0, "debris": 8, "debris_color": Color(0.1, 0.1, 0.11), "debris_size": 0.5}, e[1])
		sb.add_to_group("tour_speaker", true)
		_put(sb, _box(Vector3(2.2, 3.0, 2.0)), _mat(Color(0.08, 0.08, 0.09), 0.7), Vector3(0, 1.5, 0))
		for k in 2:
			_put(sb, _cyl(0.7, 0.1, -1.0, 14), _mat(Color(0.22, 0.22, 0.24), 0.4, 0.5), Vector3(0, 0.9 + k * 1.3, -1.02), Basis(Vector3.RIGHT, PI * 0.5))
			_put(sb, _cyl(0.22, 0.12, -1.0, 10), _mat(Color(0.5, 0.5, 0.52), 0.3, 0.7), Vector3(0, 0.9 + k * 1.3, -1.06), Basis(Vector3.RIGHT, PI * 0.5))
		_put(sb, _box(Vector3(2.24, 0.12, 2.04)), _mat(Color(0.75, 0.75, 0.78), 0.4, 0.8), Vector3(0, 2.95, 0))
	# The canopy: a shell of curved slats over the back half of the stage,
	# on the main support (and two slim side posts that don't hold much).
	var sp := _tp("BandshellSupport", "bandshell_support", Vector3(-106, y, 72.4), Vector3(1.6, 10.5, 1.6), 1.6, g, {"hp": 110.0, "debris": 12, "debris_color": Color(0.85, 0.8, 0.7), "debris_size": 0.7}, 0.0, "concrete")
	sp.add_to_group("tour_bandshell_support", true)
	_put(sp, _box(Vector3(1.6, 10.5, 1.6)), _mat(Color(0.88, 0.84, 0.76), 0.6), Vector3(0, 5.25, 0))
	for b in 4:
		_put(sp, _box(Vector3(1.7, 0.3, 1.7)), _mat(Color(0.95, 0.75, 0.25), 0.3, 0.8), Vector3(0, 1.5 + b * 2.6, 0))
	_small_label("MAIN SUPPORT", Vector3(0, 2.4, -0.82), Vector3(0, 0, -1), 22, Color(0.15, 0.1, 0.1), sp)
	var shell := Node3D.new()
	shell.name = "BandshellShell"
	shell.position = Vector3(-106, y + 10.5, 67)
	shell.add_to_group("tour_bandshell_shell", true)
	var cream := _mat(Color(0.95, 0.92, 0.84), 0.6)
	cream.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 9:
		var a := -0.9 + k * 0.225
		var r := 13.0
		shell.add_child(_mi("Slat", _box(Vector3(r * 2.0 * 0.95, 0.35, 1.7)), cream if k % 2 == 0 else _mat(Color(0.45, 0.2, 0.55), 0.6), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * 1.5 - 1.5, sin(a) * 6.0))))
	for k in 8:
		shell.add_child(_mi("Bulb", _sphere(0.25, 6), _glow(bulb_cols[k % bulb_cols.size()], 3.0), _at(Vector3(-11.0 + k * 3.1, -0.9, -6.0))))
	_own(shell, g)
	for x: float in [-117.0, -95.0]:
		_own(_mi("ShellPost", _cyl(0.15, 10.0, -1.0, 6), steel, _at(Vector3(x, y + 5.0, 72.6))), g)
	# The gardening sign (the golden flowers' order) on the stage's back.
	var cols := [["RED", Color(0.9, 0.15, 0.15)], ["WHITE", Color(0.95, 0.95, 0.95)], ["BLUE", Color(0.2, 0.4, 0.95)], ["PURPLE", Color(0.6, 0.25, 0.85)], ["ORANGE", Color(1.0, 0.55, 0.1)]]
	var sg := Node3D.new()
	sg.name = "GardeningSign"
	sg.position = Vector3(-100, 0, 74.08)
	sg.add_to_group("tour_gardening_sign", true)
	sg.add_child(_mi("Board", _box(Vector3(6.0, 2.2, 0.1)), _mat(Color(0.35, 0.5, 0.25), 0.8), _at(Vector3(0, 1.3, 0))))
	_own(sg, g)
	_small_label("GOLDEN FLOWER PLANTING ORDER", Vector3(0, 2.15, 0.07), Vector3(0, 0, 1), 18, Color(1, 0.95, 0.75), sg)
	for k in 5:
		var x := -2.4 + k * 1.2
		_put(sg, _box(Vector3(0.8, 0.5, 0.05)), _mat(cols[k][1], 0.6), Vector3(x, 1.3, 0.07))
		_small_label("%d" % (k + 1), Vector3(x, 0.75, 0.07), Vector3(0, 0, 1), 26, Color(1, 1, 0.8), sg)
	_small_label("RED  WHITE  BLUE  PURPLE  ORANGE", Vector3(0, 1.75, 0.07), Vector3(0, 0, 1), 14, Color(1, 1, 1), sg)
	_light("GardenSignLight", Vector3(-100, 3.4, 75.5), Color(0.9, 1.0, 0.8), 0.8, 5.0, g)


# ================================================================ ride panels
func _ride_panels() -> void:
	var g := _group("RidePanels", gf)
	var spots := [[Vector3(-31, 0, 3.2), 0.0, "carousel"], [Vector3(38, 0, 8), 0.0, "teacups"], [Vector3(24.5, 0, -9), -1.2, "teacups"],
		[Vector3(8.5, 0, 14), 0.0, "train"], [Vector3(-3.5, DECK_Y, -23.2), 0.0, "ferris"], [Vector3(9.8, DECK_Y, -23.2), 0.0, "ferris"]]
	var i := 0
	for e in spots:
		i += 1
		var sb := _tp("RidePanel%d" % i, "ride_panel", e[0], Vector3(1.2, 1.6, 0.8), 0.9, g, {"hp": 30.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.85, 0.8, 0.3), "debris_size": 0.35}, e[1], "metal")
		sb.add_to_group("tour_ride_panel", true)
		sb.set_meta("ride", e[2])
		_put(sb, _box(Vector3(1.2, 1.2, 0.8)), _mat(Color(0.9, 0.75, 0.15), 0.5, 0.3), Vector3(0, 0.6, 0))
		_put(sb, _box(Vector3(1.3, 0.5, 0.9)), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.4), Vector3(0, 1.35, 0), Basis(Vector3.RIGHT, -0.4))
		for k in 3:
			_put(sb, _sphere(0.09, 6), _glow([Color(1, 0.2, 0.2), Color(0.2, 1, 0.3), Color(1, 0.85, 0.2)][k], 2.5), Vector3(-0.35 + k * 0.35, 1.5, -0.3))
		_small_label(str(e[2]).to_upper(), Vector3(0, 0.75, -0.42), Vector3(0, 0, -1), 18, Color(0.1, 0.1, 0.1), sb)


# ================================================================ craft fair
func _craft_cases() -> void:
	var g := _group("CraftCases", gf)
	var spots := [[Vector3(-121, 0, -48.5), "", ""], [Vector3(-118, 0, -41.5), "", ""], [Vector3(-82, 0, -48.5), "ribbon", ""], [Vector3(-80, 0, -41.5), "", ""],
		[Vector3(-40, 0, -49), "", "sparks"], [Vector3(-38, 0, -42), "", ""], [Vector3(-90, 0, -51.5), "", "sparks"], [Vector3(-48, 0, -51.5), "health", ""]]
	var i := 0
	for e in spots:
		i += 1
		var sb := _tp("CraftCase%d" % i, "craft_case", e[0], Vector3(1.8, 1.5, 1.1), 1.1, g, {"hp": 15.0, "ram_damage": 3.0, "drop": "" if str(e[1]) != "" else "random", "drop_chance": 0.6, "effect": e[2], "debris": 8, "debris_color": Color(0.75, 0.88, 0.95), "debris_size": 0.3}, 0.0, "glass")
		sb.add_to_group("tour_craft_case", true)
		sb.set_meta("contents", e[1])
		_put(sb, _box(Vector3(1.8, 0.8, 1.1)), wood, Vector3(0, 0.4, 0))
		_put(sb, _box(Vector3(1.7, 0.65, 1.0)), m_glass, Vector3(0, 1.13, 0))
		for k in 3:
			var c := Color.from_hsv(float(i * 3 + k) * 0.13, 0.6, 0.85)
			_put(sb, _cyl(0.15, 0.35, 0.1, 8), _mat(c, 0.5), Vector3(-0.55 + k * 0.55, 0.98, 0))
		_put(sb, _box(Vector3(0.5, 0.06, 0.4)), _mat(Color(0.95, 0.95, 0.9), 0.7), Vector3(0.6, 0.83, 0.25))


# ================================================================ the Grand Finale
## The three electrical control boxes (a breakable cover each, the switch
## behind it), the fireworks control station (its switch: a breakable the
## script makes breakable once the three are on), the six marked launch
## points (painted circles, a mortar rack), the spots burning debris comes
## down on.
func _fireworks() -> void:
	var g := _group("Fireworks", gf)
	var boxes := [[Vector3(-92, 0, 77), PI, "BANDSHELL"], [Vector3(-122.5, 0, -21.3), PI, "FOOD COURT"], [Vector3(-4, 0, -20.8), PI, "FERRIS WHEEL"]]
	var i := 0
	for e in boxes:
		i += 1
		var at: Vector3 = e[0]
		var b := Basis(Vector3.UP, e[1])
		var bg := _group("ControlBox%d" % i, g)
		bg.transform = Transform3D(b, at)
		bg.add_to_group("tour_fw_box", true)
		_col_box("Cabinet", Vector3(1.4, 2.0, 0.7), _at(Vector3(0, 1.0, 0.15)), bg, "metal")
		_own(_mi("CabinetMesh", _box(Vector3(1.4, 2.0, 0.7)), _mat(Color(0.5, 0.52, 0.55), 0.5, 0.6), _at(Vector3(0, 1.0, 0.15))), bg)
		_own(_mi("Bolt", _box(Vector3(0.6, 0.6, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), _at(Vector3(0, 1.55, -0.21))), bg)
		var sw := Node3D.new()
		sw.name = "Switch"
		sw.position = Vector3(0, 1.0, -0.22)
		sw.add_child(_mi("Lever", _box(Vector3(0.12, 0.55, 0.12)), red, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, 0.1, -0.1))))
		sw.add_child(_mi("Lamp", _sphere(0.12, 8), _mat(Color(1, 0.2, 0.15), 0.5, 0.0, 2.0), _at(Vector3(0.4, 0.4, -0.05))))
		_own(sw, bg)
		var cv := _tp("Cover", "fw_cover", Vector3(0, 0.3, -0.32), Vector3(1.5, 1.6, 0.2), 0.9, bg, {"hp": 30.0, "debris": 6, "debris_color": Color(0.55, 0.57, 0.6), "debris_size": 0.35}, 0.0, "metal")
		cv.add_to_group("tour_fw_cover", true)
		cv.set_meta("box", i)
		_put(cv, _box(Vector3(1.5, 1.6, 0.2)), _mat(Color(0.4, 0.42, 0.45), 0.5, 0.6), Vector3(0, 0.8, 0))
		_put(cv, _box(Vector3(1.3, 0.25, 0.22)), yellow, Vector3(0, 1.3, 0))
		_small_label("DANGER", Vector3(0, 1.3, -0.12), Vector3(0, 0, -1), 18, Color(0.1, 0.1, 0.1), cv)
		_small_label("ELECTRICAL\n" + str(e[2]), Vector3(0, 0.7, -0.12), Vector3(0, 0, -1), 14, Color(1, 1, 1), cv)
	# The station: a desk with a mortar rack behind, the activation switch
	# (sealed till the three boxes are on).
	var st := _group("FireworksStation", g)
	st.position = FW_STATION
	_col_box("Desk", Vector3(3.0, 1.2, 1.6), _at(Vector3(0, 0.6, 0.3)), st, "metal")
	_own(_mi("DeskMesh", _box(Vector3(3.0, 1.2, 1.6)), _mat(Color(0.25, 0.25, 0.3), 0.5, 0.5), _at(Vector3(0, 0.6, 0.3))), st)
	_own(_mi("Console", _box(Vector3(2.8, 0.5, 0.9)), _mat(Color(0.12, 0.12, 0.14), 0.4, 0.5), Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 1.4, 0.4))), st)
	for k in 8:
		_own(_mi("Key", _sphere(0.08, 6), _glow([Color(1, 0.3, 0.3), Color(0.3, 1, 0.4), Color(1, 0.9, 0.3), Color(0.4, 0.6, 1)][k % 4], 2.4), _at(Vector3(-1.1 + k * 0.32, 1.62, 0.2))), st)
	_col_box("Rack", Vector3(3.2, 1.6, 1.6), _at(Vector3(0, 0.8, 2.4)), st, "metal")
	for x in 4:
		for z in 2:
			_own(_mi("Tube", _cyl(0.22, 1.8, -1.0, 8), _mat(Color(0.75, 0.15, 0.15), 0.6), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(-1.2 + x * 0.8, 1.2, 2.0 + z * 0.8))), st)
	_small_label("FIREWORKS CONTROL", Vector3(0, 2.2, -0.55), Vector3(0, 0, -1), 26, Color(1, 0.85, 0.3), st)
	var sw2 := _tp("ActivationSwitch", "fw_switch", Vector3(0, 1.2, -0.2), Vector3(0.8, 0.9, 0.5), 0.9, st, {"hp": 1.0e9, "debris": 6, "debris_color": Color(0.9, 0.2, 0.15), "debris_size": 0.3}, 0.0, "metal")
	sw2.add_to_group("tour_fw_switch", true)
	_put(sw2, _box(Vector3(0.8, 0.5, 0.5)), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.5), Vector3(0, 0.25, 0))
	_put(sw2, _cyl(0.25, 0.3, -1.0, 12), _mat(Color(0.9, 0.12, 0.1), 0.4, 0.0, 1.2), Vector3(0, 0.65, 0))
	var lid := _mi("Lid", _box(Vector3(0.9, 0.95, 0.6)), _mat(Color(0.55, 0.57, 0.6, 0.85), 0.3, 0.6), _at(Vector3(0, 0.47, 0)))
	lid.add_to_group("tour_fw_lid", true)
	sw2.add_child(lid)
	_light("StationLight", FW_STATION + Vector3(0, 3.0, -1.0), Color(1.0, 0.7, 0.4), 1.2, 8.0, g)
	# The launch points.
	var ring_m := _mat(Color(0.9, 0.15, 0.1, 0.55), 0.6, 0.0, 0.4)
	i = 0
	for p: Vector3 in LAUNCH:
		i += 1
		var m := Marker3D.new()
		m.name = "LaunchPoint%d" % i
		m.position = p
		m.set_meta("radius", 7.0)
		m.add_to_group("tour_launch", true)
		_own(m, g)
		var ring := TorusMesh.new()
		ring.inner_radius = 6.6
		ring.outer_radius = 7.0
		ring.rings = 32
		var rm := _mi("Ring", ring, ring_m, Transform3D(Basis.from_scale(Vector3(1, 0.05, 1)), Vector3(0, 0.03, 0)))
		m.add_child(rm)
		for k in 8:
			var a := TAU * k / 8.0
			m.add_child(_mi("Stripe", _box(Vector3(1.2, 0.02, 0.35)), _mat(Color(1.0, 0.85, 0.1, 0.7), 0.6), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 6.8, 0.04, sin(a) * 6.8))))
		for k in 3:
			m.add_child(_mi("Mortar", _cyl(0.25, 1.0, -1.0, 8), _mat(Color(0.2, 0.2, 0.22), 0.6, 0.4), Transform3D(Basis(Vector3.FORWARD, 0.2 * (k - 1)), Vector3((k - 1) * 0.6, 0.5, 0))))
	for p: Vector3 in FIRE_SPOTS:
		var m := Marker3D.new()
		m.name = "FireSpot"
		m.position = p
		m.add_to_group("tour_fire_spot", true)
		_own(m, g)


# ================================================================ popcorn
## The giant popcorn machine in the west food court, marked S.V.: three
## electrical connections (breakables) and its control switch (made
## breakable once they're down).
func _popcorn() -> void:
	var g := _group("PopcornMachine", gf)
	g.position = POPCORN
	_col_box("Machine", Vector3(3.4, 5.6, 3.4), _at(Vector3(0, 2.8, 0)), g, "metal")
	var red2 := _mat(Color(0.8, 0.1, 0.1), 0.4, 0.3)
	_own(_mi("Base", _box(Vector3(3.4, 2.0, 3.4)), red2, _at(Vector3(0, 1.0, 0))), g)
	_own(_mi("Glass", _box(Vector3(3.2, 3.0, 3.2)), _mat(Color(0.95, 0.95, 0.85, 0.35), 0.05, 0.2), _at(Vector3(0, 3.5, 0))), g)
	_own(_mi("Corn", _box(Vector3(3.0, 1.6, 3.0)), _mat(Color(1.0, 0.95, 0.7), 0.9, 0.0, 0.2), _at(Vector3(0, 2.8, 0))), g)
	_own(_mi("Roof", _cyl(0.4, 0.9, 2.5, 4), red2, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, 5.45, 0))), g)
	_own(_mi("Kettle", _cyl(0.7, 0.8, 0.9, 12), _mat(Color(0.75, 0.75, 0.78), 0.3, 0.8), _at(Vector3(0, 4.4, 0))), g)
	for x: float in [-1.65, 1.65]:
		for z: float in [-1.65, 1.65]:
			_own(_mi("Frame", _box(Vector3(0.15, 3.0, 0.15)), _mat(Color(0.95, 0.75, 0.2), 0.3, 0.8), _at(Vector3(x, 3.5, z))), g)
	var l := _small_label("POPCORN", Vector3(0, 1.35, -1.72), Vector3(0, 0, -1), 32, Color(1.0, 0.9, 0.4), g)
	l.outline_size = 10
	_small_label("S.V.", Vector3(-0.7, 0.5, -1.72), Vector3(0, 0, -1), 30, Color(0.75, 0.45, 1.0), g)
	_small_label("S.V.", Vector3(1.72, 1.3, 0), Vector3(1, 0, 0), 30, Color(0.75, 0.45, 1.0), g)
	_light("PopcornGlow", Vector3(0, 6.0, -2.0), Color(1.0, 0.85, 0.5), 1.4, 9.0, g)
	# The connections: junction boxes on cables, west, east and behind.
	var i := 0
	for p: Vector3 in [Vector3(-3.8, 0, 1.2), Vector3(3.8, 0, 1.2), Vector3(0, 0, 3.8)]:
		i += 1
		var sb := _tp("Connection%d" % i, "popcorn_link", p, Vector3(1.0, 1.6, 0.8), 0.8, g, {"hp": 25.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.5, 0.52, 0.55), "debris_size": 0.35}, 0.0, "metal")
		sb.add_to_group("tour_popcorn_link", true)
		_put(sb, _box(Vector3(1.0, 1.6, 0.8)), _mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), Vector3(0, 0.8, 0))
		_put(sb, _box(Vector3(0.5, 0.5, 0.04)), _mat(Color(1.0, 0.85, 0.1), 0.5, 0.0, 0.6), Vector3(0, 1.1, -0.42))
	# (The arena's parts are already flushed: the cables as plain meshes.)
	for p: Vector3 in [Vector3(-3.8, 0, 1.2), Vector3(3.8, 0, 1.2), Vector3(0, 0, 3.8)]:
		var a := p + Vector3.UP * 0.2
		var b := Vector3(signf(p.x) * 1.7, 0.2, 1.7 if p.x == 0.0 else 0.6)
		var d := b - a
		_own(_mi("Cable", _cyl(0.08, d.length(), -1.0, 4), black, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5)), g)
	var sw := _tp("ControlSwitch", "popcorn_switch", Vector3(1.1, 0.1, -1.85), Vector3(0.7, 0.7, 0.3), 0.7, g, {"hp": 1.0e9, "debris": 5, "debris_color": Color(0.9, 0.85, 0.2), "debris_size": 0.25}, 0.0, "metal")
	sw.add_to_group("tour_popcorn_switch", true)
	_put(sw, _box(Vector3(0.7, 0.7, 0.3)), _mat(Color(0.25, 0.25, 0.27), 0.5, 0.5), Vector3(0, 0.35, 0))
	_put(sw, _box(Vector3(0.12, 0.45, 0.12)), _mat(Color(0.9, 0.85, 0.2), 0.4, 0.0, 0.8), Vector3(0, 0.6, -0.15), Basis(Vector3.RIGHT, -0.5))
	var lamp := _mi("Lamp", _sphere(0.1, 6), _mat(Color(1, 0.2, 0.15), 0.5, 0.0, 2.0), _at(Vector3(0.25, 0.6, -0.16)))
	lamp.add_to_group("tour_popcorn_lamp", true)
	sw.add_child(lamp)


# ================================================================ golden flowers
## Five tall golden flowers round the buried irrigation vault, each with a
## coloured pot band (the gardening sign says the order); the vault comes
## up out of the ground when they're done right.
func _golden_flowers() -> void:
	var g := _group("GoldenFlowers", gf)
	var cols := [Color(0.9, 0.15, 0.15), Color(0.95, 0.95, 0.95), Color(0.2, 0.4, 0.95), Color(0.6, 0.25, 0.85), Color(1.0, 0.55, 0.1)]
	# Their places round the vault (not in the order: the sign's needed).
	var slot := [2, 4, 0, 3, 1]
	var stem := _mat(Color(0.25, 0.55, 0.18), 0.7)
	var petal := _mat(Color(1.0, 0.82, 0.1), 0.4, 0.3, 0.9)
	for k in 5:
		var a: float = -PI * 0.5 + TAU * float(slot[k]) / 5.0
		var p := Vector3(FLOWERS_C.x + cos(a) * FLOWERS_R, 0, FLOWERS_C.y + sin(a) * FLOWERS_R)
		var sb := _tp("GoldenFlower%d" % (k + 1), "golden_flower", p, Vector3(1.2, 6.0, 1.2), 1.2, g, {"hp": 10.0, "effect": "keep", "debris": 10, "debris_color": Color(1.0, 0.85, 0.2), "debris_size": 0.4}, 0.0, "grass")
		sb.add_to_group("tour_golden_flower", true)
		sb.set_meta("order", k + 1)
		_put(sb, _cyl(0.7, 0.9, 0.9, 12), _mat(Color(0.6, 0.35, 0.2), 0.8), Vector3(0, 0.45, 0))
		_put(sb, _cyl(0.93, 0.25, -1.0, 12), _mat(cols[k], 0.5, 0.0, 0.3), Vector3(0, 0.75, 0))
		_put(sb, _cyl(0.12, 5.2, 0.1, 6), stem, Vector3(0, 3.4, 0))
		_put(sb, _box(Vector3(0.12, 1.6, 0.5)), stem, Vector3(0.3, 2.2, 0), Basis(Vector3.BACK, -0.5))
		var bloom := Node3D.new()
		bloom.name = "Bloom"
		bloom.position = Vector3(0, 6.0, 0)
		sb.add_child(bloom)
		for j in 6:
			var pa := TAU * j / 6.0
			_put(bloom, _box(Vector3(0.9, 0.08, 0.55)), petal, Vector3(cos(pa) * 0.7, 0, sin(pa) * 0.7), Basis(Vector3.UP, -pa) * Basis(Vector3.BACK, 0.25))
		_put(bloom, _cyl(0.4, 0.7, 0.3, 10), m_gold, Vector3(0, 0.25, 0))
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.85, 0.3)
		gl.light_energy = 1.2
		gl.omni_range = 5.0
		bloom.add_child(gl)
	# The vault: under the field till it comes up (its open side west).
	var v := _group("IrrigationVault", g)
	v.position = Vector3(FLOWERS_C.x, -3.4, FLOWERS_C.y)
	v.add_to_group("tour_irrigation", true)
	v.visible = false
	var conc := _tex_mat(Color(0.6, 0.6, 0.58), "stone", 0.2)
	_solid_box("VaultBack", Vector3(0.4, 3.0, 5.0), _at(Vector3(2.3, 1.5, 0)), conc, v, "concrete")
	for s: float in [-1.0, 1.0]:
		_solid_box("VaultSide", Vector3(5.0, 3.0, 0.4), _at(Vector3(0, 1.5, s * 2.3)), conc, v, "concrete")
	_solid_box("VaultRoof", Vector3(5.2, 0.4, 5.2), _at(Vector3(0, 3.2, 0)), conc, v, "concrete")
	_own(_mi("Pipe", _cyl(0.3, 4.4, -1.0, 8), _mat(Color(0.3, 0.45, 0.6), 0.5, 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.8, 2.4, 0))), v)
	_own(_mi("Wheel", _cyl(0.5, 0.1, -1.0, 10), red, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(1.6, 1.6, 0))), v)
	_light("VaultLight", Vector3(0, 2.6, 0), Color(1.0, 0.95, 0.5), 1.6, 6.0, v)
	_label("IRRIGATION ACCESS", Vector3(-2.6, 3.7, 0), Vector3(-1, 0, 0), 24, Color(1.0, 0.85, 0.2), v)


# ================================================================ Best in Show
## The locked Best in Show display booth (the parking's south-east
## corner): a shutter that goes up when you bring the three ribbons; Myra
## Rackham's Bloom & Doom on show inside.
func _show_booth() -> void:
	var g := _group("BestInShow", gf)
	g.position = SHOW
	var wall := _mat(Color(0.25, 0.15, 0.35), 0.7)
	_col_box("Walls", Vector3(8.0, 4.2, 0.4), _at(Vector3(0, 2.1, 2.8)), g, "wood")
	_own(_mi("BackWall", _box(Vector3(8.0, 4.2, 0.4)), wall, _at(Vector3(0, 2.1, 2.8))), g)
	for s: float in [-1.0, 1.0]:
		_col_box("Side", Vector3(0.4, 4.2, 6.0), _at(Vector3(s * 3.8, 2.1, 0)), g, "wood")
		_own(_mi("SideWall", _box(Vector3(0.4, 4.2, 6.0)), wall, _at(Vector3(s * 3.8, 2.1, 0))), g)
	_own(_mi("Roof", _box(Vector3(8.6, 0.4, 6.6)), _mat(Color(0.95, 0.75, 0.2), 0.4, 0.6), _at(Vector3(0, 4.4, 0))), g)
	_own(_mi("Rosette", _cyl(1.2, 0.1, -1.0, 16), _mat(Color(0.2, 0.35, 0.85), 0.5, 0.0, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 5.6, -3.0))), g)
	_own(_mi("Tails", _box(Vector3(0.5, 1.4, 0.05)), _mat(Color(0.2, 0.35, 0.85), 0.5), _at(Vector3(0, 4.6, -3.05))), g)
	var sh := _solid_box("Shutter", Vector3(7.2, 4.0, 0.25), _at(Vector3(0, 2.0, -2.9)), _mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), g, "metal")
	sh.add_to_group("tour_show_shutter", true)
	_put(sh, _box(Vector3(1.0, 1.0, 0.08)), _mat(Color(0.95, 0.2, 0.15), 0.5, 0.0, 0.6), Vector3(0, 0.0, -0.15))
	_small_label("LOCKED", Vector3(0, -0.7, -0.15), Vector3(0, 0, -1), 30, Color(1, 1, 1), sh)
	_small_label("BEST IN SHOW", Vector3(0, 4.9, -3.35), Vector3(0, 0, -1), 60, Color(1.0, 0.85, 0.3), g)
	_small_label("BRING ALL THREE RIBBONS", Vector3(0, 3.4, -3.1), Vector3(0, 0, -1), 22, Color(1.0, 0.9, 0.7), g)
	_own(_mi("Bay", _box(Vector3(7.0, 0.02, 4.0)), _mat(Color(0.3, 0.45, 1.0, 0.4), 0.6, 0.0, 0.3), _at(Vector3(0, 0.02, -5.2))), g)
	# The prize (shown when it opens): a decorated racing buggy on a plinth.
	var prize := _group("Prize", g)
	prize.visible = false
	prize.add_to_group("tour_show_prize", true)
	_own(_mi("Plinth", _cyl(2.0, 0.5, -1.0, 20), _mat(Color(0.95, 0.93, 0.88), 0.4), _at(Vector3(0, 0.25, 0.4))), prize)
	var body := _mat(Color(1.0, 0.82, 0.15), 0.3, 0.4)
	_own(_mi("Body", _box(Vector3(1.2, 0.35, 2.2)), body, _at(Vector3(0, 0.95, 0.4))), prize)
	_own(_mi("Nose", _box(Vector3(0.9, 0.25, 0.7)), _mat(Color(0.35, 0.75, 0.3), 0.4), _at(Vector3(0, 0.9, -0.85))), prize)
	_own(_mi("Wing", _box(Vector3(1.5, 0.08, 0.5)), _mat(Color(0.35, 0.75, 0.3), 0.4), _at(Vector3(0, 1.45, 1.4))), prize)
	_own(_mi("Tank", _cyl(0.18, 0.7, -1.0, 8), _mat(Color(0.8, 0.2, 0.15), 0.4, 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.45, 1.2, 0.9))), prize)
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.4, 1.2]:
			_own(_mi("Tyre", _cyl(0.3, 0.25, -1.0, 12), black, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, 0.8, z))), prize)
	for k in 6:
		var a := TAU * k / 6.0
		_own(_mi("Petal", _box(Vector3(0.35, 0.05, 0.2)), _mat(Color(1.0, 0.95, 0.4), 0.5, 0.0, 0.5), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.3, 1.15, 0.4 + sin(a) * 0.3))), prize)
	_label("BLOOM & DOOM", Vector3(0, 3.0, 0.4), Vector3(0, 0, -1), 50, Color(1.0, 0.85, 0.3), prize)
	_light("ShowLight", Vector3(0, 3.6, -0.5), Color(1.0, 0.92, 0.75), 1.6, 9.0, g)


# ================================================================ the train
## The miniature train: a loop round the hay pyramid (rails, no collision),
## three cars (AnimatableBody3D: the script runs them; they knock cars
## aside), the station deck south of it on posts (a ribbon under it).
func _train() -> void:
	var g := _group("MiniTrain", gf)
	var rail := _mat(Color(0.55, 0.55, 0.58), 0.4, 0.8)
	var tie := _mat(Color(0.35, 0.25, 0.18), 0.9)
	var n := 72
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for off: float in [-0.6, 0.6]:
			var p0 := _ell(a0, off)
			var p1 := _ell(a1, off)
			var d := p1 - p0
			_own(_mi("Rail", _box(Vector3(0.12, 0.1, d.length() + 0.05)), rail, Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (p0 + p1) * 0.5 + Vector3.UP * 0.12)), g)
		var pm := _ell(a0, 0.0)
		var tn := (_ell(a1, 0.0) - pm).normalized()
		_own(_mi("Tie", _box(Vector3(1.8, 0.06, 0.3)), tie, Transform3D(Basis.looking_at(tn, Vector3.UP), pm + Vector3.UP * 0.04)), g)
	var cols := [Color(0.15, 0.35, 0.2), Color(0.85, 0.15, 0.2), Color(0.2, 0.4, 0.85)]
	for k in 3:
		var car := AnimatableBody3D.new()
		car.name = "TrainCar%d" % k
		car.sync_to_physics = true
		car.set_meta("surface", "metal")
		car.add_to_group("tour_train_car", true)
		car.set_meta("index", k)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.0, 1.7, 3.4)
		cs.shape = bs
		cs.position = Vector3(0, 1.05, 0)
		car.add_child(cs)
		var body := _mat(cols[k], 0.5, 0.3)
		car.add_child(_mi("Chassis", _box(Vector3(1.9, 0.4, 3.4)), black, _at(Vector3(0, 0.45, 0))))
		if k == 0:
			car.add_child(_mi("Boiler", _cyl(0.75, 2.2, -1.0, 12), body, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.3, -0.5))))
			car.add_child(_mi("Cab", _box(Vector3(1.9, 1.5, 1.2)), body, _at(Vector3(0, 1.4, 1.1))))
			car.add_child(_mi("Stack", _cyl(0.25, 0.8, 0.35, 8), black, _at(Vector3(0, 2.3, -1.2))))
			car.add_child(_mi("Lamp", _sphere(0.2, 8), _glow(Color(1.0, 0.9, 0.6), 3.0), _at(Vector3(0, 1.4, -1.75))))
		else:
			car.add_child(_mi("Tub", _box(Vector3(1.9, 0.9, 3.0)), body, _at(Vector3(0, 1.1, 0))))
			car.add_child(_mi("Seat", _box(Vector3(1.6, 0.2, 0.5)), white, _at(Vector3(0, 1.6, 0.3))))
		for x: float in [-0.95, 0.95]:
			for z: float in [-1.1, 1.1]:
				car.add_child(_mi("Wheel", _cyl(0.32, 0.15, -1.0, 10), _mat(Color(0.75, 0.15, 0.1), 0.5, 0.5), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, 0.32, z))))
		var p := _ell(-PI * 0.5 - k * 0.24, 0.0)
		car.position = p
		_own(car, g)
	# The station: a deck on posts (you can drive under), a sign, a ramp
	# of steps (looks).
	var s := STATION
	var y := STATION_Y
	_solid_box("StationDeck", Vector3(s.size.x, 0.3, s.size.y), _at(Vector3(s.get_center().x, y + 0.15, s.get_center().y)), planks, g, "wood")
	for x: float in [s.position.x + 0.2, s.end.x - 0.2]:
		for z: float in [s.position.y + 0.2, s.end.y - 0.2]:
			_solid_box("StationPost", Vector3(0.3, y, 0.3), _at(Vector3(x, y * 0.5, z)), wood, g, "wood")
	for x: float in [s.position.x + 0.2, s.end.x - 0.2]:
		_own(_mi("StationRoofPost", _cyl(0.1, 2.6, -1.0, 6), steel, _at(Vector3(x, y + 1.6, s.end.y - 0.3))), g)
	_own(_mi("StationRoof", _box(Vector3(s.size.x + 0.6, 0.2, s.size.y + 0.8)), _mat(Color(0.85, 0.2, 0.2), 0.7), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(s.get_center().x, y + 3.0, s.get_center().y))), g)
	_small_label("MINI EXPRESS", Vector3(s.get_center().x, y + 3.4, s.position.y - 0.4), Vector3(0, 0, -1), 50, Color(1.0, 0.9, 0.5), g)
	_own(_mi("StationShadow", _box(Vector3(s.size.x, 0.02, s.size.y)), _mat(Color(0.05, 0.05, 0.06, 0.5), 0.9), _at(Vector3(s.get_center().x, 0.02, s.get_center().y))), g)


func _ell(a: float, off: float) -> Vector3:
	var p := Vector2(TRAIN_C.x + cos(a) * TRAIN_R.x, TRAIN_C.y + sin(a) * TRAIN_R.y)
	var nrm := Vector2(cos(a) / TRAIN_R.x, sin(a) / TRAIN_R.y).normalized()
	p += nrm * off
	return Vector3(p.x, 0, p.y)


# ================================================================ the finds
func _items() -> void:
	var g := _group("TourItems", gf)
	_t_item("Plate7", "plate", 7, Vector3(MAINT.get_center().x, MAINT_Y, -36.0), g)
	_d_item("Missiles", "missiles", 1, Vector3(MAINT.get_center().x, MAINT_Y, -38.6), g)
	_t_item("TunnelHealth", "full_health", 1, Vector3(TUN.get_center().x, 0, -29.0), g, true)
	_t_item("CaseHealth", "full_health", 2, Vector3(-48, 0, -51.5), g, true)
	_d_item("Ribbon1", "ribbon", 1, Vector3(-112, 0, 78), g)
	_d_item("Ribbon2", "ribbon", 2, Vector3(-82, 0, -48.5), g, true)
	_d_item("Ribbon3", "ribbon", 3, Vector3(STATION.get_center().x, 0, STATION.get_center().y), g)
	_d_item("Pollen", "pollen", 1, Vector3(FLOWERS_C.x - 0.4, 0, FLOWERS_C.y), g, true)
	_d_item("Kernel", "kernel", 1, POPCORN + Vector3(0, 0, -3.2), g, true)


func _t_item(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


func _d_item(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/daffodil_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)


# ================================================================ AI routes
## Opened when the wheel's down: through the wreck and into the tunnel.
func _tour_navs() -> void:
	var g := _root.get_node("Festival/Nav")
	var later := {
		"wGW": [Vector3(-16, 0, -6), ["cN", "cHW", "wIn"]],
		"wIn": [Vector3(WRECK_C.x, 0, WRECK_C.z), ["wGW", "cTW", "wTun"]],
		"wTun": [Vector3(TUN.get_center().x, 0, -18.5), ["wIn", "tun"]],
		"tun": [Vector3(TUN.get_center().x, 0, -26.0), ["wTun"]],
	}
	for id in later:
		var m := Marker3D.new()
		m.name = "Nav_" + id
		m.position = later[id][0]
		m.set_meta("id", id)
		m.set_meta("links", PackedStringArray(later[id][1]))
		m.set_meta("tour_set", "wheel")
		m.set_meta("no_spawn", true)
		m.add_to_group("tour_nav_later", true)
		_own(m, g)
