extends SceneTree
## (Dec 8, RC 2 Job 1, Rauel Q36) One still of the water spray: the player's
## car is driven across Hartford's pond the way a replay moves it (physics off,
## so SurfaceFx finds the ground with its ray), the battle's chase camera
## behind it. Env OUT = the picture's path, ARENA = the arena scene (default
## Hartford), SPEED, FRAMES.
##   godot --path . --resolution 960x540 -s res://tools/tests/water_still.gd

var main: Node
var mgr: Node
var car: RCCar
var f := 0
var speed := 20.0
var frames := 50
var start := Vector3.ZERO
var heading := Vector3.RIGHT
var run_t := 0.0
var cam: Camera3D


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	if OS.get_environment("SPEED") != "":
		speed = float(OS.get_environment("SPEED"))
	if OS.get_environment("FRAMES") != "":
		frames = int(OS.get_environment("FRAMES"))
	main = load(OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "res://scenes/battle/hartford.tscn").instantiate()
	root.add_child(main)


func _find_pond() -> Node3D:
	for n in main.find_children("*", "StaticBody3D", true, false):
		if str(n.get_meta("surface", "")) == "water":
			return n as Node3D
	return null


func _process(delta: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	if car == null:
		for c in cars:
			if not bool(c.get("bot")):
				car = c
		if car == null:
			car = cars[0]
		var pond := _find_pond()
		if pond == null:
			print("no water here")
			quit(1)
			return true
		# (The pond is 14 by 8 m: start at its far end, drive along it.)
		start = pond.global_position + Vector3(-6.5, 0.1, 0.0)
		for c in cars:
			if c != car:
				c.set_physics_process(false)
				c.global_position = Vector3(0, -200, 0)
				c.visible = false
		car.set_physics_process(false)
		car.controls_enabled = false
		# (The picture's own camera, behind and to the side; the HUD hidden.)
		cam = Camera3D.new()
		main.add_child(cam)
		cam.current = true
		for l in main.find_children("*", "CanvasLayer", true, false):
			(l as CanvasLayer).visible = false
		f = 0
	run_t += delta
	var p := start + heading * speed * run_t
	if p.x > start.x + 13.0:
		run_t = 0.0
		p = start
	car.global_transform = Transform3D(Basis.looking_at(heading, Vector3.UP), p)
	car.velocity = heading * speed
	car.speed = speed
	car.animate_wheels(speed, delta)
	cam.global_position = p - heading * 3.4 + Vector3(0.0, 1.3, 0.9)
	cam.look_at(p + heading * 0.4 + Vector3(0.0, 0.3, 0.0))
	if f == frames:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		print("saved ", OS.get_environment("OUT"))
		quit()
	return false
