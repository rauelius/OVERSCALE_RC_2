extends SceneTree
## What another player's car looks like on your screen, without a second
## computer: a pretend online race (this copy is a "joiner" with no host)
## where player 2's messages are made up from a hidden AI car driving the
## track. Pictures of the grid (name tag) and of player 2 driving off.
## xvfb-run -a ~/bin/godot --path . --resolution 1280x720 --fixed-fps 60 -s res://tools/tests/net_puppet_shots.gd
## OUT (env): folder for puppet_N.png.

var net: Node
var rm: RaceManager
var ghost: RCCar
var f := 0
var go_f := -1
var out := ""
var shots := 0


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	Roster.selected = Roster.index_of("noah")
	Garage.selected = Garage.pool_for(Roster.current())[0]


func _process(_d: float) -> bool:
	f += 1
	if f % 50 == 0:
		print("frame ", f, " state ", rm.state if rm else -1, " t ", Time.get_ticks_msec())
		if rm and rm.net and ghost:
			var pc := rm.net.cars[1] as RCCar
			print("  ghost ", ghost.global_position.round(), " puppet ", pc.global_position.round(), " vis ", pc.visible, " in tree ", pc.is_inside_tree(), " puppet? ", pc.net_puppet, " buf ", rm.net._buf.get(1, []).size(), " me ", rm.car.global_position.round())
	if f == 2:
		net = root.get_node("Net")
		# Pretend: joined a race where we're on slot 0 and Amelia is slot 1.
		net.role = 2   # (Net.Role.CLIENT)
		net.in_race = true
		var amelia := Roster.driver("amelia")
		net.roster = [
			{"id": 0, "peer": net.my_id(), "name": "Noah", "driver": "noah", "car": Garage.selected, "paint": Color(0, 0, 0, 0)},
			{"id": 1, "peer": 99, "name": "Amelia", "driver": "amelia", "car": Garage.pool_for(amelia)[0], "paint": Garage.paints_of(Garage.CARS[Garage.pool_for(amelia)[0]])[0]},
		]
		change_scene_to_file("res://scenes/tracks/backyard_canyon.tscn")
	if f == 20:
		rm = current_scene.get_node("RaceManager")
		# The hidden driver whose path player 2's messages copy.
		ghost = (load("res://scenes/car.tscn") as PackedScene).instantiate()
		ghost.name = "GhostDriver"
		ghost.use_garage = false
		ghost.bot = true
		ghost.collision_layer = 0
		var p2 := rm.net.cars[1] as RCCar
		ghost.transform = p2.global_transform
		var ai := AIDriver.new()
		ai.car = ghost
		ai.main_route = rm.main_route
		ai.high_route = rm.high_route
		ghost.add_child(ai)
		current_scene.add_child(ghost)
		ghost.add_collision_exception_with(p2)   # (it drives right through player 2's puppet)
		ghost.visible = false
		ghost.controls_enabled = false
	if f == 40:
		rm.net_countdown(float(net.host_time()) + 3.0)
	if rm and rm.state == RaceManager.State.COUNTDOWN and rm._countdown < 2.0 and shots == 0:
		_shot()
	if rm and rm.state == RaceManager.State.RACING and go_f < 0:
		go_f = f
		ghost.controls_enabled = true
	if go_f > 0 and (f - go_f) in [45, 100, 200]:
		_shot()
	if go_f > 0 and f - go_f > 210:
		quit()
	if f > 3000:
		print("TIMEOUT")
		quit(1)
	return false


func _physics_process(_d: float) -> bool:
	if rm == null or ghost == null or not ghost.is_inside_tree():
		return false
	if f % 2 != 0:
		return false
	# Player 2's message: where the hidden driver is.
	var c := ghost
	var p := c.global_position
	var q := c.global_basis.get_rotation_quaternion()
	var b := (c.get_node("Body") as Node3D).quaternion
	var v := c.velocity
	var data := PackedFloat32Array([1, p.x, p.y, p.z, q.x, q.y, q.z, q.w, b.x, b.y, b.z, b.w,
		c.speed, c.net_steer(), c.net_flags(), v.x, v.y, v.z, 1, 0, 0.0, -1.0, 0.0])
	rm.net.on_snap(float(net.host_time()), data)
	return false


func _shot() -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s/puppet_%d.png" % [out, shots])
	print("shot ", shots)
