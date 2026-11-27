class_name TrafficLook
extends RefCounted
## How traffic and parked cars look (Oct 13, 2026).
##   Cars: the low-poly cars from "Car pack for your traffic" by Nolen_
##   (Thingiverse 4848083, CC BY; assets/models/traffic/, see SOURCES.md
##   there), repainted per vehicle, with wheels at their Hub_ markers.
##   Trucks and the city bus (Oct 22): Rgsdev's Low Poly Vehicles (CC0,
##   assets/models/rgsdev/, tools/rgsdev/make_rgsdev.gd): an articulated
##   lorry with its cab repainted per vehicle, and a coach. The yellow school
##   bus is still our own, built here from boxes.
## Used by TrafficCar (moving traffic, dress()) and by the track builders
## for parked cars (parked_meshes(), drawn as MultiMeshes).

const DIR := "res://assets/models/traffic/"
## The everyday cars traffic and parking lots pick from.
const CARS := ["sedan", "hatchback", "coupe", "suv", "van", "muscle", "rally"]
## Model length in metres per kind (the GLBs are 1 long).
const LENGTH := {"car": 4.6, "limo": 6.2, "police": 4.6, "wagon": 5.6, "van_box": 6.5}
const TYRE := Color(0.05, 0.05, 0.055)
const HUB := Color(0.62, 0.63, 0.66)

static var _cache := {}


## Dress a TrafficCar `v` as `kind` ("car", "police", "limo", "wagon",
## "truck", "bus_school", "bus_city"); `size` is the builder's box (trucks
## and buses are built to it; cars are scaled to their LENGTH). Returns
## {"size": the fitted collision box, "wheels": [[Node3D, radius], ...]}.
static func dress(v: Node3D, kind: String, i: int, size: Vector3, paint: Color, sticker := "") -> Dictionary:
	match kind:
		"truck":
			return _rgs(v, "semi", size, paint, "body dark blue", false)
		"bus_school":
			return _bus(v, size, true, paint)
		"bus_city":
			return _rgs(v, "bus", size, paint, "body light blue")
	var model := kind
	if kind == "car":
		model = CARS[i % CARS.size()]
	var out := _model(v, model, float(LENGTH.get(kind, LENGTH.car)), paint if kind != "police" else Color(0, 0, 0, 0))
	if kind == "wagon":
		_wagon_extras(v, out.size, sticker)
	return out


## One of the Rgsdev vehicles (assets/models/rgsdev/<id>.scn) as a child of
## `v`, scaled to `size`'s length, its `paint_mat` surfaces repainted (alpha
## 0 = keep the model's own colour). Its own wheels turn, unless `spin` is
## false: then it's the one-mesh version (the lorry's 12 small wheels would
## cost 24 draw calls to turn).
static func _rgs(v: Node3D, id: String, size: Vector3, paint: Color, paint_mat: String, spin := true) -> Dictionary:
	var n: Node3D
	if spin:
		n = (load("res://assets/models/rgsdev/%s.scn" % id) as PackedScene).instantiate() as Node3D
	else:
		var whole := MeshInstance3D.new()
		whole.mesh = load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh
		n = whole
	n.name = "Model"
	var parts: Array = [n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)
	var box := AABB()
	for mi: MeshInstance3D in parts:
		var bb := Transform3D(Basis.IDENTITY, mi.position) * mi.get_aabb()
		box = bb if box.size == Vector3.ZERO else box.merge(bb)
	var k := size.z / box.size.z
	n.scale = Vector3.ONE * k
	v.add_child(n)
	var wheels: Array = []
	var painted: Material = null
	for mi: MeshInstance3D in parts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.name.begins_with("Wheel"):
			wheels.append([mi, mi.get_aabb().size.y * 0.5 * k])
			continue
		if paint.a <= 0.0:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name == paint_mat:
				if painted == null:
					painted = (m as StandardMaterial3D).duplicate()
					(painted as StandardMaterial3D).albedo_color = paint
				mi.set_surface_override_material(i, painted)
	return {"size": Vector3(minf(size.x, box.size.x * k), minf(size.y, box.size.y * k), size.z), "wheels": wheels}


## One of the Nolen_ cars as a child of `v`, `length` long, painted (alpha 0 =
## keep its own paint), with tyres at its hubs.
static func _model(v: Node3D, model: String, length: float, paint: Color) -> Dictionary:
	var ps := load(DIR + model + ".glb") as PackedScene
	var n := ps.instantiate() as Node3D
	n.name = "Model"
	n.scale = Vector3.ONE * length
	v.add_child(n)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var bb := n.transform * _rel(mi, n) * mi.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m == null:
				continue
			match m.resource_name:
				"Paint":
					if paint.a > 0.0:
						var p := m.duplicate() as StandardMaterial3D
						p.albedo_color = paint
						p.metallic = 0.25
						p.roughness = 0.35
						mi.set_surface_override_material(s, p)
				"Headlights":
					mi.set_surface_override_material(s, _glow(m, 1.2))
				"TailLights":
					mi.set_surface_override_material(s, _glow(m, 2.5))
	var wheels: Array = []
	for h: Node3D in n.find_children("Hub_*", "Node3D", true, false):
		var r := h.scale.x * length
		var w := _wheel(r, r * 0.8)
		w.position = _rel(h, n).origin * length
		v.add_child(w)
		wheels.append([w, r])
		box = box.merge(AABB(w.position - Vector3(r * 0.4, r, r), Vector3(r * 0.8, r * 2.0, r * 2.0)))
	return {"size": Vector3(box.size.x, box.end.y, box.size.z), "wheels": wheels}


static func _rel(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = node
	while x != null and x != root:
		if x is Node3D:
			t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


static func _glow(m: StandardMaterial3D, energy: float) -> StandardMaterial3D:
	var g := m.duplicate() as StandardMaterial3D
	g.emission_enabled = true
	g.emission = m.albedo_color
	g.emission_energy_multiplier = energy
	return g


## A tyre with a grey hub, axle along X, radius `r`.
static func _wheel(r: float, width: float) -> Node3D:
	var w := Node3D.new()
	w.name = "Wheel"
	var tyre := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = width
	c.radial_segments = 12
	c.rings = 1
	tyre.mesh = c
	tyre.material_override = _mat(TYRE, 0.9)
	tyre.rotation.z = PI * 0.5
	w.add_child(tyre)
	var hub := MeshInstance3D.new()
	var h := CylinderMesh.new()
	h.top_radius = r * 0.5
	h.bottom_radius = r * 0.5
	h.height = width + 0.02
	h.radial_segments = 6
	h.rings = 1
	hub.mesh = h
	hub.material_override = _mat(HUB, 0.4, 0.6)
	hub.rotation.z = PI * 0.5
	w.add_child(hub)
	return w


static func _mat(c: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f/%.2f" % [c.to_html(), rough, metal, glow]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_cache[key] = m
	return m


static func _box(v: Node3D, nm: String, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	v.add_child(mi)
	return mi


## Wheels along both sides at the given z positions.
static func _axles(v: Node3D, size: Vector3, zs: Array, r: float) -> Array:
	var out: Array = []
	for z: float in zs:
		for sx: float in [-1.0, 1.0]:
			var w := _wheel(r, r * 0.75)
			w.position = Vector3(sx * (size.x * 0.5 - r * 0.3), r, z)
			v.add_child(w)
			out.append([w, r])
	return out


## A bus `size` long, front at -Z. School: yellow, black rub rails, a short
## bonnet, a white roof. City: two-tone with a flat front and a lit route
## sign.
static func _bus(v: Node3D, size: Vector3, school: bool, paint: Color) -> Dictionary:
	var L := size.z
	var W := size.x
	var H := size.y
	var r := H * 0.16
	var floor_y := r * 1.25
	var body_col := paint if paint.a > 0.0 else (Color(1.0, 0.72, 0.05) if school else Color(0.15, 0.45, 0.85))
	var body := _mat(body_col, 0.4, 0.15)
	var glass := _mat(Color(0.07, 0.09, 0.12), 0.08, 0.3)
	var black := _mat(Color(0.06, 0.06, 0.07), 0.7)
	var roof := _mat(Color(0.93, 0.93, 0.9), 0.5) if school else _mat(Color(0.9, 0.92, 0.94), 0.45)
	var nose := 0.0
	if school:
		# The bonnet in front of the box.
		nose = L * 0.13
		_box(v, "Bonnet", Vector3(W * 0.82, H * 0.32, nose), Vector3(0, floor_y + H * 0.16, -L * 0.5 + nose * 0.5), body)
		_box(v, "Grille", Vector3(W * 0.6, H * 0.22, 0.08), Vector3(0, floor_y + H * 0.15, -L * 0.5 - 0.02), black)
	var box_len := L - nose
	var bz := -L * 0.5 + nose + box_len * 0.5
	var hb := H - floor_y
	_box(v, "Body", Vector3(W, hb * 0.86, box_len), Vector3(0, floor_y + hb * 0.43, bz), body)
	_box(v, "Roof", Vector3(W * 0.96, hb * 0.14, box_len * 0.98), Vector3(0, floor_y + hb * 0.93, bz), roof)
	# The window band along both sides and the windscreen.
	_box(v, "Windows", Vector3(W + 0.04, hb * 0.3, box_len * 0.86), Vector3(0, floor_y + hb * 0.66, bz + box_len * 0.03), glass)
	_box(v, "Windscreen", Vector3(W * 0.86, hb * (0.36 if school else 0.5), 0.06), Vector3(0, floor_y + hb * (0.64 if school else 0.56), bz - box_len * 0.5 - 0.02), glass)
	if school:
		for k in 3:
			_box(v, "RubRail", Vector3(W + 0.06, 0.07, box_len * 0.97), Vector3(0, floor_y + hb * (0.12 + k * 0.14), bz), black)
		_box(v, "Pillars", Vector3(W + 0.06, hb * 0.3, 0.12), Vector3(0, floor_y + hb * 0.66, bz), body)
		_box(v, "StopArm", Vector3(0.06, 0.55, 0.55), Vector3(-W * 0.5 - 0.06, floor_y + hb * 0.62, bz - box_len * 0.35), _mat(Color(0.85, 0.08, 0.06), 0.4))
	else:
		_box(v, "Skirt", Vector3(W + 0.04, hb * 0.22, box_len * 0.98), Vector3(0, floor_y + hb * 0.12, bz), _mat(Color(0.92, 0.93, 0.95), 0.45))
		_box(v, "Route", Vector3(W * 0.6, hb * 0.1, 0.06), Vector3(0, floor_y + hb * 0.87, bz - box_len * 0.5 - 0.03), _mat(Color(1.0, 0.6, 0.1), 0.4, 0.0, 2.0))
		_box(v, "Door", Vector3(0.05, hb * 0.62, box_len * 0.09), Vector3(W * 0.5 + 0.02, floor_y + hb * 0.38, bz - box_len * 0.36), glass)
	_box(v, "BumperF", Vector3(W * 0.98, r * 0.6, 0.25), Vector3(0, floor_y * 0.75, -L * 0.5 - 0.06), black)
	_box(v, "BumperR", Vector3(W * 0.98, r * 0.6, 0.25), Vector3(0, floor_y * 0.75, L * 0.5 + 0.06), black)
	_lights(v, W, L, floor_y + hb * 0.12, school)
	var wheels := _axles(v, size, [-L * 0.5 + nose + box_len * 0.12 if not school else -L * 0.5 + nose * 0.6, L * 0.5 - L * 0.2], r)
	return {"size": size, "wheels": wheels}


## A box truck `size` long: a painted cab at the front, a white cargo box.
static func _truck(v: Node3D, size: Vector3, paint: Color) -> Dictionary:
	var L := size.z
	var W := size.x
	var H := size.y
	var r := H * 0.13
	var floor_y := r * 1.3
	var cab_len := minf(3.0, L * 0.25)
	var cab := _mat(paint if paint.a > 0.0 else Color(0.85, 0.2, 0.15), 0.4, 0.2)
	var glass := _mat(Color(0.07, 0.09, 0.12), 0.08, 0.3)
	var black := _mat(Color(0.06, 0.06, 0.07), 0.7)
	var cab_h := H * 0.68
	_box(v, "Cab", Vector3(W * 0.96, cab_h - floor_y, cab_len), Vector3(0, floor_y + (cab_h - floor_y) * 0.5, -L * 0.5 + cab_len * 0.5), cab)
	_box(v, "Windscreen", Vector3(W * 0.82, cab_h * 0.3, 0.06), Vector3(0, cab_h * 0.78, -L * 0.5 - 0.02), glass)
	_box(v, "SideWindows", Vector3(W * 0.96 + 0.04, cab_h * 0.26, cab_len * 0.45), Vector3(0, cab_h * 0.78, -L * 0.5 + cab_len * 0.3), glass)
	_box(v, "Grille", Vector3(W * 0.7, cab_h * 0.25, 0.06), Vector3(0, floor_y + cab_h * 0.18, -L * 0.5 - 0.02), black)
	var box_len := L - cab_len - 0.25
	_box(v, "Box", Vector3(W, H - floor_y, box_len), Vector3(0, floor_y + (H - floor_y) * 0.5, L * 0.5 - box_len * 0.5), _mat(Color(0.93, 0.93, 0.9), 0.55))
	_box(v, "Chassis", Vector3(W * 0.6, r * 0.6, L * 0.96), Vector3(0, floor_y * 0.8, 0), black)
	_box(v, "BumperF", Vector3(W * 0.98, r * 0.6, 0.25), Vector3(0, floor_y * 0.8, -L * 0.5 - 0.06), black)
	_lights(v, W, L, floor_y + 0.4, false)
	var wheels := _axles(v, size, [-L * 0.5 + cab_len * 0.55, L * 0.5 - box_len * 0.22, L * 0.5 - box_len * 0.08], r)
	return {"size": size, "wheels": wheels}


## Headlights at the front (-Z), tail lights at the back.
static func _lights(v: Node3D, W: float, L: float, y: float, amber_roof: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(v, "Head", Vector3(0.4, 0.28, 0.06), Vector3(sx * (W * 0.5 - 0.35), y, -L * 0.5 - 0.05), _mat(Color(1.0, 0.95, 0.82), 0.3, 0.0, 1.2))
		_box(v, "Tail", Vector3(0.4, 0.3, 0.06), Vector3(sx * (W * 0.5 - 0.35), y, L * 0.5 + 0.05), _mat(Color(1.0, 0.1, 0.05), 0.3, 0.0, 2.5))
	if amber_roof:
		for sz: float in [-1.0, 1.0]:
			for sx: float in [-1.0, 1.0]:
				_box(v, "Amber", Vector3(0.25, 0.18, 0.06), Vector3(sx * W * 0.3, 0.0, sz * (L * 0.5 + 0.04)), _mat(Color(1.0, 0.55, 0.05), 0.3, 0.0, 2.0))


## The I-84 wagon's mattress tied on, hazards blinking, a bumper sticker.
static func _wagon_extras(v: Node3D, size: Vector3, sticker: String) -> void:
	_box(v, "Mattress", Vector3(size.x * 0.95, 0.4, size.z * 0.7), Vector3(0, size.y + 0.2, 0.15), _mat(Color(0.85, 0.85, 0.95), 0.9)).rotation.z = 0.05
	for sx: float in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.name = "Hazard"
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("flicker", 0.7)
		holder.position = Vector3(sx * size.x * 0.38, size.y * 0.42, size.z * 0.5 + 0.05)
		v.add_child(holder)
		_box(holder, "Lamp", Vector3(0.4, 0.25, 0.08), Vector3.ZERO, _mat(Color(1.0, 0.6, 0.1), 0.3, 0.0, 5.0))
	if sticker != "":
		var tag := Label3D.new()
		tag.text = sticker
		tag.font_size = 40
		tag.pixel_size = 0.016
		tag.position = Vector3(0, size.y * 0.22, size.z * 0.5 + 0.12)
		tag.modulate = Color(0.1, 0.1, 0.1)
		tag.outline_modulate = Color(1, 1, 1)
		# (Nov 26, Rauel) The painted sticker, when there's one.
		var sa := SignArt.from_label(tag)
		if sa != null:
			sa.two_sided = false
			tag.free()
			v.add_child(sa)
		else:
			v.add_child(tag)


# ---------------------------------------------------------------- parked cars
## For the track builders: one Nolen_ car as two meshes for MultiMeshes:
## "paint" (white vertex colour, so each instance's colour paints it) and
## "detail" (glass, lights, trim baked in as vertex colours), both at
## length 1, plus its hubs ([position, radius] at length 1) and its size.
## Draw "paint" with a vertex-colour material and per-instance colours,
## "detail" with a vertex-colour material and none.
static func parked_meshes(model: String) -> Dictionary:
	var key := "parked/" + model
	if _cache.has(key):
		return _cache[key]
	var n := (load(DIR + model + ".glb") as PackedScene).instantiate() as Node3D
	var paint := SurfaceTool.new()
	var detail := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	detail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := _rel(mi, n)
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			var is_paint := m != null and m.resource_name == "Paint"
			var col := Color.WHITE if is_paint or m == null else m.albedo_color
			var st := paint if is_paint else detail
			var arr := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var order: Array = Array(idx) if not idx.is_empty() else range(vs.size())
			for k in order:
				st.set_color(col)
				st.set_normal((t.basis * ns[k]).normalized())
				var p := t * vs[k]
				st.add_vertex(p)
				box = AABB(p, Vector3.ZERO) if first else box.expand(p)
				first = false
	var hubs: Array = []
	for h: Node3D in n.find_children("Hub_*", "Node3D", true, false):
		hubs.append([_rel(h, n).origin, h.scale.x])
	n.free()
	var out := {"paint": paint.commit(), "detail": detail.commit(), "hubs": hubs, "size": Vector3(box.size.x, box.end.y, box.size.z)}
	_cache[key] = out
	return out


## A tyre mesh for parked cars: radius 1, width 0.8, axle along X (scale the
## instance by the hub's radius).
static func parked_wheel_mesh() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 0.8
	c.radial_segments = 10
	c.rings = 1
	var st := SurfaceTool.new()
	st.create_from(c, 0)
	var m := st.commit()
	var out := ArrayMesh.new()
	var arr := m.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var rot := Basis(Vector3.BACK, PI * 0.5)
	for i in vs.size():
		vs[i] = rot * vs[i]
		ns[i] = rot * ns[i]
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = null
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
