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
##   "scale_y_to": {path: top y}} for the scenery around signs (trees in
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
				_data[fn.get_basename() + ".tscn"] = j
	return _data


## Writes one level's overrides (level = its scene's file name).
static func save_level(level: String, ov: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var fa := FileAccess.open("%s/%s.json" % [DIR, level.get_basename()], FileAccess.WRITE)
	fa.store_string(JSON.stringify(ov, " ", false))
	fa.close()
	_data = null


## The overrides for a level (its scene's file name), {} if none.
static func for_level(level: String) -> Dictionary:
	return data().get(level, {})


## Applies `level`'s overrides to `root` (a level not in the tree).
## Returns how many things it changed.
static func apply(root: Node, level: String) -> int:
	var ov := for_level(level)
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
	if a.has("board"):
		var b := root.get_node_or_null(NodePath(str(a.board))) as Node3D
		if b:
			_onto(root, s, b, str(a.get("fill", "height")), float(a.get("over", 0.2)))
		else:
			push_warning("SignOverrides: no board %s" % a.board)
	if a.has("face"):
		var f := Vector3(float(a.face[0]), 0.0, float(a.face[1])).normalized()
		var c2 := _middle(root, s)
		var t := SignBoards.xf(s, root)
		var sc := t.basis.get_scale()
		_set_xf(root, s, Transform3D(Basis.looking_at(-f, Vector3.UP).scaled(sc), t.origin), c2)
	if a.has("at"):
		var t2 := SignBoards.xf(s, root)
		t2.origin += Vector3(float(a.at[0]), float(a.at[1]), float(a.at[2])) - _middle(root, s)
		_set_global(root, s, t2)
	if a.has("width"):
		var t3 := SignBoards.xf(s, root)
		s.width = float(a.width) / t3.basis.x.length()
	return 1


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
	return n
