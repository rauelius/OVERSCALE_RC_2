extends SceneTree
## (Dec 8, Rauel's mud answers) Real dirt, mud and gravel on the roads and
## dirt floors. Run: godot --headless --path . --script tools/tests/ground_test.gd
## Env TRACK (default dudleytown).

var fails := 0
var main: Node
var f := 0


func ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	for n in ["mud", "dirt", "gravel"]:
		for k in ["mat", "nrm"]:
			var path := "res://assets/textures/ground_%s_%s.png" % [n, k]
			ok(ResourceLoader.exists(path) and load(path) is Texture2D, "%s loads" % path.get_file())
			ok(ProjectSettings.has_setting("shader_globals/g_ground_%s_%s" % [n, k]), "global g_ground_%s_%s" % [n, k])
	ok(ProjectSettings.has_setting("shader_globals/g_ground_depth"), "global g_ground_depth")
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dudleytown"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	if f == 30:
		var dirt_mats := 0
		var spills := 0
		for r in main.find_children("*", "Path3D", true, false):
			var road := r as RoadPath
			if road == null:
				continue
			for mi in road.find_children("RoadSurface*", "MeshInstance3D", true, false):
				var m := (mi as MeshInstance3D).material_override as ShaderMaterial
				if m == null:
					m = (mi as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
				if m == null and (mi as MeshInstance3D).mesh:
					m = (mi as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
				if m == null:
					continue
				var st := int(m.get_shader_parameter("style"))
				if st in RoadPath.DIRT_STYLES:
					dirt_mats += 1
					ok(bool(m.get_shader_parameter("use_detail")), "%s style %d has the ground detail on" % [road.name, st])
				var sc: Variant = m.get_shader_parameter("spill_count")
				if sc != null and int(sc) > 0:
					spills += 1
					ok(not (st in RoadPath.DIRT_STYLES), "%s: spill only on non-dirt stretches (style %d, %d edges)" % [road.name, st, int(sc)])
		ok(dirt_mats > 0, "dirt road surfaces found (%d)" % dirt_mats)
		# (Dec 8, quick job) The swamp mud beside the roads.
		for mf in main.find_children("*", "Node3D", true, false):
			if not (mf is MudField):
				continue
			var m := mf as MudField
			ok(m.dressed, "MudField dressed the ground")
			var bright := 0
			if m.mask:
				var img := m.mask.get_image()
				for y in range(0, img.get_height(), 4):
					for x in range(0, img.get_width(), 4):
						if img.get_pixel(x, y).r > 0.5:
							bright += 1
			ok(bright > 50, "a mud strip painted along the roads (%d samples)" % bright)
			var ter := main.get_node_or_null("Terrain")
			var on := false
			if ter:
				for g in ter.find_children("*", "MeshInstance3D", true, false):
					var sm := (g as MeshInstance3D).material_override as ShaderMaterial
					if sm and sm.get_shader_parameter("mud_on"):
						on = true
			ok(on, "the terrain draws the mud strip")
			for b in main.find_children("MudBanks*", "MeshInstance3D", true, false):
				var sm := (b as MeshInstance3D).material_override as ShaderMaterial
				ok(sm != null and sm.shader.resource_path.ends_with("mud_banks.gdshader"), "%s: real mud" % b.name)
		# (Dec 8, quick job Q2) Dirt banks of all-dirt roads have the detail on.
		for r in main.find_children("*", "Path3D", true, false):
			var road := r as RoadPath
			if road and road.surface == RoadPath.Surface.DIRT:
				var sides := road.find_children("RoadSides*", "MeshInstance3D", true, false)
				for sdn in sides:
					var sm := (sdn as MeshInstance3D).material_override as ShaderMaterial
					ok(sm != null and bool(sm.get_shader_parameter("use_detail")) and bool(sm.get_shader_parameter("is_bank")), "%s banks: real dirt" % road.name)
		print("roads with mud/dust spilling onto them: %d" % spills)
		var S := root.get_node_or_null("/root/Settings")
		if S:
			S.set("quality", "phone")
			S.call("apply_graphics")
			var dp = RenderingServer.global_shader_parameter_get("g_ground_depth")
			ok(dp == null or float(dp) == 0.0, "phones: flat ground (%s; null = no renderer)" % str(dp))
			S.set("quality", "high")
			S.call("apply_graphics")
		main.queue_free()
		main = null
		_end.call_deferred()
	return false


func _end() -> void:
	await process_frame
	quit(1 if fails else 0)
