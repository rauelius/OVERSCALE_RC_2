extends SceneTree
## Shared parts for the track generators (the Connecticut tracks build on
## this). A track script extends this file and fills in:
##   _configure()       - names, map size, environment, laps, items...
##   _route()           - the main road: _pt(x, y, z, width, style, name, ...)
##   _base_height(x, z) - the ground far from roads (default flat 0)
##   _ground_post(...)  - last say over the ground height (optional)
##   _features()        - everything special: buildings, hazards, props
## Then run it: godot --headless --path . --script res://tools/build_<track>.gd
##
## Road styles (shaders/road.gdshader): 0 asphalt, 1 planks, 2 magnetic,
## 4 dirt, 6 cracked asphalt, 7 gravel, 8 stone, 9 grass trail.
## Barrier mask per point: 0 none, 1 left, 2 right, 3 both.

# ---- set in _configure()
var OUT := ""
var TRACK_ID := ""
var TRACK_NAME := ""
var MUSIC := "race"
var LAPS := 3
var KILL_HEIGHT := -5.0
## (Dec 8) Marks the WorldEnvironment as set up for the Ultra quality's extra
## looks (bounced light, sun shafts, far blur); the other tracks stay as they are.
var ULTRA_LOOK := false
var GRID_X0 := -400.0
var GRID_Z0 := -400.0
var GRID_X1 := 400.0
var GRID_Z1 := 400.0
var CELL := 5.0
var USE_TERRAIN := true
var TERRAIN_SHADER := "res://shaders/terrain.gdshader"
var TERRAIN_PARAMS := {}
var TERRAIN_SURFACE := "sand"
var HORIZON := true
var SKY := {"top": Color(0.25, 0.48, 0.85), "horizon": Color(0.72, 0.84, 0.95), "ground": Color(0.25, 0.32, 0.22)}
var SUN := {"color": Color(1.0, 0.96, 0.88), "energy": 1.15, "rot": Vector3(-48, 150, 0)}
var AMBIENT := 0.8
var FOG := {"color": Color(0.75, 0.82, 0.9), "density": 0.00022}
## The newer look (Oct 6, from Rauel's concept art): a real sky (one of
## SKIES), sun lined up with it, soft shadows, ambient occlusion, distance
## haze, glow and a warmer grade. Empty = the old procedural sky.
## Keys: sky (SKIES key), and optional overrides haze, ao, saturation,
## sun_energy, sky_energy, min_sun (lowest sun elevation, degrees).
var LOOK := {}
## Poly Haven skies (CC0) in assets/skies/<name>.exr. u = where the sun is
## across the panorama (0..1), el = its height in degrees, sun = its colour,
## clip = below this height the photo's ground and buildings are faded out
## (just above the tallest tree / building in the photo, measured),
## ground = the photo's average ground colour (linear).
const SKIES := {
	"rural_asphalt_road": {"u": 0.600, "el": 45.3, "sun": Color(1.0, 0.93, 0.82), "energy": 1.0, "clip": 22.0, "ground": Color(0.181, 0.155, 0.122)},
	"table_mountain_2_puresky": {"u": 0.638, "el": 7.3, "sun": Color(1.0, 0.87, 0.6), "energy": 1.4, "clip": -90.0, "ground": Color(0.108, 0.125, 0.158)},
	"umhlanga_sunrise": {"u": 0.600, "el": 2.0, "sun": Color(1.0, 0.62, 0.4), "energy": 1.0, "clip": 10.0, "ground": Color(0.303, 0.211, 0.154)},
	"bambanani_sunset": {"u": 0.600, "el": 3.8, "sun": Color(1.0, 0.6, 0.38), "energy": 1.0, "clip": 2.5, "ground": Color(0.220, 0.130, 0.065)},
	"victoria_sunset": {"u": 0.600, "el": 4.3, "sun": Color(1.0, 0.8, 0.5), "energy": 1.0, "clip": 8.0, "ground": Color(0.116, 0.093, 0.069)},
	"rural_evening_road": {"u": 0.609, "el": 7.5, "sun": Color(1.0, 0.81, 0.71), "energy": 1.0, "clip": 7.5, "ground": Color(0.126, 0.139, 0.141)},
	"construction_yard": {"u": 0.600, "el": 33.7, "sun": Color(1.0, 0.88, 0.7), "energy": 1.0, "clip": 16.0, "ground": Color(0.229, 0.186, 0.129)},
	# Oct 7, 1K (softer): pure skies have no ground in the photo (no clip).
	"horn_koppe_snow": {"u": 0.600, "el": 28.3, "sun": Color(1.0, 0.95, 0.88), "energy": 1.2, "clip": 3.5, "ground": Color(0.706, 0.745, 0.84)},
	"kloppenheim_07_puresky": {"u": 0.599, "el": 38.1, "sun": Color(0.86, 0.9, 1.0), "energy": 2.2, "clip": -90.0, "ground": Color(0.15, 0.16, 0.18), "sun_energy": 0.9},
	"mud_road_puresky": {"u": 0.255, "el": 61.3, "sun": Color(0.9, 0.92, 1.0), "energy": 1.7, "clip": -90.0, "ground": Color(0.2, 0.2, 0.21), "sun_energy": 0.7},
	"qwantani_moonrise_puresky": {"u": 0.600, "el": 13.9, "sun": Color(1.0, 0.86, 0.75), "energy": 0.6, "clip": -90.0, "ground": Color(0.06, 0.08, 0.12), "sun_energy": 1.1, "ambient": 0.45},
	"qwantani_dusk_2_puresky": {"u": 0.590, "el": 12.1, "sun": Color(1.0, 0.6, 0.45), "energy": 0.55, "clip": -90.0, "ground": Color(0.2, 0.18, 0.2)},
	"belfast_sunset_puresky": {"u": 0.601, "el": 2.6, "sun": Color(1.0, 0.62, 0.36), "energy": 0.55, "clip": -90.0, "ground": Color(0.22, 0.2, 0.22)},
	"factory_yard": {"u": 0.630, "el": 57.6, "sun": Color(1.0, 0.92, 0.8), "energy": 1.0, "clip": 12.0, "ground": Color(0.373, 0.357, 0.289)},
}
var CHECKPOINTS: Array = []     # route point names, in order (the first is the start line)
var PADS: Array = []            # [point name, extra distance, lateral]
var ITEM_ROWS: Array = []       # [cp_from, cp_to, fraction]
var START_POINT := "start"
var AMBIENCE_SPOTS: Array = []  # [name, Vector3]
var WIND_DB := -20.0
var RACE_EXTRA := {}            # more RaceManager settings
var ROAD_SIDE_COLOR := Color(0, 0, 0, 0)   # plain road sides (alpha 0 = canyon rock)
## An arena, not a race track (Basher Park, Battlesville): no main road,
## no checkpoints, no race car or RaceManager; _features() builds it all
## and puts in its own mode manager.
var ARENA := false

# ---- built as we go
var _root: Node3D
var R: Array = []          # route control points
var dense: Array = []      # main road samples {p, w, style, gap, fill, bar, d}
var named := {}            # route point name -> distance along `dense`
var len_poly := 0.0
var main_curve: Curve3D
var main_path: Path3D
var road_len := 0.0
var side_roads: Array = [] # {name, dense, named, path, len}
var heights := PackedFloat32Array()
var nx := 0
var nz := 0
var rng := RandomNumberGenerator.new()
var _buckets := {}
const BUCKET := 30.0
const FUN := [Color(0.95, 0.3, 0.3), Color(0.25, 0.55, 0.95), Color(1.0, 0.8, 0.2), Color(0.35, 0.8, 0.4), Color(0.9, 0.45, 0.85), Color(1.0, 0.55, 0.15)]


func _init() -> void:
	rng.seed = 2026
	_krng.seed = 7
	_root = Node3D.new()
	_configure()
	_root.name = TRACK_NAME.replace(" ", "").replace("'", "")
	var t0 := Time.get_ticks_msec()
	if ARENA:
		_environment()
		if USE_TERRAIN:
			_terrain()
		_features()
		print("  arena: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
		_painted_signs()
		var pk := PackedScene.new()
		assert(pk.pack(_root) == OK)
		print("road clutter: %d scenery copies dropped, %d nudged off the roads" % [road_clutter_dropped, road_clutter_nudged])
		print("saved %s: %s" % [OUT, ResourceSaver.save(pk, OUT)])
		quit()
		return
	_route()
	var d := _densify(R)
	dense = d.dense
	named = d.named
	len_poly = d.len
	_environment()
	_roads()
	_side_roads()
	if USE_TERRAIN:
		_terrain()
	print("  roads + ground: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_features()
	_roadside_dressing()
	print("  features: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_race_objects()
	_car_camera_hud()
	_report()
	_painted_signs()
	var packed := PackedScene.new()
	assert(packed.pack(_root) == OK)
	print("road clutter: %d scenery copies dropped, %d nudged off the roads" % [road_clutter_dropped, road_clutter_nudged])
	print("saved %s: %s" % [OUT, ResourceSaver.save(packed, OUT)])
	quit()


# ---------------------------------------------------------------- overridables
func _configure() -> void:
	pass

func _route() -> void:
	pass

## Side roads (alternate routes): call _side_road() from here.
func _side_roads() -> void:
	pass

func _base_height(_x: float, _z: float) -> float:
	return 0.0

## Last say over the ground: h so far, distance to the nearest road edge
## and that road sample.
func _ground_post(_x: float, _z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	return h

func _features() -> void:
	pass

## Gap samples (no road) normally don't shape the ground; return true to
## let one count (a bridge whose ravine _ground_post digs out).
func _ground_follows(_s: Dictionary) -> bool:
	return false


# ---------------------------------------------------------------- node helpers
func _own(node: Node, parent: Node) -> Node:
	parent.add_child(node)
	node.owner = _root
	for c in node.get_children():
		_own_rec(c)
	return node

## (Nov 28) A model instance (a .glb): owned as one piece, so the level saves
## it as an instance rather than copying its insides.
func _own_model(m: Node, parent: Node) -> Node:
	parent.add_child(m)
	_own_shallow(m)
	return m

func _own_shallow(n: Node) -> void:
	n.owner = _root
	if n.scene_file_path != "":
		return
	for c in n.get_children():
		_own_shallow(c)

func _own_rec(n: Node) -> void:
	n.owner = _root
	for c in n.get_children():
		_own_rec(c)

func _instance(path: String, parent: Node, node_name: String) -> Node:
	var inst := (load(path) as PackedScene).instantiate()
	inst.name = node_name
	parent.add_child(inst)
	inst.owner = _root
	return inst

func _group(node_name: String, parent: Node = null) -> Node3D:
	var g := Node3D.new()
	g.name = node_name
	_own(g, parent if parent else _root)
	return g

func _mat(color: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m

func _mi(node_name: String, mesh: Mesh, mat: Material, xform := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xform
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _cyl(radius: float, height: float, top := -1.0, segs := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius if top < 0.0 else top
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = segs
	return c

func _sphere(radius: float, segs := 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segs
	s.rings = segs / 2
	return s

## A solid box (StaticBody with a mesh). `surface` sets the tyre sound.
func _solid_box(node_name: String, size: Vector3, xform: Transform3D, mat: Material, parent: Node, surface := "") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xform
	if surface != "":
		sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _box(size), mat))
	_own(sb, parent)
	return sb

## (Nov 27, Rauel: "Is that supposed to be a food truck? ... these should've
## been upgraded ages ago") A parked vehicle where a level had a plain box:
## the same solid box (same collision, same place) with the traffic's real
## model on it. `model`: "semi" or "bus" (Rgsdev), else a traffic GLB
## ("boxtruck", "van", "suv", ...), scaled to the box's length (its z). The
## model is copied in as plain meshes so the level saves it.
func _vehicle(node_name: String, model: String, size: Vector3, xform: Transform3D, paint: Color, parent: Node, surface := "metal") -> StaticBody3D:
	var sb := _solid_box(node_name, size, xform, null, parent, surface)
	sb.get_node("Mesh").free()
	var tmp := Node3D.new()
	match model:
		"semi":
			TrafficLook._rgs(tmp, "semi", size, paint, "body dark blue", false)
		"bus":
			TrafficLook._rgs(tmp, "bus", size, paint, "body light blue", false)
		_:
			TrafficLook._model(tmp, model, size.z, paint)
	var k := 0
	for mi: MeshInstance3D in tmp.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != tmp:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		var c := MeshInstance3D.new()
		c.name = "Look%d" % k
		k += 1
		c.mesh = mi.mesh
		c.material_override = mi.material_override
		for s in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(s):
				c.set_surface_override_material(s, mi.get_surface_override_material(s))
		c.transform = Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.5, 0)) * t
		_own(c, sb)
	tmp.free()
	return sb


## Parked cars as the Rgsdev models (Oct 23, Rauel: the Basher Park lots
## "still are using old models ... could we have roof-racks on them and
## just put rails along the car"). The level keeps its own solid boxes, so
## driving over and round them is as before; the model is fitted over them
## (`size`: width, roof height, length; sitting on `p`, length along the
## car's local z), half of them parked facing the other way. Batched, one
## MultiMesh per model and paint: _rgs_cars_flush() draws them. The sedan
## takes the level's `paint`; the others keep their own colours.
## `rack`: a roof rack on a sedan, its two side bars grind rails (`rail_id`
## on the left one, "<id>_r" on the right; "car_rack_<n>" if empty).
const RGS_PARKED := ["sedan", "muscle", "sedan", "sports", "sedan", "muscle2", "roadster"]
## Each model's roof, as fractions of its length from the middle (front -).
const RGS_ROOF := {"sedan": Vector2(-0.1, 0.24), "muscle": Vector2(-0.09, 0.07), "muscle2": Vector2(-0.09, 0.07)}
const RGS_PAINTABLE := "res://assets/models/rgsdev/sedan_paintable.res"
var _rgs_q := {}
var _rgs_paint := {}
var _rgs_bars: Array = []
var _rgs_n := 0

## `tilt`: the ground's own lean (a car parked on a ramp), under the yaw.
## (In track_kit since Oct 24, for the race tracks' parked cars too; the
## rack's rails need arena_kit's _stunt_rail.)
func _rgs_car(node_name: String, p: Vector3, yaw: float, i: int, size: Vector3, paint: Color, parent: Node, rack := false, rail_id := "", display := "CAR ROOF RACK", tilt := Basis.IDENTITY) -> void:
	var id: String = "sedan" if rack else RGS_PARKED[i % RGS_PARKED.size()]
	var m := load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh
	var ab := m.get_aabb()
	var k := Vector3(size.x / ab.size.x, size.y / ab.size.y, size.z / ab.size.z)
	var b := tilt * Basis(Vector3.UP, yaw)
	var flip := -1.0 if i % 2 == 1 and not rack else 1.0   # (a rack's car matches its solid roof)
	var face := Basis(Vector3.UP, PI) if flip < 0.0 else Basis.IDENTITY
	var key := id
	if id == "sedan" and paint.a > 0.0:
		key = "sedan_paint"
		if not _rgs_paint.has(key):
			_rgs_paint[key] = []
		(_rgs_paint[key] as Array).append(paint)
	if not _rgs_q.has(key):
		_rgs_q[key] = []
	(_rgs_q[key] as Array).append(Transform3D(b * face * Basis.from_scale(k), p - b * face * Vector3(ab.get_center().x * k.x, ab.position.y * k.y, ab.get_center().z * k.z)))
	if not rack:
		return
	_rgs_n += 1
	# The rack: two bars along the roof on short feet, two cross bars.
	var roof: Vector2 = RGS_ROOF.get(id, Vector2(-0.1, 0.2))
	var z0 := minf(roof.x * flip, roof.y * flip) * size.z - 0.25
	var z1 := maxf(roof.x * flip, roof.y * flip) * size.z + 0.25
	var top := size.y
	var hx := size.x * 0.33
	var bar_y := top + 0.32
	var chrome := _mat(Color(0.82, 0.84, 0.88), 0.25, 0.85)
	for s: float in [-1.0, 1.0]:
		var rid := (rail_id if rail_id != "" else "car_rack_%d" % _rgs_n) + ("" if s < 0.0 else "_r")
		call("_stunt_rail", node_name + ("RackL" if s < 0.0 else "RackR"), rid, display, [p + b * Vector3(s * hx, bar_y, z0), p + b * Vector3(s * hx, bar_y, z1)], parent, top - 0.1, false, chrome, 0.09)
	for z: float in [z0 + 0.35, z1 - 0.35]:
		_rgs_bars.append(Transform3D(b * Basis.from_scale(Vector3(hx * 2.0 + 0.3, 0.1, 0.22)), p + b * Vector3(0, bar_y - 0.04, z)))


func _rgs_cars_flush(parent: Node) -> void:
	for key: String in _rgs_q:
		if key == "sedan_paint":
			# (One sedan for every colour: its grey body takes each car's own
			# colour from the MultiMesh; tools/rgsdev/make_paintable.gd.)
			_scatter("ParkedCars_sedan", load(RGS_PAINTABLE) as Mesh, null, _rgs_q[key], _rgs_paint[key], parent)
			continue
		_scatter("ParkedCars_" + key, load("res://assets/models/rgsdev/%s_static.res" % key) as Mesh, null, _rgs_q[key], [], parent)
	if not _rgs_bars.is_empty():
		_scatter("RackBars", _box(Vector3.ONE), _mat(Color(0.12, 0.12, 0.13), 0.5, 0.5), _rgs_bars, [], parent)
	_rgs_q.clear()
	_rgs_paint.clear()
	_rgs_bars.clear()


## One of Rgsdev's vehicles (Oct 22; assets/models/rgsdev/<id>.scn: bus,
## semi, firetruck, ambulance, police), `length` long, standing on
## `ground` (its yaw in the basis), solid as one box (or looks only, with
## `solid` false). Returns its root.
func _rgs_vehicle(node_name: String, id: String, ground: Transform3D, length: float, parent: Node, surface := "metal", solid := true) -> Node3D:
	var model := MeshInstance3D.new()
	model.mesh = load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh
	var box := model.mesh.get_aabb()
	var k := length / box.size.z
	var sb: Node3D = StaticBody3D.new() if solid else Node3D.new()
	sb.name = node_name
	sb.transform = ground
	if solid:
		sb.set_meta("surface", surface)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size * k
		cs.shape = shape
		cs.position = box.get_center() * k
		sb.add_child(cs)
	model.name = "Model"
	model.scale = Vector3.ONE * k
	sb.add_child(model)
	_own(sb, parent)
	model.owner = sb.owner
	return sb  # (the model: one mesh, wheels included, a surface per colour)


## One of Quaternius' farm animals (Oct 22; assets/models/farm_animals/<kind>.scn:
## cow, horse, sheep, pig; CC0), idling, looks only.
func _animal(node_name: String, kind: String, xf: Transform3D, parent: Node) -> Node3D:
	var a := (load("res://assets/models/farm_animals/%s.scn" % kind) as PackedScene).instantiate() as Node3D
	a.name = node_name
	a.transform = xf
	parent.add_child(a)
	a.owner = _root   # (only the root: the scene stays a reference to the .scn)
	return a


## A solid cylinder (pillars, rocks, tree trunks you can hit).
func _solid_cyl(node_name: String, radius: float, height: float, pos: Vector3, mat: Material, parent: Node, top := -1.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = maxf(radius, top)
	shape.height = height
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _cyl(radius, height, top), mat))
	_own(sb, parent)
	return sb

func _label(text: String, pos: Vector3, facing: Vector3, size := 120, color := Color.WHITE, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 18
	l.pixel_size = 0.02
	l.modulate = color
	# (Oct 31: not readable backwards from behind the sign.)
	l.double_sided = false
	l.transform = Transform3D(Basis.looking_at(-facing, Vector3.UP), pos)
	_own(l, parent if parent else _root)
	return l

func _light(node_name: String, pos: Vector3, color: Color, energy: float, rng_m: float, parent: Node) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_m
	l.position = pos
	_own(l, parent)
	return l

func _person(pos: Vector3, parent: Node, i: int, scale := 1.0) -> void:
	var fig := Node3D.new()
	fig.name = "Person%d" % i
	fig.position = pos
	fig.scale = Vector3.ONE * scale
	fig.add_child(_mi("Body", _cyl(0.55, 1.6, -1.0, 8), _mat(FUN[i % FUN.size()])))
	fig.add_child(_mi("Head", _sphere(0.5, 8), _mat(Color(1.0, 0.85, 0.65)), Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0))))
	_own(fig, parent)

## Light furniture cars can knock flying (scripts/breakable_prop.gd).
func _prop(kind: String, pos: Vector3, size: Vector3, color: Color, parent: Node, yaw := 0.0) -> void:
	var p := RigidBody3D.new()
	p.name = "Prop"
	p.set_script(load("res://scripts/breakable_prop.gd"))
	p.set("size", size)
	p.set("color", color)
	p.set("shape_kind", kind)
	p.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	_own(p, parent)

func _scatter(node_name: String, mesh: Mesh, mat: Material, xforms: Array, colors: Array, parent: Node, shadows := true) -> void:
	if road_clutter_filter:
		var keep := _clear_of_roads(mesh, xforms, colors)
		xforms = keep[0]
		colors = keep[1]
		if xforms.is_empty():
			return
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make(node_name, mesh, xforms, colors)
	mm.material_override = mat
	if not shadows:
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, parent)

## Parked cars (Oct 13): the Nolen_ traffic cars (TrafficLook), drawn as a
## few MultiMeshes per model (paint with per-car colours, details, tyres).
## `cars`: [[Transform3D on the ground (yaw, any extra scale), Color, model
## name, length in metres], ...]. Each car is kept off the roads as one box
## (nudged or dropped whole, never part by part). Returns, per car, its
## final transform (null if dropped) and its box size: [[Transform3D, Vector3]].
func _parked_cars(node_name: String, cars: Array, parent: Node) -> Array:
	var by_model := {}
	var out: Array = []
	var wheels: Array = []
	for c: Array in cars:
		var md: Dictionary = TrafficLook.parked_meshes(str(c[2]))
		var L := float(c[3])
		var t: Transform3D = (c[0] as Transform3D) * Transform3D(Basis.from_scale(Vector3.ONE * L), Vector3.ZERO)
		var size: Vector3 = (md.size as Vector3) * L
		if road_clutter_filter:
			var bm := BoxMesh.new()
			bm.size = md.size
			var lift := Transform3D(Basis.IDENTITY, Vector3(0, (md.size as Vector3).y * 0.5, 0))
			var kept: Array = _clear_of_roads(bm, [t * lift])[0]
			if kept.is_empty():
				out.append([null, size])
				continue
			t = (kept[0] as Transform3D) * lift.affine_inverse()
		if not by_model.has(c[2]):
			by_model[c[2]] = [[], []]
		by_model[c[2]][0].append(t)
		by_model[c[2]][1].append(c[1])
		for h: Array in md.hubs:
			var r: float = h[1]
			wheels.append(t * Transform3D(Basis.from_scale(Vector3(r, r, r)), h[0]))
		out.append([t * Transform3D(Basis.from_scale(Vector3.ONE / L), Vector3.ZERO), size])
	var paint := _vertex_color_mat(0.35)
	paint.metallic = 0.3
	var detail := _vertex_color_mat(0.4)
	var was := road_clutter_filter
	road_clutter_filter = false   # (placed above, as whole cars)
	for m in by_model:
		var md: Dictionary = TrafficLook.parked_meshes(str(m))
		_scatter("%sPaint_%s" % [node_name, m], md.paint, paint, by_model[m][0], by_model[m][1], parent)
		_scatter("%sDetail_%s" % [node_name, m], md.detail, detail, by_model[m][0], [], parent, false)
	if not wheels.is_empty():
		_scatter("%sWheels" % node_name, TrafficLook.parked_wheel_mesh(), _mat(Color(0.05, 0.05, 0.055), 0.9), wheels, [], parent, false)
	road_clutter_filter = was
	return out


## Fewer draws: the small plain meshes directly under `group` (parking bays,
## lane dashes, doors, poles...) that share a shape and a look become one
## ScatterMesh each. Only primitive meshes no longer than `max_size`, with
## no children or script; at least `min_count` alike. (MultiMeshes aren't
## faded by the chase camera, which is fine for things this small.)
func _batch(group: Node, max_size := 6.0, min_count := 4) -> int:
	var buckets := {}
	for c in group.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.get_class() != "MeshInstance3D" or mi.get_child_count() > 0 or mi.get_script() != null:
			continue
		if not (mi.mesh is PrimitiveMesh) or not (mi.material_override is StandardMaterial3D):
			continue
		var bb := mi.mesh.get_aabb()
		var sc := mi.transform.basis.get_scale()
		if maxf(bb.size.x * sc.x, maxf(bb.size.y * sc.y, bb.size.z * sc.z)) > max_size:
			continue
		var m := mi.material_override as StandardMaterial3D
		var mk := "%s|%s|%s" % [mi.mesh.get_class(), bb.size.snappedf(0.001), _mesh_key(mi.mesh)]
		var key := "%s|%s|%.3f|%.3f|%s|%.2f|%s" % [mk, m.albedo_color, m.roughness, m.metallic, m.emission_enabled, m.emission_energy_multiplier, m.transparency]
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(mi)
	var made := 0
	for key in buckets:
		var list: Array = buckets[key]
		if list.size() < min_count:
			continue
		var xf: Array = []
		for mi in list:
			xf.append((mi as MeshInstance3D).transform)
		var first := list[0] as MeshInstance3D
		_scatter("Batch%d" % made, first.mesh, first.material_override, xf, [], group, first.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for mi in list:
			group.remove_child(mi)
			(mi as Node).free()
		made += 1
	return made


func _mesh_key(m: Mesh) -> String:
	if m is CylinderMesh:
		return "%.3f/%.3f/%.3f/%d" % [m.top_radius, m.bottom_radius, m.height, m.radial_segments]
	if m is SphereMesh:
		return "%.3f/%.3f/%d/%s" % [m.radius, m.height, m.radial_segments, m.is_hemisphere]
	return ""

func _vertex_color_mat(rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	# The colours are written as ordinary (sRGB) colours; without this Godot
	# reads them as linear and every tree comes out pale and minty.
	m.vertex_color_is_srgb = not LOOK.is_empty()
	m.roughness = rough
	return m

func _curve(pts: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.5
	var closed := pts.size() > 3 and (pts[0] as Vector3).distance_to(pts[pts.size() - 1]) < 0.5
	for i in pts.size():
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var next: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		if closed and i == 0:
			prev = pts[pts.size() - 2]
		if closed and i == pts.size() - 1:
			next = pts[1]
		var h := (next - prev) * 0.17
		if not closed and (i == 0 or i == pts.size() - 1):
			h = (next - prev) * 0.25
		c.add_point(p, -h, h)
	return c


# ---------------------------------------------------------------- route
## Close the main loop (repeat the first point at the end).
func _close() -> void:
	var f: Dictionary = R[0].duplicate()
	f.name = ""
	R.append(f)

## A route control point. gap 1 = no road from here to the next point
## (jumps, bridges built separately); fill 0 = no wall underneath.
func _pt(x: float, y: float, z: float, w: float, style: int, point_name := "", gap := 0, fill := 1, bar := 3) -> void:
	R.append({"p": Vector3(x, y, z), "w": w, "style": style, "gap": gap, "fill": fill, "bar": bar, "name": point_name})

## Same, into another list (for side roads).
func _sp(list: Array, x: float, y: float, z: float, w: float, style: int, point_name := "", gap := 0, fill := 1, bar := 3) -> void:
	list.append({"p": Vector3(x, y, z), "w": w, "style": style, "gap": gap, "fill": fill, "bar": bar, "name": point_name})

## Catmull-Rom through the control points, resampled every 3 units.
## A route whose last point repeats the first is a closed loop.
func _densify(ctrl: Array, step := 3.0) -> Dictionary:
	var fine: Array = []
	var n_c := ctrl.size()
	var closed := n_c > 3 and (ctrl[0].p as Vector3).distance_to(ctrl[n_c - 1].p) < 0.5
	for i in n_c - 1:
		var p0: Vector3 = ctrl[maxi(i - 1, 0)].p
		var p1: Vector3 = ctrl[i].p
		var p2: Vector3 = ctrl[i + 1].p
		var p3: Vector3 = ctrl[mini(i + 2, n_c - 1)].p
		if closed and i == 0:
			p0 = ctrl[n_c - 2].p
		if closed and i == n_c - 2:
			p3 = ctrl[1].p
		var n := maxi(int(p1.distance_to(p2) / 1.0), 2)
		for k in n:
			var t := float(k) / n
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			fine.append([p, i, t])
	fine.append([ctrl[ctrl.size() - 1].p, ctrl.size() - 1, 0.0])
	var fd: Array[float] = []
	var dist := 0.0
	var nm := {}
	for i in fine.size():
		if i > 0:
			dist += (fine[i][0] as Vector3).distance_to(fine[i - 1][0])
		fd.append(dist)
		var c: Dictionary = ctrl[int(fine[i][1])]
		if float(fine[i][2]) == 0.0 and c.name != "":
			nm[c.name] = dist
	var out: Array = []
	var j := 0
	var d := 0.0
	while d <= dist + 0.01:
		while j < fine.size() - 2 and fd[j + 1] < d:
			j += 1
		var span := maxf(fd[j + 1] - fd[j], 0.0001)
		var t := clampf((d - fd[j]) / span, 0.0, 1.0)
		var p: Vector3 = (fine[j][0] as Vector3).lerp(fine[j + 1][0], t)
		var ci := int(fine[j][1])
		var c: Dictionary = ctrl[ci]
		var cn: Dictionary = ctrl[mini(ci + 1, ctrl.size() - 1)]
		var tt := float(fine[j][2]) + t / maxf(float(int(c.p.distance_to(cn.p) / 1.0)), 1.0)
		out.append({"p": p, "w": lerpf(c.w, cn.w, clampf(tt, 0.0, 1.0)), "style": c.style, "gap": c.gap, "fill": c.fill, "bar": c.bar, "d": d})
		d += step
	var last: Dictionary = ctrl[ctrl.size() - 1]
	out.append({"p": last.p, "w": last.w, "style": last.style, "gap": 0, "fill": last.fill, "bar": last.bar, "d": dist})
	return {"dense": out, "named": nm, "len": dist}

func _road_node(node_name: String, samples: Array, parent: Node, thickness := 1.0) -> Path3D:
	var pts := []
	var widths := PackedFloat32Array()
	var bars := PackedInt32Array()
	var fills := PackedInt32Array()
	var gaps := PackedInt32Array()
	var styles := PackedInt32Array()
	for s in samples:
		pts.append(s.p)
		widths.append(s.w)
		bars.append(s.bar)
		fills.append(s.fill)
		gaps.append(s.gap)
		styles.append(s.style)
	var road := Path3D.new()
	road.name = node_name
	road.set_script(load("res://scripts/road_path.gd"))
	road.curve = _curve(pts)
	road.set("point_widths", widths)
	if not LOOK.is_empty():
		road.set("asphalt_tint", LOOK.get("asphalt", Color(0.6, 0.69, 0.92)))
		road.set("asphalt_gain", float(LOOK.get("asphalt_gain", 1.0)))
		if LOOK.get("kerbs", false):
			road.set("barrier_style", 1)
		if LOOK.has("barrier_b"):
			road.set("barrier_b", LOOK.barrier_b)
		if LOOK.has("plank_detail"):
			road.set("plank_detail_path", LOOK.plank_detail)
			road.set("plank_normal_path", LOOK.get("plank_normal", ""))
			road.set("plank_tile", float(LOOK.get("plank_tile", 2.4)))
		if LOOK.has("plank_edges"):
			road.set("edge_a", LOOK.plank_edges[0])
			road.set("edge_b", LOOK.plank_edges[1])
	road.set("point_barriers", bars)
	road.set("point_fill", fills)
	road.set("point_gap", gaps)
	road.set("point_styles", styles)
	var low := INF
	for smp in samples:
		if smp.fill == 1:    # only filled stretches drop skirts to this depth
			low = minf(low, (smp.p as Vector3).y)
	road.set("fill_bottom_y", minf(-3.0, low - 3.0) if low != INF else -3.0)
	road.set("side_color", ROAD_SIDE_COLOR)
	road.set("thickness", thickness)
	road.set("step", 1.5)
	_own(road, parent)
	return road

func _roads() -> void:
	var roads := _group("Roads")
	main_path = _road_node("MainRoad", dense, roads)
	main_curve = main_path.curve
	road_len = main_curve.get_baked_length()

## An alternate route from a list of _sp() points. Returns its record.
func _side_road(node_name: String, ctrl: Array) -> Dictionary:
	var d := _densify(ctrl)
	var path := _road_node(node_name, d.dense, _root.get_node("Roads"))
	var rec := {"name": node_name, "dense": d.dense, "named": d.named, "path": path, "len": path.curve.get_baked_length(), "len_poly": d.len}
	side_roads.append(rec)
	return rec

func _frame_on(curve: Curve3D, d: float) -> Array:
	var total := curve.get_baked_length()
	d = clampf(d, 0.0, total)
	var p := curve.sample_baked(d, true)
	var a := curve.sample_baked(clampf(d - 0.5, 0.0, total), true)
	var b := curve.sample_baked(clampf(d + 0.5, 0.0, total), true)
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	return [p, fwd, right, up]

## [position, forward, right, up] at a distance along the main road.
func _frame(d: float) -> Array:
	return _frame_on(main_curve, d)

func _xform_on(d: float, lateral := 0.0, lift := 0.0) -> Transform3D:
	var f := _frame(d)
	var pos: Vector3 = f[0] + f[2] * lateral + f[3] * lift
	return Transform3D(Basis.looking_at(f[1], f[3]), pos)

## Distance along the built main road of a named route point.
func _nd(point_name: String, extra := 0.0) -> float:
	assert(named.has(point_name), "no route point " + point_name)
	return float(named[point_name]) * road_len / len_poly + extra

## Same on a side road.
func _snd(rec: Dictionary, point_name: String, extra := 0.0) -> float:
	return float(rec.named[point_name]) * float(rec.len) / float(rec.len_poly) + extra

func _width_at(d: float) -> float:
	return float(main_path.call("width_at", d))

func _beside(point_name: String, extra: float, lateral: float) -> Vector3:
	var o := _xform_on(_nd(point_name, extra), lateral, 0.0).origin
	return _on_ground(o.x, o.z)

## The edge of the main road between two distances, as points (side +1 =
## right, -1 = left), `out` beyond the edge.
func _edge_points(d0: float, d1: float, side: float, out := 0.5, step := 3.0) -> Array:
	var pts: Array = []
	var d := d0
	while d <= d1 + 0.01:
		var f := _frame(d)
		var w := _width_at(d)
		pts.append((f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + out))
		d += step
	return pts

## Solid walls along a main-road edge (interiors, cliff faces, canyons).
## `base` is how far below the road surface the wall starts.
func _edge_walls(node_name: String, d0: float, d1: float, side: float, height: float, mat: Material, parent: Node, out := 0.6, thick := 1.2, base := 1.0, surface := "") -> void:
	var pts := _edge_points(d0, d1, side, out + thick * 0.5)
	var g := _group(node_name, parent)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var len := flat.length() + 0.4
		if len < 0.5:
			continue
		var low := minf(a.y, b.y) - base
		var top := maxf(a.y, b.y) + height
		var basis := Basis.looking_at(flat.normalized(), Vector3.UP)
		_solid_box("W%d" % i, Vector3(thick, top - low, len), Transform3D(basis, Vector3(mid.x, (low + top) * 0.5, mid.z)), mat, g, surface)

## A roof over the main road between two distances (tunnels, interiors).
func _ceiling(node_name: String, d0: float, d1: float, clearance: float, mat: Material, parent: Node, extra_w := 3.0, thick := 1.0) -> void:
	var g := _group(node_name, parent)
	var d := d0
	var i := 0
	while d < d1:
		var dn := minf(d + 4.0, d1)
		var f := _frame((d + dn) * 0.5)
		var w := _width_at((d + dn) * 0.5) + extra_w * 2.0
		var p: Vector3 = f[0] + Vector3.UP * (clearance + thick * 0.5)
		var basis := Basis.looking_at(Vector3(f[1].x, 0.0, f[1].z).normalized(), Vector3.UP)
		_own(_mi("C%d" % i, _box(Vector3(w, thick, dn - d + 0.6)), mat, Transform3D(basis, p)), g)
		d = dn
		i += 1


# ---------------------------------------------------------------- environment
func _environment() -> void:
	if not LOOK.is_empty():
		_environment_v2()
		return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = SKY.top
	sky_mat.sky_horizon_color = SKY.horizon
	sky_mat.ground_horizon_color = SKY.horizon.lerp(SKY.ground, 0.5)
	sky_mat.ground_bottom_color = SKY.ground
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = AMBIENT
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.3
	if float(FOG.density) > 0.0:
		env.fog_enabled = true
		env.fog_light_color = FOG.color
		env.fog_density = FOG.density
		env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = float(SKY.get("saturation", 1.12))
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	if ULTRA_LOOK:
		we.set_meta("ultra_look", true)
	_own(we, _root)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = SUN.color
	sun.light_energy = SUN.energy
	sun.rotation_degrees = SUN.rot
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 240.0
	_own(sun, _root)


func _environment_v2() -> void:
	# No "sky": keep the track's procedural sky (Captain Kidd's day cycle
	# drives its colours) but take everything else in the new look.
	var info: Dictionary = SKIES[LOOK.sky] if LOOK.has("sky") else {"u": 0.0, "el": -float(SUN.rot.x), "sun": SUN.color, "energy": 1.0}
	# The sun keeps the track's direction (SUN.rot yaw); the sky is turned so
	# its own sun sits there too. Very low suns are lifted a little for the
	# shadows, so the road isn't all shade.
	var az := 180.0 - float(SUN.rot.y)                 # atan2(x, -z) of the sun
	var el := maxf(float(LOOK.get("sun_el", info.el)), float(LOOK.get("min_sun", 18.0)))
	var sky := Sky.new()
	if LOOK.has("sky"):
		# The photo's own ground and horizon objects are faded out (see
		# shaders/sky_clip.gdshader): only its sky shows.
		var pano := ShaderMaterial.new()
		pano.shader = load("res://shaders/sky_clip.gdshader")
		pano.set_shader_parameter("source_panorama", load("res://assets/skies/%s.exr" % LOOK.sky))
		pano.set_shader_parameter("exposure", float(LOOK.get("sky_energy", info.energy)))
		pano.set_shader_parameter("clip_deg", float(LOOK.get("sky_clip", info.get("clip", -90.0))))
		pano.set_shader_parameter("ground_color", info.get("ground", Color(0.15, 0.15, 0.15)))
		pano.set_shader_parameter("band", _sky_band("res://assets/skies/%s.exr" % LOOK.sky, float(LOOK.get("sky_clip", info.get("clip", -90.0)))))
		sky.sky_material = pano
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = SKY.top
		sky_mat.sky_horizon_color = SKY.horizon
		sky_mat.ground_horizon_color = SKY.horizon.lerp(SKY.ground, 0.5)
		sky_mat.ground_bottom_color = SKY.ground
		sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# The panorama's sun is at u * 360 (Godot: u = atan2(x, -z) / 360);
	# turning the sky by r moves it to u * 360 - r.
	if LOOK.has("sky"):
		env.sky_rotation = Vector3(0, deg_to_rad(float(info.u) * 360.0 - az), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(LOOK.get("ambient", info.get("ambient", 0.6)))
	# Warmth (0..1): golden sun, warm fill in the shadows instead of pure
	# blue sky light, and a warm colour grade.
	var warm := float(LOOK.get("warmth", 0.0))
	env.ambient_light_color = Color(1.0, 0.86, 0.7)
	env.ambient_light_sky_contribution = 1.0 - 0.15 * warm
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	# Contact shadows in the creases (under trees, kerbs, cars).
	env.ssao_enabled = true
	env.ssao_radius = 2.2
	env.ssao_intensity = float(LOOK.get("ao", 2.2))
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	# Distance haze that takes the sky's colour (hills fade blue).
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = SKY.horizon
	env.fog_density = float(LOOK.get("haze", 0.0016))
	env.fog_aerial_perspective = 0.85
	env.fog_sky_affect = 0.12   # (blends the far edge of the ground into the sky)
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = float(LOOK.get("saturation", 1.25))
	env.adjustment_contrast = 1.08
	if warm > 0.0:
		var grade := Gradient.new()
		grade.set_color(0, Color(0, 0, 0))
		grade.set_color(1, Color(1, 1, 1))
		grade.add_point(0.62, Color(0.62 + 0.035 * warm, 0.62 + 0.012 * warm, 0.62 - 0.02 * warm))   # (highlights only: the road stays grey)
		var lut := GradientTexture1D.new()
		lut.gradient = grade
		lut.width = 256
		env.adjustment_color_correction = lut
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	if ULTRA_LOOK:
		we.set_meta("ultra_look", true)
	_own(we, _root)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = (info.sun as Color).lerp(Color(1.0, 0.74, 0.46), warm)
	sun.light_energy = float(LOOK.get("sun_energy", info.get("sun_energy", 1.9)))
	sun.rotation_degrees = Vector3(-el, float(SUN.rot.y), 0)
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.2      # soft shadow edges
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	sun.directional_shadow_blend_splits = true
	_own(sun, _root)


## The sky's colour just above the clip line, all the way round: 64 steps
## of u, each the average of a few degrees of sky, then smoothed round the
## ring (about 30 degrees), so nothing in the photo can streak down.
func _sky_band(path: String, clip: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(64)
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return out
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var e0 := maxf(clip, 0.0) + 1.5
	var raw: Array[Vector3] = []
	for i in 64:
		var acc := Vector3.ZERO
		var n := 0
		for du in range(-4, 5):
			var x := posmod(int((i + 0.5 + du * 0.25) / 64.0 * w), w)
			for k in 4:
				var e := e0 + k * 1.2
				var y := clampi(int((0.5 - e / 180.0) * h), 0, h - 1)
				var c := img.get_pixel(x, y)
				acc += Vector3(minf(c.r, 8.0), minf(c.g, 8.0), minf(c.b, 8.0))
				n += 1
		raw.append(acc / n)
	for i in 64:
		var acc := Vector3.ZERO
		var wt := 0.0
		for k in range(-3, 4):
			var g := exp(-float(k * k) / 4.0)
			acc += raw[posmod(i + k, 64)] * g
			wt += g
		out[i] = acc / wt
	return out


# ---------------------------------------------------------------- terrain
func _all_samples() -> Array:
	var out: Array = dense.duplicate()
	for r in side_roads:
		out.append_array(r.dense)
	return out

func _bucket_roads() -> void:
	_buckets.clear()
	for s in _all_samples():
		if s.fill == 0 and s.gap == 1 and not _ground_follows(s):
			continue
		var p: Vector3 = s.p
		var key := Vector2i(floori(p.x / BUCKET), floori(p.z / BUCKET))
		if not _buckets.has(key):
			_buckets[key] = []
		_buckets[key].append(s)

func _noise(x: float, z: float) -> float:
	return sin(x * 0.043 + z * 0.021) * sin(z * 0.037 - x * 0.013) + 0.5 * sin(x * 0.11 + 1.7) * sin(z * 0.09 + 0.3)

## Samples used for the ground: roads that run over open ground. Roads with
## fill 0 (floating ledges, interiors drawn separately) only push the ground
## down under themselves.
func _terrain_h(x: float, z: float) -> float:
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	var wsum := 0.0
	var hsum := 0.0
	var dmin := 9999.0
	var nearest: Dictionary = {}
	for ix in range(bx - 3, bx + 4):
		for iz in range(bz - 3, bz + 4):
			var key := Vector2i(ix, iz)
			if not _buckets.has(key):
				continue
			for s in _buckets[key]:
				var p: Vector3 = s.p
				var dd := Vector2(p.x - x, p.z - z).length()
				if dd < dmin:
					dmin = dd
					nearest = s
				if dd < 95.0 and s.fill == 1:
					var w := 1.0 / (dd * dd + 40.0)
					wsum += w
					hsum += w * p.y
	var base := _base_height(x, z)
	var h := base
	if wsum > 0.0:
		var road_h := hsum / wsum
		var far := smoothstep(25.0, 95.0, dmin)
		h = lerpf(road_h, base, far)
		h += _noise(x, z) * 2.0 * smoothstep(12.0, 50.0, dmin)
	if not nearest.is_empty():
		var hw := float(nearest.w) * 0.5
		var ry: float = (nearest.p as Vector3).y
		if nearest.fill == 0:
			if dmin < hw + 2.0:
				h = minf(h, ry - 1.5)
		elif dmin < hw + 2.0:
			h = minf(h, ry - 0.35)
		else:
			var blend := 7.0 + absf(h - ry) * 0.9
			if dmin < hw + 2.0 + blend:
				h = lerpf(ry - 0.35, h, smoothstep(0.0, 1.0, (dmin - hw - 2.0) / blend))
	h = _ground_post(x, z, h, dmin - (float(nearest.w) * 0.5 if not nearest.is_empty() else 0.0), nearest)
	var edge := minf(minf(x - GRID_X0, GRID_X1 - x), minf(z - GRID_Z0, GRID_Z1 - z))
	return lerpf(_edge_y(x, z), h, smoothstep(5.0, 70.0, edge))

## The height the ground fades to at the edge of the grid (where the
## horizon strips take over).
func _edge_y(_x: float, _z: float) -> float:
	return -0.3

func _terrain() -> void:
	_bucket_roads()
	nx = int((GRID_X1 - GRID_X0) / CELL) + 1
	nz = int((GRID_Z1 - GRID_Z0) / CELL) + 1
	heights.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			heights[iz * nx + ix] = _terrain_h(GRID_X0 + ix * CELL, GRID_Z0 + iz * CELL)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		for ix in nx:
			var h := heights[iz * nx + ix]
			var hl := heights[iz * nx + maxi(ix - 1, 0)]
			var hr := heights[iz * nx + mini(ix + 1, nx - 1)]
			var hd := heights[maxi(iz - 1, 0) * nx + ix]
			var hu := heights[mini(iz + 1, nz - 1) * nx + ix]
			st.set_normal(Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized())
			st.set_uv(Vector2(ix, iz))
			st.add_vertex(Vector3(GRID_X0 + ix * CELL, h, GRID_Z0 + iz * CELL))
	for iz in nz - 1:
		for ix in nx - 1:
			var a := iz * nx + ix
			var b := a + 1
			var c := a + nx
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(TERRAIN_SHADER)
	for k in TERRAIN_PARAMS:
		mat.set_shader_parameter(k, TERRAIN_PARAMS[k])
	var body := StaticBody3D.new()
	body.name = "Terrain"
	body.set_meta("surface", TERRAIN_SURFACE)
	body.add_child(_mi("Ground", mesh, mat))
	var shape := HeightMapShape3D.new()
	shape.map_width = nx
	shape.map_depth = nz
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(Basis.from_scale(Vector3(CELL, 1.0, CELL)), Vector3((GRID_X0 + GRID_X1) * 0.5, 0, (GRID_Z0 + GRID_Z1) * 0.5))
	body.add_child(cs)
	_own(body, _root)
	if HORIZON:
		var far := 4000.0
		var cx := (GRID_X0 + GRID_X1) * 0.5
		var cz := (GRID_Z0 + GRID_Z1) * 0.5
		var wx := GRID_X1 - GRID_X0
		var wz := GRID_Z1 - GRID_Z0
		for spec in [[Vector2(wx + far * 2.0, far), Vector2(cx, GRID_Z0 - far * 0.5 + 2.0)], [Vector2(wx + far * 2.0, far), Vector2(cx, GRID_Z1 + far * 0.5 - 2.0)], [Vector2(far, wz), Vector2(GRID_X0 - far * 0.5 + 2.0, cz)], [Vector2(far, wz), Vector2(GRID_X1 + far * 0.5 - 2.0, cz)]]:
			var strip := PlaneMesh.new()
			strip.size = spec[0]
			var at: Vector2 = spec[1]
			_own(_mi("Horizon", strip, mat, Transform3D(Basis.IDENTITY, Vector3(at.x, -0.35, at.y))), _root)

func _ground_at(x: float, z: float) -> float:
	if not USE_TERRAIN or nx == 0:
		return 0.0
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * nx + ix]
	var h10 := heights[iz * nx + ix + 1]
	var h01 := heights[(iz + 1) * nx + ix]
	var h11 := heights[(iz + 1) * nx + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

func _on_ground(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _ground_at(x, z) + lift, z)

## How far (x, z) is from the edge of the nearest road (negative = on it).
func _road_clear(x: float, z: float) -> float:
	if _buckets.is_empty():
		_bucket_roads()
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	var best := 9999.0
	for ix in range(bx - 1, bx + 2):
		for iz in range(bz - 1, bz + 2):
			var key := Vector2i(ix, iz)
			if not _buckets.has(key):
				continue
			for s in _buckets[key]:
				var p: Vector3 = s.p
				best = minf(best, Vector2(p.x - x, p.z - z).length() - float(s.w) * 0.5)
	return best

## Does a box (scenery: a building, a sign) stay off every road that passes
## at its height? Samples its footprint (plus `margin`) against the road
## samples whose height falls within the box's height (± 1.5).
func _box_clear(xf: Transform3D, size: Vector3, margin := 1.0) -> bool:
	if _buckets.is_empty():
		_bucket_roads()
	# (Anything less than ~4.5 above a road is in the cars' way.)
	var y0 := xf.origin.y - size.y * 0.5 - 4.5
	var y1 := xf.origin.y + size.y * 0.5 + 1.5
	var hx := size.x * 0.5 + margin
	var hz := size.z * 0.5 + margin
	var nx_ := maxi(1, ceili(hx * 2.0 / 3.0))
	var nz_ := maxi(1, ceili(hz * 2.0 / 3.0))
	for i in nx_ + 1:
		for j in nz_ + 1:
			var p := xf * Vector3(lerpf(-hx, hx, float(i) / nx_), 0.0, lerpf(-hz, hz, float(j) / nz_))
			var bx := floori(p.x / BUCKET)
			var bz := floori(p.z / BUCKET)
			for ix in range(bx - 1, bx + 2):
				for iz in range(bz - 1, bz + 2):
					var key := Vector2i(ix, iz)
					if not _buckets.has(key):
						continue
					for s in _buckets[key]:
						var q: Vector3 = s.p
						if q.y < y0 or q.y > y1:
							continue
						if Vector2(q.x - p.x, q.z - p.z).length() < float(s.w) * 0.5:
							return false
	return true


## Thick, wet mud lying on the ground along both sides of the main road
## from d0 to d1 (`width` metres out from each edge). Looks only: a
## MudField node (scripts/mud_field.gd) does the bogging down and grabbing.
func _mud_banks(node_name: String, d0: float, d1: float, width := 14.0, parent: Node = null, step := 4.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := d0
	var quads := 0
	while d < d1:
		var dn := minf(d + step, d1)
		var fa := _frame(d)
		var fb := _frame(dn)
		var wa := _width_at(d) * 0.5
		var wb := _width_at(dn) * 0.5
		# Three strips out from each edge, each kept or dropped on its own.
		for strip in 3:
			var w0 := 0.5 + (width - 0.5) * strip / 3.0
			var w1 := 0.5 + (width - 0.5) * (strip + 1) / 3.0
			for s: float in [-1.0, 1.0]:
				var pts: Array[Vector3] = []
				for spec in [[fa, wa + w0], [fa, wa + w1], [fb, wb + w1], [fb, wb + w0]]:
					var f: Array = spec[0]
					var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * float(spec[1])
					q.y = _ground_at(q.x, q.z) + 0.06
					pts.append(q)
				# Not over another road, and only where the ground is near the
				# road's own level (not under a bridge).
				var ok := true
				for q in pts:
					if _road_clear(q.x, q.z) < 0.3 or absf(q.y - (fa[0] as Vector3).y) > 6.0:
						ok = false
				if not ok:
					continue
				var shade := 0.85 + 0.15 * sin(d * 0.37 + s + strip)
				st.set_color(Color(shade, shade, shade))
				st.set_normal(Vector3.UP)
				for idx in [0, 1, 2, 0, 2, 3]:
					var q: Vector3 = pts[idx]
					st.set_uv(Vector2(q.x, q.z) * 0.1)
					st.add_vertex(q)
				quads += 1
		d = dn
	var mi := MeshInstance3D.new()
	mi.name = node_name
	if quads > 0:
		st.generate_normals()
		mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.105, 0.05)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.62
	mat.metallic_specular = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, parent if parent else _root)
	return mi


## A vertical loop-de-loop in the main road: adds the route points round it
## (as gaps, so no road is drawn there; the AI and the race follow them)
## from `entry`, heading `heading`; it comes out `offset` metres to `side`.
## Returns the exit point. Build the loop itself with _vertical_loop() using
## the same numbers.
func _loop_points(entry: Vector3, heading: Vector3, side: Vector3, r: float, offset: float, width: float, style: int, point_name := "", n := 16) -> Vector3:
	var h := Vector3(heading.x, 0, heading.z).normalized()
	var sd := Vector3(side.x, 0, side.z).normalized()
	_pt(entry.x, entry.y, entry.z, width, style, point_name, 1, 0, 0)
	for k in range(1, n):
		var th := TAU * k / n
		var p := entry + h * r * sin(th) + Vector3.UP * r * (1.0 - cos(th)) + sd * offset * th / TAU
		_pt(p.x, p.y, p.z, width, style, "", 1, 0, 0)
	return entry + sd * offset


## The loop itself: one smooth magnetic surface (no seams to catch on) with
## low guard rails, from `entry` heading `heading`, out `offset` to `side`.
## It tells the car which way it runs (LoopGuide), so you're carried round
## the spiral. The flat run-up and run-out follow the road's slope there:
## `in_slope` / `out_slope` are the road's rise per metre before and after.
## `apron_len` is how far the flat run-up and run-out reach; `apron_lift`
## raises them a touch over a road they overlap (so neither flickers).
func _vertical_loop(node_name: String, entry: Vector3, heading: Vector3, side: Vector3, r: float, offset: float, width: float, parent: Node, mat: Material = null, segments := 96, in_slope := 0.0, out_slope := 0.0, apron_len := 6.0, apron_lift := 0.0) -> StaticBody3D:
	var h := Vector3(heading.x, 0, heading.z).normalized()
	var sd := Vector3(side.x, 0, side.z).normalized()
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_script(load("res://scripts/loop_guide.gd"))
	sb.set("radius", r)
	sb.set("offset", offset)
	sb.add_to_group("magnetic", true)
	sb.transform = Transform3D(Basis(sd, Vector3.UP, -h), entry)
	if mat == null:
		var m := _mat(Color(0.55, 0.3, 0.95), 0.6, 0.2)
		m.emission_enabled = true
		m.emission = Color(0.55, 0.3, 0.95)
		m.emission_energy_multiplier = 0.25
		mat = m
	if mat is BaseMaterial3D:
		mat = (mat as BaseMaterial3D).duplicate()
		(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var rail_mat := _mat(Color(0.92, 0.93, 0.98), 0.3, 0.6)
	# Rings along the loop, in the body's local frame: [centre, across, up].
	var rings: Array = []
	var apron := apron_len
	for k in 7:   # run-up (behind the entry, following the road's slope)
		var z := apron * (1.0 - k / 6.0)
		rings.append([Vector3(0, -in_slope * z + apron_lift * (1.0 - k / 6.0), z), Vector3.RIGHT, Vector3(0, 1, in_slope).normalized(), false])
	for i in range(1, segments):
		var th := TAU * i / segments
		var c := Vector3(offset * th / TAU, r - r * cos(th), -r * sin(th))
		var n := Vector3(0, cos(th), sin(th))
		var t := Vector3(offset / TAU, r * sin(th), -r * cos(th)).normalized()
		var x := t.cross(n).normalized() * -1.0
		if x.dot(Vector3.RIGHT) < 0.0:
			x = -x
		rings.append([c, x, n, i >= 4 and i <= segments - 4])
	for k in 7:   # run-out
		var z := -apron * k / 6.0
		rings.append([Vector3(offset, out_slope * -z + apron_lift * k / 6.0, z), Vector3.RIGHT, Vector3(0, 1, -out_slope).normalized(), false])
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails := SurfaceTool.new()
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := PackedVector3Array()
	var thick := 0.4
	var dist := 0.0
	for i in rings.size() - 1:
		var A: Array = rings[i]
		var B: Array = rings[i + 1]
		var ca: Vector3 = A[0]
		var cb: Vector3 = B[0]
		var xa: Vector3 = A[1]
		var xb: Vector3 = B[1]
		var na: Vector3 = A[2]
		var nb: Vector3 = B[2]
		var w := width * 0.5
		var al := ca - xa * w
		var ar := ca + xa * w
		var bl := cb - xb * w
		var br := cb + xb * w
		var d0 := dist
		dist += ca.distance_to(cb)
		# Driving surface (both windings in the collision, so it's solid
		# from either side), and its underside for looks.
		for tri in [[al, bl, br, na, nb, nb], [al, br, ar, na, nb, na]]:
			top.set_normal(tri[3]); top.set_uv(Vector2(0, d0 / width)); top.add_vertex(tri[0])
			top.set_normal(tri[4]); top.set_uv(Vector2(0, dist / width)); top.add_vertex(tri[1])
			top.set_normal(tri[5]); top.set_uv(Vector2(1, dist / width)); top.add_vertex(tri[2])
		col.append_array([al, bl, br, al, br, ar])
		var ual := al - na * thick
		var uar := ar - na * thick
		var ubl := bl - nb * thick
		var ubr := br - nb * thick
		for q in [[ubl, ual, uar, ubr, -na], [al, ual, ubl, bl, -xa], [ar, br, ubr, uar, xa]]:
			var nq: Vector3 = q[4]
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				top.set_normal(nq); top.set_uv(Vector2.ZERO); top.add_vertex(v)
		# Guard rails on the loop proper.
		if A[3] and B[3]:
			for sgn in [-1.0, 1.0]:
				var ea: Vector3 = ca + xa * sgn * (w + 0.1)
				var eb: Vector3 = cb + xb * sgn * (w + 0.1)
				var ta := ea + na * 0.8
				var tb := eb + nb * 0.8
				var nr: Vector3 = -xa * sgn
				for v in [ea, eb, tb, ea, tb, ta]:
					rails.set_normal(nr); rails.add_vertex(v)
				col.append_array([ea, eb, tb, ea, tb, ta])
	var mi := MeshInstance3D.new()
	mi.name = "Surface"
	mi.mesh = top.commit()
	mi.material_override = mat
	sb.add_child(mi)
	var rm := MeshInstance3D.new()
	rm.name = "Rails"
	rm.mesh = rails.commit()
	var rmat := rail_mat.duplicate() as StandardMaterial3D
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.material_override = rmat
	sb.add_child(rm)
	var cs := CollisionShape3D.new()
	cs.name = "SurfaceCol"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(col)
	cs.shape = shape
	sb.add_child(cs)
	_own(sb, parent)
	_own_rec(sb)
	return sb


func _loop_slab(body: StaticBody3D, slab_name: String, size: Vector3, xform: Transform3D, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	cs.name = slab_name + "Col"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xform
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.name = slab_name
	mi.mesh = _box(size)
	mi.material_override = mat
	mi.transform = xform
	body.add_child(mi)


## The mud's behaviour (bog down; `grabber` gets you after `grab_after` s).
func _mud_field(node_name: String, grabber: String, grab_after: float, parent: Node = null, areas: Array[Rect2] = [], reach := 30.0) -> Node3D:
	var m := Node3D.new()
	m.name = node_name
	m.set_script(load("res://scripts/mud_field.gd"))
	m.set("grabber", grabber)
	m.set("grab_after", grab_after)
	m.set("areas", areas)
	m.set("reach", reach)
	_own(m, parent if parent else _root)
	return m


## Trees scattered where `ok(x, z, ground)` says (and clear of roads).
func _trees(count: int, x0: float, z0: float, x1: float, z1: float, ok: Callable, parent: Node, crown_a := Color(0.18, 0.38, 0.12), crown_b := Color(0.3, 0.5, 0.15), clear := 8.0, tall := Vector2(6.0, 12.0), conifer := false) -> int:
	var tx: Array = []
	var cx: Array = []
	var cc: Array = []
	var tries := 0
	while tx.size() < count and tries < count * 25:
		tries += 1
		var x := rng.randf_range(x0, x1)
		var z := rng.randf_range(z0, z1)
		if _road_clear(x, z) < clear:
			continue
		var gy := _ground_at(x, z)
		if not ok.call(x, z, gy):
			continue
		var h := rng.randf_range(tall.x, tall.y)
		tx.append(Transform3D(Basis.from_scale(Vector3(1, h * 0.6, 1)), Vector3(x, gy + h * 0.3, z)))
		var r := rng.randf_range(2.8, 4.6)
		if conifer:
			cx.append(Transform3D(Basis.from_scale(Vector3(r * 0.8, h * 1.1, r * 0.8)), Vector3(x, gy + h * 0.55 + 1.0, z)))
		else:
			cx.append(Transform3D(Basis.from_scale(Vector3(r, r * 1.15, r)), Vector3(x, gy + h * 0.6 + r * 0.7, z)))
		cc.append(crown_a.lerp(crown_b, rng.randf()))
	var g := _group("Trees", parent)
	if LOOK.get("nature", false):
		_kit_trees(tx, cc, conifer, g)
		return tx.size()
	_scatter("Trunks", _cyl(0.6, 1.0, 0.4, 6), _mat(Color(0.35, 0.24, 0.14)), tx, [], g)
	var crown: Mesh = _cyl(1.0, 1.0, 0.0, 8) if conifer else _sphere(1.0, 8)
	_scatter("Crowns", crown, _vertex_color_mat(0.9), cx, cc, g)
	return tx.size()

func _rocks(count: int, x0: float, z0: float, x1: float, z1: float, ok: Callable, parent: Node, size := Vector2(0.8, 3.0), color := Color(0.45, 0.43, 0.4), clear := 6.0) -> void:
	var rx: Array = []
	var tries := 0
	while rx.size() < count and tries < count * 30:
		tries += 1
		var x := rng.randf_range(x0, x1)
		var z := rng.randf_range(z0, z1)
		if _road_clear(x, z) < clear:
			continue
		var gy := _ground_at(x, z)
		if not ok.call(x, z, gy):
			continue
		var r := rng.randf_range(size.x, size.y)
		rx.append(Transform3D(Basis.from_scale(Vector3(r, r * 0.7, r * 1.1)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy + r * 0.2, z)))
	if LOOK.get("nature", false):
		_kit_scatter("Rocks", KIT_ROCKS, rx, [], parent, 1.6)
		return
	_scatter("Rocks", _sphere(1.0, 6), _mat(color, 0.95), rx, [], parent)


# ------------------------------------------------- nature kits (new look)
## Models from the CC0 nature kits in assets/nature (KayKit Forest Nature,
## Kenney Nature Kit), used instead of the cone-and-ball trees when
## LOOK.nature is on. Each is merged into one mesh, sat on y = 0, centred,
## and scaled so its height (trees) or width (bushes, rocks) is 1.
const KIT_ROUND := ["kaykit/Tree_1_A_Color1.gltf", "kaykit/Tree_1_B_Color1.gltf", "kaykit/Tree_1_C_Color1.gltf"]
const KIT_PINES := ["kenney/tree_pineTallA_detailed.glb", "kenney/tree_pineTallB_detailed.glb", "kenney/tree_pineTallC_detailed.glb", "kenney/tree_pineRoundA.glb", "kenney/tree_pineRoundC.glb"]
const KIT_BUSHES := ["kaykit/Bush_1_A_Color1.gltf", "kaykit/Bush_1_C_Color1.gltf", "kaykit/Bush_3_A_Color1.gltf", "kaykit/Bush_3_B_Color1.gltf"]
const KIT_ROCKS := ["kaykit/Rock_1_A_Color1.gltf", "kaykit/Rock_1_E_Color1.gltf", "kaykit/Rock_3_A_Color1.gltf", "kaykit/Rock_3_E_Color1.gltf"]
const KIT_GRASS := ["kaykit/Grass_1_A_Color1.gltf", "kaykit/Grass_2_A_Color1.gltf"]
## Leafless trees (Oct 22, the same KayKit pack): LOOK "bare" = the share of a
## track's round trees drawn bare (Dudleytown).
const KIT_BARE := ["kaykit/Tree_Bare_1_A_Color1.gltf", "kaykit/Tree_Bare_1_B_Color1.gltf", "kaykit/Tree_Bare_2_A_Color1.gltf", "kaykit/Tree_Bare_2_B_Color1.gltf"]
## Kenney's pines come teal and "metal": they get these instead.
const PINE_LEAF := Color(0.16, 0.34, 0.15)
const PINE_BARK := Color(0.36, 0.24, 0.16)
var _kit_cache := {}
## Meshes to draw instead of the kit's rocks (empty: the kit's).
var rock_meshes: Array = []
## Its own random numbers, so turning the new look on doesn't move anything
## else the builder places at random.
var _krng := RandomNumberGenerator.new()

func _kit_mesh(rel: String, by_height := true) -> ArrayMesh:
	var key := rel + str(by_height)
	if _kit_cache.has(key):
		return _kit_cache[key]
	var scene := (load("res://assets/nature/" + rel) as PackedScene).instantiate()
	var parts: Array = []   # [mesh, surface, transform]
	var stack: Array = [[scene, Transform3D.IDENTITY]]
	var box := AABB()
	var first := true
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var n: Node = it[0]
		var xf: Transform3D = it[1]
		if n is Node3D and n != scene:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var m := (n as MeshInstance3D).mesh
			for si in m.get_surface_count():
				parts.append([m, si, xf, (n as MeshInstance3D).get_surface_override_material(si)])
			var b := xf * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		for c in n.get_children():
			stack.append([c, xf])
	var k := 1.0 / maxf(box.size.y if by_height else maxf(box.size.x, box.size.z), 0.001)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k))
	var out := ArrayMesh.new()
	for part in parts:
		var m: Mesh = part[0]
		var si: int = part[1]
		var xf: Transform3D = fit * (part[2] as Transform3D)
		var arrays := m.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = xf * verts[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var nb := xf.basis.inverse().transposed()
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in norms.size():
				norms[i] = (nb * norms[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat: Material = part[3] if part[3] else m.surface_get_material(si)
		out.surface_set_material(out.get_surface_count() - 1, _kit_material(mat))
	_kit_cache[key] = out
	return out

## Matte, takes the per-tree tint (instance colour), and recolours Kenney's
## teal leaves.
func _kit_material(src: Material) -> StandardMaterial3D:
	var m: StandardMaterial3D = (src.duplicate() as StandardMaterial3D) if src is StandardMaterial3D else StandardMaterial3D.new()
	m.metallic = 0.0
	m.roughness = 0.9
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var nm := String(src.resource_name if src else "").to_lower()
	if nm.begins_with("leaf"):
		m.albedo_color = PINE_LEAF
	elif nm.begins_with("wood"):
		m.albedo_color = PINE_BARK
	return m

## Scatter several model variants: instances are split between them.
func _kit_scatter(node_name: String, models: Array, xforms: Array, colors: Array, parent: Node, size_scale := 1.0, by_height := false, shadows := true) -> void:
	# (A track can draw its rocks its own way: rock_meshes, 1 m wide, on y = 0.)
	var own: Array = rock_meshes if models == KIT_ROCKS and not rock_meshes.is_empty() else []
	if not own.is_empty():
		models = own
	var buckets: Array = []
	for i in models.size():
		buckets.append([[], []])
	for i in xforms.size():
		var b: Array = buckets[_krng.randi() % models.size()]
		var t: Transform3D = xforms[i]
		(b[0] as Array).append(Transform3D(t.basis.scaled(Vector3.ONE * size_scale), t.origin))
		(b[1] as Array).append(colors[i] if i < colors.size() else Color(1, 1, 1))
	for i in models.size():
		var b: Array = buckets[i]
		if (b[0] as Array).is_empty():
			continue
		var kmesh: Mesh = (models[i] as ArrayMesh) if models[i] is ArrayMesh else _kit_mesh(models[i], by_height)
		if road_clutter_filter:
			var keep := _clear_of_roads(kmesh, b[0], b[1])
			b = keep
			if (b[0] as Array).is_empty():
				continue
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("%s%d" % [node_name, i], kmesh, b[0], b[1])
		if not shadows:
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mm, parent)

## The same tree spots as the old trees: one model each, as tall as the old
## tree, turned at random; a light tint keeps a forest from looking stamped.
func _kit_trees(trunks: Array, tints: Array, conifer: bool, g: Node) -> void:
	var xf: Array = []
	var col: Array = []
	for i in trunks.size():
		var t: Transform3D = trunks[i]
		var h := t.basis.get_scale().y / 0.6                 # the old trunk was 0.6 x height
		var base := t.origin - Vector3.UP * h * 0.3
		h *= 1.25 if conifer else 1.05
		var w := _krng.randf_range(0.9, 1.15)
		xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, _krng.randf() * TAU), base))
		var v := _krng.randf_range(0.82, 1.08)
		col.append(Color(v, v * _krng.randf_range(0.97, 1.03), v * 0.95))
	var bare: float = float(LOOK.get("bare", 0.0)) if not conifer else 0.0
	if bare > 0.0:
		var bxf: Array = []
		var bcol: Array = []
		var rxf: Array = []
		var rcol: Array = []
		for i in xf.size():
			if _krng.randf() < bare:
				bxf.append(xf[i])
				bcol.append(col[i])
			else:
				rxf.append(xf[i])
				rcol.append(col[i])
		_kit_scatter("BareTrees", KIT_BARE, bxf, bcol, g, 1.0, true)
		xf = rxf
		col = rcol
	_kit_scatter("Pines" if conifer else "Trees", KIT_PINES if conifer else KIT_ROUND, xf, col, g, 1.0, true)

## Bushes, rocks and grass tufts along the roadsides (new look only), on
## ground near road level; DRESS_OK(x, z, ground_y) can veto spots
## (inside buildings, in water).
var DRESS_OK: Callable = func(_x, _z, _gy): return true
func _roadside_dressing() -> void:
	if not LOOK.get("roadside", false) or dense.is_empty():
		return
	var g := _group("Roadside", _root)
	var bush: Array = []
	var rock: Array = []
	var grass: Array = []
	var bc: Array = []
	var step := 2.4
	var d := 0.0
	var i := 0
	while i < dense.size() - 1:
		var s0: Dictionary = dense[i]
		var s1: Dictionary = dense[i + 1]
		i += 1
		if int(s0.gap) == 1 or int(s0.fill) == 0:
			continue
		var p0: Vector3 = s0.p
		var p1: Vector3 = s1.p
		var fwd := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
		if fwd.length() < 0.01:
			continue
		d += fwd.length()
		if d < step:
			continue
		d = 0.0
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP)
		for side in [-1.0, 1.0]:
			for k in 3:
				var off := float(s0.w) * 0.5 + _krng.randf_range(1.8, 10.0)
				var q: Vector3 = p0 + right * side * off + fwd * _krng.randf_range(-1.5, 1.5)
				if _road_clear(q.x, q.z) < 1.8:
					continue
				var gy := _ground_at(q.x, q.z)
				if absf(gy - p0.y) > 2.0 or not DRESS_OK.call(q.x, q.z, gy):
					continue
				var roll := _krng.randf()
				var yaw := Basis(Vector3.UP, _krng.randf() * TAU)
				if roll < 0.38:
					var r := _krng.randf_range(1.6, 3.8)
					bush.append(Transform3D(yaw.scaled(Vector3(r, r * _krng.randf_range(0.8, 1.1), r)), Vector3(q.x, gy - 0.1, q.z)))
					var v := _krng.randf_range(0.8, 1.05)
					bc.append(Color(v, v, v * 0.92))
				elif roll < 0.5:
					var r := _krng.randf_range(0.6, 1.8)
					rock.append(Transform3D(yaw.scaled(Vector3.ONE * r), Vector3(q.x, gy - 0.15 * r, q.z)))
				elif roll < 0.9:
					var r := _krng.randf_range(0.8, 1.4)
					grass.append(Transform3D(yaw.scaled(Vector3.ONE * r), Vector3(q.x, gy - 0.05, q.z)))
	_kit_scatter("Bushes", KIT_BUSHES, bush, bc, g)
	_kit_scatter("Stones", KIT_ROCKS, rock, [], g)
	_kit_scatter("Grass", KIT_GRASS, grass, [], g, 1.0, true, false)
	# LOOK.dress_far: past this distance the dressing fades out (fewer draws).
	if LOOK.has("dress_far"):
		for mm in g.get_children():
			if mm is GeometryInstance3D:
				var far := float(LOOK.dress_far) * (0.5 if String(mm.name).begins_with("Grass") else 1.0)
				(mm as GeometryInstance3D).visibility_range_end = far
				(mm as GeometryInstance3D).visibility_range_end_margin = far * 0.15
				(mm as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# ---------------------------------------------------------------- race
func _race_objects() -> void:
	var race := _group("Race")
	var cps := _group("Checkpoints", race)
	for i in CHECKPOINTS.size():
		var d := _nd(CHECKPOINTS[i])
		var a := Area3D.new()
		a.name = "Checkpoint%d" % i
		a.transform = _xform_on(d, 0.0, 0.6)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(_width_at(d) + 3.0, 14, 4)
		col.shape = box
		col.position = Vector3(0, 5, 0)
		a.add_child(col)
		_own(a, cps)
	var pads := _group("BoostPads", race)
	for i in PADS.size():
		var s: Array = PADS[i]
		var pad := Area3D.new()
		pad.name = "Pad%d" % i
		pad.set_script(load("res://scripts/boost_pad.gd"))
		pad.transform = _xform_on(_nd(s[0], float(s[1])), float(s[2]), 0.0)
		_own(pad, pads)

func _boost_ring(node_name: String, pos: Vector3, facing: Vector3, radius: float, parent: Node) -> void:
	var ring := Area3D.new()
	ring.name = node_name
	ring.set_script(load("res://scripts/boost_ring.gd"))
	ring.transform = Transform3D(Basis.looking_at(facing.normalized(), Vector3.UP), pos)
	ring.set("radius", radius)
	_own(ring, parent)

func _grind_rail(node_name: String, pts: Array, parent: Node, posts := true, min_speed := 22.0) -> Path3D:
	var rail := Path3D.new()
	rail.name = node_name
	rail.set_script(load("res://scripts/grind_rail.gd"))
	rail.curve = _curve(pts)
	rail.set("show_posts", posts)
	rail.set("min_speed", min_speed)
	_own(rail, parent)
	return rail

## Particles that start when the track loads (smoke, spray, steam).
func _emitter(node_name: String, p: CPUParticles3D, pos: Vector3, parent: Node) -> CPUParticles3D:
	p.name = node_name
	p.position = pos
	p.set_script(load("res://scripts/emit_on_ready.gd"))
	_own(p, parent)
	return p

## A rope bridge carrying the main road between two route points (the
## first should have gap 1, fill 0). mode: shake / break / collapse.
func _rope_bridge(node_name: String, a_name: String, b_name: String, mode: String, parent: Node, collapse_lap := 2, sag := 0.6) -> Node3D:
	var d0 := _nd(a_name)
	var d1 := _nd(b_name)
	var pts := PackedVector3Array()
	var n := 16
	for i in n + 1:
		var d := lerpf(d0, d1, float(i) / n)
		var p: Vector3 = _frame(d)[0]
		p.y -= sin(PI * float(i) / n) * sag
		pts.append(p)
	var b := Node3D.new()
	b.name = node_name
	b.set_script(load("res://scripts/rope_bridge.gd"))
	b.set("mode", mode)
	b.set("collapse_lap", collapse_lap)
	b.call("setup", pts, _width_at((d0 + d1) * 0.5))
	_own(b, parent)
	return b

## An invisible box that respawns cars falling into it.
func _catch(node_name: String, center: Vector3, size: Vector3, yaw: float, parent: Node) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/catch_zone.gd"))
	a.set("size", size)
	a.transform = Transform3D(Basis(Vector3.UP, yaw), center)
	_own(a, parent)

## Catch zones running beside a main-road edge, `drop` below the road.
func _edge_catch(node_name: String, d0: float, d1: float, side: float, parent: Node, reach := 10.0, drop := 4.0, depth := 10.0) -> void:
	var g := _group(node_name, parent)
	var d := d0
	var i := 0
	while d < d1:
		var dn := minf(d + 12.0, d1)
		var f := _frame((d + dn) * 0.5)
		var w := _width_at((d + dn) * 0.5)
		var c: Vector3 = f[0] + (f[2] as Vector3) * side * (w * 0.5 + 1.0 + reach * 0.5) + Vector3.DOWN * (drop + depth * 0.5)
		var fwd := Vector3(f[1].x, 0.0, f[1].z).normalized()
		var a := Area3D.new()
		a.name = "Catch%d" % i
		a.set_script(load("res://scripts/catch_zone.gd"))
		a.set("size", Vector3(reach, depth, dn - d + 1.0))
		a.transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), c)
		_own(a, g)
		d = dn
		i += 1

func _rumble(node_name: String, xform: Transform3D, size: Vector3, parent: Node, strength := 1.4) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/rumble_zone.gd"))
	a.set("size", size)
	a.set("strength", strength)
	a.transform = xform
	_own(a, parent)

## Echo and/or hushed music while inside a box.
func _audio_zone(node_name: String, center: Vector3, size: Vector3, kinds: Array, parent: Node) -> void:
	for kind in kinds:
		var z := Area3D.new()
		z.name = node_name + String(kind).capitalize()
		z.set_script(load("res://scripts/audio_zone.gd"))
		z.set("kind", kind)
		z.set("size", size)
		z.position = center
		_own(z, parent)

func _pothole(pos: Vector3, radius: float, wet: bool, parent: Node) -> void:
	var a := Area3D.new()
	a.name = "Pothole"
	a.set_script(load("res://scripts/pothole.gd"))
	a.set("radius", radius)
	a.set("wet", wet)
	a.position = pos
	_own(a, parent)

## Walls of drifting fog along both sides of the main road, `offset` past
## its edges (two rows, the outer one thinner), where `ok.call(x, z)` says
## (empty: everywhere). With a MudField's air_drag they're where flying off
## the road gets you dragged back (Jeremy Swamp Road, Dudleytown).
## (dry: builds nothing, only takes the same random numbers, so a level that
## swaps its curtains for _fog_banks keeps the rest of its layout.)
func _fog_curtains(parent: Node, offset := 6.5, height := 9.0, spacing := 5.0, color := Color(0.62, 0.66, 0.62), ok := Callable(), thickness := 1.0, dry := false) -> void:
	var g := _group("FogCurtains", parent) if not dry else null
	for row in 2:
		var xf: Array = []
		var off := offset + row * 5.5
		var d := 0.0
		while d < road_len:
			var f := _frame(d)
			var fwd := Vector3((f[1] as Vector3).x, 0.0, (f[1] as Vector3).z)
			if fwd.length() > 0.1:
				fwd = fwd.normalized()
				for s: float in [-1.0, 1.0]:
					var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + off)
					if _road_clear(p.x, p.z) < off - 1.0:
						continue   # (another road there)
					if ok.is_valid() and not ok.call(p.x, p.z):
						continue
					p.y = _ground_at(p.x, p.z) if USE_TERRAIN else (f[0] as Vector3).y
					# Facing across the road, a little turned so rows don't line up.
					var b := Basis.looking_at((f[2] as Vector3) * -s, Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.25, 0.25))
					var w := spacing * rng.randf_range(1.5, 2.1)
					xf.append(Transform3D(b.scaled(Vector3(w, height * rng.randf_range(0.8, 1.2), 1.0)), p + Vector3(0, height * 0.5 - 0.3, 0)))
			d += spacing
		if dry:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fog_curtain.gdshader")
		mat.set_shader_parameter("color", color)
		mat.set_shader_parameter("density", (0.55 if row == 0 else 0.4) * thickness)
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		_scatter("Fog%d" % row, q, mat, xf, [], g, false)


## Banks of low fog along the road's edges, as soft round puffs that turn
## to face the camera (Oct 23, Rauel: the curtains "look like translucent
## sheets"; shaders/fog_puff.gdshader). Same places as _fog_curtains (the
## same `ok`), several rows deep, plus a thin wisp now and then over the
## road itself, so you drive through mist.
func _fog_banks(parent: Node, offset := 6.0, height := 6.0, spacing := 4.0, color := Color(0.5, 0.52, 0.52), ok := Callable(), thickness := 1.0) -> void:
	var g := _group("FogBanks", parent)
	var frng := RandomNumberGenerator.new()   # (its own: the level's layout stays as it was)
	frng.seed = 2310
	var rows := [[offset - 2.0, 0.42], [offset + 2.5, 0.5], [offset + 7.5, 0.45], [offset + 13.0, 0.4]]
	for row in rows.size() + 1:
		var xf: Array = []
		var over_road := row == rows.size()
		var step := spacing * (3.5 if over_road else 1.0)
		var d := frng.randf_range(0.0, step)
		while d < road_len:
			var f := _frame(d)
			var sides: Array = [0.0] if over_road else [-1.0, 1.0]
			for s: float in sides:
				var off: float = 0.0 if over_road else float(rows[row][0]) + frng.randf_range(-1.5, 1.5)
				var lat: float = frng.randf_range(-0.35, 0.35) * _width_at(d) if over_road else s * (_width_at(d) * 0.5 + off)
				var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * lat
				if not over_road and _road_clear(p.x, p.z) < off - 2.0:
					continue   # (another road there)
				if ok.is_valid() and not ok.call(p.x, p.z):
					continue
				if not over_road:
					p.y = _ground_at(p.x, p.z) if USE_TERRAIN else (f[0] as Vector3).y
				var h := height * frng.randf_range(0.7, 1.25) * (0.6 if over_road else 1.0)
				var w := h * frng.randf_range(1.6, 2.4)
				xf.append(Transform3D(Basis.from_scale(Vector3(w, h, 1.0)), p + Vector3(0, h * 0.28, 0)))
			d += step * frng.randf_range(0.75, 1.25)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fog_puff.gdshader")
		mat.set_shader_parameter("color", color)
		mat.set_shader_parameter("density", (0.16 if over_road else float(rows[row][1])) * thickness)
		mat.set_shader_parameter("near_fade", 9.0 if over_road else 7.0)
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var filt := road_clutter_filter
		road_clutter_filter = false   # (fog isn't clutter: nothing to hit)
		_scatter("Puffs%d" % row, q, mat, xf, [], g, false)
		road_clutter_filter = filt
	# (They turn to the camera: room for that in the culling box.)
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).extra_cull_margin = 14.0


## A simple house: walls, a pitched roof (prism), a chimney and a door.
func _house(pos: Vector3, yaw: float, size: Vector3, wall: Color, roof: Color, parent: Node, i: int) -> void:
	var g := Node3D.new()
	g.name = "House%d" % i
	g.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	g.add_child(body)
	g.add_child(_mi("Walls", _box(size), _mat(wall), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0))))
	var pr := PrismMesh.new()
	pr.size = Vector3(size.x + 1.0, size.y * 0.6, size.z + 1.0)
	g.add_child(_mi("Roof", pr, _mat(roof), Transform3D(Basis.IDENTITY, Vector3(0, size.y + size.y * 0.3, 0))))
	g.add_child(_mi("Chimney", _box(Vector3(1.2, 3.0, 1.2)), _mat(Color(0.55, 0.3, 0.25)), Transform3D(Basis.IDENTITY, Vector3(size.x * 0.3, size.y + 1.8, 0))))
	g.add_child(_mi("Door", _box(Vector3(1.6, 2.6, 0.2)), _mat(Color(0.3, 0.15, 0.1)), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, size.z * 0.5 + 0.05))))
	for wx in [-size.x * 0.3, size.x * 0.3]:
		for wy in [size.y * 0.35, size.y * 0.75]:
			g.add_child(_mi("Win", _box(Vector3(1.4, 1.4, 0.15)), _mat(Color(0.75, 0.85, 0.95), 0.2, 0.3), Transform3D(Basis.IDENTITY, Vector3(wx, wy, size.z * 0.5 + 0.05))))
	_own(g, parent)

func _car_camera_hud() -> void:
	var start := _xform_on(_nd(START_POINT, -12.0), 0.0, 0.5)
	var car := _instance("res://scenes/car.tscn", _root, "Car") as Node3D
	car.transform = start
	car.set("kill_height", KILL_HEIGHT)
	var ghost := Node3D.new()
	ghost.name = "Ghost"
	ghost.set_script(load("res://scripts/ghost_car.gd"))
	_own(ghost, _root)
	var cam := Camera3D.new()
	cam.name = "ChaseCamera"
	cam.set_script(load("res://scripts/chase_camera.gd"))
	cam.set("target", car)
	cam.far = 2500.0
	_own(cam, _root)
	var hud := _instance("res://scenes/hud.tscn", _root, "HUD")
	hud.set("car", car)
	hud.set("show_controls", false)
	var race_hud := CanvasLayer.new()
	race_hud.name = "RaceHUD"
	race_hud.set_script(load("res://scripts/race_hud.gd"))
	_own(race_hud, _root)
	var amb := Node3D.new()
	amb.name = "Ambience"
	amb.set_script(load("res://scripts/track_ambience.gd"))
	amb.set("wind_db", WIND_DB)
	_own(amb, _root)
	for spot in AMBIENCE_SPOTS:
		var m := Marker3D.new()
		m.name = spot[0]
		m.position = spot[1] + Vector3(0, 3, 0)
		_own(m, amb)
	var rm := Node.new()
	rm.name = "RaceManager"
	rm.set_script(load("res://scripts/race_manager.gd"))
	rm.set("car", car)
	rm.set("checkpoints_root", _root.get_node("Race/Checkpoints"))
	rm.set("main_route", main_path)
	rm.set("hud", race_hud)
	rm.set("ghost", ghost)
	rm.set("ambience", amb)
	rm.set("track_id", TRACK_ID)
	rm.set("track_name", TRACK_NAME)
	rm.set("music_track", MUSIC)
	rm.set("laps", LAPS)
	rm.set("item_rows", ITEM_ROWS)
	rm.set("snake_fields", [])
	rm.set("giant_snake_lap", 0)
	for k in RACE_EXTRA:
		rm.set(k, RACE_EXTRA[k])
	_own(rm, _root)


# ---------------------------------------------------------------- buildings
# (Shared by the part-2 tracks: hulls with doorways cut where the road
# passes, corridor walls that don't fold into the road, ambient loops.)

## Distance from (x, z) to the edge of the nearest main-road sample at a
## similar height (so roads above or below don't count).
func _clear3(p: Vector3) -> float:
	var best := 9999.0
	for s in dense:
		var q: Vector3 = s.p
		if s.gap == 1 or absf(q.y - p.y) > 5.0:
			continue
		best = minf(best, Vector2(q.x - p.x, q.z - p.z).length() - float(s.w) * 0.5)
	return best


## Corridor walls along the road that skip pieces folding into the road
## on tight inner bends.
func _corridor(node_name: String, d0: float, d1: float, height: float, mat: Material, parent: Node, out := 0.5) -> void:
	for side: float in [-1.0, 1.0]:
		var pts := _edge_points(d0, d1, side, out + 0.5)
		var g := _group(node_name + ("L" if side < 0 else "R"), parent)
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var mid := (a + b) * 0.5
			if _clear3(a) < 0.45 or _clear3(b) < 0.45 or _clear3(mid) < 0.45:
				continue
			var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
			var len := flat.length() + 0.4
			if len < 0.5:
				continue
			var low := minf(a.y, b.y) - 1.0
			var tp := maxf(a.y, b.y) + height
			_solid_box("W%d" % i, Vector3(1.0, tp - low, len), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3(mid.x, (low + tp) * 0.5, mid.z)), mat, g)


## A drone's hull: a box of solid panels with openings wherever the main
## road passes through a side, plus any openings given for the top.
func _hull(node_name: String, spec: Array, mat: Material, parent: Node, top_holes: Array = [], clearance := 7.0, bottom := true) -> Node3D:
	var g := _group(node_name, parent)
	var c: Vector3 = spec[0]
	var s: Vector3 = spec[1]
	var x0 := c.x - s.x * 0.5
	var x1 := c.x + s.x * 0.5
	var z0 := c.z - s.z * 0.5
	var z1 := c.z + s.z * 0.5
	var y0 := c.y - s.y * 0.5
	var y1 := c.y + s.y * 0.5
	var holes := {"w": [], "e": [], "n": [], "s": []}
	for i in dense.size() - 1:
		if dense[i].gap == 1:
			continue
		var a: Vector3 = dense[i].p
		var b: Vector3 = dense[i + 1].p
		var w := float(dense[i].w)
		var dir := (b - a)
		dir.y = 0.0
		dir = dir.normalized()
		for face in ["w", "e", "n", "s"]:
			var along_x: bool = face == "w" or face == "e"
			var plane: float = {"w": x0, "e": x1, "n": z0, "s": z1}[face]
			var ka: float = a.x if along_x else a.z
			var kb: float = b.x if along_x else b.z
			if (ka - plane) * (kb - plane) > 0.0 or absf(kb - ka) < 0.0001:
				continue
			var t := (plane - ka) / (kb - ka)
			var p := a.lerp(b, t)
			var u: float = p.z if along_x else p.x
			var lo: float = z0 if along_x else x0
			var hi: float = z1 if along_x else x1
			var hw := (w * 0.5 + 0.3) / maxf(absf(dir.x if along_x else dir.z), 0.35)
			# (A road clipping a corner crosses just past the face's end but
			# its width still runs through the face.)
			if u < lo - hw or u > hi + hw or p.y < y0 - 1.0 or p.y > y1 + 1.0:
				continue
			holes[face].append(Rect2(u - hw, p.y - 1.5, hw * 2.0, clearance + 1.5))
	# Sides.
	for face in ["w", "e", "n", "s"]:
		var along_x: bool = face == "w" or face == "e"
		var lo: float = z0 if along_x else x0
		var hi: float = z1 if along_x else x1
		var plane: float = {"w": x0, "e": x1, "n": z0, "s": z1}[face]
		_face(g, face, along_x, plane, lo, hi, y0, y1, holes[face], mat)
	# Bottom and top.
	if bottom:
		_solid_box("Bottom", Vector3(s.x, 1.0, s.z), Transform3D(Basis.IDENTITY, Vector3(c.x, y0 + 0.5, c.z)), mat, g)
	var us := [x0, x1]
	var vs := [z0, z1]
	for h: Rect2 in top_holes:
		us.append_array([h.position.x, h.end.x])
		vs.append_array([h.position.y, h.end.y])
	us.sort()
	vs.sort()
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var cu := (float(us[i]) + float(us[i + 1])) * 0.5
			var cv := (float(vs[j]) + float(vs[j + 1])) * 0.5
			var inside := false
			for h: Rect2 in top_holes:
				if h.has_point(Vector2(cu, cv)):
					inside = true
			var du := float(us[i + 1]) - float(us[i])
			var dv := float(vs[j + 1]) - float(vs[j])
			if inside or du < 0.05 or dv < 0.05:
				continue
			_solid_box("Top", Vector3(du, 1.0, dv), Transform3D(Basis.IDENTITY, Vector3(cu, y1 - 0.5, cv)), mat, g, "metal")
	return g


func _face(g: Node, face: String, along_x: bool, plane: float, lo: float, hi: float, y0: float, y1: float, holes: Array, mat: Material) -> void:
	var us := [lo, hi]
	var vs := [y0, y1]
	for h: Rect2 in holes:
		us.append_array([clampf(h.position.x, lo, hi), clampf(h.end.x, lo, hi)])
		vs.append_array([clampf(h.position.y, y0, y1), clampf(h.end.y, y0, y1)])
	us.sort()
	vs.sort()
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var du := float(us[i + 1]) - float(us[i])
			var dv := float(vs[j + 1]) - float(vs[j])
			if du < 0.05 or dv < 0.05:
				continue
			var cu := (float(us[i]) + float(us[i + 1])) * 0.5
			var cv := (float(vs[j]) + float(vs[j + 1])) * 0.5
			var inside := false
			for h: Rect2 in holes:
				if h.has_point(Vector2(cu, cv)):
					inside = true
			if inside:
				continue
			var size := Vector3(1.0, dv, du) if along_x else Vector3(du, dv, 1.0)
			var pos := Vector3(plane, cv, cu) if along_x else Vector3(cu, cv, plane)
			_solid_box("Side" + face, size, Transform3D(Basis.IDENTITY, pos), mat, g)



## A looping ambient sound at a spot.
func _sfx_loop(node_name: String, file: String, pos: Vector3, db: float, unit: float, parent: Node) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.stream = load(file)
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = unit * 6.0
	p.autoplay = true
	p.position = pos
	_own(p, parent)
	return p


# ---------------------------------------------------------------- checks
func _report() -> void:
	print("%s: road %.0f units" % [TRACK_NAME, road_len])
	var worst := 999.0
	var where := ""
	for i in range(0, dense.size(), 2):
		if dense[i].gap == 1:
			continue
		for j in range(i + 2, dense.size(), 2):
			if dense[j].gap == 1:
				continue
			var gap_along := absf(float(dense[j].d) - float(dense[i].d))
			if gap_along < 70.0 or len_poly - gap_along < 70.0:
				continue
			var a: Vector3 = dense[i].p
			var b: Vector3 = dense[j].p
			if absf(a.y - b.y) > 5.0:
				continue
			var clear := Vector2(a.x - b.x, a.z - b.z).length() - (float(dense[i].w) + float(dense[j].w)) * 0.5
			if clear < worst:
				worst = clear
				where = "%.0f / %.0f along (%s / %s)" % [dense[i].d, dense[j].d, a.round(), b.round()]
	print("closest edges of different stretches (same height): %.1f, at %s" % [worst, where])
	var names := named.keys()
	names.sort_custom(func(x, y): return named[x] < named[y])
	for nm in names:
		print("  %-14s at %6.0f along, y %.1f" % [nm, _nd(nm), _frame(_nd(nm))[0].y])


# ---------------------------------------------------------- road clutter
## Scenery batches drop the copies that would stand in a car's way on a
## road (in the band 0.35–0.9 m over the surface, inside 92% of the width)
## unless they overlap something solid (then they're the look of an
## obstacle and stay). Rauel, Oct 10: cars drove through nets, posts and
## props that hung over the road. `tools/tests/road_clutter_check.gd`
## finds the ones left.
var _lane_buckets := {}
var _solid_aabbs: Array = []
var _solids_ready := false
var road_clutter_dropped := 0
var road_clutter_nudged := 0
## DBG_CLUTTER="x,y,z": print what the road filter does with parts near there.
var _dbg_clutter: Vector3 = str_to_var("Vector3(%s)" % OS.get_environment("DBG_CLUTTER")) if OS.get_environment("DBG_CLUTTER") != "" else Vector3.INF
## Off for a builder whose scatters belong on its roads.
var road_clutter_filter := true


func _lane_samples() -> void:
	_lane_buckets.clear()
	var lists: Array = [dense]
	for r in side_roads:
		lists.append(r.dense)
	for list: Array in lists:
		for k in list.size() - 1:
			var a: Dictionary = list[k]
			var b: Dictionary = list[k + 1]
			var pa: Vector3 = a.p
			var pb: Vector3 = b.p
			var fwd := pb - pa
			if fwd.length() < 0.01:
				continue
			fwd = fwd.normalized()
			var right := fwd.cross(Vector3.UP).normalized()
			if right.length() < 0.5:
				continue
			var up := right.cross(fwd).normalized()
			var e := {"a": pa, "b": pb, "w": float(a.w), "r": right, "u": up}
			var key := Vector2i(floori(pa.x / BUCKET), floori(pa.z / BUCKET))
			if not _lane_buckets.has(key):
				_lane_buckets[key] = []
			_lane_buckets[key].append(e)


func _gather_solids() -> void:
	_solid_aabbs.clear()
	var stack: Array[Node] = [_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is CollisionShape3D and (n as CollisionShape3D).shape:
			var sh: Shape3D = (n as CollisionShape3D).shape
			if sh is ConcavePolygonShape3D or sh is HeightMapShape3D or sh is WorldBoundaryShape3D:
				continue
			var parent := n.get_parent()
			if parent is Area3D:
				continue
			var mesh := sh.get_debug_mesh()
			if mesh == null:
				continue
			var xf := _global_xf(n as Node3D)
			_solid_aabbs.append([xf.affine_inverse(), mesh.get_aabb().grow(0.2)])
	_solids_ready = true


## (Build-time scenes aren't in the tree, so global_transform isn't valid.)
func _global_xf(n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Where a car would drive through the part: {p (world point), e (the road
## segment)}, or null. Exact box overlap between the part and the car band
## over each road segment (0.3–1.0 m up, the road's full width).
func _blocks_road(xf: Transform3D, lab: AABB) -> Variant:
	var wb := xf * lab
	var pc := xf * lab.get_center()
	var pax: Array = [xf.basis.x, xf.basis.y, xf.basis.z]
	var pext := Vector3()
	for k in 3:
		var l := (pax[k] as Vector3).length()
		pext[k] = lab.size[k] * 0.5 * l
		pax[k] = (pax[k] as Vector3) / maxf(l, 1e-6)
	for bx in range(floori((wb.position.x - 16.0) / BUCKET), floori((wb.end.x + 16.0) / BUCKET) + 1):
		for bz in range(floori((wb.position.z - 16.0) / BUCKET), floori((wb.end.z + 16.0) / BUCKET) + 1):
			var key := Vector2i(bx, bz)
			if not _lane_buckets.has(key):
				continue
			for e: Dictionary in _lane_buckets[key]:
				var pa: Vector3 = e.a
				var pb: Vector3 = e.b
				if wb.end.y < minf(pa.y, pb.y) + 0.2 or wb.position.y > maxf(pa.y, pb.y) + 1.4:
					continue
				var u: Vector3 = e.u
				var r: Vector3 = e.r
				var f := pb - pa
				var half_len := f.length() * 0.5
				f = f / maxf(half_len * 2.0, 1e-6)
				var bc := (pa + pb) * 0.5 + u * 0.65
				var bax: Array = [r, u, f]
				var bext := Vector3(float(e.w) * 0.5, 0.35, half_len + 0.05)
				if (bc - pc).length() > bext.length() + pext.length():
					continue
				if _obb_overlap(pc, pax, pext, bc, bax, bext):
					# The part's middle pulled into the band: where it's met.
					var d := pc - bc
					var q := bc
					for k in 3:
						q += (bax[k] as Vector3) * clampf(d.dot(bax[k]), -bext[k], bext[k])
					if _on_solid(q):
						continue   # (something solid there: it's the look of an obstacle)
					return {"p": q, "e": e}
	return null


static func _obb_overlap(c1: Vector3, a1: Array, e1: Vector3, c2: Vector3, a2: Array, e2: Vector3) -> bool:
	var axes: Array = []
	for i in 3:
		axes.append(a1[i])
		axes.append(a2[i])
	for i in 3:
		for j in 3:
			var cr := (a1[i] as Vector3).cross(a2[j])
			if cr.length_squared() > 1e-8:
				axes.append(cr.normalized())
	var t := c2 - c1
	for ax: Vector3 in axes:
		var r1 := 0.0
		var r2 := 0.0
		for k in 3:
			r1 += e1[k] * absf((a1[k] as Vector3).dot(ax))
			r2 += e2[k] * absf((a2[k] as Vector3).dot(ax))
		if absf(t.dot(ax)) > r1 + r2:
			return false
	return true


func _nudge_off_road(xf: Transform3D, lab: AABB, hit: Dictionary) -> Variant:
	var wb := xf * lab
	var e: Dictionary = hit.e
	var r: Vector3 = e.r
	var c := wb.get_center()
	var side := signf((c - (e.a as Vector3)).dot(r))
	if side == 0.0:
		side = 1.0
	var out := Vector3(r.x, 0, r.z).normalized() * side
	var reach := clampf(maxf(wb.size.x, wb.size.z) * 0.5, 1.5, 14.0)
	var step := 0.5
	while step <= reach:
		var t := Transform3D(xf.basis, xf.origin + out * step)
		if _blocks_road(t, lab) == null:
			return t
		step += 0.5
	return null


## Something solid right where a car would drive through the part.
func _on_solid(p: Vector3) -> bool:
	for sv: Array in _solid_aabbs:
		if (sv[1] as AABB).has_point((sv[0] as Transform3D) * p):
			return true
	return false


## The copies of a batch clear of the roads (see above): [xforms, colors].
func _clear_of_roads(mesh: Mesh, xforms: Array, colors: Array = []) -> Array:
	if dense.is_empty() or mesh == null:
		return [xforms, colors]
	if _lane_buckets.is_empty():
		_lane_samples()
	_gather_solids()   # (each time: solids get added as the build goes)
	var lab := mesh.get_aabb()
	var with_col := colors.size() == xforms.size() and not colors.is_empty()
	var out: Array = []
	var out_c: Array = []
	for k in xforms.size():
		var xf: Transform3D = xforms[k]
		var hit: Variant = _blocks_road(xf, lab)
		if _dbg_clutter != Vector3.INF and (xf * lab).get_center().distance_to(_dbg_clutter) < 6.0:
			print("DBG clutter part ", (xf * lab).get_center(), " size ", (xf * lab).size, " hit ", hit.p if hit != null else null)
		if hit != null:
			# Nudge it off the road (square to it), as far as about half its
			# own size; if that doesn't clear it, drop it.
			var moved: Variant = _nudge_off_road(xf, lab, hit)
			if moved == null:
				road_clutter_dropped += 1
				continue
			xf = moved
			road_clutter_nudged += 1
		out.append(xf)
		if with_col:
			out_c.append(colors[k])
	return [out, out_c if with_col else colors]


## (Nov 26, Rauel) The lettering that's a sign becomes the painted sign
## (scripts/sign_art.gd); Cheshire Cliffs' CHESHIRE under its painted start
## sign is dropped (redundant).
func _painted_signs() -> void:
	var drop := ["CHESHIRE"] if str(OUT).ends_with("cheshire_cliffs.tscn") else []
	print("painted signs: %d" % SignArt.swap_all(_root, drop))
	SignBoards.fit(_root)   # (Nov 26: each sign fills its board)
	SignOverrides.apply(_root, str(OUT))   # (Nov 27: single-sign fixes from Rauel's playtest)
