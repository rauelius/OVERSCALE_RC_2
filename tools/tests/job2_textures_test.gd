extends SceneTree
## (Dec 9) Textures job 2: grass, stone, brick, tufts.
## - GroundGrain picks dry for Kloofendal scenes, dark for the swampy ones,
##   green otherwise, none outside the gameplay scenes;
## - Elm City's brick walls get the brick material, tinted to their paint;
##   glass, signs and murals keep theirs;
## - Gillette Castle's wall material has the castle stone on;
## - Hubbard Park gets Rauel's cartoon tufts along its roads: shown on
##   High, hidden on Low.
## Run: godot --headless --path . --script res://tools/tests/job2_textures_test.gd
var failed := 0
var passed := 0
var f := 0
var world: Node
var st: Node


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", what)


func _initialize() -> void:
	check(GroundGrain.kind("res://scenes/tracks/backyard_canyon.tscn") == "dry", "Backyard Canyon (Kloofendal) dry grass")
	check(GroundGrain.kind("res://scenes/tracks/falcon_field.tscn") == "green", "Falcon Field green grass")
	check(GroundGrain.kind("res://scenes/tracks/jeremy_swamp_road.tscn") == "dark", "Jeremy Swamp Road dark grass")
	check(GroundGrain.kind("res://scenes/menu.tscn") == "", "menu: no grass")
	var gill := FileAccess.get_file_as_string("res://scenes/tracks/gillette_castle.tscn")
	check(gill.contains("shader_parameter/castle_grain = 1.0"), "Gillette castle stone on")
	for k in ["stone_grey", "stone_blocks", "brick_red", "brick_yellow", "cobble", "grass_green", "grass_dry", "grass_dark"]:
		check(ResourceLoader.exists("res://assets/textures/%s_mat.png" % k) and ResourceLoader.exists("res://assets/textures/%s_nrm.png" % k), k + " maps")


func _process(_d: float) -> bool:
	f += 1
	if f == 2:
		st = root.get_node("Settings")
		st.set("quality", "high")
		RaceSetup.mode = "time_trial"
		world = load("res://scenes/tracks/elm_city_spiral.tscn").instantiate()
		root.add_child(world)
	elif f == 8:
		var brick := 0
		var wrong := 0
		for m in world.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var sm := mi.material_override as ShaderMaterial
			if sm and sm.shader and sm.shader.resource_path.ends_with("toy_brick.gdshader"):
				brick += 1
				var k := SurfaceDress._key(mi)
				if not (k[0] in ["BrickL", "BrickR", "LowWall"]):
					wrong += 1
		check(brick > 100, "Elm City: brick on its walls (%d)" % brick)
		check(wrong == 0, "Elm City: brick only where listed")
		world.queue_free()
	elif f == 10:
		world = load("res://scenes/tracks/hubbard_park.tscn").instantiate()
		root.add_child(world)
	elif f == 30:
		var gt := world.find_child("GrassTufts", true, false) as MultiMeshInstance3D
		check(gt != null and gt.multimesh != null and gt.multimesh.instance_count > 50, "Hubbard Park: toy tufts (%s)" % (gt.multimesh.instance_count if gt and gt.multimesh else 0))
		check(gt != null and gt.visible, "tufts shown on High")
		check(GrassTufts.TOY and String(GrassTufts.SHEET.resource_path).ends_with("grass_tufts_toy.png"), "Rauel's cartoon tufts picked")
		st.set("quality", "low")
		for we in world.find_children("*", "WorldEnvironment", true, false):
			st.call("_on_node_added", we)
	elif f == 34:
		var gt := world.find_child("GrassTufts", true, false) as MultiMeshInstance3D
		check(gt != null and not gt.visible, "tufts hidden on Low")
		st.set("quality", "high")
	if f == 34:
		print("job2_textures_test: passed=%d failed=%d" % [passed, failed])
		quit(1 if failed > 0 else 0)
	return false
