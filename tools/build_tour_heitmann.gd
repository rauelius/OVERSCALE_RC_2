extends "res://tools/build_battle_heitmann.gd"
## Connecticut Tour, Level 8: Lord Hightmein Museum, "Hong Kong Krunch"
## (Rauel's CT Tour doc, Level 8 "Height of Power"). The Battlesville arena
## (build_battle_heitmann.gd: everything there is here too) plus:
##   the doc's eight zones, on the arena's house: the Colonial Parlor (the
##     east parlor, the giant grandfather clock, the passage behind its west
##     wall), the Grand Staircase (the foyer's double stair), the "attic"
##     (the burned upper floor: trunks, breakable floorboards, the four
##     weakened beams over the parlor), the Stone Cellar (its east wall is
##     Shen's secret mechanical wall: two explosive hits), and under the
##     house Shen's facility: the tunnel down from the cellar, the Viento
##     Workshop (battery stations, a conveyor into a press, the six display
##     pedestals, the empty assembly bay, the collection of rebuilt cars,
##     screens of the earlier battles), the Tower of Power (the ramp up, the
##     upper deck (its north end the landing to the final arena, the rest
##     reached by the central elevator), two suspended walkways, the two
##     tower supports with the core regulators inside, three generators down
##     narrow maintenance vents, the energy chamber), Shen's Control Room
##     (consoles, screens, the throne, four surveillance terminals, the
##     archive with the MERIDEN / GROTON / HARTFORD terminals and the sealed
##     drawer) and the Final Arena (the circular platform round the energy
##     core, electrified walls, a rotating barrier, turrets, the emergency
##     shutdown terminal, Shen's hydraulic platform)
##   the service corridor from the workshop up to the control room, sealed
##     until The Fall of Power (before Shen) opens it
##   120 breakable things in the doc's counts (antique furniture 16,
##     floorboards 14, trunks 12, display cases 10 (6 are the pedestals),
##     battery stations 14, monitors 10, supply crates 12, mechanical
##     barricades 10, control panels 8, suspended platforms 6, surveillance
##     terminals 4, tower supports 2, core regulators 2)
## The level's events and secrets run in scripts/battle/tour/heitmann_tour.gd.
## Run: godot --headless --path . --script res://tools/build_tour_heitmann.gd

const FL := -20.0                          # the facility's floor
const UL := -11.0                          # its upper level (deck, control room, final arena)
const CEIL := -2.0                         # (the ground slab's underside)
const WSHOP := Rect2(16, -24, 34, 32)      # the workshop (x 16..50, z -24..8)
const TOWER := Rect2(50, -24, 34, 32)      # the Tower of Power (x 50..84)
const CROOM := Rect2(50, 8.5, 34, 13.5)    # the control room (x 50..84, z 8.5..22)
const FARENA := Rect2(56, -54, 28, 30)     # the final arena (x 56..84, z -54..-24)
const CORE := Vector3(70, UL, -39)
const ELEV := Rect2(68, -12, 8, 8)         # the central elevator's shaft
const VENTS := [54.0, 60.5, 67.0]          # the maintenance vents (x), under the control room
const SUPPORTS := [Vector3(64, FL, -14.5), Vector3(64, FL, 0.5)]
const SHEN_PAD := Vector3(78, UL, -49)
const SHUTDOWN := Vector3(63, UL, -50)
const BAY := Vector3(19.5, FL, 3.0)
## The weakened section of the upper floor over the parlor (it hinges down
## at its north edge into a ramp), and the breakable floorboards.
const ATTIC := Rect2(28.5, 8.4, 6, 22)
const BOARDS := [Vector3(-26, UP, -10), Vector3(-37, UP, -9), Vector3(-44, UP, 9), Vector3(-30, UP, 10), Vector3(-20, UP, 24), Vector3(-31, UP, 28), Vector3(-22, UP, 2),
	Vector3(25, UP, -10), Vector3(40, UP, -10), Vector3(24, UP, 3), Vector3(40, UP, 5), Vector3(24, UP, 20), Vector3(45, UP, 16), Vector3(42, UP, 30)]
const BOARD_S := 4.0
const BEAMS := [Vector3(27.6, UP, 9.6), Vector3(35.4, UP, 9.6), Vector3(27.6, UP, 28.0), Vector3(35.4, UP, 28.0)]
const CLOCK_Z := 14.0

var fac_floor: Material
var fac_wall: Material
var steel: StandardMaterial3D
var dark: StandardMaterial3D
var neon: StandardMaterial3D
var stripe: StandardMaterial3D
var screen_m: StandardMaterial3D
var case_glass: StandardMaterial3D
var _n := {}


func _configure() -> void:
	super._configure()
	OUT = "res://scenes/battle/tour/heitmann.tscn"
	TRACK_ID = "tour_heitmann"


func _features() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/battle/tour"))
	super._features()
	# (Shen's facility is down to y -20: the arena's kill height goes below it.)
	var mgr := _root.get_node("BattleManager")
	mgr.set("kill_height", -45.0)
	var lv := Node.new()
	lv.name = "HeitmannTour"
	lv.set_script(load("res://scripts/battle/tour/heitmann_tour.gd"))
	lv.add_to_group("tour_level", true)
	_own(lv, _root)
	# (The breakables get their meshes after they're owned: own those too.)
	for n in _root.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = _root
	var count := {}
	for n in _root.find_children("*", "StaticBody3D", true, false):
		if n.get_script() == load("res://scripts/battle/tour/tour_prop.gd"):
			var k := str(n.get("kind"))
			count[k] = int(count.get(k, 0)) + 1
	print("heitmann tour breakables: %s" % count)


func _materials() -> void:
	super._materials()
	fac_floor = CP.blocks(Color(0.3, 0.31, 0.34), Color(0.26, 0.27, 0.3), Color(0.12, 0.12, 0.14), Vector2(3.0, 3.0), 0.04)
	fac_wall = CP.blocks(Color(0.21, 0.21, 0.25), Color(0.18, 0.18, 0.22), Color(0.1, 0.1, 0.12), Vector2(4.0, 2.0), 0.05)
	steel = _mat(Color(0.42, 0.44, 0.48), 0.45, 0.7)
	dark = _mat(Color(0.08, 0.08, 0.1), 0.5, 0.4)
	neon = _mat(Color(0.72, 0.32, 1.0), 0.4, 0.0, 2.6)
	stripe = _mat(Color(0.95, 0.75, 0.1), 0.6)
	screen_m = _mat(Color(0.25, 0.12, 0.42), 0.3, 0.0, 1.4)
	case_glass = _mat(Color(0.7, 0.85, 1.0, 0.3), 0.05, 0.2)


func _nn(base: String) -> String:
	_n[base] = int(_n.get(base, 0)) + 1
	return "%s%d" % [base, _n[base]]


# ================================================================ breakables
## A TourProp: a box collider `size` standing on `at` (its meshes are added
## by the caller as children).
func _tp(node_name: String, kind: String, at: Vector3, size: Vector3, radius: float, parent: Node, settings := {}, yaw := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/battle/tour/tour_prop.gd"))
	sb.set("kind", kind)
	sb.set("radius", radius)
	for key in settings:
		sb.set(key, settings[key])
	sb.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	sb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	_own(sb, parent)
	return sb


func _m(p: Node, size: Vector3, mat: Material, pos: Vector3, b := Basis.IDENTITY) -> MeshInstance3D:
	var mi := _mi("M", _box(size), mat, Transform3D(b, pos))
	p.add_child(mi)
	return mi


func _mc(p: Node, r: float, h: float, mat: Material, pos: Vector3, b := Basis.IDENTITY) -> MeshInstance3D:
	var mi := _mi("C", _cyl(r, h, -1.0, 14), mat, Transform3D(b, pos))
	p.add_child(mi)
	return mi


func _tag(p: Node, text: String, pos: Vector3, facing: Vector3, size := 28, color := Color.WHITE) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 6
	l.pixel_size = 0.012
	l.modulate = color
	l.double_sided = false
	l.transform = Transform3D(Basis.looking_at(-facing, Vector3.UP), pos)
	p.add_child(l)


## Antique furniture replicas (16): 0 a chair, 1 a settee, 2 a side table,
## 3 a cabinet. They shatter; some had a weapon tucked in them.
func _furniture(at: Vector3, yaw: float, style: int, parent: Node) -> void:
	var sizes := [Vector3(1.4, 2.4, 1.4), Vector3(3.0, 1.6, 1.4), Vector3(1.6, 1.4, 1.6), Vector3(2.0, 3.2, 1.0)]
	var s: Vector3 = sizes[style]
	var p := _tp(_nn("Antique"), "furniture", at, s, 1.3, parent, {"hp": 30.0, "ram_damage": 2.5, "drop": "weapon", "drop_chance": 0.3, "debris": 8, "debris_color": Color(0.36, 0.22, 0.12), "debris_size": 0.5}, yaw)
	p.set_meta("surface", "wood")
	var cush := _mat(Color(0.5, 0.1, 0.12), 0.9)
	match style:
		0:
			_m(p, Vector3(1.3, 0.25, 1.3), wood, Vector3(0, 0.9, 0))
			_m(p, Vector3(1.2, 0.12, 1.2), cush, Vector3(0, 1.08, 0))
			_m(p, Vector3(1.3, 1.5, 0.18), wood, Vector3(0, 1.75, -0.56))
			for x: float in [-0.55, 0.55]:
				for z: float in [-0.55, 0.55]:
					_m(p, Vector3(0.14, 0.8, 0.14), wood, Vector3(x, 0.4, z))
		1:
			_m(p, Vector3(3.0, 0.5, 1.4), wood, Vector3(0, 0.55, 0))
			_m(p, Vector3(2.8, 0.25, 1.2), cush, Vector3(0, 0.92, 0.05))
			_m(p, Vector3(3.0, 0.8, 0.25), cush, Vector3(0, 1.2, -0.58))
			for x: float in [-1.4, 1.4]:
				_m(p, Vector3(0.22, 0.6, 1.3), wood, Vector3(x, 1.0, 0))
		2:
			_m(p, Vector3(1.6, 0.12, 1.6), wood, Vector3(0, 1.3, 0))
			_mc(p, 0.12, 1.2, wood, Vector3(0, 0.65, 0))
			_m(p, Vector3(1.0, 0.1, 1.0), wood, Vector3(0, 0.05, 0))
			_mc(p, 0.25, 0.4, porcelain, Vector3(0, 1.56, 0))
		3:
			_m(p, Vector3(2.0, 3.2, 1.0), wood, Vector3(0, 1.6, 0))
			_m(p, Vector3(1.7, 1.6, 0.05), case_glass, Vector3(0, 2.2, 0.51))
			_m(p, Vector3(2.1, 0.15, 1.1), gold, Vector3(0, 3.22, 0))


func _trunk(at: Vector3, yaw: float, parent: Node) -> void:
	var p := _tp(_nn("Trunk"), "trunk", at, Vector3(2.2, 1.4, 1.4), 1.3, parent, {"hp": 25.0, "ram_damage": 2.0, "drop": "random", "drop_chance": 0.6, "debris": 8, "debris_color": Color(0.4, 0.26, 0.14), "debris_size": 0.45}, yaw)
	p.set_meta("surface", "wood")
	_m(p, Vector3(2.2, 1.1, 1.4), _mat(Color(0.38, 0.24, 0.13), 0.8), Vector3(0, 0.55, 0))
	_m(p, Vector3(2.24, 0.35, 1.44), _mat(Color(0.3, 0.19, 0.1), 0.8), Vector3(0, 1.2, 0))
	for x: float in [-0.75, 0.75]:
		_m(p, Vector3(0.14, 1.42, 1.46), rust, Vector3(x, 0.71, 0))
	_m(p, Vector3(0.3, 0.3, 0.06), gold, Vector3(0, 0.95, 0.72))


func _display_case(at: Vector3, parent: Node) -> void:
	var p := _tp(_nn("DisplayCase"), "display_case", at, Vector3(1.4, 2.6, 1.4), 1.2, parent, {"hp": 15.0, "ram_damage": 3.0, "drop": "weapon", "debris": 12, "debris_color": Color(0.75, 0.88, 0.95), "debris_size": 0.35})
	p.set_meta("surface", "glass")
	_m(p, Vector3(1.4, 1.1, 1.4), wood, Vector3(0, 0.55, 0))
	_m(p, Vector3(1.3, 1.4, 1.3), case_glass, Vector3(0, 1.8, 0))
	_m(p, Vector3(1.44, 0.1, 1.44), gold, Vector3(0, 2.55, 0))
	_mc(p, 0.25, 0.7, porcelain, Vector3(0, 1.5, 0))


func _crate(at: Vector3, yaw: float, parent: Node) -> void:
	var p := _tp(_nn("SupplyCrate"), "crate", at, Vector3(2.2, 2.2, 2.2), 1.4, parent, {"hp": 20.0, "ram_damage": 2.5, "drop": "random", "drop_chance": 0.8, "debris": 8, "debris_color": Color(0.35, 0.38, 0.22), "debris_size": 0.5}, yaw)
	var olive := _mat(Color(0.33, 0.36, 0.2), 0.85)
	_m(p, Vector3(2.2, 2.2, 2.2), olive, Vector3(0, 1.1, 0))
	for y: float in [0.15, 2.05]:
		_m(p, Vector3(2.26, 0.14, 2.26), dark, Vector3(0, y, 0))
	_m(p, Vector3(1.2, 0.5, 0.04), stripe, Vector3(0, 1.3, 1.12))
	_tag(p, "SUPPLY", Vector3(0, 1.3, 1.15), Vector3(0, 0, 1), 26, Color(0.1, 0.1, 0.1))


## A workshop battery station: an overloaded charging cabinet (sparks and
## an electrical blast when it goes).
func _battery_station(at: Vector3, yaw: float, parent: Node) -> void:
	var p := _tp(_nn("BatteryStation"), "battery_station", at, Vector3(1.4, 2.2, 1.0), 1.0, parent, {"hp": 30.0, "effect": "sparks", "debris": 8, "debris_color": Color(0.25, 0.27, 0.3), "debris_size": 0.4}, yaw)
	_m(p, Vector3(1.4, 2.2, 1.0), _mat(Color(0.2, 0.22, 0.25), 0.5, 0.5), Vector3(0, 1.1, 0))
	var cell := _mat(Color(0.35, 1.0, 0.4), 0.4, 0.0, 1.8)
	for k in 3:
		_m(p, Vector3(0.3, 1.2, 0.06), cell, Vector3(-0.4 + k * 0.4, 1.1, 0.51))
	_m(p, Vector3(0.5, 0.5, 0.05), stripe, Vector3(0, 1.95, 0.51))
	_tag(p, "HIGH\nVOLTAGE", Vector3(0, 1.95, 0.55), Vector3(0, 0, 1), 12, Color(0.1, 0.1, 0.1))


## A security monitor on a stand, showing `text` (an earlier battle).
func _monitor(at: Vector3, yaw: float, text: String, parent: Node) -> void:
	var p := _tp(_nn("Monitor"), "monitor", at, Vector3(2.4, 2.3, 0.5), 1.2, parent, {"hp": 15.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.1, 0.1, 0.12), "debris_size": 0.35}, yaw)
	_m(p, Vector3(0.3, 0.9, 0.3), steel, Vector3(0, 0.45, 0))
	_m(p, Vector3(1.0, 0.1, 0.6), steel, Vector3(0, 0.05, 0))
	_m(p, Vector3(2.4, 1.4, 0.3), dark, Vector3(0, 1.6, 0))
	_m(p, Vector3(2.2, 1.2, 0.04), screen_m, Vector3(0, 1.6, 0.16))
	_tag(p, text, Vector3(0, 1.7, 0.2), Vector3(0, 0, 1), 22, Color(0.95, 0.85, 1.0))
	_tag(p, "● REC", Vector3(-0.75, 2.05, 0.2), Vector3(0, 0, 1), 16, Color(1.0, 0.3, 0.3))


func _barricade(at: Vector3, yaw: float, size: Vector3, parent: Node, settings := {}) -> StaticBody3D:
	var st := {"hp": 70.0, "explosive_only": true, "debris": 10, "debris_color": Color(0.45, 0.47, 0.5), "debris_size": 0.6}
	st.merge(settings, true)
	var p := _tp(_nn("Barricade"), "barricade", at, size, maxf(size.x, size.z) * 0.5, parent, st, yaw)
	_m(p, size, steel, Vector3(0, size.y * 0.5, 0))
	var n := maxi(int(size.x / 1.0), 2)
	for k in n:
		_m(p, Vector3(0.45, size.y * 0.9, size.z + 0.04), stripe if k % 2 == 0 else dark, Vector3(-size.x * 0.5 + (k + 0.5) * size.x / n, size.y * 0.5, 0))
	return p


## An electrical control panel: breaking it shuts down `disables` (a turret
## or an electrified wall, by id).
func _panel(at: Vector3, yaw: float, disables: String, parent: Node) -> void:
	var p := _tp(_nn("ControlPanel"), "panel", at, Vector3(1.2, 1.8, 0.6), 1.0, parent, {"hp": 25.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.3, 0.32, 0.35), "debris_size": 0.35}, yaw)
	p.set_meta("disables", disables)
	_m(p, Vector3(1.2, 1.8, 0.6), _mat(Color(0.3, 0.32, 0.36), 0.5, 0.6), Vector3(0, 0.9, 0))
	for k in 6:
		_m(p, Vector3(0.14, 0.14, 0.05), _mat([Color(1, 0.2, 0.2), Color(0.3, 1, 0.3), Color(1, 0.8, 0.2)][k % 3], 0.4, 0.0, 2.0), Vector3(-0.35 + (k % 3) * 0.35, 1.2 + (k / 3) * 0.3, 0.31))
	_m(p, Vector3(0.9, 0.3, 0.05), stripe, Vector3(0, 0.55, 0.31))
	_tag(p, "DEFENSE\nCONTROL", Vector3(0, 0.55, 0.34), Vector3(0, 0, 1), 12, Color(0.1, 0.1, 0.1))


func _surveillance(at: Vector3, yaw: float, parent: Node) -> void:
	var p := _tp(_nn("SurveillanceTerminal"), "surveillance", at, Vector3(1.4, 2.0, 0.8), 1.0, parent, {"hp": 30.0, "effect": "sparks", "debris": 6, "debris_color": Color(0.2, 0.2, 0.24), "debris_size": 0.35}, yaw)
	_m(p, Vector3(1.4, 1.1, 0.8), dark, Vector3(0, 0.55, 0))
	_m(p, Vector3(1.4, 0.9, 0.2), dark, Vector3(0, 1.55, -0.2), Basis(Vector3.RIGHT, -0.3))
	_m(p, Vector3(1.2, 0.7, 0.04), _mat(Color(0.9, 0.15, 0.2), 0.3, 0.0, 1.8), Vector3(0, 1.58, -0.08), Basis(Vector3.RIGHT, -0.3))
	_tag(p, "SURVEILLANCE", Vector3(0, 0.75, 0.42), Vector3(0, 0, 1), 14, Color(0.9, 0.6, 1.0))
	_mc(p, 0.18, 0.1, _mat(Color(1, 0.2, 0.2), 0.3, 0.0, 3.0), Vector3(0, 2.05, -0.1))


func _floorboard(at: Vector3, parent: Node) -> void:
	var p := _tp(_nn("Floorboards"), "floorboard", at + Vector3.DOWN * UT, Vector3(BOARD_S, UT, BOARD_S), 2.0, parent, {"hp": 35.0, "debris": 10, "debris_color": Color(0.32, 0.22, 0.13), "debris_size": 0.6})
	p.set_meta("surface", "wood")
	_m(p, Vector3(BOARD_S, UT, BOARD_S), boards, Vector3(0, UT * 0.5, 0))
	for k in 4:
		_m(p, Vector3(BOARD_S - 0.2, 0.03, 0.06), _mat(Color(0.12, 0.08, 0.05), 0.9), Vector3(0, UT + 0.01, -1.5 + k * 1.0))
	_m(p, Vector3(1.6, 0.03, 0.08), _glow(Color(1.0, 0.45, 0.15), 1.2), Vector3(0.4, UT + 0.015, 0.3), Basis(Vector3.UP, 0.6))


# ================================================================ the parlor (and the clock)
## The arena's parlor with: its ceiling split round the attic section that
## comes down, the sofa and the box prop moved off the hidden passage.
func _parlor(g0: Node) -> void:
	var g := _group("Parlor", g0)
	_finish(Rect2(FX, WZ, HX - FX, HS - WZ), [], 0.0, boards)
	_vis(20.0, 42.0, 0.06, 0.09, 12.0, 29.0, _mat(Color(0.14, 0.2, 0.36), 0.95))
	for r: Rect2 in _rects_minus(Rect2(FX, WZ, HX - FX, HS - WZ), [ATTIC]):
		_vbox("ParlorCeil", r.position.x, r.end.x, UP - UT - 0.08, UP - UT, r.position.y, r.end.y, plaster, g)
	var hc := _vbox("AtticCeil", ATTIC.position.x, ATTIC.end.x, UP - UT - 0.08, UP - UT, ATTIC.position.y, ATTIC.end.y, plaster, g)
	hc.add_to_group("heit_attic_hide", true)
	for zz: Vector2 in [Vector2(WZ + 0.4, 10.2), Vector2(17.8, 18.6)]:
		_blk("Inglenook", 43.5, HX, 0.0, 3.2, zz.x, zz.y, brick, g)
		_vis(43.3, HX, 3.2, 3.5, zz.x - 0.2, zz.y + 0.2, trim_dark)
	_vis(HX - 1.2, HX, 0.0, UP - UT, 10.6, 17.4, brick)
	_vis(HX - 1.8, HX - 1.2, 4.0, 4.4, 10.4, 17.6, trim_dark)
	_vis(HX - 1.3, HX - 1.2, 0.2, 2.6, 12.2, 15.8, _mat(Color(0.03, 0.03, 0.03), 1.0))
	_vis(HX - 1.6, HX - 1.25, 0.15, 0.6, 12.6, 15.4, _glow(Color(1.0, 0.35, 0.08), 2.0))
	for k in 5:
		_vase(Vector3(HX - 1.5, 4.4, 11.0 + k * 1.5), 0.32)
	_vis(HX - 1.25, HX - 1.15, 5.0, 7.6, 11.5, 16.5, _mat(Color(0.5, 0.55, 0.6, 0.6), 0.05, 0.6))
	_blk("Piano", 22.0, 28.0, 0.0, 1.9, 17.0, 21.0, black, g, "wood")
	_bx(Vector3(5.6, 0.08, 3.6), black, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(25.6, 3.2, 19.0)))
	_vis(21.6, 22.0, 1.0, 1.2, 17.4, 20.6, white)
	_blk("SofaA", 34.0, 38.0, 0.0, 1.3, 14.0, 18.0, _mat(Color(0.2, 0.28, 0.5), 0.9), g, "wood")
	# (moved east off the passage behind the west wall)
	_blk("SofaB", 22.5, 26.5, 0.0, 1.3, 26.0, 30.0, _mat(Color(0.2, 0.28, 0.5), 0.9), g, "wood")
	for p: Vector3 in [Vector3(23.5, 0, 11), Vector3(44, 0, 27.5)]:
		_prop("box", p, Vector3(1.8, 1.8, 1.8), Color(0.22, 0.3, 0.52), g, rng.randf() * TAU)
	_blk("PorcelainCase", 36.0, 46.0, 0.0, 5.0, HS - 1.6, HS, wood, g, "wood")
	for k in 4:
		for j in 2:
			_vase(Vector3(37.2 + k * 2.5, 0.4 + j * 2.4, HS - 0.8), 0.7)
	_vis(36.0, 46.0, 0.2, 4.8, HS - 1.65, HS - 1.6, _mat(Color(0.6, 0.7, 0.75, 0.25), 0.05, 0.2))
	_tube("LiveWire", [Vector3(35.5, UP - UT, 23), Vector3(35.9, 5.0, 23.3), Vector3(35.1, 1.4, 22.8), Vector3(34.1, 0.1, 22.0), Vector3(32.9, 0.1, 21.6)], 0.08, black, g)
	_hazard("LiveWire", "damage", Vector3(34.5, 0.8, 22.2), Vector3(1.6, 0.9, 1.6), g, {"dps": 16.0, "pulse_on": 0.8, "pulse_off": 1.6, "fx": "sparks"})
	_vis(32.5, 36.5, UP - UT - 0.1, UP - UT - 0.05, 21.0, 25.0, black)
	_painting(Vector3(20.55, 4.6, 24.0), Vector3(1, 0, 0), Vector2(3.2, 4.0))
	_lanterns(Vector3(21, 7.4, 25.0), Vector3(HX - 2, 7.4, 12.0), 1.0, 2.6)
	_scorch(Vector3(30.0, 7.0, HS - 0.06), Vector3(0, 0, -1), 10.0, 2.2)
	for k in 5:
		_bx(Vector3(rng.randf_range(1.0, 2.2), 0.14, 0.35), charred, _at(Vector3(40.0 + rng.randf_range(-2.5, 2.5), 0.1, 24.0 + rng.randf_range(-2.5, 2.0)), rng.randf() * TAU))
	_clock_passage(g0)


## Time Is Running Out: the giant grandfather clock in the parlor's false
## west wall; the passage behind the wall (x 16.4..19.5) runs south to
## Shen's emergency supply cache.
func _clock_passage(g0: Node) -> void:
	var g := _group("ClockPassage", g0)
	_wall("FalseWall", false, 19.8, WZ + 0.4, HS, 0.0, UP - UT, 0.6, [[CLOCK_Z - 1.3, CLOCK_Z + 1.3, 0.0, 6.5]], paper_blue, paper_blue, g, 2.4, 2.4)
	_finish(Rect2(16.4, WZ + 0.4, 3.1, HS - WZ - 0.4), [], 0.07, charred, 0.02)
	var web := _mat(Color(0.85, 0.85, 0.8, 0.25), 0.9)
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 5:
		_bx(Vector3(2.0, 1.4, 0.02), web, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.6), Vector3(17.9, 6.6, 11.0 + k * 4.0)))
	for z: float in [18.0, 26.0]:
		_ball(0.12, _glow(Color(1.0, 0.75, 0.35), 5.0), _at(Vector3(16.6, 3.6, z)), 5)
		_vis(16.4, 16.8, 3.1, 3.3, z - 0.3, z + 0.3, gold)
	# The cache: a steel cabinet and a lamp at the passage's south end.
	_blk("CacheCabinet", 16.4, 19.5, 0.0, 2.4, HS - 1.0, HS, steel, g, "metal")
	_vis(16.6, 19.3, 2.4, 2.5, HS - 0.95, HS - 0.05, neon)
	_sign("EMERGENCY SUPPLY", Vector3(17.95, 3.2, HS - 0.06), Vector3(0, 0, -1), 22, Color(0.85, 0.6, 1.0), g)
	_light("CacheLight", Vector3(18.0, 4.0, 28.0), Color(0.75, 0.45, 1.0), 1.4, 9.0, g)
	_light("PassageLight", Vector3(18.0, 5.0, 14.0), Color(1.0, 0.75, 0.4), 0.8, 10.0, g)
	# The clock: a tall case (8 m: the ceiling), its face, the pendulum
	# behind the trunk's glass (strike it while it chimes).
	var clock := Node3D.new()
	clock.name = "GrandClock"
	clock.position = Vector3(20.7, 0, CLOCK_Z)
	clock.add_to_group("heit_clock", true)
	_own(clock, g)
	var body := StaticBody3D.new()
	body.name = "Case"
	body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 8.0, 2.6)
	cs.shape = bs
	cs.position.y = 4.0
	body.add_child(cs)
	var case_m := _mat(Color(0.26, 0.13, 0.07), 0.45)
	body.add_child(_mi("Trunk", _box(Vector3(1.2, 5.0, 2.0)), case_m, _at(Vector3(0, 2.9, 0))))
	body.add_child(_mi("Plinth", _box(Vector3(1.3, 0.8, 2.6)), case_m, _at(Vector3(0, 0.4, 0))))
	body.add_child(_mi("Hood", _box(Vector3(1.3, 2.4, 2.6)), case_m, _at(Vector3(0, 6.6, 0))))
	body.add_child(_mi("Crown", _box(Vector3(1.4, 0.3, 2.8)), gold, _at(Vector3(0, 7.9, 0))))
	body.add_child(_mi("Window", _box(Vector3(0.05, 3.4, 1.5)), _mat(Color(0.05, 0.04, 0.03), 0.6), _at(Vector3(0.61, 2.6, 0))))
	var face := _mi("Face", _cyl(0.95, 0.06, -1.0, 28), _mat(Color(0.95, 0.92, 0.8), 0.5, 0.0, 0.2), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.67, 6.6, 0)))
	body.add_child(face)
	body.add_child(_mi("Bezel", _cyl(1.08, 0.04, -1.0, 28), gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.65, 6.6, 0))))
	body.add_child(_mi("HandH", _box(Vector3(0.04, 0.55, 0.07)), black, Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.71, 6.75, 0.15))))
	body.add_child(_mi("HandM", _box(Vector3(0.04, 0.8, 0.05)), black, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.72, 6.95, -0.05))))
	clock.add_child(body)
	var pen := _tp("Pendulum", "pendulum", Vector3(0.75, 0.9, 0), Vector3(0.25, 3.2, 1.6), 1.0, clock, {"hp": 1.0e9, "debris": 0})
	pen.set_meta("surface", "wood")
	var swing := Node3D.new()
	swing.name = "Swing"
	swing.position = Vector3(0, 3.0, 0)
	pen.add_child(swing)
	swing.add_child(_mi("Rod", _box(Vector3(0.06, 2.4, 0.06)), gold, _at(Vector3(0, -1.2, 0))))
	swing.add_child(_mi("Bob", _cyl(0.5, 0.1, -1.0, 20), gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, -2.5, 0))))
	pen.add_to_group("heit_pendulum", true)
	_sign("XII", Vector3(21.4, 7.45, CLOCK_Z), Vector3(1, 0, 0), 20, Color(0.2, 0.15, 0.1), g)


# ================================================================ upstairs (the attic)
## The arena's upper floor with holes for the breakable floorboards and the
## attic section over the parlor (a hinged slab: the House Comes Down), the
## four weakened beams, the trunks.
func _upstairs(g0: Node) -> void:
	var g := _group("Upstairs", g0)
	var holes_w: Array = []
	var holes_e: Array = []
	for w: Vector3 in WEAK:
		var r := Rect2(w.x - WEAK_S * 0.5, w.z - WEAK_S * 0.5, WEAK_S, WEAK_S)
		if w.x < 0.0:
			holes_w.append(r)
		else:
			holes_e.append(r)
	var mine: Array = [ATTIC]
	for b: Vector3 in BOARDS:
		var r := Rect2(b.x - BOARD_S * 0.5, b.z - BOARD_S * 0.5, BOARD_S, BOARD_S)
		mine.append(r)
		if b.x < 0.0:
			holes_w.append(r)
		else:
			holes_e.append(r)
	holes_e.append(ATTIC)
	_floor_minus("BedroomW", Rect2(-HX, -14.0, HX - FX, HS + 14.0), holes_w, UP, boards, g, "wood", UT)
	_floor_minus("BedroomE", Rect2(FX, -14.0, HX - FX, HS + 14.0), holes_e, UP, boards, g, "wood", UT)
	_wall("HallWallW", true, -14.0, -HX, -FX, UP, TOP2, 0.6, [[-44.0, -24.0, UP, UP + 6.5]], paper_sage, paper_sage, g, 0.0, 0.0)
	_wall("HallWallE", true, -14.0, FX, HX, UP, TOP2, 0.6, [[24.0, 44.0, UP, UP + 6.5]], paper_sage, paper_sage, g, 0.0, 0.0)
	_finish(Rect2(-HX, HN, HX * 2.0, 10.0), [Rect2(-FX, HN, FX * 2.0, 10.0)], UP, _mat(Color(0.38, 0.06, 0.07), 0.95), 0.04)
	_vis(-FX, FX, UP, UP + 0.04, HN + 2.0, -16.0, carpet)
	for x: float in [-40.0, -32.5, 32.5, 40.0]:
		_painting(Vector3(x, UP + 4.2, HN + 0.45), Vector3(0, 0, 1), Vector2(2.6, 3.0))
	for k in 22:
		var x := rng.randf_range(-47, 47)
		if absf(x) < FX + 1.0:
			continue
		var z := rng.randf_range(-12, 30)
		if x < -34.0 and z > 19.0:
			continue
		var cr := rng.randf_range(1.0, 3.0)
		var clear := true
		for r: Rect2 in mine:
			if r.grow(cr).has_point(Vector2(x, z)):
				clear = false
		if clear:
			_cy(cr, 0.03, charred, _at(Vector3(x, UP + 0.02, z)), -1.0, 10)
	for k in 10:
		var s := -1.0 if k % 2 == 0 else 1.0
		_scorch(Vector3(s * rng.randf_range(20, 46), UP + rng.randf_range(2.5, 6.0), HS - 0.06), Vector3(0, 0, -1), rng.randf_range(3, 6), rng.randf_range(2, 5))
	var i := 0
	for w: Vector3 in WEAK:
		_weak_floor("WeakFloor%d" % i, w, g)
		i += 1
	_finish(Rect2(-HX, 21.0, 13.0, HS - 21.0), [], UP, tiles, 0.04)
	for x: float in [-46.0, -40.0]:
		_blk("Tub", x - 1.9, x + 1.9, UP, UP + 1.5, 28.5, 30.4, enamel, g, "metal")
		_vis(x - 1.6, x + 1.6, UP + 1.45, UP + 1.52, 28.8, 30.1, _mat(Color(0.2, 0.22, 0.2), 0.4))
		for s: float in [-1.0, 1.0]:
			_cy(0.2, 0.4, gold, _at(Vector3(x + s * 1.5, UP + 0.2, 29.45)), 0.12, 6)
	_blk("BedW", -HX, -43.0, UP, UP + 1.6, -13.7, -5.0, charred, g, "wood")
	_vis(-HX, -48.4, UP, UP + 4.2, -13.7, -5.0, charred)
	for z: float in [-13.4, -5.3]:
		_cy(0.18, 4.6, charred, _at(Vector3(-43.3, UP + 2.3, z)), -1.0, 6)
	_blk("ArmoireW", -26.0, -21.0, UP, UP + 6.2, HS - 2.0, HS, wood, g, "wood")
	_vis(-23.6, -23.4, UP + 0.4, UP + 5.8, HS - 2.05, HS - 1.95, gold)
	_smoulder("SmoulderW", Vector3(-38.0, UP, 10.0), g)
	_blk("BedE", 43.0, HX, UP, UP + 1.6, 2.0, 10.0, _mat(Color(0.5, 0.12, 0.12), 0.9), g, "wood")
	for x: float in [43.2, 48.6]:
		for z: float in [2.2, 9.8]:
			_cy(0.2, 5.5, wood, _at(Vector3(x, UP + 2.75, z)), -1.0, 6)
	_bx(Vector3(6.0, 0.1, 8.0), _mat(Color(0.55, 0.12, 0.1), 0.9), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(46.0, UP + 5.4, 6.0)))
	_blk("ArmoireE", HX - 2.0, HX, UP, UP + 6.2, -12.0, -8.0, wood, g, "wood")
	_blk("Dresser", 26.0, 32.0, UP, UP + 2.4, HS - 1.6, HS, wood, g, "wood")
	_vis(27.0, 31.0, UP + 2.4, UP + 5.6, HS - 0.4, HS - 0.2, _mat(Color(0.5, 0.55, 0.6, 0.6), 0.05, 0.6))
	_smoulder("SmoulderE", Vector3(24.0, UP, 27.0), g)
	_lanterns(Vector3(FX + 1, UP + 6.5, 4.0), Vector3(FX + 1, UP + 6.5, 22.0), 1.0, 2.4)
	_lanterns(Vector3(-HX + 1, UP + 6.5, -12.0), Vector3(-FX - 1, UP + 6.5, -12.0), 1.0, 2.8)
	_lanterns(Vector3(FX + 1, UP + 6.5, -12.0), Vector3(HX - 1, UP + 6.5, -12.0), 1.0, 2.8)
	_attic(g0)


func _attic(g0: Node) -> void:
	var g := _group("Attic", g0)
	# The 14 floorboard sections.
	for b: Vector3 in BOARDS:
		_floorboard(b, g)
	# The sagging section over the parlor: a slab hinged on its north edge
	# (it swings down into a ramp from the parlor up to the bedroom).
	var hinge := Vector3(ATTIC.get_center().x, UP, ATTIC.position.y)
	var slab := AnimatableBody3D.new()
	slab.name = "AtticSlab"
	slab.sync_to_physics = true
	slab.transform = Transform3D(Basis.IDENTITY, hinge)
	slab.set_meta("surface", "wood")
	var a := asin(UP / ATTIC.size.y)
	slab.set_meta("down_xf", Transform3D(Basis(Vector3.RIGHT, a), hinge))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(ATTIC.size.x, UT, ATTIC.size.y)
	cs.shape = bs
	cs.position = Vector3(0, -UT * 0.5, ATTIC.size.y * 0.5)
	slab.add_child(cs)
	slab.add_child(_mi("Boards", _box(Vector3(ATTIC.size.x, UT, ATTIC.size.y)), boards, _at(Vector3(0, -UT * 0.5, ATTIC.size.y * 0.5))))
	var ember := _glow(Color(1.0, 0.4, 0.1), 1.6)
	for k in 6:
		slab.add_child(_mi("Crack", _box(Vector3(rng.randf_range(1.5, 4.0), 0.03, 0.08)), ember, Transform3D(Basis(Vector3.UP, rng.randf() * PI), Vector3(rng.randf_range(-2.4, 2.4), 0.01, rng.randf_range(2.0, ATTIC.size.y - 2.0)))))
	slab.add_to_group("heit_attic_slab", true)
	_own(slab, g)
	# Its scorched outline (the tell).
	for s: float in [-1.0, 1.0]:
		_vis(ATTIC.get_center().x + s * (ATTIC.size.x * 0.5 + 0.15) - 0.15, ATTIC.get_center().x + s * (ATTIC.size.x * 0.5 + 0.15) + 0.15, UP, UP + 0.03, ATTIC.position.y, ATTIC.end.y, _mat(Color(0.08, 0.05, 0.03), 1.0))
	# The four weakened beams propping what's left of the roof over it.
	var post := _tex_mat(Color(0.25, 0.17, 0.1), "planks", 0.5, 0.9)
	var i := 0
	for b: Vector3 in BEAMS:
		i += 1
		var p := _tp("WeakBeam%d" % i, "attic_beam", b, Vector3(0.9, 7.0, 0.9), 1.0, g, {"hp": 40.0, "debris": 8, "debris_color": Color(0.2, 0.13, 0.08), "debris_size": 0.6})
		p.set_meta("surface", "wood")
		_m(p, Vector3(0.9, 7.0, 0.9), post, Vector3(0, 3.5, 0))
		_m(p, Vector3(0.95, 0.4, 0.95), charred, Vector3(0, 2.4, 0))
		_m(p, Vector3(0.06, 1.6, 0.92), ember, Vector3(0.43, 3.6, 0), Basis(Vector3.FORWARD, 0.3))
		_m(p, Vector3(1.2, 0.6, 0.05), stripe, Vector3(0, 1.6, 0.48))
		_tag(p, "WEAK", Vector3(0, 1.6, 0.52), Vector3(0, 0, 1), 18, Color(0.1, 0.1, 0.1))
	# A charred beam laid across between the posts (looks).
	for z: float in [9.6, 28.0]:
		_vis(27.6, 35.4, UP + 7.0, UP + 7.6, z - 0.3, z + 0.3, charred)
	# The trunks (12) and the bedroom and hall furniture.
	for t: Array in [[Vector3(-48.2, UP, 5), PI * 0.5], [Vector3(-18, UP, 18), 0.2], [Vector3(-18, UP, -12), 0.0], [Vector3(-48.2, UP, 22), PI * 0.5],
			[Vector3(-31, UP, 31), 0.0], [Vector3(-17.5, UP, 30.8), 0.0], [Vector3(18, UP, -12), 0.0], [Vector3(48.2, UP, -2), PI * 0.5],
			[Vector3(48.2, UP, 20), PI * 0.5], [Vector3(38, UP, 31), 0.0], [Vector3(-40, UP, -22.5), 0.0], [Vector3(40, UP, -22.5), 0.0]]:
		_trunk(t[0], t[1], g)
	_furniture(Vector3(-24, UP, -22.5), 0.0, 0, g)
	_furniture(Vector3(24, UP, -22.5), 0.0, 0, g)
	_furniture(Vector3(46.5, UP, 26), -PI * 0.5, 3, g)
	_furniture(Vector3(-42, UP, 13), 0.4, 0, g)


# ================================================================ the cellar
## The arena's cellar, its east wall now with Shen's secret mechanical wall
## in it (two explosive hits), the tunnel down behind.
func _cellar(g0: Node) -> void:
	super._cellar(g0)
	var g := g0.get_node("Cellar")
	var old := g.get_node_or_null("CellarE")
	if old:
		old.free()
	_wall("CellarE", false, -FX, HN - 1.0, WZ + 0.4, BASE, -1.0, 0.8, [[-11.0, -3.0, BASE, -2.5]], brick, brick, g)
	var sw := _tp("SecretWall", "secret_wall", Vector3(-FX, BASE, -7.0), Vector3(0.8, 5.5, 8.0), 4.0, g, {"hits_needed": 2, "explosive_only": true, "effect": "keep", "debris": 10, "debris_color": Color(0.5, 0.26, 0.19), "debris_size": 0.6})
	sw.set_meta("surface", "concrete")
	_m(sw, Vector3(0.8, 5.5, 8.0), brick, Vector3(0, 2.75, 0))
	# The tell: a hairline seam glowing purple round it, Shen's V.
	for z: float in [-3.95, 3.95]:
		_m(sw, Vector3(0.84, 5.5, 0.06), neon, Vector3(0, 2.75, z))
	_m(sw, Vector3(0.84, 0.06, 8.0), neon, Vector3(0, 5.47, 0))
	var v := Label3D.new()
	v.text = "V"
	v.font_size = 90
	v.pixel_size = 0.012
	v.modulate = Color(0.8, 0.5, 1.0, 0.6)
	v.transform = Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), Vector3(-0.42, 3.0, 0))
	sw.add_child(v)
	# Three supply crates down here.
	for c: Array in [[Vector3(-45, BASE, -10), 0.3], [Vector3(-37, BASE, -13), -0.2], [Vector3(-27, BASE, 6.3), 0.0]]:
		_crate(c[0], c[1], g)


# ================================================================ more house, the facility
func _lights(g0: Node) -> void:
	super._lights(g0)
	_house_extras(g0)
	_tunnel(g0)
	_workshop(g0)
	_tower(g0)
	_control_room(g0)
	_service(g0)
	_final_arena(g0)


func _ulight(node_name: String, pos: Vector3, color: Color, energy: float, reach: float, g: Node) -> void:
	var l := _light(node_name, pos, color, energy, reach, g)
	l.add_to_group("heit_ulights", true)


## The ground floor's breakables: antique furniture and display cases.
func _house_extras(g0: Node) -> void:
	var g := _group("Antiques", g0)
	# Foyer: two settees by the conservatory door, two hall chairs, a case.
	_furniture(Vector3(-5, 0, -21), 0.0, 1, g)
	_furniture(Vector3(5, 0, -21), 0.0, 1, g)
	_furniture(Vector3(-7, 0, 9), 0.6, 0, g)
	_furniture(Vector3(7, 0, 9), -0.6, 0, g)
	_display_case(Vector3(0, 0, 6), g)
	# Parlor.
	_furniture(Vector3(37.5, 0, 27), 0.3, 2, g)
	_furniture(Vector3(24.5, 0, 23.5), PI, 0, g)
	_display_case(Vector3(21.5, 0, 23), g)
	# Dining room.
	_furniture(Vector3(-20.5, 0, 30.6), PI, 3, g)
	_furniture(Vector3(-46.5, 0, 30.5), PI * 0.5, 2, g)
	_display_case(Vector3(-30.5, 0, 9.8), g)
	# Library.
	_furniture(Vector3(23.5, 0, -17.5), 0.5, 0, g)
	_furniture(Vector3(40.5, 0, -18.5), -0.3, 0, g)
	_furniture(Vector3(44.5, 0, 4.5), -PI * 0.5, 2, g)
	_display_case(Vector3(37, 0, 6.5), g)
	# Kitchen.
	_furniture(Vector3(-33, 0, 5.5), 0.0, 2, g)


## The tunnel from the cellar's secret wall down to the workshop.
func _tunnel(g0: Node) -> void:
	var g := _group("ShenTunnel", g0)
	_pblock("TunnelFloor", -15.6, WSHOP.position.x, -11.0, -3.0, FL - 2.0, BASE, FL, BASE, FL, fac_floor, g, "concrete")
	for z: Vector2 in [Vector2(-11.5, -11.0), Vector2(-3.0, -2.5)]:
		_blk("TunnelWall", -15.6, WSHOP.position.x, FL - 2.0, CEIL, z.x, z.y, fac_wall, g)
	var a := atan2(BASE - FL, WSHOP.position.x + 15.6)
	var ln := sqrt(pow(WSHOP.position.x + 15.6, 2.0) + pow(BASE - FL, 2.0))
	var mid := Vector3((WSHOP.position.x - 15.6) * 0.5, (BASE + FL) * 0.5, -7.0)
	var b := Basis(Vector3.BACK, -a)
	_own(_mi("TunnelCeil", _box(Vector3(ln, 0.3, 8.6)), dark, Transform3D(b, mid + b.y * 5.6)), g)
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(ln, 0.12, 0.12), neon, Transform3D(b, mid + b.y * 0.15 + Vector3(0, 0, s * 3.85)))
		_bx(Vector3(ln, 0.1, 0.1), neon, Transform3D(b, mid + b.y * 5.3 + Vector3(0, 0, s * 3.8)))
	_ulight("TunnelLightA", Vector3(-8, BASE - 1.0, -7), Color(0.75, 0.45, 1.0), 1.6, 14.0, g)
	_ulight("TunnelLightB", Vector3(6, FL + 6.0, -7), Color(0.75, 0.45, 1.0), 1.6, 14.0, g)


## The Viento Workshop.
func _workshop(g0: Node) -> void:
	var g := _group("VientoWorkshop", g0)
	var w := WSHOP
	_floor("WsFloor", Rect2(w.position.x, w.position.y - 0.5, w.size.x, w.size.y + 1.0), FL, fac_floor, g, "concrete", 1.0)
	_blk("WsN", w.position.x - 0.5, w.end.x + 0.5, FL - 1.0, CEIL, w.position.y - 0.5, w.position.y, fac_wall, g, "metal")
	_wall("WsW", false, w.position.x - 0.25, w.position.y - 0.5, w.end.y + 0.5, FL - 1.0, CEIL, 0.5, [[-11.0, -3.0, FL - 1.0, CEIL]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_wall("WsS", true, w.end.y + 0.25, w.position.x - 0.5, w.end.x - 0.3, FL - 1.0, CEIL, 0.5, [[24.0, 30.0, FL - 1.0, FL + 6.0]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_wall("WsE", false, w.end.x, w.position.y - 0.5, w.end.y + 0.5, FL - 1.0, CEIL, 0.6, [[-14.0, -4.0, FL - 1.0, FL + 8.0], [0.0, 6.0, FL - 1.0, FL + 6.0]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_vbox("WsCeil", w.position.x, w.end.x, CEIL - 0.5, CEIL - 0.3, w.position.y, w.end.y, dark, g)
	for x: float in [20.0, 30.0, 40.0]:
		_vis(x - 0.1, x + 0.1, CEIL - 0.8, CEIL - 0.5, w.position.y, w.end.y, neon)
	_sign("VIENTO WORKSHOP", Vector3(33, FL + 9.0, w.position.y + 0.02), Vector3(0, 0, 1), 110, Color(0.85, 0.6, 1.0), g)
	_sign("BEHIND THE CURTAIN", Vector3(33, FL + 6.8, w.position.y + 0.02), Vector3(0, 0, 1), 40, Color(1, 1, 1, 0.7), g)
	# The conveyor along the north wall into the press (it pulls cars east).
	var cv := Node3D.new()
	cv.name = "Conveyor"
	cv.set_meta("rect", Rect2(19.0, -22.5, 23.5, 3.0))
	cv.set_meta("y", FL)
	cv.set_meta("dir", Vector3(1, 0, 0))
	cv.add_to_group("heit_conveyor", true)
	_own(cv, g)
	_vis(19.0, 42.5, FL, FL + 0.05, -22.5, -19.5, _mat(Color(0.08, 0.08, 0.08), 0.9))
	for k in 12:
		var x := 20.0 + k * 1.9
		_bx(Vector3(0.6, 0.02, 2.6), stripe, Transform3D(Basis(Vector3.UP, 0.0), Vector3(x, FL + 0.06, -21.0)))
	for z: float in [-22.7, -19.3]:
		_vis(19.0, 42.5, FL, FL + 0.3, z - 0.15, z + 0.15, steel)
	_blk("PressBody", 46.0, 49.7, FL, FL + 6.0, -23.9, -18.6, steel, g, "metal")
	_vis(42.5, 46.0, FL + 4.2, FL + 6.0, -23.9, -18.6, steel)
	_vis(43.0, 45.6, FL + 3.0, FL + 4.2, -22.4, -19.6, dark)
	_vis(42.5, 46.0, FL + 0.02, FL + 0.08, -22.6, -19.4, stripe)
	_hazard("Press", "damage", Vector3(44.25, FL + 1.2, -21.0), Vector3(1.75, 1.2, 1.5), g, {"dps": 40.0, "pulse_on": 0.6, "pulse_off": 2.0, "fx": "sparks"})
	_sign("PRESS", Vector3(47.85, FL + 4.5, -18.55), Vector3(0, 0, 1), 40, Color(0.1, 0.1, 0.1), g)
	# The six display pedestals: three real prototype parts, three decoys.
	var peds := [[Vector3(24, FL, -16), ""], [Vector3(31, FL, -16), "motor"], [Vector3(38, FL, -16), ""],
		[Vector3(24, FL, 0), "chassis"], [Vector3(31, FL, 0), ""], [Vector3(38, FL, 0), "module"]]
	var i := 0
	for pd: Array in peds:
		i += 1
		var p := _tp("Pedestal%d" % i, "pedestal", pd[0], Vector3(1.6, 2.6, 1.6), 1.2, g, {"hp": 18.0, "ram_damage": 3.0, "debris": 12, "debris_color": Color(0.75, 0.88, 0.95), "debris_size": 0.35})
		p.set_meta("part", str(pd[1]))
		_m(p, Vector3(1.6, 1.2, 1.6), dark, Vector3(0, 0.6, 0))
		_m(p, Vector3(1.64, 0.1, 1.64), neon, Vector3(0, 1.2, 0))
		_m(p, Vector3(1.5, 1.4, 1.5), case_glass, Vector3(0, 1.9, 0))
		# What's inside (decoys look the part too).
		match i % 3:
			0:
				_mc(p, 0.35, 0.6, copper, Vector3(0, 1.6, 0), Basis(Vector3.FORWARD, PI * 0.5))
			1:
				_m(p, Vector3(0.9, 0.25, 0.5), steel, Vector3(0, 1.45, 0))
			_:
				_m(p, Vector3(0.5, 0.4, 0.5), _mat(Color(0.3, 0.9, 1.0), 0.3, 0.0, 1.6), Vector3(0, 1.55, 0))
		_tag(p, "PROTOTYPE 0%d" % i, Vector3(0, 0.7, 0.81), Vector3(0, 0, 1), 18, Color(0.85, 0.7, 1.0))
	# The empty assembly bay.
	_vis(BAY.x - 2.5, BAY.x + 2.5, FL, FL + 0.04, BAY.z - 2.5, BAY.z + 2.5, _mat(Color(0.7, 0.3, 1.0, 0.35), 0.6, 0.0, 0.6))
	for s: float in [-1.0, 1.0]:
		_vis(BAY.x - 2.6, BAY.x + 2.6, FL + 0.04, FL + 0.07, BAY.z + s * 2.5 - 0.1, BAY.z + s * 2.5 + 0.1, stripe)
	_blk("AssemblyRig", w.position.x, w.position.x + 1.0, FL, FL + 4.0, BAY.z - 2.0, BAY.z + 2.0, steel, g, "metal")
	_sign("EMPTY ASSEMBLY BAY", Vector3(w.position.x + 1.02, FL + 4.6, BAY.z), Vector3(1, 0, 0), 34, Color(0.85, 0.6, 1.0), g)
	var bay := Marker3D.new()
	bay.name = "AssemblyBay"
	bay.position = BAY
	bay.set_meta("pad", "bay")
	bay.add_to_group("heit_pad", true)
	_own(bay, g)
	var prize := _group("ArchivistPrize", g)
	prize.visible = false
	prize.add_to_group("heit_archivist", true)
	_own(_mi("Chassis", _box(Vector3(2.2, 0.7, 3.4)), _mat(Color(0.12, 0.08, 0.2), 0.3, 0.6), _at(BAY + Vector3(0, 0.6, 0))), prize)
	_own(_mi("Canopy", _box(Vector3(1.6, 0.6, 1.6)), neon, _at(BAY + Vector3(0, 1.2, -0.2))), prize)
	_label("THE ARCHIVIST", BAY + Vector3(1.2, 3.0, 0), Vector3(1, 0, 0), 50, Color(0.85, 0.6, 1.0), prize)
	# The collection: rebuilt cars from the earlier levels on racks.
	_blk("CollectionRack", 34.0, 48.0, FL, FL + 5.4, 6.2, 8.0, steel, g, "metal")
	var cols := [Color(0.8, 0.1, 0.1), Color(0.95, 0.75, 0.1), Color(0.2, 0.5, 0.9), Color(0.9, 0.4, 0.1), Color(0.3, 0.8, 0.4), Color(1.0, 0.7, 0.8)]
	for k in 6:
		var x := 35.5 + (k % 3) * 4.5
		var y := FL + 0.9 + (k / 3) * 2.6
		_bx(Vector3(2.4, 0.6, 1.3), _mat(cols[k], 0.4, 0.3), _at(Vector3(x, y, 7.0)))
		_bx(Vector3(1.4, 0.45, 1.2), _mat(Color(0.1, 0.12, 0.16), 0.2, 0.5), _at(Vector3(x - 0.2, y + 0.5, 7.0)))
	_sign("THE COLLECTION", Vector3(41, FL + 6.0, 6.18), Vector3(0, 0, -1), 50, Color(0.85, 0.6, 1.0), g)
	# Monitors (screens of the earlier battles), battery stations, crates.
	_monitor(Vector3(27.5, FL, -16), 0.0, "MERRY DEN MALL", g)
	_monitor(Vector3(34.5, FL, -16), 0.0, "MESHOMASIC", g)
	_monitor(Vector3(27.5, FL, 0), PI, "GROTON", g)
	_monitor(Vector3(34.5, FL, 0), PI, "HARTFORD", g)
	_monitor(Vector3(46.5, FL, -16), -0.5, "FLURRY RIDGE", g)
	for b: Array in [[Vector3(17.5, FL, -21), PI * 0.5], [Vector3(17.5, FL, -15.5), PI * 0.5], [Vector3(48.5, FL, -17), -PI * 0.5],
			[Vector3(44.5, FL, 2.5), PI], [Vector3(41.5, FL, 4.0), PI], [Vector3(31.5, FL, 5.5), PI]]:
		_battery_station(b[0], b[1], g)
	for c: Array in [[Vector3(21, FL, -17.5), 0.2], [Vector3(44.5, FL, -12.8), 0.0], [Vector3(28, FL, -7.5), 0.4], [Vector3(41, FL, -5), -0.3]]:
		_crate(c[0], c[1], g)
	# Two barricades for cover; the second doorway to the tower: two more.
	_barricade(Vector3(36, FL, 4), 0.0, Vector3(4.0, 1.4, 0.9), g)
	_barricade(Vector3(24, FL, -4), 0.0, Vector3(4.0, 1.4, 0.9), g)
	_barricade(Vector3(w.end.x, FL, 1.5), PI * 0.5, Vector3(3.0, 5.0, 0.8), g)
	_barricade(Vector3(w.end.x, FL, 4.5), PI * 0.5, Vector3(3.0, 5.0, 0.8), g)
	_turret("w1", Vector3(22, -4.5, -21), "workshop", g)
	_turret("w2", Vector3(44, -4.5, 3), "workshop", g)
	_ulight("WsLightA", Vector3(24, -6.0, -8), Color(0.85, 0.7, 1.0), 2.6, 26.0, g)
	_ulight("WsLightB", Vector3(42, -6.0, -8), Color(0.85, 0.7, 1.0), 2.6, 26.0, g)
	_ulight("WsBay", Vector3(20, FL + 5.0, 3), Color(0.75, 0.45, 1.0), 1.4, 10.0, g)


## The Tower of Power.
func _tower(g0: Node) -> void:
	var g := _group("TowerOfPower", g0)
	var t := TOWER
	_floor("TwFloor", Rect2(t.position.x, t.position.y - 0.5, t.size.x + 0.5, t.size.y + 7.0), FL, fac_floor, g, "concrete", 1.0)
	_wall("TwN", true, t.position.y - 0.25, t.position.x - 0.5, t.end.x + 0.5, FL - 1.0, CEIL, 0.5, [[70.5, 83.8, UL, UL + 6.0]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_blk("TwE", t.end.x, t.end.x + 0.5, FL - 1.0, CEIL, t.position.y - 0.5, CROOM.end.y + 0.5, fac_wall, g, "metal")
	# The south wall: the vents low down; above, the control room's window
	# and its door off the deck.
	var vh: Array = []
	for x: float in VENTS:
		vh.append([x - 1.5, x + 1.5, FL - 1.0, FL + 2.6])
	_wall("TwSLow", true, t.end.y + 0.25, t.position.x - 0.5, t.end.x, FL - 1.0, UL, 0.5, vh, fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_wall("TwSHigh", true, t.end.y + 0.25, t.position.x - 0.5, t.end.x, UL, CEIL, 0.5, [[52.0, 76.0, UL + 1.0, UL + 7.0], [77.0, 83.0, UL, UL + 6.0]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_cblk("ControlWindow", 52.0, 76.0, UL + 1.0, UL + 7.0, t.end.y, t.end.y + 0.5, g, "glass")
	_vis(52.0, 76.0, UL + 1.0, UL + 7.0, t.end.y + 0.2, t.end.y + 0.3, _mat(Color(0.5, 0.35, 0.8, 0.3), 0.05, 0.3))
	_vbox("TwCeil", t.position.x, t.end.x, CEIL - 0.5, CEIL - 0.3, t.position.y, t.end.y, dark, g)
	_sign("TOWER OF POWER", Vector3(67, UL + 6.5, t.end.y - 0.02), Vector3(0, 0, -1), 90, Color(0.85, 0.6, 1.0), g)
	_sign("ASCENSION", Vector3(67, UL + 4.8, t.end.y - 0.02), Vector3(0, 0, -1), 36, Color(1, 1, 1, 0.7), g)
	# The ramp up the north wall to the deck, its rail. (The final arena's
	# door is wide: from x 70.5 it opens over the ramp's top, a short drop
	# down onto it; from 76 on the deck's landing, level.)
	_pblock("RampOfPower", 54.0, 76.0, t.position.y, -18.0, FL - 1.0, FL, UL, FL, UL, fac_floor, g, "metal")
	_pblock("RampRail", 58.0, 76.0, -18.0, -17.6, FL, FL + 9.0 * 4.0 / 22.0 + 1.0, UL + 1.0, FL + 9.0 * 4.0 / 22.0 + 1.0, UL + 1.0, steel, g, "metal")
	_bx(Vector3(22.6, 0.12, 0.12), neon, Transform3D(Basis(Vector3.BACK, atan2(9.0, 22.0)), Vector3(65.0, (FL + UL) * 0.5 + 1.05, -17.8)))
	# The deck along the east wall: solid, the energy chamber cut into it
	# behind the elevator (a blast door the generators open).
	_blk("DeckN", 76.0, t.end.x, FL - 1.0, UL, t.position.y, ELEV.position.y, fac_floor, g, "metal")
	_blk("DeckS", 76.0, t.end.x, FL - 1.0, UL, ELEV.end.y, t.end.y, fac_floor, g, "metal")
	_blk("ChamberRoof", 76.0, t.end.x, UL - 1.0, UL, ELEV.position.y, ELEV.end.y, fac_floor, g, "metal")
	_vis(76.0, t.end.x, FL, FL + 0.05, ELEV.position.y + 0.3, ELEV.end.y - 0.3, _mat(Color(0.4, 0.9, 1.0, 0.6), 0.3, 0.0, 1.5))
	_vis(t.end.x - 0.2, t.end.x, FL, UL - 1.0, ELEV.position.y, ELEV.end.y, _mat(Color(0.35, 0.85, 1.0), 0.3, 0.0, 1.2))
	_sign("ENERGY CHAMBER", Vector3(t.end.x - 0.25, FL + 6.0, ELEV.get_center().y), Vector3(-1, 0, 0), 30, Color(0.5, 0.95, 1.0), g)
	var door := _solid_box("ChamberDoor", Vector3(0.6, UL - 1.0 - FL, ELEV.size.y), _at(Vector3(76.0, (FL + UL - 1.0) * 0.5, ELEV.get_center().y)), steel, g, "metal")
	door.add_to_group("heit_chamber_door", true)
	for k in 4:
		_own(_mi("Stripe", _box(Vector3(0.62, 0.5, ELEV.size.y)), stripe if k % 2 == 0 else dark, _at(Vector3(0, -3.0 + k * 2.0, 0))), door)
	_ulight("ChamberLight", Vector3(80, FL + 4.0, ELEV.get_center().y), Color(0.4, 0.9, 1.0), 1.6, 10.0, g)
	_vis(76.0, t.end.x, UL, UL + 0.06, t.position.y, t.end.y, _mat(Color(0.25, 0.25, 0.3), 0.6, 0.5))
	# The central elevator (the level's script runs it: up to the deck and
	# down, a crushing hazard under it).
	var el := AnimatableBody3D.new()
	el.name = "Elevator"
	el.sync_to_physics = true
	el.position = Vector3(ELEV.get_center().x, FL + 0.125, ELEV.get_center().y)
	el.set_meta("down_y", FL + 0.125)
	el.set_meta("up_y", UL - 0.125)
	el.set_meta("surface", "metal")
	var ecs := CollisionShape3D.new()
	var ebs := BoxShape3D.new()
	ebs.size = Vector3(ELEV.size.x - 0.2, 0.25, ELEV.size.y - 0.2)
	ecs.shape = ebs
	el.add_child(ecs)
	el.add_child(_mi("Deck", _box(Vector3(ELEV.size.x - 0.2, 0.25, ELEV.size.y - 0.2)), steel))
	for s: float in [-1.0, 1.0]:
		el.add_child(_mi("Edge", _box(Vector3(ELEV.size.x - 0.2, 0.06, 0.4)), stripe, _at(Vector3(0, 0.15, s * (ELEV.size.y * 0.5 - 0.3)))))
	el.add_child(_mi("Glow", _box(Vector3(3.0, 0.05, 3.0)), neon, _at(Vector3(0, 0.14, 0))))
	# Its rails (north, west, south: off the deck's side it's open), up only
	# while it's off the floor (the level's script switches them).
	for r: Array in [["RailN", Vector3(ELEV.size.x - 0.2, 1.1, 0.2), Vector3(0, 0.67, -ELEV.size.y * 0.5 + 0.2)],
			["RailS", Vector3(ELEV.size.x - 0.2, 1.1, 0.2), Vector3(0, 0.67, ELEV.size.y * 0.5 - 0.2)],
			["RailW", Vector3(0.2, 1.1, ELEV.size.y - 0.2), Vector3(-ELEV.size.x * 0.5 + 0.2, 0.67, 0)]]:
		var rc := CollisionShape3D.new()
		rc.name = str(r[0])
		var rb := BoxShape3D.new()
		rb.size = r[1]
		rc.shape = rb
		rc.position = r[2]
		rc.disabled = true
		el.add_child(rc)
		var rm := _mi(str(r[0]) + "Mesh", _box(r[1]), stripe, _at(r[2]))
		rm.visible = false
		el.add_child(rm)
	el.add_to_group("heit_elevator", true)
	_own(el, g)
	# The deck's edge: rails, but where the walkways and the elevator meet
	# it (those mouths get a rail when their walkway falls or the elevator's
	# away).
	for zz: Vector2 in [Vector2(-17.6, -16.0), Vector2(-13.0, ELEV.position.y), Vector2(ELEV.end.y, -1.0), Vector2(2.0, t.end.y)]:
		_blk("DeckRail", 75.8, 76.2, UL, UL + 1.1, zz.x, zz.y, stripe, g, "metal")
	# Across the deck: its north end (the ramp's top, the final arena's
	# door) is a landing of its own; the rest (the walkways, the energy
	# chamber's roof, the control room's door) you reach by the elevator.
	_blk("LandingRail", 76.0, t.end.x, UL, UL + 1.1, -17.6, -17.2, stripe, g, "metal")
	for m: Array in [["MouthRail1", Vector2(-16.0, -13.0), "SuspendedPlatform3"], ["MouthRail2", Vector2(-1.0, 2.0), "SuspendedPlatform6"], ["MouthRailElev", Vector2(ELEV.position.y, ELEV.end.y), "elevator"]]:
		var zz: Vector2 = m[1]
		var mr := _blk(str(m[0]), 75.8, 76.2, UL, UL + 1.1, zz.x, zz.y, stripe, g, "metal")
		mr.set_meta("walkway", str(m[2]))
		mr.add_to_group("heit_mouth_rail", true)
		mr.collision_layer = 0
		mr.visible = str(m[2]) == "elevator"
		if str(m[2]) == "elevator":
			mr.collision_layer = 0
	for x: float in [ELEV.position.x, ELEV.end.x - 0.4]:
		for z: float in [ELEV.position.y, ELEV.end.y]:
			_vis(x - 0.2, x + 0.2, FL, CEIL - 0.5, z - 0.2, z + 0.2, steel)
	# The tower supports (the core regulators inside them).
	var i := 0
	for s: Vector3 in SUPPORTS:
		i += 1
		var sp := _tp("TowerSupport%d" % i, "tower_support", s, Vector3(3.0, 8.0, 3.0), 2.0, g, {"hp": 140.0, "debris": 14, "debris_color": Color(0.4, 0.42, 0.46), "debris_size": 0.7})
		_m(sp, Vector3(2.4, 8.0, 2.4), steel, Vector3(0, 4.0, 0))
		for y: float in [0.4, 7.6]:
			_m(sp, Vector3(3.0, 0.8, 3.0), dark, Vector3(0, y, 0))
		for x: float in [-1.25, 1.25]:
			_mc(sp, 0.25, 6.4, _mat(Color(0.8, 0.82, 0.85), 0.3, 0.9), Vector3(x, 4.0, 1.25))
		_m(sp, Vector3(2.5, 1.0, 0.05), stripe, Vector3(0, 2.0, 1.22))
		_tag(sp, "TOWER\nSUPPORT", Vector3(0, 2.0, 1.26), Vector3(0, 0, 1), 18, Color(0.1, 0.1, 0.1))
		for y: float in [3.5, 5.0, 6.5]:
			_m(sp, Vector3(2.5, 0.12, 2.5), neon, Vector3(0, y, 0))
		var rg := _tp("CoreRegulator%d" % i, "regulator", s + Vector3.UP * 2.5, Vector3(1.2, 3.0, 1.2), 1.0, g, {"hp": 1.0e9, "effect": "sparks", "debris": 10, "debris_color": Color(0.6, 0.3, 0.9), "debris_size": 0.4})
		rg.set_meta("support", sp.name)
		_mc(rg, 0.55, 3.0, _mat(Color(0.75, 0.35, 1.0), 0.3, 0.0, 3.0), Vector3(0, 1.5, 0))
		for y: float in [0.3, 2.7]:
			_mc(rg, 0.62, 0.3, steel, Vector3(0, y, 0))
	# The two suspended walkways off the deck (three sections each): they
	# hang on chains; break a section and it falls.
	i = 0
	for z: float in [-14.5, 0.5]:
		for x: float in [61.0, 67.0, 73.0]:
			i += 1
			var wk := _tp("SuspendedPlatform%d" % i, "walkway", Vector3(x, UL - 0.5, z), Vector3(6.0, 0.5, 3.0), 3.0, g, {"hp": 45.0, "debris": 10, "debris_color": Color(0.35, 0.37, 0.4), "debris_size": 0.6})
			_m(wk, Vector3(6.0, 0.5, 3.0), _mat(Color(0.3, 0.32, 0.36), 0.5, 0.6), Vector3(0, 0.25, 0))
			for s: float in [-1.0, 1.0]:
				_m(wk, Vector3(6.0, 0.08, 0.08), steel, Vector3(0, 1.1, s * 1.45))
				for k in 3:
					_m(wk, Vector3(0.08, 0.6, 0.08), steel, Vector3(-2.5 + k * 2.5, 0.8, s * 1.45))
				_m(wk, Vector3(0.05, CEIL - UL - 0.8, 0.05), dark, Vector3(0, (CEIL - UL) * 0.5 + 0.4, s * 1.2))
			_m(wk, Vector3(6.0, 0.03, 0.2), stripe, Vector3(0, 0.51, 0))
			# (Its side rails are solid: a walkway's a pier you drive out on.)
			for s: float in [-1.0, 1.0]:
				_wk_rail(wk, Vector3(6.0, 1.1, 0.12), Vector3(0, 1.05, s * 1.45))
			if x < 62.0:
				_wk_rail(wk, Vector3(0.12, 1.1, 3.0), Vector3(-2.95, 1.05, 0))
				_m(wk, Vector3(0.14, 0.6, 2.9), stripe, Vector3(-2.95, 0.8, 0))
	# Three narrow maintenance vents under the control room, a grate over
	# each, a generator at the far end. Under the control room, solid.
	var x0 := t.position.x
	var prev := x0
	for x: float in VENTS:
		_blk("UnderControl", prev, x - 1.5, FL - 1.0, UL, CROOM.position.y, CROOM.position.y + 6.0, fac_wall, g, "metal")
		_blk("VentRoof", x - 1.5, x + 1.5, FL + 2.6, UL, CROOM.position.y, CROOM.position.y + 6.0, fac_wall, g, "metal")
		prev = x + 1.5
	_blk("UnderControl", prev, t.end.x, FL - 1.0, UL, CROOM.position.y, CROOM.position.y + 6.0, fac_wall, g, "metal")
	_blk("UnderControlS", t.position.x, t.end.x, FL - 1.0, UL, CROOM.position.y + 6.0, CROOM.end.y + 0.5, fac_wall, g, "metal")
	i = 0
	for x: float in VENTS:
		i += 1
		_barricade(Vector3(x, FL, t.end.y + 0.25), 0.0, Vector3(3.0, 2.6, 0.4), g, {"hp": 30.0, "explosive_only": false})
		var gen := _tp("Generator%d" % i, "generator", Vector3(x, FL, CROOM.position.y + 4.9), Vector3(2.4, 2.2, 1.6), 1.4, g, {"hp": 40.0, "effect": "sparks", "debris": 10, "debris_color": Color(0.3, 0.35, 0.3), "debris_size": 0.45})
		_m(gen, Vector3(2.4, 2.2, 1.6), _mat(Color(0.25, 0.35, 0.28), 0.5, 0.5), Vector3(0, 1.1, 0))
		_mc(gen, 0.6, 2.0, copper, Vector3(0, 1.1, -0.3), Basis(Vector3.FORWARD, PI * 0.5))
		_m(gen, Vector3(1.6, 0.4, 0.05), _mat(Color(0.4, 1.0, 0.5), 0.3, 0.0, 2.0), Vector3(0, 1.7, -0.81))
		_tag(gen, "GENERATOR %d" % i, Vector3(0, 0.6, -0.82), Vector3(0, 0, -1), 16, Color(0.9, 1.0, 0.9))
		_ulight("VentLight%d" % i, Vector3(x, FL + 1.8, CROOM.position.y + 3.0), Color(0.4, 1.0, 0.5), 0.8, 6.0, g)
	# Battery stations, crates, monitors, barricades, a control panel.
	for b: Array in [[Vector3(57.25, FL, 6.8), PI], [Vector3(63.75, FL, 6.8), PI], [Vector3(71, FL, 6.8), PI], [Vector3(74.5, FL, 6.8), PI],
			[Vector3(51.5, FL, -16), PI * 0.5], [Vector3(66.5, FL, -10), -PI * 0.5], [Vector3(58, FL, -2), 0.0], [Vector3(60, FL, -14), 0.0]]:
		_battery_station(b[0], b[1], g)
	for c: Array in [[Vector3(55.5, FL, -11.5), 0.3], [Vector3(61, FL, -5), 0.0], [Vector3(54, FL, -1), -0.2], [Vector3(61.5, FL, -4), 0.5]]:
		_crate(c[0], c[1], g)
	# (Nov 28) Facing the room, not the ramp wall 0.9 m behind it, and its
	# barricade out from in front of its screen.
	_monitor(Vector3(72, FL, -16.5), 0.0, "WASHINGTON PARK", g)
	_monitor(Vector3(70, FL, -1.5), 0.0, "DAFFODIL FESTIVAL", g)
	_barricade(Vector3(64, FL, -7.5), PI * 0.5, Vector3(4.0, 1.4, 0.9), g)
	_barricade(Vector3(72, FL, -11.0), 0.0, Vector3(4.0, 1.4, 0.9), g)
	_panel(Vector3(82.5, UL, 6.6), PI, "w1", g)
	_ulight("TwLightA", Vector3(60, -6.0, -10), Color(0.85, 0.65, 1.0), 2.8, 30.0, g)
	_ulight("TwLightB", Vector3(76, -6.0, -6), Color(0.85, 0.65, 1.0), 2.4, 26.0, g)
	_ulight("TwLightLow", Vector3(62, FL + 3.0, 2), Color(0.7, 0.4, 1.0), 1.6, 18.0, g)


## Shen's Control Room.
func _control_room(g0: Node) -> void:
	var g := _group("ControlRoom", g0)
	var c := CROOM
	_blk("CrS", c.position.x - 0.5, c.end.x + 0.5, UL, CEIL, c.end.y, c.end.y + 0.5, fac_wall, g, "metal")
	_wall("CrW", false, c.position.x - 0.25, c.position.y - 0.5, c.end.y + 0.5, UL, CEIL, 0.5, [[9.0, 14.0, UL, UL + 5.0]], fac_wall, fac_wall, g, 0.0, 0.0, "metal")
	_vis(c.position.x, c.end.x, UL, UL + 0.06, c.position.y, c.end.y, _mat(Color(0.12, 0.08, 0.16), 0.8))
	_vbox("CrCeil", c.position.x, c.end.x, CEIL - 0.5, CEIL - 0.3, c.position.y, c.end.y, dark, g)
	_sign("THE MAN BEHIND THE CURTAIN", Vector3(67, UL + 8.2, c.end.y - 0.02), Vector3(0, 0, -1), 40, Color(0.85, 0.6, 1.0), g)
	# The consoles under the window, the four surveillance terminals.
	_blk("Consoles", 53.0, 75.5, UL, UL + 1.1, c.position.y, c.position.y + 1.1, dark, g, "metal")
	_vis(53.0, 75.5, UL + 1.1, UL + 1.15, c.position.y + 0.1, c.position.y + 1.0, _mat(Color(0.3, 0.9, 1.0), 0.3, 0.0, 1.0))
	for x: float in [56.0, 62.5, 69.0, 75.0]:
		_surveillance(Vector3(x, UL, 10.4), PI, g)
	# The giant screens, the throne on its dais.
	_vis(57.0, 77.0, UL + 2.0, CEIL - 1.0, c.end.y - 0.15, c.end.y - 0.05, screen_m)
	_sign("CONNECTICUT TOUR  ·  LIVE", Vector3(67, UL + 6.0, c.end.y - 0.2), Vector3(0, 0, -1), 60, Color(1, 1, 1), g)
	_sign("CONTESTANTS REMAINING: ONE", Vector3(67, UL + 3.8, c.end.y - 0.2), Vector3(0, 0, -1), 36, Color(1.0, 0.4, 0.4), g)
	_blk("Dais", 64.0, 70.0, UL, UL + 0.5, 19.0, c.end.y, _mat(Color(0.3, 0.1, 0.4), 0.5), g, "metal")
	_blk("Throne", 65.5, 68.5, UL + 0.5, UL + 2.0, 20.0, 21.8, _mat(Color(0.35, 0.1, 0.5), 0.4, 0.3), g, "metal")
	_vis(65.5, 68.5, UL + 2.0, UL + 5.5, 21.3, 21.8, _mat(Color(0.35, 0.1, 0.5), 0.4, 0.3))
	_vis(65.3, 68.7, UL + 5.5, UL + 5.9, 21.2, 21.9, gold)
	_vis(65.2, 65.6, UL + 0.5, UL + 2.8, 20.0, 21.8, gold)
	_vis(68.4, 68.8, UL + 0.5, UL + 2.8, 20.0, 21.8, gold)
	# The archive: three terminals (HARTFORD, MERIDEN, GROTON as they
	# stand), a pad in front of each; the sealed drawer on the west wall.
	var arc := [["HARTFORD", 53.0], ["MERIDEN", 56.5], ["GROTON", 60.0]]
	for a: Array in arc:
		var x: float = a[1]
		_blk("ArchiveTerminal", x - 1.0, x + 1.0, UL, UL + 1.6, 20.2, c.end.y, dark, g, "metal")
		_vis(x - 0.8, x + 0.8, UL + 1.6, UL + 2.6, 21.4, 21.6, screen_m)
		_sign(str(a[0]), Vector3(x, UL + 2.1, 21.35), Vector3(0, 0, -1), 22, Color(1, 1, 1), g)
		var pad := Marker3D.new()
		pad.name = "Archive" + str(a[0]).capitalize()
		pad.position = Vector3(x, UL, 17.5)
		pad.set_meta("pad", str(a[0]))
		pad.add_to_group("heit_pad", true)
		_own(pad, g)
		var lamp := _mi("Lamp", _cyl(1.1, 0.05, -1.0, 24), _mat(Color(0.5, 0.5, 0.6), 0.5, 0.0, 0.5), _at(Vector3(0, 0.05, 0)))
		pad.add_child(lamp)
		lamp.owner = _root
	_sign("THE ARCHIVE", Vector3(56.5, UL + 4.4, c.end.y - 0.2), Vector3(0, 0, -1), 40, Color(0.85, 0.6, 1.0), g)
	_blk("ArchiveCabinet", c.position.x, c.position.x + 1.4, UL, UL + 3.0, 15.5, 21.5, wood, g, "wood")
	var drawer := _mi("Drawer", _box(Vector3(1.2, 0.8, 4.0)), _mat(Color(0.35, 0.22, 0.12), 0.5), _at(Vector3(c.position.x + 1.0, UL + 1.4, 18.5)))
	drawer.add_to_group("heit_drawer", true)
	_own(drawer, g)
	_own(_mi("DrawerLock", _box(Vector3(0.1, 0.4, 0.4)), _mat(Color(1.0, 0.2, 0.2), 0.4, 0.0, 2.0), _at(Vector3(c.position.x + 1.62, UL + 1.4, 18.5))), drawer)
	# Monitors, control panels, a crate, the restricted-area turret.
	_monitor(Vector3(77.5, UL, 20.8), PI, "CONTESTANT #1", g)
	_monitor(Vector3(81.5, UL, 16.0), -PI * 0.5, "TOWER CAM", g)
	_monitor(Vector3(73.0, UL, 15.2), PI, "WORKSHOP CAM", g)
	_panel(Vector3(83.3, UL, 19.5), -PI * 0.5, "c1", g)
	_panel(Vector3(61.0, UL, 21.4), PI, "f1", g)
	_panel(Vector3(72.0, UL, 21.4), PI, "f2", g)
	_crate(Vector3(75, UL, 17.8), 0.2, g)
	_turret("c1", Vector3(67, -4.5, 15), "control", g)
	_ulight("CrLightA", Vector3(58, -5.0, 15), Color(0.85, 0.55, 1.0), 2.0, 20.0, g)
	_ulight("CrLightB", Vector3(76, -5.0, 15), Color(0.85, 0.55, 1.0), 2.0, 20.0, g)


## The service corridor from the workshop up to the control room (sealed
## until The Fall of Power, before Shen, opens it).
func _service(g0: Node) -> void:
	var g := _group("ServiceCorridor", g0)
	_floor("SvcFoot", Rect2(23.5, WSHOP.end.y + 0.5, 4.5, 6.0), FL, fac_floor, g, "concrete", 1.0)
	_pblock("SvcRamp", 28.0, 50.0, 9.0, 14.0, FL - 1.0, FL, UL, FL, UL, fac_floor, g, "metal")
	_blk("SvcWallS", 23.5, 50.0, FL - 1.0, CEIL, 14.0, 14.5, fac_wall, g, "metal")
	_blk("SvcWallW", 23.0, 23.5, FL - 1.0, CEIL, WSHOP.end.y + 0.5, 14.5, fac_wall, g, "metal")
	_blk("SvcGap", 28.0, 50.0, FL - 1.0, CEIL, WSHOP.end.y + 0.5, 9.0, fac_wall, g, "metal")
	_sign("SERVICE ACCESS  ·  CONTROL", Vector3(27.0, FL + 7.0, WSHOP.end.y - 0.02), Vector3(0, 0, -1), 34, Color(0.95, 0.75, 0.1), g)
	var door := _solid_box("ServiceDoor", Vector3(6.0, 6.0, 0.5), _at(Vector3(27.0, FL + 3.0, WSHOP.end.y + 0.25)), steel, g, "metal")
	door.add_to_group("heit_svc_door", true)
	for k in 6:
		_own(_mi("Stripe", _box(Vector3(0.5, 6.0, 0.52)), stripe if k % 2 == 0 else dark, _at(Vector3(-2.5 + k, 0, 0))), door)
	_ulight("SvcLight", Vector3(38, -8.0, 11.5), Color(0.95, 0.75, 0.4), 1.2, 16.0, g)


## The Final Arena: Height of Power.
func _final_arena(g0: Node) -> void:
	var g := _group("FinalArena", g0)
	var f := FARENA
	_floor("FaFloor", f, UL, fac_floor, g, "metal", 1.0)
	_blk("FaW", f.position.x - 0.5, f.position.x, UL - 1.0, CEIL, f.position.y - 0.5, f.end.y, fac_wall, g, "metal")
	_blk("FaE", f.end.x, f.end.x + 0.5, UL - 1.0, CEIL, f.position.y - 0.5, f.end.y, fac_wall, g, "metal")
	_blk("FaN", f.position.x - 0.5, f.end.x + 0.5, UL - 1.0, CEIL, f.position.y - 0.5, f.position.y, fac_wall, g, "metal")
	_vbox("FaCeil", f.position.x, f.end.x, CEIL - 0.5, CEIL - 0.3, f.position.y, f.end.y, dark, g)
	_sign("HEIGHT OF POWER", Vector3(70, UL + 7.0, f.position.y + 0.02), Vector3(0, 0, 1), 110, Color(0.85, 0.6, 1.0), g)
	# The circular platform: a ring of light round the core.
	_ring("ArenaRing", CORE, 11.0, 11.5, 0.04, 0.04, 0.0, neon, g, "metal", 48, false)
	_ring("ArenaRingIn", CORE, 6.0, 6.3, 0.04, 0.04, 0.0, _mat(Color(1.0, 0.3, 0.3), 0.4, 0.0, 1.8), g, "metal", 40, false)
	# The energy core: a column of light (solid), its pulse.
	_col_cyl("EnergyCore", 2.2, CEIL - UL, CORE + Vector3.UP * (CEIL - UL) * 0.5, g, "metal")
	var core_vis := _group("CoreLook", g)
	core_vis.add_to_group("heit_core", true)
	_own(_mi("Column", _cyl(1.6, CEIL - UL, -1.0, 24), _mat(Color(0.75, 0.4, 1.0), 0.3, 0.0, 3.5), _at(CORE + Vector3.UP * (CEIL - UL) * 0.5)), core_vis)
	for y: float in [0.5, 3.0, 5.5, 8.0]:
		_own(_mi("Ring", _cyl(2.3, 0.6, -1.0, 24), steel, _at(CORE + Vector3.UP * y)), core_vis)
	_ulight("CoreLight", CORE + Vector3.UP * 3.0, Color(0.75, 0.4, 1.0), 4.0, 24.0, g)
	var ch := _ehazard("CorePulse", CORE + Vector3.UP * 1.5, Vector3(5.5, 1.5, 5.5), g, {"dps": 34.0, "pulse_on": 1.0, "pulse_off": 4.0, "fx": "sparks"})
	ch.add_to_group("heit_core_hazard", true)
	# The rotating barrier (the level's script turns it round the core).
	var arm := AnimatableBody3D.new()
	arm.name = "BarrierArm"
	arm.sync_to_physics = true
	arm.transform = Transform3D(Basis.IDENTITY, CORE + Vector3(6.75, 0.5, 0))
	arm.set_meta("surface", "metal")
	var acs := CollisionShape3D.new()
	var abs_ := BoxShape3D.new()
	abs_.size = Vector3(6.5, 1.0, 0.8)
	acs.shape = abs_
	arm.add_child(acs)
	arm.add_child(_mi("Bar", _box(Vector3(6.5, 1.0, 0.8)), steel))
	for k in 5:
		arm.add_child(_mi("Stripe", _box(Vector3(0.6, 1.02, 0.82)), stripe, _at(Vector3(-2.6 + k * 1.3, 0, 0))))
	arm.add_child(_mi("Tip", _box(Vector3(0.3, 0.3, 0.84)), _mat(Color(1, 0.2, 0.2), 0.4, 0.0, 2.5), _at(Vector3(3.2, 0.55, 0))))
	arm.add_to_group("heit_arm", true)
	arm.set_meta("center", CORE)
	_own(arm, g)
	# The electrified walls (a control panel each).
	var ew := [["ew_w", Vector3(f.position.x + 1.0, UL + 1.2, f.get_center().y), Vector3(1.0, 1.2, f.size.y * 0.5)],
		["ew_e", Vector3(f.end.x - 1.0, UL + 1.2, f.get_center().y), Vector3(1.0, 1.2, f.size.y * 0.5)],
		["ew_n", Vector3(f.get_center().x, UL + 1.2, f.position.y + 1.0), Vector3(f.size.x * 0.5, 1.2, 1.0)],
		["ew_s", Vector3(62.5, UL + 1.2, f.end.y - 1.0), Vector3(6.5, 1.2, 1.0)]]
	for e: Array in ew:
		var h := _ehazard(str(e[0]), e[1], e[2], g, {"dps": 22.0, "pulse_on": 1.6, "pulse_off": 2.4, "fx": "sparks"})
		h.add_to_group("heit_ewall", true)
		h.set_meta("id", str(e[0]))
		var ext: Vector3 = e[2]
		var strip := _mi("Live", _box(Vector3(ext.x * 2.0, 0.06, ext.z * 2.0)), _mat(Color(0.4, 0.8, 1.0, 0.5), 0.3, 0.0, 1.6), _at(Vector3(0, -1.15, 0)))
		h.add_child(strip)
		strip.owner = _root
	_panel(Vector3(58.8, UL, -47), PI * 0.5, "ew_w", g)
	_panel(Vector3(81.2, UL, -47), -PI * 0.5, "ew_e", g)
	_panel(Vector3(75, UL, -52.2), 0.0, "ew_n", g)
	_panel(Vector3(59.5, UL, -27.5), PI * 0.5, "ew_s", g)
	# The emergency shutdown terminal, Shen's hydraulic platform.
	_blk("ShutdownConsole", SHUTDOWN.x - 1.5, SHUTDOWN.x + 1.5, UL, UL + 1.8, f.position.y + 0.2, f.position.y + 1.6, dark, g, "metal")
	_vis(SHUTDOWN.x - 1.2, SHUTDOWN.x + 1.2, UL + 1.8, UL + 2.0, f.position.y + 0.3, f.position.y + 1.5, _mat(Color(1.0, 0.2, 0.15), 0.4, 0.0, 2.2))
	_sign("EMERGENCY SHUTDOWN", Vector3(SHUTDOWN.x, UL + 3.0, f.position.y + 0.25), Vector3(0, 0, 1), 26, Color(1.0, 0.35, 0.3), g)
	var sd := Marker3D.new()
	sd.name = "ShutdownPad"
	sd.position = SHUTDOWN
	sd.set_meta("pad", "shutdown")
	sd.add_to_group("heit_pad", true)
	_own(sd, g)
	var sl := _mi("Lamp", _cyl(1.3, 0.05, -1.0, 24), _mat(Color(1.0, 0.25, 0.2), 0.4, 0.0, 1.2), _at(Vector3(0, 0.05, 0)))
	sd.add_child(sl)
	sl.owner = _root
	_vis(SHEN_PAD.x - 3.0, SHEN_PAD.x + 3.0, UL, UL + 0.06, SHEN_PAD.z - 3.0, SHEN_PAD.z + 3.0, _mat(Color(0.3, 0.1, 0.4), 0.4, 0.5))
	for s: float in [-1.0, 1.0]:
		_vis(SHEN_PAD.x + s * 3.0 - 0.15, SHEN_PAD.x + s * 3.0 + 0.15, UL, UL + 0.08, SHEN_PAD.z - 3.0, SHEN_PAD.z + 3.0, stripe)
	_vis(SHEN_PAD.x - 4.0, SHEN_PAD.x + 4.0, UL, CEIL - 0.5, f.position.y + 0.05, f.position.y + 0.3, _mat(Color(0.15, 0.15, 0.18), 0.5, 0.6))
	_sign("V", Vector3(SHEN_PAD.x, UL + 5.0, f.position.y + 0.32), Vector3(0, 0, 1), 160, Color(0.8, 0.5, 1.0), g)
	var sp := Marker3D.new()
	sp.name = "ShenPlatform"
	sp.transform = Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), SHEN_PAD)
	sp.add_to_group("heit_shen_pad", true)
	_own(sp, g)
	_turret("f1", Vector3(58, -4.5, -52), "final", g)
	_turret("f2", Vector3(82, -4.5, -52), "final", g)
	_ulight("FaLightA", Vector3(62, -5.0, -32), Color(0.85, 0.55, 1.0), 2.2, 22.0, g)
	_ulight("FaLightB", Vector3(78, -5.0, -46), Color(0.85, 0.55, 1.0), 2.2, 22.0, g)


func _wk_rail(p: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	p.add_child(cs)


## A hazard volume we can keep hold of (the arena kit's _hazard doesn't
## return it).
func _ehazard(node_name: String, center: Vector3, extent: Vector3, parent: Node, settings := {}) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/battle_hazard.gd"))
	a.set("kind", "damage")
	a.set("extent", extent)
	for k in settings:
		a.set(k, settings[k])
	a.position = center
	_own(a, parent)
	return a


## An automated defense turret (the level's script aims and fires it):
## `area` says when it's awake ("workshop": a decoy set it off; "control",
## "final": you're in its room).
func _turret(id: String, pos: Vector3, area: String, parent: Node) -> void:
	var t := Node3D.new()
	t.name = "Turret_" + id
	t.position = pos
	t.set_meta("id", id)
	t.set_meta("area", area)
	t.add_to_group("heit_turret", true)
	_own(t, parent)
	t.add_child(_mi("Mount", _box(Vector3(0.6, 2.0, 0.6)), dark, _at(Vector3(0, 1.0, 0))))
	var head := Node3D.new()
	head.name = "Head"
	t.add_child(head)
	head.add_child(_mi("Body", _box(Vector3(1.4, 1.0, 1.4)), steel))
	head.add_child(_mi("Barrel", _box(Vector3(0.3, 0.3, 1.6)), dark, _at(Vector3(0, -0.1, -1.2))))
	var lamp := _mi("Lamp", _box(Vector3(0.4, 0.2, 0.4)), _mat(Color(1.0, 0.2, 0.15), 0.4, 0.0, 0.3), _at(Vector3(0, 0.6, 0)))
	head.add_child(lamp)
	for n in t.find_children("*", "", true, false):
		n.owner = _root


# ================================================================ pickups
func _pickups(g0: Node) -> void:
	super._pickups(g0)
	var g := _group("TourItems", g0)
	# A few for the facility.
	_battle_pickup("weapon", Vector3(33, FL, -10), g)
	_battle_pickup("health", Vector3(62, FL, -2.5), g)
	_battle_pickup("weapon", Vector3(80, UL, -16), g)
	_battle_pickup("special", Vector3(70, UL, -29), g)
	# The level's finds.
	_titem("Plate8", "plate", 8, Vector3(54.5, UL, 14.5), g, true)
	_hitem("PowerMissiles", "power_missiles", Vector3(58.0, UL, 14.5), g, true)
	var fh := _titem("AtticHealth", "full_health", 1, Vector3(31.5, 0, 30.6), g, true)
	fh.set_meta("attic", true)
	_hitem("FinalHour", "final_hour", Vector3(18.0, 0, 28.6), g)
	_hitem("PowerTrip", "power_trip", Vector3(80.5, FL, ELEV.get_center().y), g)
	_hitem("MegaHealth", "mega_health", Vector3(ELEV.get_center().x, FL, ELEV.get_center().y), g, true)
	for c: Array in [["motor", Vector3(31, FL, -16)], ["chassis", Vector3(24, FL, 0)], ["module", Vector3(38, FL, 0)]]:
		var it := _hitem("Part_" + str(c[0]), "component", c[1], g, true)
		it.set("part", str(c[0]))


func _titem(node_name: String, kind: String, number: int, pos: Vector3, parent: Node, hidden := false) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/tour_item.gd"))
	a.set("kind", kind)
	a.set("number", number)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


func _hitem(node_name: String, kind: String, pos: Vector3, parent: Node, hidden := false) -> Area3D:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/tour/heitmann_item.gd"))
	a.set("kind", kind)
	a.set("hidden_until_shown", hidden)
	a.position = pos
	_own(a, parent)
	return a


# ================================================================ the AI's routes
func _navs(g0: Node) -> void:
	super._navs(g0)
	var g := g0.get_node("Nav")
	var Y := FL
	# Shen's facility: opened when the cellar wall goes (or Shen arrives).
	# [position, links, set, spawn allowed]
	var later := {
		"tu0": [Vector3(-19, BASE, -7), ["bE", "bSE", "bC", "tu1"], "facility", false],
		"tu1": [Vector3(-12, _y_tun(-12.0), -7), ["tu2"], "facility", false],
		"tu2": [Vector3(-5, _y_tun(-5.0), -7), ["tu3"], "facility", false],
		"tu3": [Vector3(2, _y_tun(2.0), -7), ["tu4"], "facility", false],
		"tu4": [Vector3(9, _y_tun(9.0), -7), ["wW"], "facility", false],
		"wW": [Vector3(20, Y, -7), ["wC"], "facility", true],
		"wC": [Vector3(33, Y, -8), ["wE", "wS"], "facility", true],
		"wE": [Vector3(46, Y, -9), ["tD"], "facility", true],
		"wS": [Vector3(28, Y, 3.5), [], "facility", true],
		"tD": [Vector3(53, Y, -9), ["tC", "r0"], "facility", true],
		"tC": [Vector3(61, Y, -8), ["tS"], "facility", true],
		"tS": [Vector3(69, Y, 3.5), [], "facility", true],
		"r0": [Vector3(52.5, Y, -21), ["r1"], "facility", false],
		"r1": [Vector3(60, _y_ramp(60.0), -21), ["r2"], "facility", false],
		"r2": [Vector3(66, _y_ramp(66.0), -21), ["r3"], "facility", false],
		"r3": [Vector3(72, _y_ramp(72.0), -21), ["u1"], "facility", false],
		"u1": [Vector3(80, UL, -21), ["f0"], "facility", false],
		"u2": [Vector3(80, UL, -8), ["u3"], "facility", false],
		"u3": [Vector3(80, UL, 3), ["c0"], "facility", false],
		"c0": [Vector3(80, UL, 12), ["c1"], "facility", false],
		"c1": [Vector3(70, UL, 13.5), ["c2"], "facility", false],
		"c2": [Vector3(60, UL, 13.5), ["c3"], "facility", false],
		"c3": [Vector3(53, UL, 11.5), [], "facility", false],
		"f0": [Vector3(80, UL, -29.5), ["f1", "f4", "fd"], "facility", false],
		# (out of the final arena's wide door straight down onto the ramp)
		"fd": [Vector3(75.5, UL, -26.5), ["r3b"], "facility", false],
		"r3b": [Vector3(70, _y_ramp(70.0), -21.5), ["r2"], "facility", false],
		# (in front of the vents and in them: a way back out for a car that
		# wanders in)
		"vm1": [Vector3(VENTS[0], Y, 5), ["vm2", "vi1"], "facility", false],
		"vm2": [Vector3(VENTS[1], Y, 5), ["vm3", "vi2"], "facility", false],
		"vm3": [Vector3(VENTS[2], Y, 5), ["tS", "vi3"], "facility", false],
		"vi1": [Vector3(VENTS[0], Y, 11.5), [], "facility", false],
		"vi2": [Vector3(VENTS[1], Y, 11.5), [], "facility", false],
		"vi3": [Vector3(VENTS[2], Y, 11.5), [], "facility", false],
		"f1": [Vector3(81, UL, -39), ["f2"], "facility", false],
		"f2": [Vector3(70, UL, -51), ["f3"], "facility", false],
		"f3": [Vector3(59, UL, -39), ["f4"], "facility", false],
		"f4": [Vector3(61, UL, -31), [], "facility", false],
		# The service corridor (The Fall of Power, before Shen).
		"sc0": [Vector3(27, Y, 5), ["wS", "wC", "sc1"], "shortcut", false],
		"sc1": [Vector3(26, Y, 11.5), ["sc2"], "shortcut", false],
		"sc2": [Vector3(34, _y_svc(34.0), 11.5), ["sc3"], "shortcut", false],
		"sc3": [Vector3(40, _y_svc(40.0), 11.5), ["sc4"], "shortcut", false],
		"sc4": [Vector3(46, _y_svc(46.0), 11.5), ["c3"], "shortcut", false],
		# Behind the clock.
		"k0": [Vector3(23.5, 0, CLOCK_Z), ["pN", "k1"], "clock", false],
		"k1": [Vector3(18, 0, CLOCK_Z), ["k2"], "clock", false],
		"k2": [Vector3(18, 0, 27.5), [], "clock", false],
		# Down the fallen attic floor into the parlor.
		"at0": [Vector3(31.5, UP, 5), ["bE1", "bE4", "at1"], "attic", false],
		"at1": [Vector3(31.5, _y_attic(13.4), 13.4), ["at2"], "attic", false],
		"at2": [Vector3(31.5, _y_attic(18.4), 18.4), ["at3"], "attic", false],
		"at3": [Vector3(31.5, _y_attic(23.4), 23.4), ["at4"], "attic", false],
		"at4": [Vector3(31.5, 0, 29.5), ["pS"], "attic", false],
	}
	for id in later:
		var m := Marker3D.new()
		m.name = "Nav_" + id
		m.position = later[id][0]
		m.set_meta("id", id)
		m.set_meta("links", PackedStringArray(later[id][1]))
		m.set_meta("tour_set", later[id][2])
		m.set_meta("no_spawn", not bool(later[id][3]))
		m.add_to_group("tour_nav_later", true)
		_own(m, g)


func _y_tun(x: float) -> float:
	return BASE + (FL - BASE) * (x + 15.6) / (WSHOP.position.x + 15.6)


func _y_ramp(x: float) -> float:
	return FL + (UL - FL) * (x - 54.0) / 22.0


func _y_svc(x: float) -> float:
	return FL + (UL - FL) * (x - 28.0) / 22.0


func _y_attic(z: float) -> float:
	return UP - (z - ATTIC.position.y) * tan(asin(UP / ATTIC.size.y))
