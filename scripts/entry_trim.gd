class_name EntryTrim
extends RefCounted
## (Nov 19, Rauel) The "Entry Phone" setting's level trims: decoration that
## cars can't reach stops drawing. Only drawing: every collision stays, so
## the tracks drive exactly the same.
##   - Inda-Zone's plants (the green pieces of the baked dressing) away from
##     the road; a few by the road stay.
##   - Jesters Courtyard's arcade cabinets: they all line the track, so each
##     keeps its main body and drops its extras (marquee, screens, seats,
##     wheels, claw glass, plushies). Wolf Forest's slot machines away from
##     the road.
##   - Parked cars (the solid ones; the scattered ones go in ScatterMesh),
##     background people and crowds, everywhere.
## Settings calls check() for every mesh as it comes in (and again when the
## setting changes); hidden meshes carry the "pr_entry" meta.

## Out of reach: further than this from the edge of the road (m).
const REACH := 6.0
## The plants that stay: within this of the road's middle... (m)
const PLANT_KEEP := 10.0
## Per level root: road sample points and half-widths, made once.
static var _roads := {}


static func check(g: Node, on: bool) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	var gi := g as GeometryInstance3D
	if not on:
		if gi.has_meta("pr_entry"):
			gi.visible = bool(gi.get_meta("pr_entry"))
			gi.remove_meta("pr_entry")
		return
	if gi.has_meta("pr_entry") or not _cut(gi):
		return
	gi.set_meta("pr_entry", gi.visible)
	gi.visible = false


## Should this mesh stop drawing on Entry Phone?
static func _cut(g: GeometryInstance3D) -> bool:
	var up := g.get_parent()
	var below: Node = g
	while up != null and not (up is Window):
		var nm := str(up.name)
		# People and crowds; parked cars (their meshes, not the bodies).
		if _is_person(nm) or nm.begins_with("Parked"):
			return true
		if nm == "MergedDressing":
			return _green(g) and _far(g, g.global_transform * g.get_aabb().get_center(), PLANT_KEEP, true)
		if nm == "Cabinets":
			# (Rauel, Nov 19) Every Jesters cabinet lines the track: each
			# keeps its main body (the solid one), the extras go.
			return not below is StaticBody3D
		if nm == "CasinoFloor" and str(below.name).begins_with("Slot"):
			return _far(g, (below as Node3D).global_position, REACH, false)
		below = up
		up = up.get_parent()
	return _is_person(str(g.name))


static func _is_person(nm: String) -> bool:
	var base := nm.rstrip("0123456789")
	var numbered := base.length() < nm.length()
	return base == "Person" or base == "Crowd" or (base == "Fan" and numbered)


## A plant: a green look (Inda-Zone's leaves).
static func _green(g: GeometryInstance3D) -> bool:
	var mi := g as MeshInstance3D
	if mi == null or mi.mesh == null:
		return false
	var m: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
	if not m is StandardMaterial3D:
		return false
	var c := (m as StandardMaterial3D).albedo_color
	return c.h > 0.18 and c.h < 0.45 and c.s > 0.3


## Further than `margin` from the road (from its edge, or with `middle` from
## its centre line). No road found: not far (keep it).
static func _far(g: Node, p: Vector3, margin: float, middle: bool) -> bool:
	var road := _road(g)
	if road.is_empty():
		return false
	var pts: PackedVector3Array = road[0]
	var halves: PackedFloat32Array = road[1]
	for i in pts.size():
		var reach := margin + (0.0 if middle else halves[i])
		var d := pts[i] - p
		if absf(d.y) < reach + 8.0 and Vector2(d.x, d.z).length() < reach:
			return false
	return true


## The level's roads (RoadPath), sampled every 3 m.
static func _road(g: Node) -> Array:
	var root := g
	while root.get_parent() and not (root.get_parent() is Window):
		root = root.get_parent()
	var key := root.get_instance_id()
	if _roads.has(key):
		return _roads[key]
	var pts := PackedVector3Array()
	var halves := PackedFloat32Array()
	for r in root.find_children("*", "Path3D", true, false):
		var path := r as Path3D
		if not path is RoadPath or path.curve == null:
			continue
		var length := path.curve.get_baked_length()
		var d := 0.0
		while d <= length:
			pts.append(path.global_transform * path.curve.sample_baked(d))
			halves.append(float(path.get("width")) * 0.5)
			d += 3.0
	var out: Array = [] if pts.is_empty() else [pts, halves]
	_roads[key] = out
	if _roads.size() > 8:
		_roads.erase(_roads.keys()[0])
	return out
