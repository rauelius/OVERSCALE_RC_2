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
	# 1. Same-side faces on one plane, overlapping.
	var flick := 0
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
				var ou := minf(a.end[u], b.end[u]) - maxf(a.position[u], b.position[u])
				var ov := minf(a.end[v], b.end[v]) - maxf(a.position[v], b.position[v])
				if ou <= 0.0 or ov <= 0.0 or ou * ov < min_area:
					continue
				for side in ["min", "max"]:
					var pa: float = a.position[ax] if side == "min" else a.end[ax]
					var pb: float = b.position[ax] if side == "min" else b.end[ax]
					if absf(pa - pb) <= eps:
						flick += 1
						print("FLICKER  %s  &  %s   %s-face on %s=%.3f, %.1f m² overlap" % [_path(meshes[i][0]), _path(meshes[j][0]), side, "xyz"[ax], pa, ou * ov])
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
	print("SURFACE_REPORT_DONE flicker=%d no_collision=%d" % [flick, open])
