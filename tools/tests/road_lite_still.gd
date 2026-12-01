extends SceneTree
## (Dec 1) The Android Entry Phone road (shaders/road_lite.gdshader) swapped
## onto a track's road on PC, to check it compiles and draws. OUT=/path.jpg
## TRACK=res://scenes/tracks/x.tscn
var f := 0
func _initialize() -> void:
	RaceSetup.mode = "race"
	root.add_child(load(OS.get_environment("TRACK")).instantiate())
func _process(_d: float) -> bool:
	f += 1
	if f == 50:
		var lite: Shader = load("res://shaders/road_lite.gdshader")
		var n := 0
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			for i in m.mesh.get_surface_count():
				var mat := m.get_active_material(i)
				if mat is ShaderMaterial and (mat as ShaderMaterial).shader and (mat as ShaderMaterial).shader.resource_path.ends_with("road.gdshader"):
					if OS.get_environment("NO_SWAP") == "":
						(mat as ShaderMaterial).shader = lite
					n += 1
		print("ROAD_LITE swapped on ", n, " road surfaces")
	if f == 70:
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.9)
		quit()
	return false
