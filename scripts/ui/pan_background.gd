class_name PanBackground
extends Control
## (Nov 24, Rauel) The level-select backgrounds (Arcade's track select, the
## Grand Prix cup select and results): the track's no-logo picture
## (assets/ui/tracks/bg/<id>.jpg, bigger than the screen) seen through a 16:9
## window that drifts slowly between a few points, eased, looping, never past
## the picture's edge. A new picture cross-fades in.
##
## The numbers live in tuning.cfg next to the game (OverscaleRC.exe or
## OverscaleRC.x86_64; the project folder when run from Godot), in plain
## words, so they can be changed without touching code. Read again each time
## a level-select screen opens. Missing file or line: the values below.

const DEFAULT_WINDOW := 0.8        # how much of the picture's width shows
const DEFAULT_LOOP := 20.0         # seconds for one loop through the points
const DEFAULT_FADE := 0.4          # seconds to cross-fade a new picture
const DEFAULT_POINTS := "0.1,0.2 ; 0.9,0.45 ; 0.45,0.9"
const SECTION := "level_select_background"

static var window_width := DEFAULT_WINDOW
static var loop_seconds := DEFAULT_LOOP
static var fade_seconds := DEFAULT_FADE
static var points: Array[Vector2] = []

var _front: TextureRect
var _back: TextureRect
var _t := 0.0
var _back_t := 0.0
var _fade_tw: Tween


## Where tuning.cfg is: beside the game's program (or the project, in Godot).
static func tuning_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://tuning.cfg")
	return OS.get_executable_path().get_base_dir().path_join("tuning.cfg")


## Reads tuning.cfg (each time a level-select screen opens).
static func load_tuning() -> void:
	var cfg := ConfigFile.new()
	var ok := cfg.load(tuning_path()) == OK
	window_width = clampf(float(cfg.get_value(SECTION, "window_width", DEFAULT_WINDOW)) if ok else DEFAULT_WINDOW, 0.3, 1.0)
	loop_seconds = maxf(float(cfg.get_value(SECTION, "loop_seconds", DEFAULT_LOOP)) if ok else DEFAULT_LOOP, 1.0)
	fade_seconds = maxf(float(cfg.get_value(SECTION, "fade_seconds", DEFAULT_FADE)) if ok else DEFAULT_FADE, 0.0)
	points = parse_points(str(cfg.get_value(SECTION, "points", DEFAULT_POINTS)) if ok else DEFAULT_POINTS)


## "x,y ; x,y ; ..." (0 = left / top, 1 = right / bottom) into points.
static func parse_points(text: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for part in text.split(";"):
		var xy := part.strip_edges().split(",")
		if xy.size() == 2 and xy[0].strip_edges().is_valid_float() and xy[1].strip_edges().is_valid_float():
			out.append(Vector2(clampf(float(xy[0]), 0.0, 1.0), clampf(float(xy[1]), 0.0, 1.0)))
	if out.is_empty():
		out.append(Vector2(0.5, 0.5))
	return out


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_back = _layer()
	_front = _layer()
	load_tuning()


func _layer() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Shows `tex` (cross-fading from the one before), tinted `tint` (a locked
## track is dimmed). The pan starts again at the first point.
func show_picture(tex: Texture2D, tint := Color.WHITE) -> void:
	if tex == _front.texture:
		_front.modulate = Color(tint, _front.modulate.a)
		return
	_back.texture = _front.texture
	_back.modulate = _front.modulate
	_front.texture = tex
	_front.modulate = Color(tint, 0.0 if _back.texture != null and fade_seconds > 0.0 else 1.0)
	_back_t = _t   # (the old picture keeps drifting while it fades)
	_t = 0.0
	if _fade_tw:
		_fade_tw.kill()
	if _front.modulate.a < 1.0:
		_fade_tw = create_tween()
		_fade_tw.tween_property(_front, "modulate:a", 1.0, fade_seconds)
	_place(_front, 0.0)
	_place(_back, _back_t)


## The window's spot (0..1 across the picture's free room) at time `t`:
## eased from point to point, back to the first, looping.
static func spot(t: float) -> Vector2:
	var n := points.size()
	if n == 1:
		return points[0]
	var leg := loop_seconds / n
	var u := fposmod(t, loop_seconds) / leg
	var k := int(u) % n
	var f := u - floorf(u)
	f = f * f * (3.0 - 2.0 * f)   # (eased in and out)
	return points[k].lerp(points[(k + 1) % n], f)


## The picture's size and place on screen so a 16:9 window of it (the
## tuning's share of its width, smaller if the picture is too short) fills
## the screen with its top-left at `s` of the free room. Never past an edge.
static func layout(tex_size: Vector2, screen: Vector2, s: Vector2) -> Rect2:
	var win := Vector2(tex_size.x * window_width, 0.0)
	var aspect := screen.x / maxf(screen.y, 1.0)
	win.y = win.x / aspect
	if win.y > tex_size.y:
		win = Vector2(tex_size.y * aspect, tex_size.y)
	if win.x > tex_size.x:
		win = Vector2(tex_size.x, tex_size.x / aspect)
	var scale := screen.x / win.x
	var room := tex_size - win
	var top_left := Vector2(room.x * s.x, room.y * s.y)
	return Rect2(-top_left * scale, tex_size * scale)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place(_front, _t)
		_place(_back, _back_t)


func _place(r: TextureRect, t: float) -> void:
	if r.texture == null or size.x <= 0.0:
		return
	var rect := layout(r.texture.get_size(), size, spot(t))
	r.position = rect.position
	r.size = rect.size


func _process(delta: float) -> void:
	_t += delta
	_back_t += delta
	_place(_front, _t)
	if _back.texture != null and _front.modulate.a < 1.0:
		_place(_back, _back_t)
	elif _back.texture != null:
		_back.texture = null   # (faded out)
