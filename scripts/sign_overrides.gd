class_name SignOverrides
extends RefCounted
## (Nov 27, Rauel's playtest: claude/game-signs-fix-plan-nov27.md) Fixes for
## single signs that the board fit (SignBoards) can't work out on its own,
## from tools/signs/overrides/<level>.json: {level file name: {node path or
## "@geometry": action}}. Applied after the fit, by the level builders and
## by tools/signs/apply_overrides.gd for the saved levels.
##
## A sign's action (all optional, in this order):
##   "remove": true                      gone (redundant, or no place for it)
##   "id": "other_sign"                  another painted sign (variety)
##   "board": "path/to/Mesh"             onto that box's face that looks the
##       way the sign does: top and bottom touching ("fill": "height", the
##       default), or "width"; a single sign may go past the sides by "over"
##       (default 0.2 = 20%), in front of the face by 3 cm
##   "face": [x, z]                      turned to face this way (world, flat)
##   "at": [x, y, z]                     its middle here (world)
##   "width": w                          this wide (metres)
##   "two_sided": bool
## Everything is absolute, so applying the list twice changes nothing more.
## The "@geometry" entry: {"remove": [paths], "at": {path: [x, y, z]},
##   "scale_y_to": {path: top y}, "scatter_clear": {scatter path: [[x, z, r]]}}
##   for the scenery around signs (trees in
##   front of one, posts through one: Rauel "posts should end where the sign
##   begins").

## One file per level (so several people can work on different levels at
## once): tools/signs/overrides/<level name>.json holds that level's
## {sign path: actions, "@geometry": {...}}.
const DIR := "res://tools/signs/overrides"
static var _data = null


static func data() -> Dictionary:
	if _data == null:
		_data = {}
		for fn in DirAccess.get_files_at(DIR):
			if not fn.ends_with(".json"):
				continue
			var j = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [DIR, fn]))
			if j is Dictionary:
				# (Nov 28) "battle__powder_ridge.json": a level whose file name
				# a racing track also has -> "battle/powder_ridge.tscn".
				_data[fn.get_basename().replace("__", "/") + ".tscn"] = j
	return _data


## Writes one level's overrides (level = its scene's file name).
static func save_level(level: String, ov: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var fa := FileAccess.open("%s/%s.json" % [DIR, level.get_basename()], FileAccess.WRITE)
	fa.store_string(JSON.stringify(ov, " ", false))
	fa.close()
	_data = null


## The overrides for a level (its scene's file name, or its path), {} if
## none. A level outside scenes/tracks whose name a racing track also has
## only takes its own folder's file ("battle/powder_ridge.tscn").
static func for_level(level: String) -> Dictionary:
	return data().get(key_of(level), {})


static func key_of(level: String) -> String:
	if not "/" in level:
		return level
	var dir := level.get_base_dir().get_file()
	var q := "%s/%s" % [dir, level.get_file()]
	if data().has(q):
		return q
	if dir != "tracks" and FileAccess.file_exists("res://scenes/tracks/" + level.get_file()):
		return q   # (not the racing track's fixes)
	return level.get_file()


## Applies `level`'s overrides to `root` (a level not in the tree).
## Returns how many things it changed.
static func apply(root: Node, level: String) -> int:
	var ov := for_level(level)
	level = key_of(level)
	var n := 0
	for key in ov:
		if key == "@geometry":
			continue
		var s := root.get_node_or_null(NodePath(key)) as SignArt
		if s == null:
			push_warning("SignOverrides: %s has no sign %s" % [level, key])
			continue
		n += _sign(root, s, ov[key])
	if ov.has("@geometry"):
		n += _geometry(root, ov["@geometry"])
	return n


static func _sign(root: Node, s: SignArt, a: Dictionary) -> int:
	if a.get("remove", false):
		s.get_parent().remove_child(s)
		s.free()
		return 1
	if a.has("id"):
		s.sign_id = str(a.id)
	if a.has("two_sided"):
		s.two_sided = bool(a.two_sided)
	if a.has("board") and a.has("face"):
		# (Turned first, so the board's face it goes on is the one it now
		# faces: a sign on a gantry's back turned round to its front.)
		_face(root, s, a.face)
	if a.has("board"):
		var b := root.get_node_or_null(NodePath(str(a.board))) as Node3D
		if b:
			_onto(root, s, b, str(a.get("fill", "height")), float(a.get("over", 0.2)))
			if a.get("trim", false):
				_trim(root, s, b, float(a.get("over", 0.2)), float(a.get("fill_frac", 1.0)))
		else:
			push_warning("SignOverrides: no board %s" % a.board)
	if a.has("face") and not a.has("board"):
		_face(root, s, a.face)
	if a.has("at"):
		var t2 := SignBoards.xf(s, root)
		t2.origin += Vector3(float(a.at[0]), float(a.at[1]), float(a.at[2])) - _middle(root, s)
		_set_global(root, s, t2)
	if a.has("width"):
		var t3 := SignBoards.xf(s, root)
		s.width = float(a.width) / t3.basis.x.length()
	return 1


## The painted part of a sign's picture (alpha > 40), as fractions of it:
## Rect2(u0, v0, width, height), v down. Many pictures have see-through
## margins (1/18 Championship: the plate is the top 46%), so a fit by the
## whole picture leaves the plate short of the board's top and bottom.
static var _opaque := {}


static func opaque(id: String) -> Rect2:
	if _opaque.has(id):
		return _opaque[id]
	var r := Rect2(0, 0, 1, 1)
	var img := Image.load_from_file(ProjectSettings.globalize_path(SignArt.ART % id))
	if img:
		var w := img.get_width()
		var h := img.get_height()
		var x0 := w
		var y0 := h
		var x1 := -1
		var y1 := -1
		for y in h:
			for x in w:
				if img.get_pixel(x, y).a > 40.0 / 255.0:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
		if x1 >= 0:
			r = Rect2(float(x0) / w, float(y0) / h, float(x1 + 1 - x0) / w, float(y1 + 1 - y0) / h)
	_opaque[id] = r
	return r


## (Rauel: "See how it take up the entire top and bottom? Thats how they are
## ALL supposed to be.") After _onto: resized and shifted so the PAINTED part
## (not the picture's see-through margins) spans the board face's height
## (times `frac`), centred on the face, its width at most the face's
## width * (1 + over).
static func _trim(root: Node, s: SignArt, b: Node3D, over: float, frac: float) -> void:
	var mi := b as MeshInstance3D
	var aabb := mi.get_aabb() if mi else AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	var bt := SignBoards.xf(b, root)
	var st := SignBoards.xf(s, root)
	var sx := st.basis.x.normalized()
	var sy := st.basis.y.normalized()
	# The face's height and width, along the sign's own up and across.
	var fh := 0.0
	var fw := 0.0
	for i in 3:
		var ax: Vector3 = bt.basis[i]
		var len := aabb.size[i] * ax.length()
		fh += absf(ax.normalized().dot(sy)) * len
		fw += absf(ax.normalized().dot(sx)) * len
	var tex := s.texture()
	if tex == null:
		return
	var aspect := float(tex.get_width()) / float(maxi(tex.get_height(), 1))
	var o := opaque(s.sign_id)
	var H := fh * frac / o.size.y
	var W := H * aspect
	if W * o.size.x > fw * (1.0 + over):
		W = fw * (1.0 + over) / o.size.x
		H = W / aspect
	var sc := st.basis.get_scale()
	var mid := _middle(root, s)
	s.width = W / sc.x
	# The painted part's middle on the face's middle (the quad's middle moves
	# the other way).
	var du := (o.position.x + o.size.x * 0.5 - 0.5) * W
	var dv := -(o.position.y + o.size.y * 0.5 - 0.5) * H
	s.center = Vector2(-du / sc.x, -dv / sc.y)
	var now := _middle(root, s)
	# (_middle includes center: put the painted middle where the plain middle was.)
	var t := SignBoards.xf(s, root)
	t.origin += mid - (now + sx * du + sy * dv)
	_set_global(root, s, t)


## Turns `s` to face the flat direction `face` [x, z], its middle kept.
static func _face(root: Node, s: SignArt, face: Array) -> void:
	var f := Vector3(float(face[0]), 0.0, float(face[1])).normalized()
	var c2 := _middle(root, s)
	var t := SignBoards.xf(s, root)
	var sc := t.basis.get_scale()
	_set_xf(root, s, Transform3D(Basis.looking_at(-f, Vector3.UP).scaled(sc), t.origin), c2)


## The sign's middle (root space).
static func _middle(root: Node, s: SignArt) -> Vector3:
	return SignBoards.xf(s, root) * Vector3(s.center.x, s.center.y, s.depth)


## Gives `s` the root-space transform `t`, then shifts it so its middle stays
## at `keep`.
static func _set_xf(root: Node, s: SignArt, t: Transform3D, keep: Vector3) -> void:
	_set_global(root, s, t)
	var now := _middle(root, s)
	var t2 := SignBoards.xf(s, root)
	t2.origin += keep - now
	_set_global(root, s, t2)


static func _set_global(root: Node, n: Node3D, t: Transform3D) -> void:
	var parent_xf := SignBoards.xf(n.get_parent(), root) if n.get_parent() != root else Transform3D.IDENTITY
	n.transform = parent_xf.affine_inverse() * t


## Onto box `b`'s face that looks most the way the sign does.
static func _onto(root: Node, s: SignArt, b: Node3D, fill: String, over: float) -> void:
	var mi := b as MeshInstance3D
	var aabb := mi.get_aabb() if mi else AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	var bt := SignBoards.xf(b, root)
	var st := SignBoards.xf(s, root)
	var want := st.basis.z.normalized()
	var ax := [bt.basis.x, bt.basis.y, bt.basis.z]
	var best := -2.0
	var k := 2
	var sgn := 1.0
	for i in 3:
		var d := (ax[i] as Vector3).normalized().dot(want)
		if absf(d) > best:
			best = absf(d)
			k = i
			sgn = signf(d)
	var n := (ax[k] as Vector3).normalized() * sgn
	var half := [aabb.size.x * 0.5 * (ax[0] as Vector3).length(), aabb.size.y * 0.5 * (ax[1] as Vector3).length(), aabb.size.z * 0.5 * (ax[2] as Vector3).length()]
	var centre := bt * aabb.get_center()
	var face := centre + n * float(half[k])
	# The face's up and across.
	var up_i := -1
	var across_i := -1
	for i in 3:
		if i == k:
			continue
		if absf((ax[i] as Vector3).normalized().y) > 0.7 and up_i < 0:
			up_i = i
		else:
			across_i = i
	if up_i < 0:
		up_i = 1 if k != 1 else 2
		across_i = 3 - k - up_i
	var fh := float(half[up_i]) * 2.0
	var fw := float(half[across_i]) * 2.0
	var tex := s.texture()
	var aspect := float(tex.get_width()) / float(maxi(tex.get_height(), 1)) if tex else 3.0
	var w := fh * aspect if fill == "height" else fw
	w = minf(w, fw * (1.0 + over))
	# Upright, facing out of the face, middle on it, 3 cm off it.
	var t := Transform3D(Basis.looking_at(-n, Vector3.UP), face + n * 0.03)
	var sc := st.basis.get_scale()
	t.basis = t.basis.scaled(sc)
	_set_global(root, s, t)
	s.center = Vector2.ZERO
	s.depth = 0.0
	s.width = w / sc.x


static func _geometry(root: Node, g: Dictionary) -> int:
	var n := 0
	for p in g.get("remove", []):
		var node := root.get_node_or_null(NodePath(str(p)))
		if node:
			node.get_parent().remove_child(node)
			node.free()
			n += 1
	# "scatter_clear": {scatter path: [[x, z, radius], ...]}: the scatter's
	# copies (trees) standing within those circles (root space) go, e.g.
	# the trees in front of Greenwich Avenue's sign (Rauel: "Why not remove
	# the trees at this spot so we can see the sign?").
	var sc: Dictionary = g.get("scatter_clear", {})
	for p in sc:
		var sm := root.get_node_or_null(NodePath(str(p))) as MultiMeshInstance3D
		if sm == null or not ("data" in sm):
			continue
		var stride := 16 if sm.get("with_colors") else 12
		var src: PackedFloat32Array = sm.get("data")
		var keep := PackedFloat32Array()
		var pt := SignBoards.xf(sm, root)
		for i in range(0, src.size(), stride):
			var o := pt * Vector3(src[i + 3], src[i + 7], src[i + 11])
			var gone := false
			for c in sc[p]:
				if Vector2(o.x - float(c[0]), o.z - float(c[1])).length() <= float(c[2]):
					gone = true
			if gone:
				n += 1
			else:
				keep.append_array(src.slice(i, i + stride))
		sm.set("data", keep)
	var at: Dictionary = g.get("at", {})
	for p in at:
		var node := root.get_node_or_null(NodePath(str(p))) as Node3D
		if node:
			var pt := SignBoards.xf(node.get_parent(), root) if node.get_parent() != root else Transform3D.IDENTITY
			node.position = pt.affine_inverse() * Vector3(float(at[p][0]), float(at[p][1]), float(at[p][2]))
			n += 1
	var sy: Dictionary = g.get("scale_y_to", {})
	for p in sy:
		# A post (a box or a cylinder standing on the ground): its top down
		# to this height, its foot where it was.
		var node := root.get_node_or_null(NodePath(str(p))) as Node3D
		if node == null:
			continue
		var mi := node as MeshInstance3D
		if mi == null:
			mi = node.find_child("*", true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var t := SignBoards.xf(mi, root)
		var bb := mi.get_aabb()
		var foot := (t * bb.position).y
		var top := (t * bb.end).y
		var want := float(sy[p])
		if want >= top or want <= foot + 0.1:
			continue
		var k := (want - foot) / (top - foot)
		node.scale.y *= k
		node.position.y = foot + (node.position.y - foot) * k
		n += 1
	# "clear_trees": [[x, z, radius], ...]: the trees standing there (in the
	# levels' batched tree MultiMeshes) are taken away, so a sign behind
	# them shows (Rauel: "Why not remove the trees at this spot so we can
	# see the sign?").
	var spots: Array = g.get("clear_trees", [])
	if not spots.is_empty():
		for mmi in root.find_children("*", "MultiMeshInstance3D", true, false):
			var nm := str(mmi.name).to_lower()
			if not (nm.contains("tree") or nm.contains("pine") or nm.contains("crown") or nm.contains("trunk")):
				continue
			var mt := SignBoards.xf(mmi, root)
			if mmi is ScatterMesh:
				# (Its instances live in `data`: 12 floats of transform rows,
				# + 4 of colour; origin x, y, z at 3, 7, 11.)
				var sm := mmi as ScatterMesh
				var stride := 16 if sm.with_colors else 12
				var keep := PackedFloat32Array()
				for j in range(0, sm.data.size() - stride + 1, stride):
					var o := mt * Vector3(sm.data[j + 3], sm.data[j + 7], sm.data[j + 11])
					var hit := false
					for sp in spots:
						if Vector2(o.x - float(sp[0]), o.z - float(sp[1])).length() < float(sp[2]):
							hit = true
					if hit:
						n += 1
					else:
						keep.append_array(sm.data.slice(j, j + stride))
				sm.data = keep
	return n
