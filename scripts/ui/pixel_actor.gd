class_name PixelActor
extends Control
## One of the cast's small pixel sprites, animated (Oct 20, Rauel's new sets:
## assets/pixel/<driver>.png, PixelData). Drawn at a whole-number scale so the
## pixels stay crisp, centred, with the feet on the bottom edge of this box.
## play("guitar_strum") loops it; play_then("victory", "victory_dance") plays
## one, then loops the next; playlist([...], 4.0) cycles moves, a few seconds
## each (a move that doesn't loop plays through, then the next comes).

const DATA := preload("res://scripts/ui/pixel_data.gd")

## Pixels per sprite pixel; 0 = the biggest whole number that fits the height.
var pixel_scale := 0
var flip := false
var driver := ""
var _tex: Texture2D
var _moves: Dictionary
var _move := ""
var _t := 0.0
var _then := ""
var _list: Array = []
var _list_i := 0
var _each := 4.0
var _times: Array = []
var _left := 0.0


## (Oct 26) Moves still drawn in a driver's old look, by name prefix
## ({"amelia": ["guitar_"]}): the drivers page and driver select skip them.
## Empty since Amelia's bee instruments and dances came in.
const OLD_LOOK := {}


## Whether `m` is drawn in this driver's current look. `m` can be a move or
## the start of one ("dance_", "guitar_"). (Oct 29) A driver who doesn't
## have the move at all (the new drivers have no instruments or dances
## yet) counts as not having it in their look either.
func current_look(m: String) -> bool:
	for p: String in OLD_LOOK.get(driver, []):
		if m.begins_with(p):
			return false
	if _moves.has(m):
		return true
	for k: String in _moves:
		if k.begins_with(m):
			return true
	return false


static func has_driver(id: String) -> bool:
	return DATA.DATA.has(id)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_driver(id: String) -> bool:
	if id == driver and _tex:
		return true
	driver = id
	_tex = null
	_moves = {}
	# (Nov 3) A driver without pixel sprites yet (Winona) borrows their
	# stand-in's (Roster: "stand_in").
	var src := id if DATA.DATA.has(id) else Roster.specials_of(id)
	if not DATA.DATA.has(src):
		queue_redraw()
		return false
	_tex = load("res://assets/pixel/%s.png" % src)
	_moves = DATA.DATA[src]
	queue_redraw()
	return _tex != null


func has_move(m: String) -> bool:
	return _moves.has(m)


## The move showing now.
func current() -> String:
	return _move


## True once a move that doesn't loop has played through, with nothing queued
## after it. A looping move counts as done (it can stop at any time).
func is_done() -> bool:
	if _then != "":
		return false
	if _move == "" or not _moves.has(_move):
		return true
	var md: Dictionary = _moves[_move]
	return bool(md.loop) or _t * float(md.fps) >= float(md.frames)


## Loops `m` (or plays it once and holds the last frame, if it doesn't loop).
func play(m: String) -> void:
	_list = []
	_times = []
	_then = ""
	_start(m)


## Plays `first` once, then loops `next`.
func play_then(first: String, next: String) -> void:
	_list = []
	_times = []
	_then = next
	_start(first)


## Cycles `moves`, about `seconds` each (a one-shot plays through first).
## `seconds` can also be a list, one time per move.
func playlist(moves: Array, seconds: Variant = 4.0) -> void:
	_times = []
	if seconds is Array:
		for i in moves.size():
			if _moves.has(moves[i]):
				_times.append(float(seconds[mini(i, seconds.size() - 1)]))
		_each = float(seconds[0]) if not seconds.is_empty() else 4.0
	else:
		_each = float(seconds)
	_list = moves.filter(func(m): return _moves.has(m))
	_list_i = 0
	_then = ""
	if not _list.is_empty():
		_start(str(_list[0]))


func _start(m: String) -> void:
	if not _moves.has(m):
		return
	_move = m
	_t = 0.0
	_left = float(_times[_list_i]) if _list_i < _times.size() else _each
	queue_redraw()


func _process(delta: float) -> void:
	if _move == "" or _tex == null:
		return
	_t += delta
	_left -= delta
	var md: Dictionary = _moves[_move]
	var done := not bool(md.loop) and _t * float(md.fps) >= float(md.frames)
	if done and _then != "":
		var n := _then
		_then = ""
		_start(n)
	elif not _list.is_empty() and _left <= 0.0 and (bool(md.loop) or done):
		_list_i = (_list_i + 1) % _list.size()
		_start(str(_list[_list_i]))
	queue_redraw()


func _frame() -> int:
	var md: Dictionary = _moves[_move]
	var f := int(_t * float(md.fps))
	f = f % int(md.frames) if bool(md.loop) else mini(f, int(md.frames) - 1)
	return int(md.start) + f


func _draw() -> void:
	if _move == "" or _tex == null:
		return
	var cell: float = DATA.CELL
	var s := pixel_scale if pixel_scale > 0 else maxi(1, int(size.y / float(DATA.FEET_Y)))
	var c := _frame()
	var src := Rect2((c % DATA.COLS) * cell, (c / DATA.COLS) * cell, cell, cell)
	var w := cell * s
	var dst := Rect2(size.x * 0.5 - w * 0.5, size.y - DATA.FEET_Y * s, w, w)
	if flip:
		dst = Rect2(dst.position.x + w, dst.position.y, -w, w)
	draw_texture_rect_region(_tex, dst, src)
