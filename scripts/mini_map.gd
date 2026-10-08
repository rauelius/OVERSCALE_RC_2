class_name MiniMap
extends Control
## A small map of the track in the corner: the roads seen from above, a dot
## for every car, yours bigger and brighter (with an arrow for the way you
## face). North is up. Built from the track's RoadPaths when it starts, so
## every track gets one for free.

const ROAD := Color(0.92, 0.92, 0.95, 0.9)
const SIDE := Color(0.75, 0.8, 0.9, 0.55)
const EDGE := Color(0.05, 0.05, 0.08, 0.85)
const YOU := Color(1.0, 0.85, 0.2)
const BOT := Color(1.0, 0.4, 0.35)

var car: RCCar
var _lines: Array = []        # [PackedVector2Array, is_main]
var _rect := Rect2()
var _scale := 1.0
var _offset := Vector2.ZERO


## Read the roads under the track's "Roads" node.
func setup(track_root: Node, player: RCCar) -> void:
	car = player
	clip_contents = true
	_lines.clear()
	var roads := track_root.get_node_or_null("Roads")
	if roads == null:
		visible = false
		return
	var first := true
	for n in roads.find_children("*", "Path3D", true, false):
		var path := n as Path3D
		if path.curve == null or path.curve.point_count < 2 or path.has_meta("minimap_hide"):
			continue
		var pts := PackedVector2Array()
		var c := path.curve
		var length := c.get_baked_length()
		var step := maxf(length / 400.0, 3.0)
		var d := 0.0
		while d <= length:
			var p := path.to_global(c.sample_baked(d))
			pts.append(Vector2(p.x, p.z))
			d += step
		var is_main := path.name == "MainRoad"
		_lines.append([pts, is_main])
		for q in pts:
			if first:
				_rect = Rect2(q, Vector2.ZERO)
				first = false
			else:
				_rect = _rect.expand(q)
	visible = not _lines.is_empty()
	_fit()
	resized.connect(_fit)


func _fit() -> void:
	if _rect.size.x <= 0.0 and _rect.size.y <= 0.0:
		return
	var pad := 14.0
	var avail := size - Vector2(pad, pad) * 2.0
	_scale = minf(avail.x / maxf(_rect.size.x, 1.0), avail.y / maxf(_rect.size.y, 1.0))
	_offset = Vector2(pad, pad) + (avail - _rect.size * _scale) * 0.5 - _rect.position * _scale


func _to_map(world: Vector3) -> Vector2:
	return Vector2(world.x, world.z) * _scale + _offset


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.1, 0.45)
	bg.set_corner_radius_all(14)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	# Side roads under the main road, outlined so crossings read.
	for pass_i in 2:
		for l in _lines:
			var pts: PackedVector2Array = l[0]
			var main: bool = l[1]
			var mapped := PackedVector2Array()
			for q in pts:
				mapped.append(q * _scale + _offset)
			if pass_i == 0:
				draw_polyline(mapped, EDGE, 7.0 if main else 5.0, true)
			else:
				draw_polyline(mapped, ROAD if main else SIDE, 3.5 if main else 2.0, true)
	if car == null:
		return
	# Everyone else first, you on top.
	for c in get_tree().get_nodes_in_group("cars"):
		if c == car or not (c is Node3D):
			continue
		var m := _to_map((c as Node3D).global_position)
		if (c as Node).is_in_group("human_cars"):
			# Split screen: the other players, bigger, in their colours.
			draw_circle(m, 6.0, EDGE)
			draw_circle(m, 4.6, _P().COLORS[int((c as RCCar).player_index) % _P().COLORS.size()])
			continue
		draw_circle(m, 4.5, EDGE)
		draw_circle(m, 3.2, BOT)
	var me := _to_map(car.global_position)
	var fwd3 := -car.global_basis.z
	var fwd := Vector2(fwd3.x, fwd3.z)
	if fwd.length() > 0.05:
		fwd = fwd.normalized()
		var side := Vector2(-fwd.y, fwd.x)
		var tri := PackedVector2Array([me + fwd * 11.0, me - fwd * 5.0 + side * 6.5, me - fwd * 5.0 - side * 6.5])
		draw_colored_polygon(tri, EDGE)
		var inner := PackedVector2Array([me + fwd * 8.0, me - fwd * 3.0 + side * 4.3, me - fwd * 3.0 - side * 4.3])
		draw_colored_polygon(inner, _me_color())
	else:
		draw_circle(me, 6.0, EDGE)
		draw_circle(me, 4.5, _me_color())


func _me_color() -> Color:
	if car.is_in_group("human_cars"):
		return _P().COLORS[car.player_index % _P().COLORS.size()]
	return YOU


## The Players autoload (looked up rather than named, so the track builders,
## which run before autoloads exist, can still load this script).
func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
