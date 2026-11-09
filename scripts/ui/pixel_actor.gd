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


## (Nov 9, Rauel) Who stands beside a driver wherever they're shown, "almost
## like Jozi and Lucius": Rob-E with Mr. E. Drawn in the same box, a little
## to Mr. E's front, at the same scale, doing a move to match his (BUDDY_MOVE).
const BUDDY := {"mr_e": "rob_e"}
## Sprite pixels each one is moved from the box's centre (Mr. E back, Rob-E
## forward), so the pair stays inside the one cell.
const BUDDY_SHIFT := Vector2(-12.0, 19.0)
var _buddy_tex: Texture2D
var _buddy_moves: Dictionary
var _buddy_move := ""
var _buddy_then := ""
var _buddy_t := 0.0


## Rob-E's move for the driver's: his set is idle, talk, roll, hop, victory,
## dance and defeat. Returns [move, then] ("" = nothing after).
static func buddy_move(m: String) -> Array:
	if m == "talk":
		return ["talk", ""]
	if m == "jump" or m == "dance_jump":
		return ["hop", "idle" if m == "jump" else "dance"]
	if m in ["walk", "run"] or m.ends_with("_walk_on"):
		return ["roll", ""]
	if m.begins_with("defeat") or m.ends_with("_miss") or m.ends_with("_fail"):
		return ["defeat", ""]
	if m.begins_with("victory") or m.begins_with("good_sport") or m.ends_with("_win") or m.ends_with("_hype"):
		return ["victory", "dance"]
	if m.begins_with("dance_"):
		return ["dance", ""]
	# (Playing: he bops along; waiting: he waits.)
	if m.contains("_") and not m.ends_with("_idle"):
		return ["dance", ""]
	return ["idle", ""]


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
	_buddy_tex = null
	_buddy_moves = {}
	_buddy_move = ""
	var b := str(BUDDY.get(src, ""))
	if b != "" and DATA.DATA.has(b):
		_buddy_tex = load("res://assets/pixel/%s.png" % b)
		_buddy_moves = DATA.DATA[b]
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
	if _buddy_tex:
		var bm := buddy_move(m)
		_buddy_start(str(bm[0]))
		_buddy_then = str(bm[1])
	queue_redraw()


func _buddy_start(m: String) -> void:
	if _buddy_moves.has(m) and m != _buddy_move:
		_buddy_move = m
		_buddy_t = 0.0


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
	if _buddy_move != "":
		_buddy_t += delta
		var bd: Dictionary = _buddy_moves[_buddy_move]
		if _buddy_then != "" and not bool(bd.loop) and _buddy_t * float(bd.fps) >= float(bd.frames) + 2.0:
			_buddy_start(_buddy_then)
			_buddy_then = ""
	queue_redraw()


func _frame() -> int:
	return _frame_of(_moves[_move], _t)


static func _frame_of(md: Dictionary, t: float) -> int:
	var f := int(t * float(md.fps))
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
	var face := -1.0 if flip else 1.0
	if _buddy_tex:
		dst.position.x += BUDDY_SHIFT.x * s * face
	if flip:
		# (Nov 9) A negative width mirrors the picture in place (it was drawn
		# a whole cell to the right: driver select's walker jumped sideways
		# whenever it turned left).
		dst = Rect2(dst.position.x, dst.position.y, -w, w)
	draw_texture_rect_region(_tex, dst, src)
	if _buddy_tex and _buddy_move != "":
		var bc := _frame_of(_buddy_moves[_buddy_move], _buddy_t)
		var bsrc := Rect2((bc % DATA.COLS) * cell, (bc / DATA.COLS) * cell, cell, cell)
		var bdst := Rect2(size.x * 0.5 - w * 0.5 + BUDDY_SHIFT.y * s * face, size.y - DATA.FEET_Y * s, w, w)
		if flip:
			bdst = Rect2(bdst.position.x, bdst.position.y, -w, w)
		draw_texture_rect_region(_buddy_tex, bdst, bsrc)
