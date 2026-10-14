extends SceneTree
## Pictures of the Soc-Car changes of Oct 14 (with a display): the team
## rosters by the crests and team paint, a car building its static charge
## (the glow and the HUD's outer ring), carrying the ball on its nose, and
## the bigger shockwave.
##   OUT=/tmp/soc xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/tests/soccar_static_shots.gd
var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var out := ""
var f := 0
var step := 0
var t := 0


func _initialize() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	SocManager.practice = false
	SocManager.team_size = 2
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name])
	print("saved ", name)


func _process(_d: float) -> bool:
	f += 1
	if f < 10:
		return false
	if mgr == null:
		mgr = main.get_node("SocManager")
		car = mgr.human
		rig = mgr.rigs[car]
		car.bot = true
		for c in mgr.cars:
			if c != car:
				var ai := c.get_node_or_null("SocAI")
				if ai:
					ai.process_mode = Node.PROCESS_MODE_DISABLED
	t += 1
	match step:
		0:
			if mgr.state == "play" and t > 30:
				mgr.ball.reset_to(Vector3(40, SocBall.RADIUS + 0.1, 34))
				step = 1
				t = 0
		1:
			car._set_boost(100.0)
			car.bot_input = {"accelerate": 0.6, "drift": 1.0, "steer_left": 1.0}
			if rig.static_charge > 0.6:
				_shot("1_charging")
				step = 2
				t = 0
		2:
			car.bot_input = {"accelerate": 0.6, "drift": 1.0, "steer_left": 1.0}
			if rig.is_charged():
				car.bot_input = {"brake": 1.0}
				var at := car.global_transform * Vector3(0, 0.7, -7.0)
				mgr.ball.reset_to(Vector3(at.x, SocBall.RADIUS + 0.1, at.z))
				step = 3
				t = 0
		3:
			car.bot_input = {"accelerate": 0.5} if mgr.ball.carrier == car else {}
			if mgr.ball.carrier == car and t > 70:
				_shot("2_carrying")
				step = 4
				t = 0
			elif t > 400:
				_shot("2_no_catch")
				step = 4
				t = 0
		4:
			car.bot_input = {}
			if t == 20:
				mgr.ball.release()
				var other: RCCar = null
				for c in mgr.cars:
					if c != car:
						other = c
						break
				other.global_position = car.global_position + car.global_basis.x * 4.0 - car.global_basis.z * 3.0
				mgr.ball.reset_to(car.global_position + car.global_basis.x * -4.0 + Vector3.UP * 1.7)
				rig._boom()
			if t in [23, 28, 34]:
				_shot("3_shockwave_%d" % t)
			if t == 34:
				quit()
	return false
