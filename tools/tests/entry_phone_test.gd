extends SceneTree
## (Nov 19, Rauel) The "Entry Phone" setting: what each heavy level drops.
## Loads Inda-Zone, Jesters Courtyard, Wolf Forest and Backyard Canyon on
## Entry Phone and counts what stopped drawing (and checks every collision
## stays), then Jesters on Phone-Class (nothing trimmed there).
## Run: godot --headless -s tools/tests/entry_phone_test.gd
const LEVELS := ["zen_leaf", "jesters_courtyard", "foxwood_casino", "backyard_canyon", "elm_city_spiral"]
var S: Node
var i := 0
var f := 0
var main: Node
var fails := 0
var phase := "entry"
var shapes := 0

func _initialize() -> void:
	S = root.get_node("Settings")
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"

var started := false

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _load() -> void:
	f = 0
	main = load("res://scenes/tracks/%s.tscn" % LEVELS[i]).instantiate()
	root.add_child(main)

func _tris(m: Mesh) -> int:
	return m.get_faces().size() / 3 if m else 0

func _process(_d: float) -> bool:
	if not started:   # (after the Settings autoload has loaded its file)
		started = true
		S.set("quality", "entry")
		_load()
		return false
	f += 1
	if f < 20:
		return false
	var hidden := {}
	var tris_cut := 0
	var tris_all := 0
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var t := 0
		if n is MeshInstance3D:
			t = _tris((n as MeshInstance3D).mesh)
		tris_all += t
		if n.has_meta("pr_entry"):
			var k := str(main.get_path_to(n)).get_slice("/", 0)
			hidden[k] = int(hidden.get(k, 0)) + 1
			tris_cut += t
	var lamps_on := 0
	for l in main.find_children("*", "OmniLight3D", true, false):
		# (Lights a script switches, like the pinball bumpers' flash, are
		# gameplay feedback and stay.)
		if (l as Light3D).visible and not S.call("_moves", l) and l.get_parent().get_script() == null:
			lamps_on += 1
	var shapes_now := main.find_children("*", "CollisionShape3D", true, false).size()
	print("%s [%s]: hidden %s; %d of %d mesh tris cut; lamps lit %d; collision shapes %d" % [LEVELS[i], phase, hidden, tris_cut, tris_all, lamps_on, shapes_now])
	if phase == "entry":
		check(lamps_on == 0, "%s: no scenery lamps light anything" % LEVELS[i])
		match LEVELS[i]:
			"zen_leaf":
				check(int(hidden.get("MergedDressing", 0)) > 10, "Inda-Zone: plants away from the road gone")
			"jesters_courtyard":
				check(int(hidden.get("Cabinets", 0)) > 300, "Jesters: the cabinets' extras gone (%d)" % int(hidden.get("Cabinets", 0)))
				shapes = shapes_now
			"foxwood_casino":
				check(int(hidden.get("CasinoFloor", 0)) > 20, "Wolf Forest: slot machines out of reach gone")
		var cam := root.get_viewport().get_camera_3d()
		if cam:
			check(cam.far <= 250.0, "%s: draws out to 250 m (%.0f)" % [LEVELS[i], cam.far])
	else:
		check(hidden.is_empty(), "Phone-Class: nothing trimmed")
		check(shapes_now == shapes, "the same collisions on both settings (%d)" % shapes_now)
		print("ENTRY_PHONE %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
		quit(1 if fails else 0)
		return true
	main.queue_free()
	i += 1
	if i >= LEVELS.size():
		phase = "phone"
		S.set("quality", "phone")
		i = 1   # Jesters again on Phone-Class
	_load.call_deferred()
	return false
