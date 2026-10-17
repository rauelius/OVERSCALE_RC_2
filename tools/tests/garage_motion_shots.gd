extends SceneTree
## Anthony's studio gestures in the garage (Oct 17): the wrench flourish and
## the salute, a few frames each. OUT=<folder>. Also checks every driver gets
## the "motion" library.
var gd: GarageDriver
var f := 0
var out := ""
var clips := ["motion/blade_flourish", "motion/weapon_salute"]
var ci := 0
var cam: Camera3D

func _initialize() -> void:
	out = OS.get_environment("OUT")
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.2)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 160, 0)
	w.add_child(sun)
	for id in ["amelia", "anthony", "chase", "samantha", "tyrone"]:
		var g := GarageDriver.new()
		w.add_child(g)
		g.setup(id, load("res://assets/models/characters/%s.glb" % id), 0.6)
		var ap: AnimationPlayer = g.get("_ap")
		print("%s: motion library %s, flourish %s" % [id, ap.has_animation_library("motion"), ap.has_animation("motion/blade_flourish")])
		if id == "anthony":
			gd = g
		else:
			g.queue_free()
	cam = Camera3D.new()
	w.add_child(cam)
	cam.fov = 35

func _process(_d: float) -> bool:
	f += 1
	if f == 2:
		gd.set_process(false)
		gd.position = Vector3.ZERO
		gd.rotation.y = 0.0
		cam.look_at_from_position(Vector3(0.5, 0.42, -1.6), Vector3(0, 0.33, 0))
	if f >= 3:
		var ap: AnimationPlayer = gd.get("_ap")
		var clip: String = clips[ci]
		var a := ap.get_animation(clip)
		var k := (f - 3) % 5
		var shot := (f - 3) / 5
		if k == 0:
			ap.play(clip)
			ap.seek(a.length * (0.15 + 0.23 * shot), true)
			ap.pause()
		if k == 3:
			root.get_texture().get_image().save_png("%s/%d_%d.png" % [out, ci, shot])
			if shot == 3:
				ci += 1
				f = 2
				if ci >= clips.size():
					return true
	return false
