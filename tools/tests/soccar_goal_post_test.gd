extends SceneTree
## Cars driven hard (boost on) through the goal-post area, from inside the
## mouth heading out past the post and from beside the goal heading in, at
## three angles toward the end wall, at every post: none may drop below the
## floor or end up behind the goal's walls. (Oct 13: with the goals' bigger
## curves, cars got in under the floor curve at the post and out behind the
## goal; SocField.round_goal_interiors now seals those hollows.)
##   godot --headless --path . --fixed-fps 60 --script res://tools/tests/soccar_goal_post_test.gd
var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var f := 0
var runs: Array = []
var run := -1
var age := 0
var min_y := 99.0
var fails: Array = []


func _initialize() -> void:
	SocManager.practice = true
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)
	var gz := SocField.GOAL_W * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for ang in [0.0, 30.0, 60.0]:
				for x in [44.0, 46.5, 48.5]:
					runs.append([sx, sz, x, "in", gz - 3.0, ang])
				# (Beside the goal, starts stay off the end-wall curve.)
				for x in [42.0, 44.5]:
					runs.append([sx, sz, x, "out", gz + 3.0, ang])


func _physics_process(_d: float) -> bool:
	f += 1
	if f < 30:
		return false
	if mgr == null:
		mgr = main.get_node("SocManager")
		mgr.set_physics_process(false)
		mgr.ball.freeze = true
		mgr.ball.reset_to(Vector3(0, -50, 0))
		car = mgr.human
		rig = mgr.rigs[car]
		car.bot = true
		_next()
		return false
	age += 1
	min_y = minf(min_y, car.global_position.y)
	if age >= 100:
		var p := car.global_position
		var behind := absf(p.x) > SocField.L * 0.5 + 0.5 and absf(p.z) > SocField.GOAL_W * 0.5 + 0.5
		if min_y < -0.8 or behind:
			fails.append("%s -> %s" % [str(runs[run]), p.snappedf(0.1)])
		_next()
	return false


func _next() -> void:
	run += 1
	if run >= runs.size():
		for x in fails:
			print("FAIL ", x)
		print("GOAL POSTS: %d runs, %d failed" % [runs.size(), fails.size()])
		quit(1 if fails else 0)
		return
	var r: Array = runs[run]
	var sx: float = r[0]
	var sz: float = r[1]
	# "in": from inside the mouth, out past the post; "out": from beside the
	# goal, in toward the mouth. The angle tilts it toward the end wall.
	var along := Vector3(0, 0, sz) if r[3] == "in" else Vector3(0, 0, -sz)
	var tilt := deg_to_rad(float(r[5]))
	var dir := (along * cos(tilt) + Vector3(sx, 0, 0) * sin(tilt)).normalized()
	car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(sx * float(r[2]), 0.6, sz * float(r[4]))))
	rig.reset_motion()
	car.bot_input = {"accelerate": 1.0, "boost": 1.0}
	car.speed = 28.0
	car.velocity = dir * 28.0
	car._set_boost(100)
	car.controls_enabled = true
	age = 0
	min_y = car.global_position.y
