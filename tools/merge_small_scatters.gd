extends SceneTree
## Performance (Nov 1, Rauel: Inda-Zone and Jeremy Swamp Road run worse than
## the other tracks). The concept-art dressing (concept_kit._part: shelves,
## jars, pots, leaves, lanterns...) was saved as one ScatterMesh per
## different mesh and look, and most of those meshes are one of a kind:
## Inda-Zone had 4,175 of them holding 1 to 6 copies each, every one its own
## draw (and again for each shadow split), and each spread across the whole
## map, so none was ever left out for being off screen.
## This bakes every small ScatterMesh (under ScatterMesh.CHUNK_MIN copies,
## no per-copy colours) into plain meshes, one per look per 48 m square,
## that look exactly the same. The big ones (trees, crowds) stay
## MultiMeshes: copies of one mesh are cheap, and they're already cut into
## squares when they load.
## The baked meshes are big, so they go in their own binary scene next to
## the track (<track>_dressing.scn, under a "MergedDressing" node at the
## track's root) instead of swelling its text scene.
##   godot --headless --path . -s res://tools/merge_small_scatters.gd -- res://scenes/tracks/zen_leaf.tscn [more scenes]
## Prints MERGE <scene> scatters <before> -> meshes <after>.

const CELL := 48.0


func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		_merge(path)
	quit()


## Safe to bake: nothing in the game can find it, move it, hide it or break
## it. The piece is in no group, and every node above it up to the root is a
## plain, visible Node3D with no script and no group (not a prop that
## breaks, a moving platform, or a part a level's script shows or hides).
func _only_scenery(n: Node, root: Node) -> bool:
	if not _plain_groups(n):
		return false
	var up := n.get_parent()
	while up != null and up != root:
		if up.get_class() != "Node3D" or up.get_script() != null or not _plain_groups(up) or not (up as Node3D).visible:
			return false
		up = up.get_parent()
	return true


func _plain_groups(n: Node) -> bool:
	for g in n.get_groups():
		if not str(g).begins_with("_"):
			return false
	return true


func _merge(path: String) -> void:
	var packed := load(path) as PackedScene
	var root := packed.instantiate()
	var groups := {}     # key -> {"parent", "mat", "shadow", "tool"... }
	var gone: Array = []
	for n in root.find_children("*", "MultiMeshInstance3D", true, false):
		if n.get_script() == null or not ("data" in n):
			continue
		var with_colors := bool(n.get("with_colors"))
		var mesh := n.get("mesh_res") as Mesh
		var data: PackedFloat32Array = n.get("data")
		var count := data.size() / 12
		if with_colors or mesh == null or count == 0 or count >= ScatterMesh.CHUNK_MIN:
			continue
		var mmi := n as MultiMeshInstance3D
		if mmi.get_child_count() > 0 or mmi.visibility_range_end > 0.0 or not mmi.visible or not _only_scenery(mmi, root):
			continue
		var parent := mmi.get_parent()
		# Where this sits relative to the track's root (its parents' moves too).
		var to_root := mmi.transform
		var up := parent
		while up != root and up != null:
			if up is Node3D:
				to_root = (up as Node3D).transform * to_root
			up = up.get_parent()
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			# (Which vertex data the surface has: only alike ones go together.)
			var arrs := mesh.surface_get_arrays(s)
			var fmt := 0
			for slot in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
				if arrs[slot] != null:
					fmt |= 1 << slot
			var mat: Material = mmi.material_override if mmi.material_override else mesh.surface_get_material(s)
			for i in count:
				var o := i * 12
				var xf := Transform3D(Basis(Vector3(data[o], data[o + 4], data[o + 8]), Vector3(data[o + 1], data[o + 5], data[o + 9]), Vector3(data[o + 2], data[o + 6], data[o + 10])), Vector3(data[o + 3], data[o + 7], data[o + 11]))
				var at := to_root * xf.origin
				var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
				var key := "%d|%d|%d|%d|%d|%d" % [mat.get_instance_id() if mat else 0, mmi.cast_shadow, fmt, cell.x, cell.y, mmi.layers]
				if not groups.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[key] = {"st": st, "mat": mat, "shadow": mmi.cast_shadow, "layers": mmi.layers, "cell": cell}
				(groups[key].st as SurfaceTool).append_from(mesh, s, to_root * xf)
		gone.append(mmi)
	var before := gone.size()
	var names := {}
	for g in gone:
		names[str(g.name).rstrip("0123456789_")] = true
	print("MERGE_NAMES %s %s" % [path, ", ".join(PackedStringArray(names.keys()))])
	if before == 0:
		print("MERGE %s nothing to merge (already done?)" % path)
		root.free()
		return
	for g in gone:
		g.get_parent().remove_child(g)
		g.free()
	var holder := Node3D.new()
	holder.name = "MergedDressing"
	var k := 0
	for key in groups:
		var g: Dictionary = groups[key]
		var mi := MeshInstance3D.new()
		mi.name = "Merged_%d" % k
		k += 1
		mi.mesh = (g.st as SurfaceTool).commit()
		mi.material_override = g.mat
		mi.cast_shadow = g.shadow
		mi.layers = g.layers
		holder.add_child(mi)
		mi.owner = holder
	var dress_path := path.get_basename() + "_dressing.scn"
	var dress := PackedScene.new()
	dress.pack(holder)
	var err1 := ResourceSaver.save(dress, dress_path, ResourceSaver.FLAG_COMPRESS)
	holder.free()
	var old_holder := root.get_node_or_null("MergedDressing")
	if old_holder:
		root.remove_child(old_holder)
		old_holder.free()
	var inst := (load(dress_path) as PackedScene).instantiate()
	root.add_child(inst)
	inst.owner = root
	var out := PackedScene.new()
	out.pack(root)
	var err := ResourceSaver.save(out, path)
	print("MERGE %s scatters %d -> meshes %d in %s (saved: %s, %s)" % [path, before, k, dress_path, error_string(err1), error_string(err)])
	root.free()
