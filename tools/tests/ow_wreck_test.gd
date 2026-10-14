extends SceneTree
## Breakable open-world buildings (OWWrecks + destruction/, Oct 14), headless.
## A flat lot with two plain town blocks (a low one and a tall one) laid out
## as tools/openworld/build_town.gd makes them, and the player's car ramming
## each one flat out (backing off and going again) until it comes down.
## Checks:
##   - the first hit swaps the block for a breakable building and breaks
##     some of it (and the swap is quick)
##   - a building comes down after a few full-speed hits, not one
##   - the rubble doesn't stop the car: it can drive through where it stood
##   - the physics frame stays reasonable while it all falls
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/ow_wreck_test.gd

const RUN_UP := 45.0
var world: Node3D
var town: Node3D
var wrecks: Node3D
var car: RCCar
var f := 0
var fails := 0
var target := 0               # which block
var rams := 0
var phase := "drive"
var phase_f := 0
var hits_before := 0
var closing_seen := 0.0
var results: Array = []       # [rams to collapse, first hit broke n]
var first_broke := -1
var worst_phys_ms := 0.0
var through_start := Vector3.ZERO
const BLOCKS := [
	[Vector3(0, 0, 0), Vector3(6.0, 6.5, 5.0), Color(0.62, 0.3, 0.24)],
	[Vector3(30, 0, 0), Vector3(6.5, 19.5, 6.0), Color(0.78, 0.72, 0.6)],
]


func _initialize() -> void:
	world = Node3D.new()
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar car: Node\n"
	gs.reload()
	world.set_script(gs)
	root.add_child(world)
	var ground := StaticBody3D.new()
	var gcs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(400, 1, 400)
	gcs.shape = gb
	gcs.position.y = -0.5
	ground.add_child(gcs)
	world.add_child(ground)
	town = Node3D.new()
	town.name = "Town"
	world.add_child(town)
	var buf := PackedFloat32Array()
	var body := StaticBody3D.new()
	body.name = "Solid_0_0"
	body.set_meta("ow_blocks", true)
	town.add_child(body)
	for k in BLOCKS.size():
		var at: Vector3 = BLOCKS[k][0]
		var sz: Vector3 = BLOCKS[k][1]
		var col: Color = BLOCKS[k][2]
		var b := Basis.from_scale(sz)
		var o := at + Vector3(0, sz.y * 0.5 - 1.5, 0)
		buf.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, col.r, col.g, col.b, 1.0]))
		var cs := CollisionShape3D.new()
		cs.name = "B%d" % k
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		cs.position = o
		body.add_child(cs)
	var mmi := ScatterMesh.new()
	mmi.name = "Blocks_0_0"
	mmi.mesh_res = BoxMesh.new()
	mmi.with_colors = true
	mmi.chunked = false
	mmi.data = buf
	town.add_child(mmi)
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	world.add_child(car)
	world.set("car", car)
	car.bot = true
	wrecks = (load("res://scripts/openworld/ow_wrecks.gd") as Script).new() as Node3D
	town.add_child(wrecks)
	wrecks.call("setup", world, town)
	_start_run()


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


## The car RUN_UP in front (+z) of the target block, facing it.
func _start_run() -> void:
	var at: Vector3 = BLOCKS[target][0]
	# Square on to a ground-floor section of the front wall that's still
	# standing, nearest the middle (a car half in a hole glances off its
	# edge, which is fair, but isn't what this measures).
	var off := 0.6
	var s := _structure()
	if s:
		var best := INF
		for c: RigidBody3D in s.get("chunks"):
			var lp: Vector3 = c.get("initial_position")
			if c.get("anchored") and not c.get("released") and lp.z > 0.5 and absf(lp.x) < best:
				best = absf(lp.x)
				off = lp.x
	car.warp_to(Transform3D(Basis.IDENTITY, at + Vector3(off, 0.6, RUN_UP)))
	# (The car's wall-hit cool-down is in real milliseconds; headless runs
	# faster than real time.)
	car.set("_wall_cool", 0)
	phase = "drive"
	phase_f = f
	hits_before = int(wrecks.get("hits"))


func _structure() -> Node3D:
	for s: Node3D in wrecks.get("structures"):
		if s.global_position.distance_to(BLOCKS[target][0]) < 3.0:
			return s
	return null


func _physics_process(_d: float) -> bool:
	f += 1
	worst_phys_ms = maxf(worst_phys_ms, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	match phase:
		"drive":
			car.bot_input = {"accelerate": 1.0}
			car.set("_wall_cool", 0)
			closing_seen = maxf(closing_seen, -car.velocity.z)
			if int(wrecks.get("hits")) > hits_before:
				rams += 1
				print("    ram %d at %.1f broke %d" % [rams, closing_seen, int(wrecks.get("last_broke"))])
				var s := _structure()
				if rams == 1 and s:
					var n := 0
					for c: RigidBody3D in s.get("chunks"):
						if c.get("released"):
							n += 1
					first_broke = n
					print("  block %d: first hit at %.1f broke %d of %d sections (swap %.1f ms)" % [target, closing_seen, n, (s.get("chunks") as Array).size(), float(wrecks.get("swap_ms"))])
				phase = "wait"
				phase_f = f
			elif f - phase_f > 590 and f - phase_f < 600:
				print("    stuck? car ", car.global_position, " v ", car.velocity, " floor ", car.is_on_floor())
				for ci in car.get_slide_collision_count():
					var sc := car.get_slide_collision(ci)
					print("      ", sc.get_collider(), " n ", sc.get_normal(), " meta ", (sc.get_collider() as Node).get_meta_list() if sc.get_collider() is Node else [])
			elif f - phase_f > 600:
				_ok(false, "the car reached block %d (ram %d)" % [target, rams + 1])
				quit(1)
		"wait":
			car.bot_input = {}
			if f - phase_f > 90:
				var s := _structure()
				if s and bool(s.get("collapse_started")):
					print("  block %d came down on ram %d" % [target, rams])
					results.append([rams, first_broke])
					phase = "settle"
					phase_f = f
				elif rams >= 8:
					results.append([99, first_broke])
					phase = "settle"
					phase_f = f
				else:
					_start_run()
		"settle":
			if f - phase_f > 150:
				# Drive straight through where it stood.
				var at: Vector3 = BLOCKS[target][0]
				car.warp_to(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.6, RUN_UP * 0.6)))
				through_start = car.global_position
				phase = "through"
				phase_f = f
		"through":
			car.bot_input = {"accelerate": 1.0}
			var at: Vector3 = BLOCKS[target][0]
			if car.global_position.z < at.z - 8.0 or f - phase_f > 360:
				_ok(car.global_position.z < at.z - 8.0, "block %d: the car drove through where it stood (rubble doesn't stop it)" % target)
				target += 1
				rams = 0
				first_broke = -1
				closing_seen = 0.0
				if target >= BLOCKS.size():
					_finish()
				else:
					_start_run()
	return false


func _finish() -> void:
	for k in results.size():
		_ok(results[k][1] > 0, "block %d: the first full-speed hit broke sections (%d)" % [k, results[k][1]])
		_ok(results[k][0] >= 2 and results[k][0] <= 5, "block %d: came down after a few hits, not one (%d)" % [k, results[k][0]])
	_ok(float(wrecks.get("swap_ms")) < 40.0, "swapping a block for a breakable building is quick (%.1f ms)" % float(wrecks.get("swap_ms")))
	_ok(int(wrecks.get("broken")) == BLOCKS.size(), "both counted as brought down (%d)" % int(wrecks.get("broken")))
	print("  worst physics frame %.1f ms" % worst_phys_ms)
	_ok(worst_phys_ms < 40.0, "the physics frame stays reasonable while it falls (%.1f ms headless)" % worst_phys_ms)
	print("OW WRECK TEST: %d failed" % fails)
	quit(1 if fails else 0)
