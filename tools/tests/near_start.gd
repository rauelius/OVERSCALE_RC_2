extends SceneTree
## Lists what stands near the start line (within 30 m, up to 25 m up):
## for finding old gantries in front of the logo sign. Env TRACK.
var main: Node3D
var f := 0
func _initialize() -> void:
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var cp := main.find_child("Checkpoint0", true, false) as Node3D
	var o := cp.global_position
	var seen := {}
	for n in main.find_children("*", "Node3D", true, false):
		if not (n is MeshInstance3D or n is StaticBody3D or n is Label3D) or not (n as Node3D).is_visible_in_tree():
			continue
		var p := (n as Node3D).global_position
		var flat := Vector2(p.x - o.x, p.z - o.z).length()
		if flat < 30.0 and p.y - o.y > 2.0 and p.y - o.y < 25.0:
			var key := "%s/%s" % [n.get_parent().name, n.name]
			if not seen.has(key):
				seen[key] = true
				print("  %s  (%.0f m, +%.0f up) %s" % [key, flat, p.y - o.y, (n as Label3D).text if n is Label3D else ""])
	return true
