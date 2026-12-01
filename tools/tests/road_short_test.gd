extends SceneTree
## (Dec 1) Plan B for the S20: every road style's SHORT shader (RoadPath.
## short_code) compiles and draws. A row of strips, one per style, rendered
## once; any shader error is printed by the engine. OUT=/path.jpg
var f := 0
func _initialize() -> void:
	var lite: String = (load("res://shaders/road_lite.gdshader") as Shader).code
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.25, 0.3)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	root.add_child(sun)
	for st in 37:
		var code := RoadPath.short_code(lite, st)
		if code.contains("uniform int style"):
			print("FAIL style ", st, ": not cut down")
		var sh := Shader.new()
		sh.code = code
		var m := ShaderMaterial.new()
		m.shader = sh
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.8, 6.0)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = m
		mi.position = Vector3((st % 13) * 2.0 - 12.0, 0, int(st / 13) * 7.0 - 7.0)
		root.add_child(mi)
		print("style %d: %d lines (full light road %d)" % [st, code.count("\n"), lite.count("\n")])
	var cam := Camera3D.new()
	cam.position = Vector3(0, 26, 6)
	cam.rotation_degrees = Vector3(-80, 0, 0)
	root.add_child(cam)
	cam.current = true
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.9)
		quit()
	return false
