class_name HangoutCorner
extends Control
## The drivers hanging out, bottom right of the main menu and the Garage
## (Rauel, Oct 31; art Nov 1, used as delivered): the 7 starters on and
## around the couch (assets/ui/menu/hangout/base.png), and each driver the
## player has unlocked standing around it (<driver id>.png, drawn one by
## one), so the group grows as they unlock. Every driver has a fixed spot
## (SPOTS: Claude's arrangement), so a new one never moves the others; the
## picture is as wide as the people in it, and keeps its right edge.
## Looks only (no input).

const DIR := "res://assets/ui/menu/hangout/%s.png"
## The base picture's size; SPOTS are in its pixels.
const BASE := Vector2(1536, 1024)
## driver: [x of their middle, y of their feet, scale, back row]. The back
## row stands behind the couch's ends (drawn under the base).
const SPOTS := {
	"samantha": [1660.0, 1018.0, 0.6, false],
	"shen": [1975.0, 1018.0, 0.6, false],
	"thenny": [2300.0, 1018.0, 0.6, false],
	"wilson": [-110.0, 1018.0, 0.6, false],
	"eliza": [-430.0, 1018.0, 0.6, false],
	"vice_dean": [-760.0, 1018.0, 0.6, false],
	"olivia": [1500.0, 925.0, 0.5, true],
	"snakes": [1810.0, 925.0, 0.5, true],
	"lucius_jozi": [2130.0, 925.0, 0.5, true],
	"casandra": [40.0, 925.0, 0.5, true],
	"saint_germain": [-270.0, 925.0, 0.5, true],
}
## How tall the base shows at most, and how wide the whole group may get.
@export var max_height := 380.0
@export var max_width := 1040.0
## Show everyone (tests and screenshots).
var show_all := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rebuild()


## Who's in the picture: the starters always; the others once unlocked.
func members() -> Array:
	var out: Array = []
	for id in SPOTS:
		if show_all or Roster.is_available(str(id)):
			out.append(str(id))
	return out


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	if not ResourceLoader.exists(DIR % "base"):
		visible = false
		return
	var who := members()
	# The group's left and right edges (base pixels).
	var lo := 30.0
	var hi := BASE.x - 10.0
	var pics: Array = []
	for id in who:
		if not ResourceLoader.exists(DIR % id):
			continue
		var tex: Texture2D = load(DIR % id)
		var sp: Array = SPOTS[id]
		var sz := Vector2(tex.get_width(), tex.get_height()) * float(sp[2])
		var pos := Vector2(float(sp[0]) - sz.x * 0.5, float(sp[1]) - sz.y)
		pics.append([tex, pos, sz, bool(sp[3])])
		lo = minf(lo, pos.x + sz.x * 0.12)
		hi = maxf(hi, pos.x + sz.x * 0.88)
	var k := minf(max_height / BASE.y, max_width / (hi - lo))
	size = Vector2((hi - lo) * k, BASE.y * k)
	custom_minimum_size = size
	# Back row, the couch, then the front row.
	for back in [true, false]:
		if not back:
			_pic(load(DIR % "base"), Vector2(-lo, 0) * k, BASE * k)
		for p: Array in pics:
			if bool(p[3]) == back:
				_pic(p[0], ((p[1] as Vector2) - Vector2(lo, 0)) * k, (p[2] as Vector2) * k)


func _pic(tex: Texture2D, pos: Vector2, sz: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = pos
	t.size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


## Puts the corner in `parent`, bottom right, its right edge `right` px from
## the screen's and its feet `bottom` px up.
static func place(parent: Control, right := 20.0, bottom := 44.0, all := false) -> HangoutCorner:
	var h := HangoutCorner.new()
	h.name = "Hangout"
	h.show_all = all
	parent.add_child(h)
	var vp := parent.get_viewport_rect().size
	h.position = Vector2(vp.x - right - h.size.x, vp.y - bottom - h.size.y)
	return h
