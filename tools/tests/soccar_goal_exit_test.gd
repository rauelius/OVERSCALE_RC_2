extends SceneTree
## Bots must escape all four rounded goal back corners using normal controls.
var main: Node
var mgr: SocManager
var car: RCCar
var ai: SocAI
var frame := 0
var corner := -1
var age := 0
var escaped := false
var fails := 0

func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 1
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)

func _place() -> void:
	var sx := -1.0 if corner < 2 else 1.0
	var sz := -1.0 if corner % 2 == 0 else 1.0
	car.global_transform = Transform3D(Basis.looking_at(Vector3(sx, 0, sz).normalized(), Vector3.UP), Vector3(sx * 57, 1.0, sz * 8))
	car.freeze()
	(mgr.rigs[car] as SocRig).reset_motion()
	car.controls_enabled = true
	car._set_boost(33)
	ai.team = 0 if sx < 0 else 1
	ai.role = "attack"
	ai._reverse_t = 0
	ai._stuck_t = 0
	ai._rng.seed = 1234
	age = 0
	escaped = false

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		mgr = main.get_node("SocManager")
		mgr.set_physics_process(false)
		mgr.camera.set_physics_process(false)
		car = mgr.human
		for c in mgr.cars:
			if c == car:
				continue
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.collision_layer = 0
			c.collision_mask = 0
			c.visible = false
			c.global_position = Vector3(0, -200, 0)
		mgr.ball.freeze = true
		mgr.ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
		car.bot = true
		ai = SocAI.new()
		car.add_child(ai)
		ai.rig = mgr.rigs[car]
		ai.ball = mgr.ball
		ai.manager = mgr
		corner = 0
		_place()
	if corner >= 0:
		age += 1
		if absf(car.global_position.x) < 48 and car.global_position.y > -1:
			escaped = true
		if age == 600:
			print(("PASS " if escaped else "FAIL ") + "bot exits goal corner %d within ten seconds; final %s" % [corner, car.global_position.round()])
			if not escaped:
				fails += 1
			corner += 1
			if corner == 4:
				print("GOAL EXIT: %d failed" % fails)
				quit(1 if fails else 0)
			else:
				_place()
	return false
