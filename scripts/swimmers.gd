class_name Swimmers
extends Node3D
## Fish, sharks, belugas, sea lions: each child swims its own loop round
## this node's centre - an ellipse with a gentle rise and fall - facing
## the way it's going, with a little tail wag. Purely scenery (never in
## the way). Per child, set metadata (all optional):
##   rx, rz  ellipse radii       speed  radians per second
##   y, bob  height and its swing   phase  start angle
##   cx, cz  offset of its loop centre

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	for c in get_children():
		var n := c as Node3D
		if n == null:
			continue
		var rx := float(n.get_meta("rx", 6.0))
		var rz := float(n.get_meta("rz", 6.0))
		var sp := float(n.get_meta("speed", 0.3))
		var ph := float(n.get_meta("phase", 0.0))
		var a := ph + _t * sp
		var y := float(n.get_meta("y", 0.0)) + sin(a * 2.3 + ph) * float(n.get_meta("bob", 0.4))
		var cx := float(n.get_meta("cx", 0.0))
		var cz := float(n.get_meta("cz", 0.0))
		var p := Vector3(cx + cos(a) * rx, y, cz + sin(a) * rz)
		var ahead := Vector3(cx + cos(a + 0.05 * signf(sp)) * rx, y, cz + sin(a + 0.05 * signf(sp)) * rz)
		n.position = p
		if ahead.distance_to(p) > 0.001:
			n.look_at(to_global(ahead), Vector3.UP)
			n.rotate_object_local(Vector3.UP, sin(_t * 6.0 + ph) * 0.12)
