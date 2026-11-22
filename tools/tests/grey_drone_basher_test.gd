extends SceneTree
## (Nov 22, Rauel: design/nov22-grey-drone-basher.md, Q27/Q36) Grey's drone
## in every Basher Park, each visit (start countdown, last 10 s, big-combo
## watch, cheer): the whole drone and tablet on screen, in the top half, and
## whether anything hides him (reported, allowed only at the 9 m limit).
##   xvfb-run -a -s "-screen 0 960x540x24" godot --path . --resolution 960x540 \
##     --rendering-driver opengl3 --fixed-fps 60 -s res://tools/tests/grey_drone_basher_test.gd
## env PARKS="airport,mall" to check only some.
const PARKS := ["airport", "high_school", "mall", "meriden_skatepark", "east_haven",
	"daffodil", "cheshire_skatepark", "orange", "twain"]
const MODES := ["count", "final", "watch", "cheer"]
const WAIT := 50   # frames for a visit to arrive and settle (arrival 0.55 s)

var parks: Array = []
var pi := 0
var mi := 0
var f := 0
var mgr: Node
var d: RaceDrone
var fails := 0
var hidden := 0


func _initialize() -> void:
	RaceSetup.mode = "basher"
	var only := OS.get_environment("PARKS")
	parks = Array(only.split(",", false)) if only != "" else PARKS.duplicate()
	_load()


func _load() -> void:
	mgr = null
	mi = 0
	f = 0
	change_scene_to_file("res://scenes/basher/%s.tscn" % parks[pi])


func _make(mode: String) -> void:
	var car: RCCar = mgr.car
	var cd: Variant = mgr.get("_count_drone")
	if mode != "count" and cd and is_instance_valid(cd):
		(cd as Node).queue_free()
		mgr.set("_count_drone", null)
	match mode:
		"count":
			d = cd as RaceDrone
		"final":
			d = RaceDrone.show_final(car, 7)
		"watch", "cheer":
			d = RaceDrone.show_watch(car, "26,500")
	if d == null:
		return
	d.lift = StuntManager.DRONE_LIFT
	d.basher = true
	if mode == "cheer":
		d.cheer()


func _check(mode: String) -> void:
	var name := "%s/%s" % [parks[pi], mode]
	if d == null or not is_instance_valid(d):
		print("  %-26s NO DRONE" % name)
		fails += 1
		return
	var cam := d._view_cam()
	var vs := root.get_visible_rect().size
	var top := cam.unproject_position(d.global_position + Vector3.UP * RaceDrone.FAR_ROTORS)
	var bot := cam.unproject_position(d.global_position + Vector3.DOWN * RaceDrone.FAR_TABLET)
	var ahead: Vector3 = d.global_position - (mgr.car as RCCar).global_position
	ahead.y = 0.0
	var ok := top.y >= 0.0 and bot.y <= vs.y * 0.5 and top.x > 0.0 and top.x < vs.x \
		and not cam.is_position_behind(d.global_position)
	var space := d.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for c in get_nodes_in_group("cars"):
		if c is CollisionObject3D:
			ex.append((c as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, d.global_position)
	q.exclude = ex
	var blocked := not space.intersect_ray(q).is_empty()
	if blocked:
		hidden += 1
		if ahead.length() > RaceDrone.FAR_MIN + 0.5:
			ok = false   # hidden while he could still have come closer
	print("  %-26s %s  %.1f m out, %.1f m up, screen y %d..%d of %d%s" % [name,
		"ok  " if ok else "FAIL", ahead.length(), d.global_position.y - (mgr.car as RCCar).global_position.y,
		int(top.y), int(bot.y), int(vs.y), "  (hidden)" if blocked else ""])
	if not ok:
		fails += 1


func _process(_dt: float) -> bool:
	f += 1
	if mgr == null:
		mgr = current_scene.find_child("StuntManager", true, false) if current_scene else null
		f = 0
		return false
	if f == 30 + mi * (WAIT + 5):
		_make(MODES[mi])
	if f == 30 + mi * (WAIT + 5) + WAIT:
		_check(MODES[mi])
		mi += 1
		if mi >= MODES.size():
			pi += 1
			if pi >= parks.size():
				print("GREY DRONE BASHER TEST: %s (%d hidden at the 9 m limit)" % ["ok" if fails == 0 else "%d FAILED" % fails, hidden])
				return true
			_load()
	return false
