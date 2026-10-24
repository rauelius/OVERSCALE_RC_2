extends SceneTree
## Ground mesh showing through a road's or floor's mesh (Oct 23, Rauel:
## Orange Oval "graphical issues between road and grass"). For each named
## surface mesh, vertical rays through it on a 0.5 m grid: where the
## Terrain's own drawn mesh is above the surface's drawn mesh (or within
## MARGIN of it, where they flicker), counted. SCENE=<res path>
## NAMES=<node names, comma> MARGIN (default 0.02). Prints MESH_POKE lines.
func _tm(mi: MeshInstance3D) -> Array:
	var faces := mi.mesh.get_faces()
	var xf := mi.global_transform
	for i in faces.size():
		faces[i] = xf * faces[i]
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	return [tm, faces]

func _initialize() -> void:
	var main: Node = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)
	var margin := float(OS.get_environment("MARGIN")) if OS.get_environment("MARGIN") != "" else 0.02
	var ground := main.get_node("Terrain/Ground") as MeshInstance3D
	var gtm: TriangleMesh = _tm(ground)[0]
	for nm in OS.get_environment("NAMES").split(",", false):
		var n := main.find_child(nm, true, false)
		if n == null:
			print("no ", nm); continue
		var mi := n.get_node_or_null("Mesh") as MeshInstance3D if not (n is MeshInstance3D) else n as MeshInstance3D
		var r: Array = _tm(mi)
		var rtm: TriangleMesh = r[0]
		var bb := AABB((r[1] as PackedVector3Array)[0], Vector3.ZERO)
		for v in (r[1] as PackedVector3Array):
			bb = bb.expand(v)
		var total := 0
		var above := 0
		var close := 0
		var worst := -9.0
		var worst_at := Vector3.ZERO
		var x := bb.position.x
		while x < bb.end.x:
			var z := bb.position.z
			while z < bb.end.z:
				var top := Vector3(x, bb.end.y + 5.0, z)
				var hr: Dictionary = rtm.intersect_ray(top, Vector3.DOWN)
				if not hr.is_empty():
					total += 1
					var hg: Dictionary = gtm.intersect_ray(top, Vector3.DOWN)
					if not hg.is_empty():
						var d: float = (hg.position as Vector3).y - (hr.position as Vector3).y
						if d > 0.0: above += 1
						elif d > -margin: close += 1
						if d > worst:
							worst = d
							worst_at = hr.position
				z += 0.5
			x += 0.5
		print("MESH_POKE %s: %d samples, ground above the surface at %d, within %.2f m at %d; worst %.3f m at %s" % [nm, total, above, margin, close, worst, worst_at.snapped(Vector3.ONE * 0.1)])
	quit()
