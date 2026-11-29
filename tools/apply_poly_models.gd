extends SceneTree
## (Nov 28, Rauel) Swaps code-made things in the saved levels for the Poly
## Pizza models (PolyModels), the same way the builders now make them:
##  - Jeremy Swamp Road: every alligator (bank, crossing, Big Scar) becomes
##    the black caiman at its old length; the floating ones sit low in the
##    water with only their backs and eyes showing.
##  - Flurry Ridge: the snowcat at the base and the one crossing the village
##    road become the bulldozer, at the snowcat's size.
##   godot --headless --path . -s res://tools/apply_poly_models.gd
const GATOR_PARTS := ["Body", "Belly", "Head", "Snout", "Eye", "Leg", "Ridge", "Tail", "Scar", "Back"]


func _initialize() -> void:
	if OS.get_environment("ONLY") in ["", "swamp"]:
		_swamp("res://scenes/tracks/jeremy_swamp_road.tscn")
	if OS.get_environment("ONLY") in ["", "ridge"]:
		_ridge("res://scenes/tracks/powder_ridge.tscn")
	quit()


func _save(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, path)
	root.free()


func _own(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children():
		if c.scene_file_path == "":
			_own(c, root)
		else:
			c.owner = root   # (an instanced model: its insides stay its own)


func _strip(n: Node, names: Array) -> void:
	for c in n.get_children():
		var nm := str(c.name)
		if c is MeshInstance3D and (names.has(nm) or nm.begins_with("@MeshInstance3D")):
			n.remove_child(c)
			c.free()


func _swamp(path: String) -> void:
	var root := (load(path) as PackedScene).instantiate()
	var alley := root.get_node("AlligatorAlley")
	var gators := 0
	var floaters := 0
	for n in alley.find_children("*", "Node3D", true, false):
		if not is_instance_valid(n) or n is MeshInstance3D:
			continue
		var body := n.get_node_or_null("Body") as MeshInstance3D
		var back := n.get_node_or_null("Back") as MeshInstance3D
		if body and body.mesh is BoxMesh:
			var s := (body.mesh as BoxMesh).size.x / 1.6
			var solid := n.get_parent().has_node(str(n.name) + "Body")
			_strip(n, GATOR_PARTS)
			var m := PolyModels.make("caiman", (9.0 if solid else 10.9) * s)
			m.position.z = 0.55 * s if not solid else -0.5 * s
			n.add_child(m)
			_own(m, root)
			gators += 1
		elif back and n.get_node_or_null("Snout"):
			_strip(n, GATOR_PARTS)
			var len := 7.5
			var m := PolyModels.make("caiman", len)
			m.position.y = -PolyModels.height("caiman", len) * 0.72
			n.add_child(m)
			_own(m, root)
			floaters += 1
	print("swamp: %d alligators, %d floating" % [gators, floaters])
	_save(root, path)


func _ridge(path: String) -> void:
	var root := (load(path) as PackedScene).instantiate()
	# Both snowcats at the base (solid 4 x 2.6 x 6 boxes) and their tread boxes.
	var base := root.get_node("Base")
	var spots: Array = []
	for cat in base.get_children():
		var cs := cat.get_child(0) as CollisionShape3D if cat is StaticBody3D and cat.get_child_count() > 0 else null
		if cs == null or not (cs.shape is BoxShape3D) or not (cs.shape as BoxShape3D).size.is_equal_approx(Vector3(4, 2.6, 6)):
			continue
		for c in cat.get_children():
			if c is MeshInstance3D:
				cat.remove_child(c)
				c.free()
		if cat.get_node_or_null("Model") == null:
			var m := PolyModels.make("bulldozer", 6.0)
			m.position.y = -1.3   # (the box is centred 1.3 above the ground)
			cat.add_child(m)
			_own(m, root)
		spots.append((cat as Node3D).position)
	for c in base.get_children():
		var mi := c as MeshInstance3D
		if mi and mi.mesh is BoxMesh and (mi.mesh as BoxMesh).size.is_equal_approx(Vector3(4.4, 1, 6.4)):
			base.remove_child(mi)
			mi.free()
	print("ridge: %d snowcats" % spots.size())
	var cross := root.get_node("Village/SnowcatCrossing")
	var thing := cross.get_child(0)
	_strip(thing, ["Cab", "Treads", "Blade"])
	if thing.get_node_or_null("Model") == null:
		var m2 := PolyModels.make("bulldozer", 4.6)
		thing.add_child(m2)
		_own(m2, root)
	print("ridge: snowcat and crossing swapped")
	_save(root, path)
