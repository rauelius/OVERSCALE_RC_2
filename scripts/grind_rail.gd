@tool
class_name GrindRail
extends Path3D
## A rail the car can grind on.
##
## To add your own: add a GrindRail node to the scene, select it, and use
## the curve tools at the top of the 3D view to click points. The metal tube
## and the support posts update automatically as you edit the curve.

## Thickness of the rail tube.
@export var radius := 0.18:
	set(value):
		radius = value
		_rebuild()
## Rail color.
@export var color := Color(0.8, 0.82, 0.88):
	set(value):
		color = value
		_rebuild()
## Grinding on this rail never goes slower than this. 0 = use the car's own
## minimum. Raise it to make a rail a fast "cable" shortcut.
@export var min_speed := 0.0
## Draw support posts down to the ground (y = 0).
@export var show_posts := true:
	set(value):
		show_posts = value
		_rebuild()
## Distance between support posts.
@export var post_spacing := 6.0:
	set(value):
		post_spacing = maxf(value, 1.0)
		_rebuild()


func _ready() -> void:
	add_to_group("grind_rails")
	if not curve_changed.is_connected(_rebuild):
		curve_changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	# Throw away the old generated pieces. They're never saved to the scene.
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	if curve == null or curve.point_count < 2:
		return

	var metal := StandardMaterial3D.new()
	metal.albedo_color = color
	metal.metallic = 0.8
	metal.roughness = 0.3

	var tube := CSGPolygon3D.new()
	tube.set_meta("generated", true)
	var circle := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		circle.append(Vector2(cos(a), sin(a)) * radius)
	tube.polygon = circle
	tube.mode = CSGPolygon3D.MODE_PATH
	tube.path_interval_type = CSGPolygon3D.PATH_INTERVAL_DISTANCE
	tube.path_interval = 0.5
	tube.path_rotation = CSGPolygon3D.PATH_ROTATION_PATH_FOLLOW
	tube.path_local = true
	tube.smooth_faces = true
	tube.material = metal
	add_child(tube)
	tube.path_node = tube.get_path_to(self)

	if not show_posts:
		return
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = color.darkened(0.4)
	post_mat.metallic = 0.6
	post_mat.roughness = 0.4
	var length := curve.get_baked_length()
	var d := post_spacing * 0.5
	while d < length:
		var top := to_global(curve.sample_baked(d, true))
		if top.y > 0.4:
			var mesh := CylinderMesh.new()
			mesh.top_radius = radius * 0.6
			mesh.bottom_radius = radius * 0.6
			mesh.height = top.y
			var post := MeshInstance3D.new()
			post.set_meta("generated", true)
			post.mesh = mesh
			post.material_override = post_mat
			post.top_level = true
			add_child(post)
			post.global_transform = Transform3D(Basis.IDENTITY, Vector3(top.x, top.y * 0.5, top.z))
		d += post_spacing
