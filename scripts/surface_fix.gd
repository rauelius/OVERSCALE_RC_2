extends Node
## (Nov 9, Rauel: flashing polygons) Where two surfaces of a level lie on the
## same plane with different looks, the renderer can't tell which is in
## front and they flash. assets/surface_fixes.json (made by
## tools/tests/surface_report.gd with FIX=1 and tools/surface_fixes.py) moves
## one of the two out 2 cm. Applied when a level's scene is added, only to
## meshes still where they were when it was made (a rebuilt level is left
## alone until the fixes are made again). Looks only: collision is untouched.
const PATH := "res://assets/surface_fixes.json"
var _fixes := {}


func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			_fixes = d
	if not _fixes.is_empty():
		get_tree().node_added.connect(_added)


func _added(n: Node) -> void:
	var sp := n.scene_file_path
	if sp != "" and _fixes.has(sp):
		_apply.call_deferred(n, sp)


static func _tf(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8])), Vector3(a[9], a[10], a[11]))


func _apply(root: Node, sp: String) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var done := 0
	var fx: Dictionary = _fixes[sp]
	for path: String in fx:
		var mi := root.get_node_or_null(path) as MeshInstance3D
		if mi == null:
			continue
		var t0 := _tf(fx[path][0])
		var t := mi.transform
		if not (t.origin.is_equal_approx(t0.origin) or t.origin.distance_to(t0.origin) < 0.001) or not (t.basis.x - t0.basis.x).length() < 0.001 or not (t.basis.y - t0.basis.y).length() < 0.001 or not (t.basis.z - t0.basis.z).length() < 0.001:
			continue
		mi.transform = _tf(fx[path][1])
		done += 1
	if OS.is_debug_build() and OS.has_feature("editor"):
		print("SurfaceFix: %s, %d of %d surfaces moved" % [sp.get_file(), done, fx.size()])
