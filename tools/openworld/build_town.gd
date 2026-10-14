extends SceneTree
## Builds Meriden for the open-world test map (job 1, Oct 14), one scene
## per scale: scenes/openworld/meriden_<scale>.scn (story, full, short).
## Its streets come from the Census street lines (assets/openworld/ct/
## meriden.json); the buildings are a first rough fill: plain blocks along
## the streets, taller toward the middle of town. Placeholders until real
## buildings are made.
##   full : the whole town at true 1/18 size, where it really is
##   story, short: a compact core (CORE_M round the centre) still at true
##          1/18 size, set where the town is on the smaller map, on a flat pad
## Run after the map data changes:
##   godot --headless --path . -s res://tools/openworld/build_town.gd

## The compact core's radius (real metres) on the smaller maps. Story Mode's
## map has the room for a much bigger one (Wallingford's about 2.4 km away).
const CORE_M := {"story": 1000.0, "short": 400.0}
const CELL := 256.0              ## buildings are grouped in cells this size
const PALETTE := [Color(0.62, 0.3, 0.24), Color(0.78, 0.72, 0.6), Color(0.55, 0.56, 0.58),
	Color(0.88, 0.86, 0.8), Color(0.5, 0.6, 0.68), Color(0.7, 0.55, 0.42), Color(0.42, 0.4, 0.38)]

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for scale in ["story", "full", "short"]:
		_build(scale)
	quit()


func _build(scale: String) -> void:
	rng.seed = 1806
	var t0 := Time.get_ticks_msec()
	var map := OWMap.open(scale)
	var world_script: Script = load("res://scripts/openworld/ow_world.gd")
	var cfg: Dictionary = world_script.get("CFG")[scale]
	var centre_m := Vector2.ZERO
	for t in map.towns:
		if t.n == "Meriden":
			centre_m = t.c
	var upm := OWMap.UNITS_PER_METRE
	var centre := centre_m * map.h
	var core_m: float = CORE_M.get(scale, 0.0)
	var lines: Array = []
	var pad: Array = []
	var flat_y := NAN
	for s in map.meriden.streets:
		var p: PackedVector2Array = s.p
		if scale == "full":
			var q := PackedVector2Array()
			for v in p:
				q.append(v * map.h)
			lines.append({"k": s.k, "n": s.n, "p": q})
		else:
			# Core only, at true size round the shortened map's centre (the
			# lines cut into 20 m pieces first, so long ones clip cleanly).
			var fine := PackedVector2Array()
			for k in p.size() - 1:
				var n := maxi(1, ceili(p[k].distance_to(p[k + 1]) / 20.0))
				for j in n:
					fine.append(p[k].lerp(p[k + 1], float(j) / n))
			fine.append(p[p.size() - 1])
			var cur := PackedVector2Array()
			for v in fine:
				if v.distance_to(centre_m) <= core_m:
					cur.append(centre + (v - centre_m) * upm)
				elif cur.size() >= 2:
					lines.append({"k": s.k, "n": s.n, "p": cur})
					cur = PackedVector2Array()
				else:
					cur = PackedVector2Array()
			if cur.size() >= 2:
				lines.append({"k": s.k, "n": s.n, "p": cur})
	if scale != "full":
		flat_y = map.height_at(centre.x, centre.y)
		pad = [centre, core_m * upm + 8.0, flat_y, 40.0 if scale == "short" else 90.0]
	var roads := OWRoads.new()
	roads.map = map
	roads.chunk = cfg.chunk
	roads.step = cfg.road_step
	roads.smooth = cfg.smooth
	roads.add(lines, "town", flat_y)
	# The map's highways near town (where they are on this map's scale), to
	# keep the blocks off them: on the smaller maps they cross the core at a
	# different size from its streets, and the loading tunnel comes out on
	# I-91 there (Oct 14: a block stood across the tunnel's exit).
	var hw := OWRoads.new()
	hw.map = map
	hw.chunk = cfg.chunk
	hw.step = cfg.road_step
	hw.smooth = cfg.smooth
	var near := 1800.0 if scale == "full" else core_m * upm + 200.0
	var hw_lines: Array = []
	for r in map.roads:
		var q := PackedVector2Array()
		var close := false
		for v in (r.p as PackedVector2Array):
			var g: Vector2 = v * map.h
			q.append(g)
			close = close or g.distance_to(centre) < near
		if close and q.size() >= 2:
			hw_lines.append({"k": r.k, "n": r.n, "p": q})
	hw.add(hw_lines, "hw")
	# Buildings along the streets.
	var placed := {}            # Vector2i (8-unit cell) -> Array of [centre, radius]
	var cells := {}             # Vector2i (CELL) -> [transforms, colours]
	var count := 0
	var dense := 600.0 if scale == "full" else core_m * upm
	var reach_max := 1700.0 if scale == "full" else core_m * upm
	for ri in roads.roads.size():
		var r: Dictionary = roads.roads[ri]
		if r.k == "I" or r.k == "R":
			continue
		var pts: PackedVector3Array = r.pts
		var along := 0.0
		var next := rng.randf_range(2.0, 8.0)
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := Vector2(b.x - a.x, b.z - a.z)
			var ln := seg.length()
			if ln < 0.01:
				continue
			var dir := seg / ln
			while next <= along + ln:
				var t := (next - along) / ln
				var at := a.lerp(b, t)
				var dist := Vector2(at.x, at.z).distance_to(centre)
				if dist <= reach_max:
					for side in [-1.0, 1.0]:
						if _try_building(map, roads, hw, r, at, dir, side, dist, dense, scale, flat_y, placed, cells):
							count += 1
				var gap := rng.randf_range(6.0, 9.0) if dist < dense else (rng.randf_range(11.0, 16.0) if dist < dense * 1.8 else rng.randf_range(18.0, 30.0))
				next += gap
			along += ln
	# The scene.
	var town := Node3D.new()
	town.name = "Meriden"
	town.set_script(load("res://scripts/openworld/ow_town.gd"))
	town.set("town_name", "Meriden")
	town.set("scale_name", scale)
	town.set("streets", lines)
	town.set("pad", pad)
	town.set("building_count", count)
	var box := BoxMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/openworld/ow_building.gdshader")
	box.material = mat
	for key in cells:
		var data: Array = cells[key]
		var xfs: Array = data[0]
		# (A ScatterMesh keeps its instances in a plain array: this runs
		# headless, where a MultiMesh can't hold them for saving.)
		var buf := PackedFloat32Array()
		var body := StaticBody3D.new()
		body.name = "Solid_%d_%d" % [key.x, key.y]
		body.set_meta("ow_blocks", true)    # (OWWrecks: a block the car can break)
		town.add_child(body)
		body.owner = town
		for k in xfs.size():
			var xf: Transform3D = xfs[k]
			var b := xf.basis
			var col: Color = data[1][k]
			buf.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, xf.origin.x, b.x.y, b.y.y, b.z.y, xf.origin.y, b.x.z, b.y.z, b.z.z, xf.origin.z, col.r, col.g, col.b, 1.0]))
			# Each block is its own box shape, so a hit knows which block
			# it was (shape Bk = instance k of Blocks_x_z).
			var cs := CollisionShape3D.new()
			cs.name = "B%d" % k
			var sh := BoxShape3D.new()
			sh.size = b.get_scale()
			cs.shape = sh
			cs.transform = Transform3D(b.orthonormalized(), xf.origin)
			body.add_child(cs)
			cs.owner = town
		var mmi := ScatterMesh.new()
		mmi.name = "Blocks_%d_%d" % [key.x, key.y]
		mmi.mesh_res = box
		mmi.with_colors = true
		mmi.chunked = false
		mmi.data = buf
		town.add_child(mmi)
		mmi.owner = town
	var ps := PackedScene.new()
	ps.pack(town)
	var path := "res://scenes/openworld/meriden_%s.scn" % scale
	var err := ResourceSaver.save(ps, path)
	print("%s: %d streets, %d buildings in %d cells -> %s (%s, %.1f KB) in %d ms" % [scale, lines.size(), count, cells.size(), path, "ok" if err == OK else "ERROR %d" % err, FileAccess.get_file_as_bytes(path).size() / 1024.0, Time.get_ticks_msec() - t0])
	town.free()


func _try_building(map: OWMap, roads: OWRoads, hw: OWRoads, r: Dictionary, at: Vector3, dir: Vector2, side: float, dist: float, dense: float, scale: String, flat_y: float, placed: Dictionary, cells: Dictionary) -> bool:
	var a := rng.randf_range(4.0, 8.0)          # along the street
	var d := rng.randf_range(4.0, 7.0)          # back from it
	var h := 0.0
	var near_core: float = {"full": 200.0, "story": 130.0}.get(scale, 70.0)
	if dist < near_core:
		h = rng.randf_range(10.0, 22.0)
	elif dist < dense * 0.75:
		h = rng.randf_range(5.0, 10.0)
	else:
		h = rng.randf_range(3.0, 6.0)
	var left := Vector2(dir.y, -dir.x)
	var c := Vector2(at.x, at.z) + left * side * (float(r.w) + 2.5 + d * 0.5)
	var rad := Vector2(a, d).length() * 0.5
	# Clear of every street.
	if roads.clearance(c.x, c.y, 50.0) < rad * 0.8 + 0.8:
		return false
	# Well clear of the highways (room for a tunnel mouth's walls).
	if hw.clearance(c.x, c.y, 60.0) < rad + 8.0:
		return false
	# Clear of the other buildings.
	var gk := Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
	for gx in range(gk.x - 2, gk.x + 3):
		for gz in range(gk.y - 2, gk.y + 3):
			for o in placed.get(Vector2i(gx, gz), []):
				if c.distance_to(o[0]) < rad + float(o[1]) + 0.5:
					return false
	if not placed.has(gk):
		placed[gk] = []
	placed[gk].append([c, rad])
	var base := flat_y if not is_nan(flat_y) else minf(map.height_at(c.x, c.y), at.y)
	base -= 1.5
	var tall := h + 1.5
	# (Right-handed: x along the street, y up, z = x cross y. Until Oct 14 z
	# pointed the other way, which mirrored every block: drawn inside out,
	# they looked unfinished, with faces missing.)
	var basis := Basis(Vector3(dir.x, 0, dir.y) * a, Vector3.UP * tall, Vector3(-left.x, 0, -left.y) * d)
	var xf := Transform3D(basis, Vector3(c.x, base + tall * 0.5, c.y))
	var ck := Vector2i(floori(c.x / CELL), floori(c.y / CELL))
	if not cells.has(ck):
		cells[ck] = [[], []]
	cells[ck][0].append(xf)
	cells[ck][1].append(PALETTE[rng.randi() % PALETTE.size()])
	return true

