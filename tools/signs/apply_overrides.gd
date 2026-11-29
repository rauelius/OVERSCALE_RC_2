extends SceneTree
## (Nov 27) Applies tools/signs/overrides/*.json (SignOverrides) to the
## saved levels it names (or only the ones given), and saves them.
##   godot --headless --path . -s tools/signs/apply_overrides.gd [-- level.tscn ...]


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var dirs := ["res://scenes/tracks", "res://scenes/basher", "res://scenes/battle", "res://scenes/battle/tour", "res://scenes/soccar"]
	for level in SignOverrides.data():
		if not only.is_empty() and not level in only:
			continue
		var path := ""
		if "/" in level:   # (Nov 28: "battle/powder_ridge.tscn", "tour/daffodil.tscn")
			for d in dirs:
				if path == "" and d.get_file() == level.get_base_dir() and FileAccess.file_exists("%s/%s" % [d, level.get_file()]):
					path = "%s/%s" % [d, level.get_file()]
			if path == "":
				print("no level %s" % level)
				continue
		for d in dirs:
			if path == "" and FileAccess.file_exists("%s/%s" % [d, level]):
				path = "%s/%s" % [d, level]   # (the first: a racing level before a battle copy of the same name)
		if path == "":
			print("no level %s" % level)
			continue
		var root := (load(path) as PackedScene).instantiate()
		var n := SignOverrides.apply(root, path)
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, path)
		print("%s: %d changes" % [path, n])
		root.free()
	quit(0)
