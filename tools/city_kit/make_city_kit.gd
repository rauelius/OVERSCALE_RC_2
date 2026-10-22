extends SceneTree
## Quaternius' Downtown City buildings (CC0) as ready meshes for the track
## builders (Oct 22): each building's mesh from its glTF, saved as
## assets/models/city_kit/<name>.res with its materials' vertex colour
## switched off (the kit stores weathering masks there; Godot would paint
## them on as red smears). The import's LODs come along.
## Run after importing: godot --headless --path . -s res://tools/city_kit/make_city_kit.gd
const NAMES := ["Building_Small_1", "Building_Medium_2_001", "Building_Large_2"]


func _initialize() -> void:
	for b in NAMES:
		var s := (load("res://assets/models/city_kit/%s.gltf" % b) as PackedScene).instantiate()
		var mi := s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var mesh := mi.mesh.duplicate() as ArrayMesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.vertex_color_use_as_albedo = false
				mesh.surface_set_material(i, d)
		var err := ResourceSaver.save(mesh, "res://assets/models/city_kit/%s.res" % b)
		print("CITY_KIT %s surfaces=%d saved=%s" % [b, mesh.get_surface_count(), err == OK])
		s.free()
	quit()
