class_name MiniMap
extends Control
## A small map of the track in the corner: the roads seen from above, a dot
## for every car, yours bigger and brighter (with an arrow for the way you
## face). (Nov 17, Rauel: tiny heads instead of dots, from the BattlesVille
## face pictures; yours circled in white, with a little pointer for the
## way you face. A driver without a face keeps a dot.) North is up. Built from the track's RoadPaths when it starts, so
## every track gets one for free.

const ROAD := Color(0.92, 0.92, 0.95, 0.9)
const SIDE := Color(0.75, 0.8, 0.9, 0.55)
const EDGE := Color(0.05, 0.05, 0.08, 0.85)
const YOU := Color(1.0, 0.85, 0.2)
const BOT := Color(1.0, 0.4, 0.35)

var car: RCCar
var _lines: Array = []        # [PackedVector2Array, is_main]
const FACES := "res://assets/ui/battle/faces/%s.webp"
const HEAD_PX := 48            # the head pictures' size (drawn smaller)
const RIVAL_RING := Color(0.95, 0.18, 0.15)   # Freakin Hard's rival
const HEAD_R := 10.0           # the others' heads, radius on the map
const ME_R := 12.5             # yours
static var _heads := {}        # driver id -> ImageTexture or null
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
	# Make the heads now, while the race loads (not on the first frame drawn).
	for c in track_root.get_tree().get_nodes_in_group("cars"):
		head_of(str(c.get("driver_id")))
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
	return _m(Vector2(world.x, world.z) * _scale + _offset)


## (Dec 7, Rauel Q27) Mirror Mode: the map flipped left to right, to match
## the picture.
func _m(p: Vector2) -> Vector2:
	return Vector2(size.x - p.x, p.y) if MirrorView.on else p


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
				mapped.append(_m(q * _scale + _offset))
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
		var head := head_of(str(c.get("driver_id")))
		if head:
			var ring := EDGE
			if (c as Node).is_in_group("human_cars"):
				ring = _P().COLORS[int((c as RCCar).player_index) % _P().COLORS.size()]
			elif (c as Node).has_meta("race_rival"):
				ring = RIVAL_RING   # (Nov 18: Freakin Hard's rival)
			_draw_head(m, head, HEAD_R, ring, 3.0 if (c as Node).has_meta("race_rival") else 2.0)
			continue
		if (c as Node).is_in_group("human_cars"):
			# Split screen: the other players, bigger, in their colours.
			draw_circle(m, 6.0, EDGE)
			draw_circle(m, 4.6, _P().COLORS[int((c as RCCar).player_index) % _P().COLORS.size()])
			continue
		draw_circle(m, 4.5, EDGE)
		draw_circle(m, 3.2, RIVAL_RING if (c as Node).has_meta("race_rival") else BOT)
	var me := _to_map(car.global_position)
	var fwd3 := -car.global_basis.z
	var fwd := Vector2(-fwd3.x if MirrorView.on else fwd3.x, fwd3.z)
	var my_head := head_of(car.driver_id)
	if my_head:
		if fwd.length() > 0.05:
			# A little white pointer just outside the ring, the way you face.
			fwd = fwd.normalized()
			var side := Vector2(-fwd.y, fwd.x)
			var tip := me + fwd * (ME_R + 7.0)
			var base := me + fwd * (ME_R + 0.5)
			draw_colored_polygon(PackedVector2Array([tip + fwd, base + side * 6.0, base - side * 6.0]), EDGE)
			draw_colored_polygon(PackedVector2Array([tip, base + side * 4.5, base - side * 4.5]), Color.WHITE)
		_draw_head(me, my_head, ME_R, Color.WHITE, 3.0)
		return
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


## A head on the map: a dark edge, a coloured ring, the face inside.
func _draw_head(at: Vector2, head: Texture2D, r: float, ring: Color, ring_w: float) -> void:
	draw_circle(at, r + ring_w + 1.5, EDGE)
	draw_circle(at, r + ring_w, ring)
	draw_texture_rect(head, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false)


## The round head picture for a driver (made once from the first frame of
## their BattlesVille face sheet), or null if they have none.
static func head_of(driver: String) -> Texture2D:
	if driver == "":
		return null
	if _heads.has(driver):
		return _heads[driver]
	var tex: Texture2D = null
	var path := FACES % driver
	if ResourceLoader.exists(path):
		var img := (load(path) as Texture2D).get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			# The first cell (288 x 200): the head sits in the middle.
			var cut := img.get_region(Rect2i(54, 6, 180, 180))
			cut.resize(HEAD_PX, HEAD_PX, Image.INTERPOLATE_LANCZOS)
			# Round it, on a dark backing so light hair still reads.
			var c := (HEAD_PX - 1) * 0.5
			for y in HEAD_PX:
				for x in HEAD_PX:
					var d := Vector2(x - c, y - c).length()
					var px := cut.get_pixel(x, y)
					var back := Color(0.16, 0.17, 0.24)
					var col := back.lerp(Color(px.r, px.g, px.b), px.a)
					col.a = clampf(c + 0.5 - d, 0.0, 1.0)
					cut.set_pixel(x, y, col)
			tex = ImageTexture.create_from_image(cut)
	_heads[driver] = tex
	return tex


func _me_color() -> Color:
	if car.is_in_group("human_cars"):
		return _P().COLORS[car.player_index % _P().COLORS.size()]
	return YOU


## The Players autoload (looked up rather than named, so the track builders,
## which run before autoloads exist, can still load this script).
func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
