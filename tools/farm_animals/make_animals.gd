extends SceneTree
## Quaternius' farm animals (CC0) as game scenes (Oct 22):
## assets/models/farm_animals/<id>.scn, real size (the FBX files are about
## four times too big), standing on y = 0, the Idle animation looping (the
## root's script, scripts/idle_animal.gd, starts each one at a random point
## so a herd isn't in step). Death and Jump are left out of use (the game is
## family-friendly). Needs a clone of rauelius/mega_assets:
##   MEGA=/path/to/mega_assets godot --headless --path . -s res://tools/farm_animals/make_animals.gd
## id: [file, length in metres nose to tail]
const SRC := {
	"cow": ["Cow.fbx", 2.4],
	"horse": ["Horse.fbx", 2.4],
	"sheep": ["Sheep.fbx", 1.3],
	"pig": ["Pig.fbx", 1.5],
}
var _mats := {}


func _own_all(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)


func _initialize() -> void:
	var dir := OS.get_environment("MEGA").path_join("3d/quaternius-farm-animals/FBX")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/farm_animals"))
	for id: String in SRC:
		var doc := FBXDocument.new()
		var st := FBXState.new()
		if doc.append_from_file(dir.path_join(SRC[id][0]), st) != OK:
			print("ANIMALS %s missing" % id)
			continue
		var model := doc.generate_scene(st) as Node3D
		var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		# Plain rough materials (the pack's are glossy).
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			var m := StandardMaterial3D.new()
			m.albedo_color = src.albedo_color if src else Color.WHITE
			m.roughness = 0.9
			mi.set_surface_override_material(s, m)
		mi.visibility_range_end = 220.0
		mi.visibility_range_end_margin = 10.0
		var rel := Transform3D.IDENTITY
		var n: Node = mi
		while n != model:
			rel = (n as Node3D).transform * rel
			n = n.get_parent()
		var ab := rel * mi.get_aabb()
		var k := float(SRC[id][1]) / maxf(ab.size.x, ab.size.z)
		var root := Node3D.new()
		root.name = id.capitalize()
		root.set_script(load("res://scripts/idle_animal.gd"))
		model.name = "Model"
		model.scale = Vector3.ONE * k
		model.position.y = -ab.position.y * k
		root.add_child(model)
		model.owner = root
		_own_all(model, root)
		var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for a in ap.get_animation_list():
			if str(a).ends_with("Idle"):
				ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
				ap.autoplay = a
		var ps := PackedScene.new()
		ps.pack(root)
		var err := ResourceSaver.save(ps, "res://assets/models/farm_animals/%s.scn" % id)
		print("ANIMALS %s scale=%.3f size=%s autoplay=%s saved=%s" % [id, k, str((ab.size * k).snapped(Vector3.ONE * 0.01)), ap.autoplay, err == OK])
		root.free()
	quit()
