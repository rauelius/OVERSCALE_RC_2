extends SceneTree
## (Nov 26) Fits the painted signs in the level scenes to their boards
## (SignBoards.fit) and writes the new sizes to a JSON file for
## fit_boards.py to put back in the .tscn files (only the scene's own signs,
## not ones in instanced sub-scenes).
##   godot --headless --path . -s tools/signs/fit_boards.gd -- out.json [scene filter]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/fit_boards.json"
	var only: String = args[1] if args.size() > 1 else ""
	var out := {}
	for dir in ["res://scenes/tracks", "res://scenes/basher", "res://scenes/battle", "res://scenes/battle/tour", "res://scenes/soccar"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".tscn"):
				continue
			var path: String = dir + "/" + f
			if only != "" and not path.contains(only):
				continue
			if not FileAccess.get_file_as_string(path).contains("res://scripts/sign_art.gd"):
				continue
			var root := (load(path) as PackedScene).instantiate()
			var rep: Array = SignBoards.fit(root)
			var mine := {}
			var on_boards := 0
			var moved := 0
			for r in rep:
				var s: SignArt = r.sign
				if s.owner != root:
					continue
				var key := str(root.get_path_to(s))
				mine[key] = {"width": s.width, "center": [s.center.x, s.center.y], "depth": s.depth,
					"board": [r.board.x, r.board.y], "before": r.before, "fill": r.get("fill", 0.0), "id": s.sign_id}
				if r.board != Vector2.ZERO:
					on_boards += 1
				else:
					moved += 1
			out[path.trim_prefix("res://")] = mine
			print("%-45s %3d on boards, %2d nudged  %s" % [path.trim_prefix("res://"), on_boards, moved, SignBoards.stats])
			root.free()
	var fa := FileAccess.open(out_path, FileAccess.WRITE)
	fa.store_string(JSON.stringify(out, " "))
	fa.close()
	quit(0)
