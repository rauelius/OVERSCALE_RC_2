extends SceneTree
## Renders characters side by side playing library clips (visual check).
## env: MODELS="mara,rowan,amelia"  CLIPS="Jog_Fwd@0.25,Dance@0.5"  (clip@seconds)
##      FACE="Emotion_Joyful" (optional blend shape set to 1 on characters that have it)
##      CAM="x,y,z" (default 2.4,1.5,4.4)  OUT=/path/prefix  -> <prefix>_<clip>.png
## Run with a rendering driver (not --headless), e.g. under xvfb-run.

const LIB := "res://assets/animations/ual_library.res"


func _init() -> void:
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.42, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.88, 1)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 8)
	ground.mesh = pm
	root.add_child(ground)
	var lib := load(LIB) as AnimationLibrary
	var players: Array[AnimationPlayer] = []
	var models := OS.get_environment("MODELS").split(",")
	var face := OS.get_environment("FACE")
	for i in models.size():
		var c := (load("res://assets/models/characters/%s.glb" % models[i]) as PackedScene).instantiate() as Node3D
		c.position.x = (i - (models.size() - 1) * 0.5) * 1.15
		root.add_child(c)
		var ap := c.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		ap.add_animation_library("ual", lib)
		players.append(ap)
		if face != "":
			for m in c.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				var idx := mi.find_blend_shape_by_name(face)
				if idx >= 0:
					mi.set_blend_shape_value(idx, 1.0)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.current = true
	var cs := (OS.get_environment("CAM") if OS.get_environment("CAM") != "" else "2.4,1.5,4.4").split_floats(",")
	cam.look_at_from_position(Vector3(cs[0], cs[1], cs[2]), Vector3(0, 0.9, 0))
	for spec in OS.get_environment("CLIPS").split(","):
		var p := spec.split("@")
		for ap in players:
			ap.play("ual/" + p[0])
			ap.seek(float(p[1]), true)
			ap.pause()
		for k in 6:
			await process_frame
		get_root().get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + p[0] + ".png")
	quit()
