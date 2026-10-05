extends SceneTree
## Finds things standing in the road: walks the main road and every side
## road, and at each sample checks points across it (centre and near both
## edges, at car height and at camera height) for scenery meshes or solid
## bodies that contain them. Prints one line per offending node with how
## much of the road it covers and where.
##   -- <track> [step]      (TRACK list: all if "all")

const SKIP := ["Roads", "Terrain", "Race", "Checkpoints", "BoostPads", "ItemBoxes", "Car", "Bot", "Ghost", "HUD", "Sky"]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var step := float(a[1]) if a.size() > 1 else 4.0
	var root: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(root)
	await process_frame
	await physics_frame
	var geos: Array = []
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi is Label3D or gi is CPUParticles3D or gi is GPUParticles3D:
			continue
		if not gi.is_visible_in_tree():
			continue
		var path := str(root.get_path_to(gi))
		var skip := false
		for s in SKIP:
			if path.begins_with(s + "/") or path == s or path.begins_with("Bot"):
				skip = true
		if skip:
			continue
		var bb := gi.global_transform * gi.get_aabb()
		if maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) > 260.0:
			continue
		geos.append([gi, bb, gi.global_transform.affine_inverse(), gi.get_aabb(), path])
	var hits := {}
	var space: PhysicsDirectSpaceState3D = (root as Node3D).get_world_3d().direct_space_state
	var roads: Array = []
	for r in root.find_children("*", "Path3D", true, false):
		if r.get_script() and String(r.get_script().resource_path).ends_with("road_path.gd"):
			roads.append(r)
	for road: Path3D in roads:
		var c := road.curve
		var L := c.get_baked_length()
		var d := 0.0
		while d < L:
			var o := road.to_global(c.sample_baked(d, true))
			var o2 := road.to_global(c.sample_baked(minf(d + 0.5, L), true))
			var fwd := (o2 - o).normalized()
			if fwd.length() < 0.5:
				d += step
				continue
			var right := fwd.cross(Vector3.UP).normalized()
			var up := right.cross(fwd).normalized()
			var hw: float = road.call("width_at", d) * 0.5 if road.has_method("width_at") else 6.0
			if road.has_method("_per_point") and int(road.call("_per_point", road.get("point_gap"), d, 0)) == 1:
				d += step
				continue
			for lat in [0.0, -(hw - 1.5), hw - 1.5]:
				for h in [1.0, 2.6]:
					var p: Vector3 = o + right * float(lat) + up * float(h)
					for gg in geos:
						var bb: AABB = gg[1]
						if not bb.has_point(p):
							continue
						var lp: Vector3 = (gg[2] as Transform3D) * p
						if (gg[3] as AABB).grow(0.05).has_point(lp) and _inside_shape(gg[0], lp):
							var k: String = gg[4]
							if not hits.has(k):
								hits[k] = [0, d, road.name, p]
							hits[k][0] += 1
					var q := PhysicsPointQueryParameters3D.new()
					q.position = p
					q.collide_with_areas = false
					for res in space.intersect_point(q, 8):
						var col: Node = res.collider
						var path := str(root.get_path_to(col))
						if path.begins_with("Roads") or path.begins_with("Terrain") or col is CharacterBody3D:
							continue
						var k2 := "[solid] " + path
						if not hits.has(k2):
							hits[k2] = [0, d, road.name, p]
						hits[k2][0] += 1
			d += step
	var keys := hits.keys()
	keys.sort_custom(func(x, y): return hits[x][0] > hits[y][0])
	print("AUDIT %s: %d things in the road" % [a[0], keys.size()])
	for k in keys:
		var h: Array = hits[k]
		print("  %4d  %s  (first at %s %.0f, %s)" % [h[0], k, h[2], h[1], (h[3] as Vector3).round()])
	quit()


## Round meshes: test against the real shape, not its box.
func _inside_shape(gi: GeometryInstance3D, lp: Vector3) -> bool:
	if not (gi is MeshInstance3D):
		return true
	var m: Mesh = (gi as MeshInstance3D).mesh
	if m is CylinderMesh:
		var cm := m as CylinderMesh
		var t := clampf(lp.y / cm.height + 0.5, 0.0, 1.0)
		var r := lerpf(cm.bottom_radius, cm.top_radius, t)
		return Vector2(lp.x, lp.z).length() <= r + 0.05 and absf(lp.y) <= cm.height * 0.5
	if m is SphereMesh:
		var sm := m as SphereMesh
		return Vector3(lp.x / sm.radius, lp.y / (sm.height * 0.5), lp.z / sm.radius).length() <= 1.02
	return true

