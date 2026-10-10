extends SceneTree
## Actual movement and decision regressions for the G34 playtest feedback.
var frame := 0
var failures := 0
var soccer: RCCar
var soc: SocRig
var stunt_car: RCCar
var stunt: StuntRig
var dodge_frame := -1
var landed_frame := -1
var before_landing := 0.0
var landing_gain := 0.0
var had_pending := false
var main: Node

func _initialize() -> void:
	call_deferred("_setup")

func _setup() -> void:
	SocManager.practice = true
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)
	_box(Vector3(150, -0.5, 0), Vector3(150, 1, 150))
	stunt_car = _car(Vector3(100, 0.6, 0))
	stunt = StuntRig.new()
	stunt_car.add_child(stunt)
	stunt_car.set_physics_process(false)
	stunt.set_physics_process(false)
	_box(Vector3(100, 3, 0), Vector3(8, 0.1, 8))

func _car(at: Vector3) -> RCCar:
	var c := load("res://scenes/car.tscn").instantiate() as RCCar
	c.use_garage = false
	root.add_child(c)
	c.global_position = at
	c.bot = true
	c.controls_enabled = true
	return c

func _box(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	b.add_child(collision)
	root.add_child(b)
	b.global_position = at

func _ok(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1

func _battle_checks() -> void:
	var a := _car(Vector3(150, 0.6, 0))
	var ar := BattleRig.new()
	a.add_child(ar)
	a.set_physics_process(false)
	ar.set_physics_process(false)
	var b := _car(Vector3(150, 0.6, -15))
	var br := BattleRig.new()
	b.add_child(br)
	b.set_physics_process(false)
	br.set_physics_process(false)
	var ai := BattleAI.new()
	a.add_child(ai)
	ai.set_physics_process(false)
	ai.rig = ar
	ar.ammo.missile = 1
	var pack := BattlePickup.new()
	pack.kind = "health"
	root.add_child(pack)
	pack.global_position = Vector3(155, 0.6, 0)
	ar.health = 30
	ai._think()
	_ok(ai.mode == "hunt", "late-match bot at 30 HP keeps fighting")
	ar.health = 10
	ai._think()
	_ok(ai.mode == "health", "critically wounded survivor can seek nearby health")
	ar.heal(25)
	ar.health = 10
	ai._think()
	_ok(ai.mode == "hunt" and ai._health_seek_cooldown == 18, "healing starts an 18-second break from late-match health hunting")
	ai._health_seek_cooldown = 0
	pack.global_position.x = 200
	ai._think()
	_ok(ai.mode == "hunt", "late-match bot does not cross the arena for health")
	pack.global_position.x = 155
	ai._think()
	_ok(ai.mode == "health", "health hunting becomes available after its cooldown")
	br.team = 0
	ar.team = 0
	_ok(ai._enemy_count() == 0, "teammates do not count as remaining opponents")

func _physics_process(_delta: float) -> bool:
	if soccer == null:
		if main == null:
			return false
		var mgr := main.get_node("SocManager") as SocManager
		if mgr.human != null and mgr.state == "play":
			soccer = mgr.human
			soc = soccer.get_node("SocRig")
			mgr.set_physics_process(false)
			soccer.bot = true
			soccer.bot_input = {"accelerate": 1.0}
			mgr.ball.freeze = true
			mgr.ball.position = Vector3(30, 10, 20)
			soccer.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0))
			soccer.freeze()
		return false
	frame += 1
	if frame == 30:
		_battle_checks()
		stunt._floor_age = 0
		stunt._floor_n = Vector3(0.8, 0.2, 0).normalized()
		stunt_car.velocity = Vector3(-8, 16, 7)
		stunt._try_vert()
		_ok(stunt_car.velocity == Vector3(0, 16, 0), "steep ramp launches vertically without sideways drift")
		stunt_car.velocity = Vector3.UP * 300
		stunt._limit_ceiling_motion(1.0 / 60.0)
		stunt_car.up_direction = Vector3.UP
		stunt_car.move_and_slide()
		_ok(stunt_car.global_position.y < 2.95 and stunt_car.velocity.y < 300, "shape sweep stops a fast launch beneath a thin ceiling")
	if frame == 50:
		soccer.bot_input = {"accelerate": 1.0, "jump": 1.0}
	if frame == 32:
		stunt_car.global_transform = Transform3D(Basis.looking_at(Vector3.UP, Vector3.BACK), Vector3(100, 1, 0))
	if frame >= 33 and frame <= 59:
		stunt_car.velocity = Vector3.UP * 100
		stunt._limit_ceiling_motion(1.0 / 60.0)
		stunt_car.up_direction = stunt_car.global_basis.y
		stunt_car.move_and_slide()
	if frame == 60:
		_ok(stunt_car.global_position.y < 2.95, "repeated upward thrust with a vertical car stays below the roof")
	if frame == 54:
		soccer.bot_input = {"accelerate": 1.0}
	if frame == 66:
		soccer.bot_input = {"accelerate": 1.0, "jump": 1.0, "pitch_down": 1.0}
		dodge_frame = frame
	if frame == 70:
		soccer.bot_input = {"pitch_down": 1.0}
		_ok(soc._forward_dodge and soc._landing_push_left > 0, "near-ground second jump arms the forward landing kick")
	if dodge_frame > 0 and landed_frame < 0:
		if had_pending and soc._landing_push_left <= 0:
			landed_frame = frame
			landing_gain = Vector2(soccer.velocity.x, soccer.velocity.z).length() - before_landing
		else:
			before_landing = Vector2(soccer.velocity.x, soccer.velocity.z).length()
			had_pending = soc._landing_push_left > 0
	if frame == 115:
		_ok(landed_frame > dodge_frame and landed_frame - dodge_frame < 40, "forward flip touches down within two-thirds of a second (%d frames)" % (landed_frame - dodge_frame))
		_ok(landing_gain > 3.5 and landing_gain < 6, "small speed kick occurs at touchdown (%.2f m/s)" % landing_gain)
		_ok(soccer.global_basis.y.y > 0.98, "holding forward through the dodge still lands wheels-down")
		soccer.global_transform = Transform3D(Basis.IDENTITY, Vector3(120, 0.6, 35))
		soccer.bot_input = {"boost": 1.0, "accelerate": 1.0}
		soccer.boost = 100
	if frame == 130:
		_ok(soccer.boost_speed == SocRig.BOOST_BASE, "short boost stays at the base speed cap")
	if frame == 220:
		_ok(soccer.boost_speed > SocRig.BOOST_EXTENDED - 0.1 and soccer.speed > SocRig.BOOST_BASE + 0.2, "extended straight boost reaches the modest extra stage")
		soccer.bot_input = {}
	if frame == 222:
		_ok(soccer.boost_speed == SocRig.BOOST_BASE, "releasing boost resets its extra stage")
		print("G34 FEEDBACK: %d failed" % failures)
		quit(failures)
	return false
