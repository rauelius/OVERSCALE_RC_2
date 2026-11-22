class_name BattleRadar
extends Control
## Battlesville's radar (Rauel's HUD sketch): you're the green arrow in the
## middle, pointing the way you face (the radar turns with you); enemies are
## red dots, team-mates blue; anyone out of range sits on the rim.

@export var reach := 110.0
var me: RCCar


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	draw_circle(c, r, Color(0.05, 0.06, 0.08, 0.62))
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
	# (Nov 20, Rauel) A thin orange border, the HUD's frame colour.
	draw_arc(c, r - 1.0, 0.0, TAU, 64, Color(1.0, 0.5, 0.1, 0.9), 3.0, true)
	draw_arc(c, r * 0.5, 0.0, TAU, 32, Color(1, 1, 1, 0.12), 1.0, true)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(1, 1, 1, 0.08), 1.0)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(1, 1, 1, 0.08), 1.0)
	if me == null or not is_instance_valid(me):
		return
	var fwd := -me.global_basis.z
	var yaw := atan2(fwd.x, fwd.z)
	for n in get_tree().get_nodes_in_group("battle_cars"):
		var o := n as RCCar
		if o == null or o == me or not BattleFX.is_alive(o):
			continue
		var d := o.global_position - me.global_position
		# Turned so straight ahead is up the radar.
		var v := Vector2(d.x, d.z).rotated(yaw)
		var p := Vector2(-v.x, -v.y) / reach * r
		var rim := p.length() > r - 7.0
		if rim:
			p = p.normalized() * (r - 7.0)
		var col := Color(1.0, 0.22, 0.18) if BattleFX.is_enemy(me, o) else Color(0.35, 0.65, 1.0)
		# (Nov 22, Rauel) A Tour boss: twice the dot.
		var dot := (4.5 if rim else 6.5) * (2.0 if o.has_meta("boss") else 1.0)
		draw_circle(c + p, dot, col)
	# You, in the middle.
	var tri := PackedVector2Array([c + Vector2(0, -10), c + Vector2(7, 7), c + Vector2(-7, 7)])
	draw_colored_polygon(tri, Color(0.3, 1.0, 0.4))
