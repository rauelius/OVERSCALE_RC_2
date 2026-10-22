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
		var night := mesh.duplicate() as ArrayMesh
		var lit := 0
		for i in night.get_surface_count():
			var m := night.surface_get_material(i) as BaseMaterial3D
			if m and m.resource_name.contains("FakeInterior") and m.albedo_texture:
				var d := m.duplicate() as BaseMaterial3D
				d.emission_enabled = true
				d.emission_texture = m.albedo_texture
				d.emission = Color(1.0, 0.92, 0.78)
				d.emission_energy_multiplier = 0.35 if m.albedo_texture.resource_path.contains("dark") else 1.6
				night.surface_set_material(i, d)
				lit += 1
		err = ResourceSaver.save(night, "res://assets/models/city_kit/%s_night.res" % b)
		print("CITY_KIT %s_night lit=%d saved=%s" % [b, lit, err == OK])
		s.free()
	quit()
