extends SceneTree
## (Nov 26) Measures 3D text labels the way they draw (their box in their own
## space, alignment and offset included) so a painted sign can take each
## one's place at the same size. Needs a real renderer for the font:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/signs/measure_labels.gd -- <in.json> <out.json>
## in.json: [{scene, path}], out.json: {"scene|path": [x, y, w, h]}.
var todo: Array = []
var out := {}
var holder: Node3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	todo = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	holder = Node3D.new()
	root.add_child(holder)
	_run.call_deferred(a[1])


func _run(out_path: String) -> void:
	var by_scene := {}
	for t in todo:
		if not by_scene.has(t.scene):
			by_scene[t.scene] = []
		by_scene[t.scene].append(t.path)
	for sc in by_scene:
		var ps := load("res://" + str(sc)) as PackedScene
		var inst := ps.instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
		var copies := {}
		for p in by_scene[sc]:
			var l := inst.get_node_or_null(NodePath(p)) as Label3D
			if l == null:
				printerr("missing %s %s" % [sc, p])
				continue
			var c := l.duplicate(0) as Label3D
			c.transform = Transform3D.IDENTITY
			c.set_script(null)
			holder.add_child(c)
			copies[p] = c
		await process_frame
		await process_frame
		for p in copies:
			var c: Label3D = copies[p]
			var b := c.get_aabb()
			out["%s|%s" % [sc, p]] = [b.position.x, b.position.y, b.size.x, b.size.y]
			c.queue_free()
		inst.free()
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("measured %d" % out.size())
	quit()
