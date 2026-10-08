extends SceneTree
## The heaviest meshes in a track (triangles x instances). Env: TRACK.
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)

func _tris(m: Mesh) -> int:
	var t := 0
	if m == null:
		return 0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var idx = a[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null and idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t

func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var rows := []
	var total := 0
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var t := 0
		var shadow := (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n is MeshInstance3D:
			t = _tris((n as MeshInstance3D).mesh)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			t = _tris(mm.mesh) * mm.instance_count
		total += t
		rows.append([t, str(main.get_path_to(n)), shadow])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("TOTAL tris ", total, " in ", rows.size(), " geometry nodes")
	for i in mini(25, rows.size()):
		print("  %8d  %s  shadow=%s" % rows[i])
	quit()
	return true
