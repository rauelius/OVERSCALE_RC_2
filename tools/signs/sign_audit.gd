extends SceneTree
## (Nov 27) Every painted sign in the given levels, with what's wrong with it
## by Rauel's rules (claude/game-signs-fix-plan-nov27.md), as JSON lines:
##   path, id, at (its middle), w x h (metres), normal (its face), board (what
##   it's on: name and size, or ""), through (meshes it passes through, not
##   its board), road (metres from the main road's edge; negative = over the
##   road), up (metres above the road there), faces (+1 towards the cars
##   coming, -1 away; 0 side-on), name_dup (it's the level's own name),
##   two_sided.
##   godot --headless --path . -s tools/signs/sign_audit.gd -- out.jsonl scenes/tracks/x.tscn ...
const BoardsLib := preload("res://scripts/sign_boards.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	for i in range(1, args.size()):
		var path: String = args[i]
		if not path.begins_with("res://"):
			path = "res://" + path
		var root := (load(path) as PackedScene).instantiate()
		_audit(root, path, out)
		root.free()
	out.close()
	quit(0)


func _xf(n: Node, root: Node) -> Transform3D:
	return SignBoards.xf(n, root)


func _audit(root: Node, path: String, out: FileAccess) -> void:
	var boxes := SignBoards._boxes(root)
	SignBoards.fit(root)   # (sorts the signs; a fitted level is unchanged)
	var rm := root.get_node_or_null("RaceManager")
	var road: Path3D = rm.get("main_route") if rm and rm.get("main_route") is Path3D else null
	var level_words := path.get_file().get_basename().replace("_", " ")
	for s in root.find_children("*", "SignArt", true, false):
		var sa := s as SignArt
		var t := _xf(sa, root)
		var sz := sa.size() * Vector2(t.basis.x.length(), t.basis.y.length())
		var c := t * Vector3(sa.center.x, sa.center.y, sa.depth)
		var n := t.basis.z.normalized()
		var rec := {"level": path.get_file(), "path": str(root.get_path_to(sa)), "id": sa.sign_id,
			"at": [snappedf(c.x, 0.1), snappedf(c.y, 0.1), snappedf(c.z, 0.1)], "w": snappedf(sz.x, 0.01), "h": snappedf(sz.y, 0.01),
			"normal": [snappedf(n.x, 0.01), snappedf(n.y, 0.01), snappedf(n.z, 0.01)], "two_sided": sa.two_sided, "billboard": sa.billboard,
			"why": str(SignBoards.why.get(sa, ""))}
		var b := SignBoards.board_of(sa, root, boxes)
		rec["board"] = "" if b.is_empty() else "%s %.1fx%.1f" % [(b.node as Node).name, b.fw, b.fh]
		# Through: any mesh box (not its board) the sign's rect cuts into.
		var hits: Array = []
		var u := t.basis.x.normalized()
		var v := t.basis.y.normalized()
		for m in boxes:
			if not b.is_empty() and m.node == b.node:
				continue
			var mn := m.node as Node
			if mn.get_parent() is SignArt or str(mn.get_parent().name).begins_with("SignOff_"):
				continue
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for k in 8:
				var corner: Vector3 = m.o
				for a in 3:
					corner += (m.ax[a] as Vector3) * float(m.half[a]) * (1.0 if k & (1 << a) else -1.0)
				var r := corner - c
				var q := Vector3(r.dot(u), r.dot(v), r.dot(n))
				lo = lo.min(q)
				hi = hi.max(q)
			# (Inset a little: touching an edge isn't passing through.)
			if lo.z < -0.05 and hi.z > 0.05 and lo.x < sz.x * 0.5 - 0.3 and hi.x > -sz.x * 0.5 + 0.3 and lo.y < sz.y * 0.5 - 0.3 and hi.y > -sz.y * 0.5 + 0.3:
				var size: Vector3 = Vector3(float(m.half[0]), float(m.half[1]), float(m.half[2])) * 2.0
				if size.x * size.y * size.z < 200000.0:   # (not the sky dome or the ground)
					hits.append("%s(%s)" % [mn.name, str(mn.get_parent().name)])
		rec["through"] = hits.slice(0, 6)
		if road:
			var L := road.curve.get_baked_length()
			var off := road.curve.get_closest_offset(road.to_local(c))
			var on := road.to_global(road.curve.sample_baked(off, true))
			var half := float(road.call("width_at", off)) * 0.5 if road.has_method("width_at") else 8.0
			var flat := Vector2(c.x - on.x, c.z - on.z).length()
			# The sign's lowest point over the road's edge.
			var low := c.y - sz.y * 0.5
			rec["road"] = snappedf(flat - half - sz.x * 0.5 * absf(u.dot((on - c).normalized())), 0.1)
			rec["up"] = snappedf(low - on.y, 0.1)
			rec["off"] = snappedf(off, 1.0)
			# Facing the cars coming: the road 40 m before it, seen from the sign.
			var from := road.to_global(road.curve.sample_baked(fposmod(off - 40.0, L), true))
			var look := (from - c)
			look.y = 0.0
			var nf := Vector3(n.x, 0.0, n.z)
			rec["faces"] = snappedf(nf.normalized().dot(look.normalized()), 0.01) if nf.length() > 0.1 and look.length() > 0.1 else 0.0
		var words := sa.sign_id.replace("_", " ")
		rec["name_dup"] = level_words.contains(words) or words.contains(level_words)
		out.store_line(JSON.stringify(rec))
