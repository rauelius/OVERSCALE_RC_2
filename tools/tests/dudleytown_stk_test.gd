extends SceneTree
## (Dec 8, Rauel's Dudleytown visuals pass, Q1-Q40) The SuperTuxKart stone, wood,
## pine cards and falling leaves on Dudleytown only: the files and their credits
## are there, the shared stone shader is unchanged for other tracks (photo switch
## off by default), the Dudleytown scene carries the photo stone, timbers, planks,
## leaves and phone swap, other tracks do not, and the phone copies and the lap
## build-up work.
## Run: godot --headless --path . -s res://tools/tests/dudleytown_stk_test.gd
## Prints PASS/FAIL lines; exits 1 on any FAIL.

var fails := 0


func ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


var done := false


func _process(_d: float) -> bool:
	if not done:
		done = true
		_run()
		return false
	return true


func _photo_mats(r: Node) -> Array:
	var out: Array = []
	for n in r.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var mats: Array = [gi.material_override]
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			for i in (gi as MeshInstance3D).mesh.get_surface_count():
				mats.append((gi as MeshInstance3D).mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and m.get_shader_parameter("photo") != null:
				out.append(m)
	return out


func _run() -> void:
	var stk := "res://assets/textures/stk/"
	var need := ["rockwall.jpg", "oldWood.png", "wood_planks1.jpg", "tree_1.png", "leaf_sprites.png",
		"wood_planks1_detail.png", "wood_planks1_nrm.png", "rockwall_half.jpg", "wood_planks1_detail_half.png",
		"wood_planks1_nrm_half.png", "SOURCES.md"]
	for f in need:
		ok(FileAccess.file_exists(stk + f) or ResourceLoader.exists(stk + f), "stk/%s is in the project" % f)
	# credits: every author, CC0 too, plus the CC-BY licence link
	var notices := FileAccess.get_file_as_string("res://demo/THIRD-PARTY NOTICES.txt")
	var cred := FileAccess.get_file_as_string("res://scripts/ui/credits.gd")
	var src := FileAccess.get_file_as_string(stk + "SOURCES.md")
	for who in ["BurningWell", "SamUncle", "Varivar", "Sven Andreas Belting", "rubberduck"]:
		ok(notices.find(who) != -1, "notices name %s" % who)
		ok(src.find(who) != -1, "SOURCES.md names %s" % who)
	ok(cred.find("BurningWell") != -1 and cred.find("Sven Andreas Belting") != -1, "in-game credits name BurningWell and Sven Andreas Belting")
	ok(notices.find("https://creativecommons.org/licenses/by/3.0/") != -1, "notices carry the CC BY 3.0 link")
	# shared stone shader: photo off by default (other tracks unchanged)
	var sh := FileAccess.get_file_as_string("res://shaders/stone_blocks.gdshader")
	ok(sh.find("uniform float photo_mix : hint_range(0.0, 1.0) = 0.0;") != -1 and sh.find("uniform float photo_mix") != -1, "stone shader has the photo switch, default off (other tracks unchanged)")
	# Dudleytown scene
	var main := (load("res://scenes/tracks/dudleytown.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var photo_stone := 0   # (surfaces that still carry the photo picture)
	var photo_on := 0      # (and have it switched on: none since Dec 10, the stone grain replaced it)
	var tri_wood := 0
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var mats: Array = [gi.material_override]
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			for i in (gi as MeshInstance3D).mesh.get_surface_count():
				mats.append((gi as MeshInstance3D).mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path.ends_with("stone_blocks.gdshader"):
				var p = (m as ShaderMaterial).get_shader_parameter("photo")
				if p != null:
					photo_stone += 1
					if float((m as ShaderMaterial).get_shader_parameter("photo_mix")) > 0.0:
						photo_on += 1
			elif m is StandardMaterial3D and (m as StandardMaterial3D).uv1_triplanar and (m as StandardMaterial3D).albedo_texture != null and (m as StandardMaterial3D).albedo_texture.resource_path.begins_with(stk):
				tri_wood += 1
	ok(photo_stone > 0, "Dudleytown has stone surfaces that carry the photo layer (%d)" % photo_stone)
	# (Dec 10, ground and walls Q5/Q31) ORC's grey stone grain replaces the photo; the photo is held off
	ok(photo_on == 0, "the stone photo is switched off (PhoneHalfTextures.STONE_PHOTO = false); %d surfaces still on" % photo_on)
	ok(GroundGrain.CASTLES.has("res://scenes/tracks/dudleytown.tscn"), "Dudleytown's walls get the grey stone grain (Q20)")
	ok(GroundScenes.gameplay("res://scenes/tracks/dudleytown.tscn") and GroundGrain.kind("res://scenes/tracks/dudleytown.tscn") == "dark", "Dudleytown gets the dark grass")
	ok(tri_wood > 0, "Dudleytown timbers use the triplanar wood (%d)" % tri_wood)
	var leaf = main.find_child("LeafFall", true, false)
	ok(leaf != null, "LeafFall node exists")
	ok(main.find_child("PineCards", true, false) != null, "pine cards exist")
	ok(main.find_child("PhoneTextures", true, false) != null, "phone texture swap node exists")
	if leaf != null:
		ok(leaf.zones.size() == 3, "leaves fall in 3 zones (forest road, graveyard)")
		ok(leaf.sprites != null and leaf.sprites.resource_path.ends_with("leaf_sprites.png"), "leaves use the sprite atlas")
		var s: PackedFloat32Array = leaf.lap_share
		ok(s.size() == 3 and s[0] < s[1] and s[1] < s[2] and is_equal_approx(s[2], 1.0), "leaves build lap by lap (few, more, most)")
		var w: PackedFloat32Array = leaf.lap_wind
		ok(w.size() == 3 and w[0] == 0.0 and w[2] > w[1], "wind comes on the last lap")
		ok(leaf.get_class() == "Node3D", "leaf node is a plain Node3D (visual only, no physics)")
		ok(leaf._in_zone(Vector3(-112, 3, 0)) and not leaf._in_zone(Vector3(0, 3, 500)), "zone test: forest road in, far away out")
	# (Dec 8, the crash report) a camera freed at the start of a race must not break the leaves
	if leaf != null:
		var c := Camera3D.new()
		main.add_child(c)
		c.current = true
		leaf._refresh()
		var before: int = leaf._emitters.size()
		ok(leaf._emitters.has(c), "leaves make an emitter for the live camera")
		c.free()
		leaf._refresh()
		leaf._process(0.1)
		var dead := 0
		for k in leaf._emitters.keys():
			if not is_instance_valid(k):
				dead += 1
		ok(dead == 0 and leaf._emitters.size() <= before, "a freed camera's emitter is dropped (the next live camera may take its place)")
	# the Settings switch ("Dudleytown extras"): default on; off takes the stone photo, the pine cards and the leaves away
	var S = root.get_node("Settings")
	ok(S.track_effects == true, "Dudleytown extras default to on")
	S.track_effects = false
	var off_main := (load("res://scenes/tracks/dudleytown.tscn") as PackedScene).instantiate()
	root.add_child(off_main)
	var mixes := 0
	var still_photo := 0
	for m in _photo_mats(off_main):
		mixes += 1
		if float(m.get_shader_parameter("photo_mix")) > 0.0:
			still_photo += 1
	ok(mixes > 0 and still_photo == 0, "extras off: the stone photo is off on %d surfaces" % mixes)
	ok(GroundScenes.scene_of(off_main.find_child("WorldEnvironment", true, false)) == "res://scenes/tracks/dudleytown.tscn", "the scene's WorldEnvironment is found by GroundScenes.scene_of")
	ok(not (off_main.get_node("StkDressing/PineCards") as Node3D).visible, "extras off: pine cards hidden")
	var off_leaf = off_main.find_child("LeafFall", true, false)
	ok(off_leaf != null and not off_leaf.is_processing(), "extras off: the leaves do not run")
	off_main.queue_free()
	S.track_effects = true
	var on_main := (load("res://scenes/tracks/dudleytown.tscn") as PackedScene).instantiate()
	root.add_child(on_main)
	var back := 0
	for m in _photo_mats(on_main):
		if float(m.get_shader_parameter("photo_mix")) > 0.0:
			back += 1
	ok(back == 0, "extras back on: the stone photo stays off (the stone grain draws the stone), %d on" % back)
	ok((on_main.get_node("StkDressing/PineCards") as Node3D).visible, "extras back on: pine cards shown")
	var roads := 0
	var planks := 0
	for n in main.find_children("*", "", true, false):
		if n is RoadPath:
			roads += 1
			if str(n.plank_detail_path) != "":
				planks += 1
	ok(planks > 0, "Dudleytown road planks carry the pack grain (%d of %d road paths)" % [planks, roads])
	# phone copies
	var phone = load("res://scripts/phone_half_textures.gd")
	ok(phone.half_path(stk + "rockwall.jpg") == stk + "rockwall_half.jpg", "half_path maps rockwall.jpg to its _half copy")
	ok(phone.half_path("res://assets/textures/other.png") == "" and phone.half_path(stk + "rockwall_half.jpg") == "", "half_path gives nothing when there is no phone copy")
	# other tracks do not carry the pack
	var elsewhere := 0
	for tr in ["berlin_turnpike", "jesters_courtyard"]:
		var p := "res://scenes/tracks/%s.tscn" % tr
		if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p).find("assets/textures/stk/") != -1:
			elsewhere += 1
	ok(elsewhere == 0, "other tracks do not use assets/textures/stk")
	print("\nDUDLEYTOWN_STK %s (%d fail)" % ["FAIL" if fails > 0 else "PASS", fails])
	quit(1 if fails > 0 else 0)
