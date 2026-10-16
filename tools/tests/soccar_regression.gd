extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tools/tests/soccar_regression.gd
## Isolated checks for airborne resources, match expiry, pinches, roles and
## all four goal approach edges. Does not save records or settings.
var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var frame := 0
var fails := 0
var edge_min := 0.0
var edge := -1

func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 3
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)

func _ok(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		fails += 1

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		mgr = main.get_node("SocManager")
		car = mgr.human
		rig = mgr.rigs[car]
		for c in mgr.cars:
			c.set_physics_process(false)
			c.visible = false
			for child in c.get_children():
				child.set_physics_process(false)
		car.bot = true
		car.controls_enabled = true
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 12, 0))
		car.velocity = Vector3.ZERO
		car.move_and_slide()
		car.on_magnetic = false
		car._bot_now = {"boost": 1.0}
		car._set_boost(100)
		car._update_speed(0.0, false, 1.0 / 60.0)
		rig._physics_process(1.0 / 60.0)
		_ok(absf(car.boost - 99.445) < 0.001, "air boost drains once per tick")
		_ok(car.velocity.z < -rig.air_boost_accel() / 60.0 * 0.99, "air boost supplies nose-directed thrust")
		for tick in 179:
			car._update_speed(0.0, false, 1.0 / 60.0)
			rig._physics_process(1.0 / 60.0)
		_ok(absf(car.boost - 0.1) < 0.001, "full air boost lasts approximately three seconds")
		car.velocity = Vector3.ZERO
		car._update_speed(0.0, false, 1.0 / 60.0)
		rig._physics_process(1.0 / 60.0)
		_ok(car.boost == 0.0 and absf(car.velocity.z + 0.1 / car.boost_drain_rate * rig.air_boost_accel()) < 0.001, "last boost fraction cannot provide a full tick of thrust")
		car._bot_now = {}
		car.freeze()
		mgr.score = [1, 0]
		_expire_airborne()
	if frame == 240:
		_ok(mgr.state == "over", "airborne expiry ends on landing when a team leads")
		mgr.score = [0, 0]
		_expire_airborne()
	if frame == 480:
		_ok(mgr.overtime, "airborne expiry enters overtime on landing when tied")
		mgr.set_physics_process(false)
		mgr.ball.set_physics_process(false)
		mgr.ball.freeze = true
		_test_pinches()
		_test_roles()
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var ray := PhysicsRayQueryParameters3D.create(Vector3(sx * 47, 0.2, sz * 10), Vector3(sx * 47, 0.2, sz * 14), 1)
				var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
				_ok(not hit.is_empty(), "goal-side collision closes the under-fillet cavity")
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var target := SocField.clamp_drive_target(Vector3(sx * 80, 0, sz * 80))
				_ok(absf(target.x) < 45 and absf(target.z) < 37, "AI target stays inside rounded corner")
		_ok(SocField.clamp_drive_target(Vector3(55, 0, 0)).x == 55, "AI can reach goal interior")
	if frame >= 481 and frame < 961:
		var next_edge := (frame - 481) / 120
		if int(next_edge) != edge:
			if edge >= 0:
				_ok(edge_min > -1, "goal approach edge %d contains the car (min y %.2f)" % [edge, edge_min])
			edge = int(next_edge)
			_start_edge()
		edge_min = minf(edge_min, car.global_position.y)
	if frame == 961:
		_ok(edge_min > -1, "goal approach edge %d contains the car (min y %.2f)" % [edge, edge_min])
		main.queue_free()
	if frame == 963:
		print("SOCCAR regression: %d failed" % fails)
		quit(1 if fails else 0)
	return false

func _expire_airborne() -> void:
	mgr.overtime = false
	mgr.zero_ball = false
	mgr.state = "play"
	mgr.time_left = 0.01
	mgr.ball.freeze = false
	mgr.ball.reset_to(Vector3(0, 8, 0))
	mgr.ball.global_basis = Basis(Vector3.RIGHT, 1.2)
	mgr.ball.angular_velocity = Vector3(3, 1, 2)

func _test_pinches() -> void:
	var a := mgr.cars[0]
	var b := mgr.cars[1]
	a.visible = true
	b.visible = true
	a.global_transform = Transform3D(Basis.IDENTITY, Vector3(-2, 10, 0))
	b.global_transform = Transform3D(Basis.IDENTITY, Vector3(2, 10, 0))
	a.velocity = Vector3(30, 0, 0)
	b.velocity = Vector3(-30, 0, 0)
	mgr.ball.cars = [a, b]
	mgr.ball.reset_to(Vector3(0, 10.45, 0))
	mgr.ball._resolve_car_contacts()
	var v := mgr.ball.linear_velocity
	var p := mgr.ball.global_position
	mgr.ball.cars = [b, a]
	mgr.ball.reset_to(Vector3(0, 10.45, 0))
	mgr.ball._resolve_car_contacts()
	_ok(v.distance_to(mgr.ball.linear_velocity) < 0.001 and p.distance_to(mgr.ball.global_position) < 0.001, "pinch independent of car list order")
	_ok(mgr.ball.linear_velocity.length() <= SocBall.MAX_SPEED, "contact speed is capped immediately")
	# A car upside down on top of the ball (a mirrored kickoff dodge) must not
	# push it through the floor (Oct 13: it did).
	mgr.ball.cars = [a]
	var lowest := 99.0
	for dy in [2.2, 2.6, 3.0, 3.4]:
		for dx in [-1.4, -0.6, 0.0, 0.6, 1.4]:
			mgr.ball.reset_to(Vector3(0, SocBall.RADIUS, 0))
			a.global_transform = Transform3D(Basis(Vector3.FORWARD, PI) * Basis(Vector3.UP, PI * 0.5), Vector3(dx, dy, 0))
			a.velocity = Vector3(0, -20, 0)
			mgr.ball._resolve_car_contacts()
			lowest = minf(lowest, mgr.ball.global_position.y)
	_ok(lowest > SocBall.RADIUS * 0.5, "a car on top of the ball can't push it through the floor (lowest %.2f)" % lowest)
	mgr.ball.cars = []
	a.visible = false
	b.visible = false

func _test_roles() -> void:
	var a := mgr.cars[1]
	var b := mgr.cars[2]
	a.visible = true
	b.visible = true
	mgr.ball.reset_to(Vector3(0, 2, 0))
	a.global_position = Vector3(-10, 0.6, 0)
	b.global_position = Vector3(-11, 0.6, 0)
	mgr._kickoff_touched = true
	mgr._attackers.clear()
	mgr._tick_roles(1.0)
	b.global_position.x = -9
	mgr._tick_roles(1.0)
	_ok((a.get_node("SocAI") as SocAI).role == "attack", "small distance changes retain the attacker")
	b.global_position.x = -3
	mgr._tick_roles(1.0)
	_ok((b.get_node("SocAI") as SocAI).role == "attack", "clearly closer teammate takes over")
	a.visible = false
	b.visible = false

func _start_edge() -> void:
	var sx := -1.0 if edge < 2 else 1.0
	var sz := -1.0 if edge % 2 == 0 else 1.0
	var at := Vector3(sx * 47.0, 0.6, sz * 9.0)
	var xf := Transform3D(Basis.looking_at(Vector3(0, 0, sz), Vector3.UP), at)
	car.warp_to(xf)
	car.bot_input = {"accelerate": 1.0, "boost": 1.0}
	car.speed = 30
	car.velocity = Vector3(0, 0, sz * 30)
	car._set_boost(100)
	car.controls_enabled = true
	car.visible = true
	car.set_physics_process(true)
	rig.set_physics_process(true)
	edge_min = car.global_position.y
