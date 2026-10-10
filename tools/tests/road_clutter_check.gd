extends SceneTree
## Finds scenery a car drives straight through: visible geometry (meshes and
## multimesh instances) that crosses the drivable road at car height
## (0.35 and 0.9 m over the surface, inside 92% of the width) with nothing
## solid there. Rauel, Oct 10: the netting round Jester's ball pit hung over
## the road; "similar issue happens in some other levels".
## Args: [track ids...] (default all built tracks). Also SOLID=1 to list
## solid obstacles on the road too.
## Prints one line per offending node (how many hits, where the first was).

const H := [0.35, 0.9]
const LANES := 7
const STEP := 2.0
const BUCKET := 8.0
const BIG := 14.0
const SKIP_SHADERS := ["light_shaft", "fog_curtain", "god_ray", "glow_card", "dust", "heat_haze"]

var SCATTER: Script = load("res://scripts/scatter_mesh.gd")
var tracks: Array = []
var i := 0
var f := 0
var main: Node
var total := 0
var _cur_road := ""
var _faces := {}     # mesh -> PackedVector3Array
var _tri_grid := {}  # mesh -> {Vector2i: PackedInt32Array}


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for t in TrackCatalog.TRACKS:
		if TrackCatalog.is_built(t) and (only.is_empty() or t.id in only):
			tracks.append(t)


func _physics_process(_d: float) -> bool:
	if main == null:
		if i >= tracks.size():
			print("ROAD CLUTTER DONE: %d offending nodes" % total)
			quit()
			return true
		RaceSetup.mode = "time_trial"
		main = (load(TrackCatalog.scene_path(tracks[i])) as PackedScene).instantiate()
		root.add_child(main)
		f = 0
		return false
	f += 1
	if f == 4:
		_check(str(tracks[i].id))
		main.queue_free()
		main = null
		i += 1
	return false


func _skip(n: Node) -> bool:
	var p := n
	while p != null and p != main:
		if p is RoadPath or p is Area3D or p is CharacterBody3D or p is RigidBody3D or p is PinballFlipper:
			return true
		var nm := String(p.name)
		if nm.begins_with("Car") or nm == "RaceIntro" or nm == "Ghost" or nm.contains("Checkpoint") or nm.contains("ItemBox") or nm.contains("Pickup") or nm.begins_with("SteamVent"):
			return true
		p = p.get_parent()
	return false


func _mat_skip(gi: GeometryInstance3D, mesh: Mesh) -> bool:
	var m: Material = gi.material_override
	if m == null and mesh and mesh.get_surface_count() > 0:
		m = mesh.surface_get_material(0)
	if m == null and gi is MeshInstance3D:
		m = (gi as MeshInstance3D).get_surface_override_material(0)
	if m is BaseMaterial3D and (m as BaseMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
		return true   # light beams
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		var path := (m as ShaderMaterial).shader.resource_path
		for s in SKIP_SHADERS:
			if path.contains(s):
				return true
	return false


## Every visible box: [global xform, mesh, node] bucketed by its world AABB.
func _collect() -> Dictionary:
	var grid := {}
	var stack: Array[Node] = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree():
			continue
		if _skip(n):
			continue
		var items: Array = []
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			items.append([(n as Node3D).global_transform, (n as MeshInstance3D).mesh])
		elif n.get_script() == SCATTER and n.get("mesh_res"):
			# (Headless, a MultiMesh can't hand its instances back: read the
			# ScatterMesh's own data; its chunk children are skipped.)
			var data: PackedFloat32Array = n.get("data")
			var stride := 16 if n.get("with_colors") else 12
			var g := (n as Node3D).global_transform
			for k in data.size() / stride:
				var o := k * stride
				var t := Transform3D(Vector3(data[o], data[o + 4], data[o + 8]), Vector3(data[o + 1], data[o + 5], data[o + 9]), Vector3(data[o + 2], data[o + 6], data[o + 10]), Vector3(data[o + 3], data[o + 7], data[o + 11]))
				items.append([g * t, n.get("mesh_res")])
		elif n.get_parent() and n.get_parent().get_script() == SCATTER:
			continue
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			var g := (n as Node3D).global_transform
			var cnt := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			for k in cnt:
				items.append([g * mm.get_instance_transform(k), mm.mesh])
		if items.is_empty() or _mat_skip(n, items[0][1]):
			continue
		for it in items:
			var xf: Transform3D = it[0]
			var mesh: Mesh = it[1]
			var wb := xf * mesh.get_aabb()
			if wb.size.y < 0.05:
				continue   # decals and flat paint
			for bx in range(floori(wb.position.x / BUCKET), floori(wb.end.x / BUCKET) + 1):
				for bz in range(floori(wb.position.z / BUCKET), floori(wb.end.z / BUCKET) + 1):
					var key := Vector2i(bx, bz)
					if not grid.has(key):
						grid[key] = []
					grid[key].append([xf, mesh, n, wb])
	return grid


func _check(id: String) -> void:
	var grid := _collect()
	var roads: Array = []
	var stack: Array[Node] = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is RoadPath and (n as RoadPath).curve and (n as RoadPath).curve.point_count > 1:
			roads.append(n)
	var space := (main as Node3D).get_world_3d().direct_space_state if main is Node3D else root.get_world_3d().direct_space_state
	var hits := {}   # node -> [count, first point, solid?]
	for r: RoadPath in roads:
		_cur_road = String(r.name)
		var length := r.curve.get_baked_length()
		var gx := r.global_transform
		var prev: Array = []
		var d := 0.0
		while d <= length:
			var fr := r._frame(d, length)
			var w := r.width_at(d) * 0.46
			var row: Array = []
			for h: float in H:
				var pts: Array = []
				for l in LANES:
					var o := lerpf(-w, w, float(l) / (LANES - 1))
					pts.append(gx * (fr[0] + fr[2] * o + fr[3] * h))
				row.append(pts)
				_seg_test(pts[0], pts[LANES - 1], grid, space, hits)
			if not prev.is_empty():
				for hi in H.size():
					for l in LANES:
						_seg_test(prev[hi][l], row[hi][l], grid, space, hits)
			prev = row
			d += STEP
	var lines: Array = []
	for n: Node in hits:
		var e: Array = hits[n]
		if e[2] and OS.get_environment("SOLID") != "1":
			continue
		var ib: AABB = e[3]
		lines.append("  %s %s [%s]  x%d at %s  (box %s size %s) on %s" % ["SOLID" if e[2] else "PASS-THROUGH", main.get_path_to(n), _what(n), e[0], (e[1] as Vector3).round(), ib.get_center().snappedf(0.1), ib.size.snappedf(0.1), e[4]])
	print("== %s: %d" % [id, lines.size()])
	for l in lines:
		print(l)
	total += lines.size()


func _seg_test(a: Vector3, b: Vector3, grid: Dictionary, space: PhysicsDirectSpaceState3D, hits: Dictionary) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var seen := {}
	for bx in range(floori(lo.x / BUCKET), floori(hi.x / BUCKET) + 1):
		for bz in range(floori(lo.z / BUCKET), floori(hi.z / BUCKET) + 1):
			var key := Vector2i(bx, bz)
			if not grid.has(key):
				continue
			for e: Array in grid[key]:
				var wb: AABB = e[3]
				if seen.has(e) or not wb.grow(0.05).intersects_segment(a, b):
					continue
				seen[e] = true
				var xf: Transform3D = e[0]
				var inv := xf.affine_inverse()
				var la := inv * a
				var lb := inv * b
				var mesh: Mesh = e[1]
				var hit: Variant = _mesh_hit(mesh, la, lb)
				if hit == null:
					continue
				var wp: Vector3 = xf * (hit as Vector3)
				if OS.get_environment("DBG") == "1" and wp.length() < 3.0:
					print("DBG ", e[2].name, " det ", xf.basis.determinant(), " a ", a, " b ", b, " hit ", hit, " wb ", wb)
				var node: Node = e[2]
				var solid := node.get_parent() is CollisionObject3D or _solid_near(space, wp)
				if not hits.has(node):
					hits[node] = [0, wp, solid, wb, _cur_road]
				hits[node][0] += 1
				if not solid:
					hits[node][2] = false
					hits[node][1] = wp
					hits[node][3] = wb
					hits[node][4] = _cur_road


func _mesh_hit(mesh: Mesh, a: Vector3, b: Vector3) -> Variant:
	if not _faces.has(mesh):
		var fc := mesh.get_faces()
		_faces[mesh] = fc
		var big := mesh.get_aabb().size
		if maxf(big.x, big.z) > BIG:
			var g := {}
			for t in range(0, fc.size(), 3):
				var tl := fc[t].min(fc[t + 1]).min(fc[t + 2])
				var th := fc[t].max(fc[t + 1]).max(fc[t + 2])
				for x in range(floori(tl.x / 4.0), floori(th.x / 4.0) + 1):
					for z in range(floori(tl.z / 4.0), floori(th.z / 4.0) + 1):
						var k := Vector2i(x, z)
						if not g.has(k):
							g[k] = PackedInt32Array()
						(g[k] as PackedInt32Array).append(t)
			_tri_grid[mesh] = g
	var faces: PackedVector3Array = _faces[mesh]
	if _tri_grid.has(mesh):
		var g: Dictionary = _tri_grid[mesh]
		var lo := a.min(b)
		var hi := a.max(b)
		for x in range(floori(lo.x / 4.0), floori(hi.x / 4.0) + 1):
			for z in range(floori(lo.z / 4.0), floori(hi.z / 4.0) + 1):
				var k := Vector2i(x, z)
				if not g.has(k):
					continue
				for t in g[k]:
					var r: Variant = Geometry3D.segment_intersects_triangle(a, b, faces[t], faces[t + 1], faces[t + 2])
					if r != null:
						return r
		return null
	for t in range(0, faces.size(), 3):
		var r: Variant = Geometry3D.segment_intersects_triangle(a, b, faces[t], faces[t + 1], faces[t + 2])
		if r != null:
			return r
	return null


func _solid_near(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.35
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.collide_with_areas = false
	for r in space.intersect_shape(q, 8):
		var c: Object = r.collider
		if c is RoadPath or (c is Node and (c as Node).get_parent() is RoadPath):
			continue   # the road itself
		if c is CharacterBody3D:
			continue
		return true
	return false


func _what(n: Node) -> String:
	var mesh: Mesh = n.get("mesh_res") if n.get("mesh_res") else (n.get("mesh") if n is MeshInstance3D else null)
	var m: Material = (n as GeometryInstance3D).material_override
	if m == null and mesh and mesh.get_surface_count() > 0:
		m = mesh.surface_get_material(0)
	var ms := "?"
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		ms = (m as ShaderMaterial).shader.resource_path.get_file()
	elif m is StandardMaterial3D:
		ms = "std %s" % (m as StandardMaterial3D).albedo_color.to_html(false)
	return "%s %s, %s" % [mesh.get_class() if mesh else "-", mesh.get_aabb().size.snappedf(0.01) if mesh else "", ms]
