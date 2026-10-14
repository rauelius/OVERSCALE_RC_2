class_name OWWater
extends Node3D
## The test map's water (open-world job 1): the sea (Long Island Sound) as
## a big sheet at sea level that follows the car, and every lake, pond and
## river area from the Census water outlines as flat surfaces at the lowest
## ground round their shore. All lakes share one mesh. Rough: a long river
## sits at one height, so its upstream end can go under the ground.

var map: OWMap
var _sea: MeshInstance3D
var _focus := Vector2.ZERO
var lake_count := 0


func setup(m: OWMap) -> void:
	map = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.33, 0.5)
	mat.roughness = 0.12
	mat.metallic = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sea = MeshInstance3D.new()
	_sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1) * (12000.0 if map.scale_name == "full" else 4000.0)
	pm.material = mat
	_sea.mesh = pm
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea)
	var verts := PackedVector3Array()
	var lift := 0.12
	for w in map.water:
		var ring := PackedVector2Array()
		for q in w.ring:
			ring.append((q as Vector2) * map.h)
		if ring.size() < 3:
			continue
		var tris := Geometry2D.triangulate_polygon(ring)
		if tris.is_empty():
			continue
		var y := INF
		for q in ring:
			y = minf(y, map.height_at(q.x, q.y))
		y = maxf(y, 0.0) + lift
		for i in tris:
			verts.append(Vector3(ring[i].x, y, ring[i].y))
		lake_count += 1
	if not verts.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		var nrm := PackedVector3Array()
		nrm.resize(verts.size())
		nrm.fill(Vector3.UP)
		arr[Mesh.ARRAY_NORMAL] = nrm
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "Lakes"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Underground (the loading tunnel goes below sea level), the water would
## cut through the tunnel: it hides until the car's back up.
func set_underground(on: bool) -> void:
	visible = not on


func set_focus(p: Vector2) -> void:
	_focus = p
	# The sea sheet follows the car (snapped, so it doesn't shimmer).
	_sea.position = Vector3(snappedf(p.x, 64.0), 0.0, snappedf(p.y, 64.0))
