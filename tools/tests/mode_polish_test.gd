extends SceneTree
## Targeted Soc-Car contact, goal geometry, combat cover and stunt transitions.
var main: Node
var frame := 0
var fails := 0
var stunt_car: RCCar
var stunt: StuntRig
var shooter: RCCar
var victim: RCCar
var cover: StaticBody3D
var soc_mgr: SocManager
var ram_car: RCCar
var ram_victim: RCCar

func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 1
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)

func _ok(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		fails += 1

func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.global_position = at
	return body

func _car(at: Vector3) -> RCCar:
	var c := load("res://scenes/car.tscn").instantiate() as RCCar
	c.use_garage = false
	root.add_child(c)
	c.global_position = at
	c.set_physics_process(false)
	c.bot = true
	c.controls_enabled = true
	c._bot_now = {}
	return c

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		var mgr := main.get_node("SocManager") as SocManager
		soc_mgr = mgr
		mgr.set_physics_process(false)
		for c in mgr.cars:
			c.set_physics_process(false)
			for child in c.get_children():
				child.set_physics_process(false)
		var a := mgr.cars[0]
		var b := mgr.cars[1]
		a.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		b.global_position = Vector3(0, 10, -2)
		mgr._demo_guard.clear()
		a.speed = 34
		_ok(not mgr.can_demolish(a, b, Vector3(0, 0, -2)), "proximity alone cannot demolish a car")
		_ok(not mgr.can_demolish(a, b, Vector3(0, 0, -2), 3), "low closing speed cannot demolish alongside cars")
		_ok(not mgr.can_demolish(a, b, Vector3(2, 0, 0), 34), "sideways contact cannot trigger a frontal demolition")
		_ok(mgr.can_demolish(a, b, Vector3(0, 0, -2), 34), "fast frontal closing contact permits demolition")
		mgr._demo_guard[b] = 2.0
		_ok(not mgr.can_demolish(a, b, Vector3(0, 0, -2), 34), "newly spawned car is protected")
		mgr._demo_guard.clear()
		a.speed = SocRig.DRIVE_SPEED
		_ok(not mgr.can_demolish(a, b, Vector3(0, 0, -2), 34), "normal driving speed cannot demolish")
		var rig := mgr.rigs[a] as SocRig
		_ok(a.max_speed == SocRig.DRIVE_SPEED and a.boost_speed == SocRig.BOOST_BASE and a.acceleration == SocRig.ACCEL and a.gravity == 32, "Soc-Car has independent slower, heavier tuning")
		a.velocity = Vector3(0, 6, -14)
		rig._dodge(Vector2(0, 1))
		_ok(-a.velocity.z > 14.0 + SocRig.DODGE_IMPULSE - 0.1 and a.velocity.y > 5, "high aerial dodge builds speed without forcing a ground landing")
		a.velocity = Vector3(0, 0, -(SocRig.BOOST_BASE - 1.0))
		rig._dodge(Vector2(0, 1))
		_ok(a.velocity.length() > SocRig.BOOST_BASE - 1.0 + SocRig.DODGE_IMPULSE - 0.1, "a dodge near top speed bursts past the boost cap")
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var query := PhysicsRayQueryParameters3D.create(Vector3(sx * 56, 4, sz * 8), Vector3(sx * 62, 4, sz * 14), 1)
				var hit := mgr.get_world_3d().direct_space_state.intersect_ray(query)
				var normal: Vector3 = hit.get("normal", Vector3.ZERO)
				_ok(not hit.is_empty() and absf(normal.x) > 0.2 and absf(normal.z) > 0.2, "goal back corner presents a curved diagonal surface")
		a.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		b.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, -4))
		a._shove_cool.clear()
		b._shove_cool.clear()
		ram_car = a
		ram_victim = b
		_box(Vector3(200, 99.5, 0), Vector3(20, 1, 20))
		stunt_car = _car(Vector3(200, 100.02, 0))
		stunt = StuntRig.new()
		stunt_car.add_child(stunt)
		stunt.set_physics_process(false)
		shooter = _car(Vector3(0, 100, 2))
		victim = _car(Vector3(0, 100, -6))
		for c in [shooter, victim]:
			var br := BattleRig.new()
			c.add_child(br)
			br.set_physics_process(false)
			br.invulnerable = false
		cover = _box(Vector3(0, 100.5, -4), Vector3(4, 4, 1))
	if frame == 32:
		var battle_ai := BattleAI.new()
		shooter.add_child(battle_ai)
		battle_ai.set_physics_process(false)
		_ok(not battle_ai._is_drop(Vector3(200, 105, 0), 105), "battle bot accepts a short descent onto solid floor")
		_ok(battle_ai._is_drop(Vector3(200, 112, 0), 112), "battle bot still avoids a high drop")
		_ok(battle_ai._is_drop(Vector3(230, 105, 0), 105), "battle bot still avoids an edge with no floor below")
		stunt_car.velocity = Vector3.DOWN * 2
		stunt_car.move_and_slide()
		_ok(stunt_car.is_on_floor(), "stunt landing test starts on solid ground")
		stunt._queue_landing(Vector3.RIGHT, Vector3.UP)
		stunt._settle_landing(1.0 / 60.0)
		var angle := Vector3.FORWARD.angle_to(-stunt_car.global_basis.z)
		_ok(angle > 0.01 and angle < PI * 0.25, "sideways landing correction begins smoothly instead of snapping")
		for tick in 12:
			stunt._settle_landing(1.0 / 60.0)
		_ok((-stunt_car.global_basis.z).dot(Vector3.RIGHT) > 0.999, "landing correction completes promptly")
		stunt_car.global_basis = Basis.IDENTITY
		stunt_car._bot_now = {"pitch_down": 1.0}
		stunt._dodge_left = 0.5
		stunt.air_pitch_step(1.0 / 60.0)
		_ok(stunt_car.global_basis.is_equal_approx(Basis.IDENTITY), "held pitch does not add a second rotation during a scripted dodge")
		stunt._dodge_left = 0
		stunt._flying = true
		stunt.air_pitch_step(1.0 / 60.0)
		_ok(stunt_car.global_basis.is_equal_approx(Basis.IDENTITY), "jet flight owns its pitch without the shared flip doubling it")
		var shot := BattleShot.fire(shooter, "gun", Vector3(0, 100.5, 0), Vector3.FORWARD, 600)
		shot.set_physics_process(false)
		shot._physics_process(1.0 / 60.0)
		_ok((victim.battle as BattleRig).health == 100, "cover blocks a fast gun round before it reaches a car behind it")
	if frame > 30 and frame < 44 and ram_victim.visible:
		ram_car.speed = 34
		ram_car.velocity = Vector3(0, 0, -34)
		var before := ram_car.velocity
		ram_car.move_and_slide()
		ram_car._shove_cars(before)
		soc_mgr._check_demos()
	if frame == 44:
		# (Nov 1, Rauel: a hard hit tackles now, it doesn't demolish.)
		_ok(ram_victim.visible and (soc_mgr.rigs[ram_victim] as SocRig).is_tackled() and not soc_mgr._demo.has(ram_victim), "actual high-speed car collision tackles the car (it stays on the field)")
	if frame == 45:
		var ghost := BattleShot.fire(shooter, "ghost", Vector3(0, 100.5, 0), Vector3.FORWARD, 600)
		ghost.set_physics_process(false)
		ghost._physics_process(1.0 / 60.0)
		_ok((victim.battle as BattleRig).health < 100, "ghost weapon retains its intentional ability to pass through cover")
		print("MODE POLISH: %d failed" % fails)
		quit(1 if fails else 0)
	return false
