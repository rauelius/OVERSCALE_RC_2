extends SceneTree
func _initialize() -> void:
	var bad := 0
	for f in ["fx_ground_ring","fx_shock_wall","fx_boost_flame","fx_swirl","fx_spark"]:
		var s := load("res://shaders/fx/%s.gdshader" % f) as Shader
		if s == null or s.code == "":
			bad += 1
		print("%s: %s, %d chars" % [f, "ok" if s else "FAILED", s.code.length() if s else 0])
		var m := ShaderMaterial.new()
		m.shader = s
	print("FXLOAD bad=%d" % bad)
	quit(bad)
