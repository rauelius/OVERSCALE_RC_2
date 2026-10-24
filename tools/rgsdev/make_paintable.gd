extends SceneTree
## Rgsdev's sedan with a body that takes its colour from a MultiMesh's
## per-car colour (Oct 23: the parked cars in the Basher Park lots, each in
## the level's own colour, one copy of the model for all of them).
##   godot --headless --path . --script res://tools/rgsdev/make_paintable.gd
## Writes assets/models/rgsdev/sedan_paintable.res.
func _initialize() -> void:
	var m := (load("res://assets/models/rgsdev/sedan_static.res") as ArrayMesh).duplicate() as ArrayMesh
	for s in m.get_surface_count():
		var sm := m.surface_get_material(s) as StandardMaterial3D
		if sm and sm.resource_name == "body grey":
			var d := sm.duplicate() as StandardMaterial3D
			d.resource_name = "body paint"
			d.albedo_color = Color.WHITE
			d.vertex_color_use_as_albedo = true
			d.vertex_color_is_srgb = true   # (colours as the levels write them)
			m.surface_set_material(s, d)
	print(ResourceSaver.save(m, "res://assets/models/rgsdev/sedan_paintable.res"))
	quit()
