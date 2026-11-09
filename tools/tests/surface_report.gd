extends SceneTree
## (Nov 9, Rauel: flashing polygons, a speckled wall, a wall you drive
## through) Loads a level and reports:
##  1. FLICKER: two meshes with a face on the same plane, facing the same way
##     and overlapping (the renderer can't tell which is in front, so they
##     flash / speckle: "z-fighting"). Axis-aligned meshes only.
##  2. NO COLLISION: wall-like meshes (tall, thin) that no collision shape
##     covers (you can drive through them).
##   godot --headless --path . -s res://tools/tests/surface_report.gd -- res://scenes/battle/rooftop.tscn
## env: EPS (plane distance, default 0.006 m), MIN_AREA (overlap, m², default 0.25)
## With FIX=1 it also prints "SURFACE_FIX <json>": for each flashing pair
## with different looks, the smaller face moved out 2 cm (the mesh's
## transform before and after). tools/surface_fixes.py gathers these into
## assets/surface_fixes.json, which scripts/surface_fix.gd applies when a
## level loads (only where the mesh is still where it was).
var scene_path := ""
var f := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	scene_path = str(args[0]) if args.size() > 0 else "res://scenes/battle/rooftop.tscn"
	change_scene_to_file(scene_path)


func _process(_d: float) -> bool:
	f += 1
	if f < 4:
		return false
	_report(current_scene)
	quit()
	return true


func _path(n: Node) -> String:
	return str(current_scene.get_path_to(n))


func _axis_aligned(b: Basis) -> bool:
	for v in [b.x.normalized(), b.y.normalized(), b.z.normalized()]:
		var a: Vector3 = v.abs()
		if maxf(a.x, maxf(a.y, a.z)) < 0.999:
			return false
	return true


func _report(root: Node) -> void:
	var eps := float(OS.get_environment("EPS")) if OS.has_environment("EPS") else 0.006
	var min_area := float(OS.get_environment("MIN_AREA")) if OS.has_environment("MIN_AREA") else 0.25
	var meshes: Array = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if mi.transparency > 0.0 or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mat: Material = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null)
		if mat is BaseMaterial3D and ((mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or (mat as BaseMaterial3D).albedo_color.a < 1.0):
			continue
		meshes.append([mi, mi.global_transform * mi.get_aabb(), _axis_aligned(mi.global_transform.basis)])
	var shapes: Array = []
	for n in root.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape == null or cs.disabled:
			continue
		var body := cs.get_parent() as CollisionObject3D
		if body is Area3D:
			continue
		var dm := cs.shape.get_debug_mesh()
		if dm:
			shapes.append(cs.global_transform * dm.get_aabb())
	print("SURFACE_REPORT %s: %d meshes, %d collision shapes" % [scene_path, meshes.size(), shapes.size()])
	# 1. Same-side faces on one plane, overlapping (real triangles on the
	# plane, not just the boxes' bounds). DIFF: different materials (the
	# speckle shows); SAME: one material (hardly shows).
	var flick := 0
	var diff := 0
	var pairs: Array = []
	for i in meshes.size():
		if not meshes[i][2]:
			continue
		var a: AABB = meshes[i][1]
		for j in range(i + 1, meshes.size()):
			if not meshes[j][2]:
				continue
			var b: AABB = meshes[j][1]
			if not a.grow(eps).intersects(b):
				continue
			for ax in 3:
				var u := (ax + 1) % 3
				var v := (ax + 2) % 3
				for side in ["min", "max"]:
					var pa: float = a.position[ax] if side == "min" else a.end[ax]
					var pb: float = b.position[ax] if side == "min" else b.end[ax]
					if absf(pa - pb) > eps:
						continue
					var ra := _face_rect(meshes[i][0], ax, pa, eps)
					var rb := _face_rect(meshes[j][0], ax, pb, eps)
					if ra.size == Vector2.ZERO or rb.size == Vector2.ZERO:
						continue
					var ix := ra.intersection(rb)
					if ix.get_area() < min_area:
						continue
					# (Undersides: only seen from below; left out.)
					if ax == 1 and side == "min":
						continue
					var same := _same_look(meshes[i][0], meshes[j][0])
					flick += 1
					if not same:
						diff += 1
					print("FLICKER %s  %s  &  %s   %s-face on %s=%.3f, %.1f m² overlap" % ["SAME" if same else "DIFF", _path(meshes[i][0]), _path(meshes[j][0]), side, "xyz"[ax], pa, ix.get_area()])
					if not same:
						pairs.append([meshes[i][0], meshes[j][0], ax, side, ra.get_area(), rb.get_area()])
	# 2. Walls nothing collides with.
	var open := 0
	for m in meshes:
		var a: AABB = m[1]
		var thin := minf(a.size.x, a.size.z)
		var long := maxf(a.size.x, a.size.z)
		if a.size.y < 1.2 or thin > 1.5 or long < 3.0:
			continue
		var covered := 0.0
		for s in shapes:
			var ix: AABB = a.intersection(s as AABB)
			if ix.has_volume() or (ix.size.x > 0 and ix.size.y > 0) or (ix.size.z > 0 and ix.size.y > 0):
				covered = maxf(covered, maxf(ix.size.x, ix.size.z) / long)
		if covered < 0.5:
			open += 1
			print("NO COLLISION  %s  at (%.1f, %.1f, %.1f) size (%.1f, %.1f, %.1f), covered %.0f%%" % [_path(m[0]), a.get_center().x, a.get_center().y, a.get_center().z, a.size.x, a.size.y, a.size.z, covered * 100.0])
	if OS.get_environment("FIX") == "1":
		_fixes(root, pairs)
	print("SURFACE_REPORT_DONE flicker=%d diff=%d no_collision=%d" % [flick, diff, open])


var _faces := {}


## The 2D bounds (the other two axes) of the mesh's triangles lying on the
## plane `axis` = `at` (world space); zero when it has none there.
func _face_rect(mi: MeshInstance3D, axis: int, at: float, eps: float) -> Rect2:
	if not _faces.has(mi):
		_faces[mi] = mi.global_transform * mi.mesh.get_faces()
	var f: PackedVector3Array = _faces[mi]
	var u := (axis + 1) % 3
	var v := (axis + 2) % 3
	var r := Rect2()
	var any := false
	for t in range(0, f.size() - 2, 3):
		var p0 := f[t]
		var p1 := f[t + 1]
		var p2 := f[t + 2]
		if absf(p0[axis] - at) > eps or absf(p1[axis] - at) > eps or absf(p2[axis] - at) > eps:
			continue
		if (p1 - p0).cross(p2 - p0).length() < 1e-6:
			continue
		for q: Vector3 in [p0, p1, p2]:
			var q2 := Vector2(q[u], q[v])
			if any:
				r = r.expand(q2)
			else:
				r = Rect2(q2, Vector2.ZERO)
				any = true
	return r


func _look(mi: MeshInstance3D) -> String:
	var m: Material = mi.material_override
	if m == null and mi.get_surface_override_material_count() > 0:
		m = mi.get_surface_override_material(0)
	if m == null and mi.mesh.get_surface_count() > 0:
		m = mi.mesh.surface_get_material(0)
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		return "%s|%s" % [bm.albedo_color, bm.albedo_texture.resource_path if bm.albedo_texture else ""]
	return str(m.get_instance_id()) if m else "none"


func _same_look(a: MeshInstance3D, b: MeshInstance3D) -> bool:
	return _look(a) == _look(b)


const NUDGE := 0.02


## Saved in the scene (not made at run time), not moved by physics.
func _fixable(root: Node, mi: MeshInstance3D) -> bool:
	if mi.owner == null or not mi.skeleton.is_empty():
		return false
	var n: Node = mi
	while n != root and n != null:
		if n is RigidBody3D or n is CharacterBody3D or n is VehicleBody3D or n is AnimatableBody3D:
			return false
		n = n.get_parent()
	return n == root


func _fixes(root: Node, pairs: Array) -> void:
	# Each face's outward move (m): the smaller face of a pair goes out past
	# the other's.
	var off := {}
	for pass_i in 3:
		for p in pairs:
			var a: MeshInstance3D = p[0]
			var b: MeshInstance3D = p[1]
			var ka := [a, p[2], p[3]]
			var kb := [b, p[2], p[3]]
			var oa: float = off.get(ka, 0.0)
			var ob: float = off.get(kb, 0.0)
			if absf(oa - ob) >= NUDGE * 0.5:
				continue
			var fa := _fixable(root, a)
			var fb := _fixable(root, b)
			if not fa and not fb:
				continue
			var move_a: bool = fa and (not fb or float(p[4]) <= float(p[5]))
			if move_a:
				off[ka] = maxf(oa, ob) + NUDGE
			else:
				off[kb] = maxf(oa, ob) + NUDGE
	# Per mesh: its local box grown on those faces.
	var per := {}
	for k in off:
		var mi: MeshInstance3D = k[0]
		if not per.has(mi):
			per[mi] = []
		per[mi].append([k[1], k[2], off[k]])
	var out := {}
	for mi: MeshInstance3D in per:
		var b := mi.global_transform.basis
		var la := mi.get_aabb()
		var lo := Vector3.ZERO
		var hi := Vector3.ZERO
		for f in per[mi]:
			var ax: int = f[0]
			var d: float = f[2]
			var k := 0
			for c in 3:
				if absf(b[c][ax]) > absf(b[k][ax]):
					k = c
			var sgn := signf(b[k][ax])
			var dl := d / b[k].length()
			if (f[1] == "max") == (sgn > 0.0):
				hi[k] = maxf(hi[k], dl)
			else:
				lo[k] = maxf(lo[k], dl)
		var sc := Vector3.ONE
		var sh := Vector3.ZERO
		for k in 3:
			if la.size[k] > 1e-5:
				sc[k] = (la.size[k] + lo[k] + hi[k]) / la.size[k]
				sh[k] = (la.position[k] - lo[k]) - la.position[k] * sc[k]
			else:
				sh[k] = hi[k] - lo[k]
		var m := Transform3D(Basis.from_scale(sc), sh)
		var t0 := mi.transform
		var t1 := t0 * m
		out[str(root.get_path_to(mi))] = [_tf(t0), _tf(t1)]
	print("SURFACE_FIX " + JSON.stringify({"scene": scene_path, "fixes": out}))


func _tf(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
