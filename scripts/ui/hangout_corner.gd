class_name HangoutCorner
extends Control
## The drivers hanging out, bottom right of the main menu and the Garage
## (Rauel, Oct 31; art Nov 1, used as delivered): the 7 starters on and
## around the couch (assets/ui/menu/hangout/base.png), and each driver the
## player has unlocked around it (<driver id>.png, drawn one by one), so the
## group grows as they unlock. Every driver has a fixed spot (SPOTS), so a
## new one never moves the others. Looks only (no input).
## (Nov 1, Rauel: "everyone is off proportion" and too small.) Each figure
## is now sized by its head to match the couch group (the base's heads are
## ~120 px; the cut-outs' ~210 px, Eliza's and T-Henny's bigger), the back
## row stands behind the couch, and the group fills the space it's given.

const DIR := "res://assets/ui/menu/hangout/%s.png"
## The base picture's size; SPOTS are in its pixels.
const BASE := Vector2(1536, 1024)
const BASE_BOX := Rect2(145, 30, 1241, 981)
## Each cut-out's solid part in its own 1024 x 1536 picture (x0, y0, x1, y1;
## measured), so feet and middles line up.
const BOX := {
	"samantha": [238, 12, 804, 1516], "olivia": [261, 16, 753, 1519], "casandra": [187, 11, 720, 1531],
	"wilson": [234, 10, 719, 1526], "snakes": [171, 28, 862, 1505], "shen": [19, 22, 1007, 1520],
	"eliza": [46, 166, 995, 1471], "thenny": [83, 112, 955, 1536], "vice_dean": [202, 7, 805, 1530],
	"lucius_jozi": [148, 17, 928, 1532], "saint_germain": [225, 19, 788, 1518],
	"winona": [229, 11, 782, 1516],
	"mr_e": [193, 8, 796, 1531], "grey": [284, 16, 719, 1520],   # (Nov 5)
}
## Sizes: a standing cut-out's head matches the couch group's at FRONT;
## the back row is a step further away.
const FRONT := 0.57
const BACK := 0.52
## driver: [x of their middle, y of their feet, scale, layer]. Layers draw
## in order: 0 behind the couch, then the couch, 1 standing at the sides
## (outermost first), 2 sitting or crouching in front.
const SPOTS := {
	"olivia": [175.0, 870.0, BACK, 0],
	"casandra": [400.0, 860.0, BACK, 0],
	"shen": [1195.0, 870.0, BACK, 0],
	"snakes": [1420.0, 865.0, BACK, 0],
	"mr_e": [-605.0, 1012.0, FRONT, 1],   # (Nov 5: outermost on the left)
	"vice_dean": [-350.0, 1012.0, FRONT, 1],
	"saint_germain": [-95.0, 1012.0, FRONT, 1],
	"grey": [2670.0, 1012.0, FRONT, 1],   # (Nov 5: outermost on the right)
	"winona": [2410.0, 1012.0, FRONT, 1],   # (Nov 4: outermost on the right)
	"lucius_jozi": [2150.0, 1012.0, FRONT, 1],
	"wilson": [1880.0, 1012.0, FRONT, 1],
	"samantha": [1635.0, 1012.0, FRONT, 1],
	"eliza": [40.0, 1018.0, 0.49, 2],
	"thenny": [1490.0, 1018.0, 0.38, 2],   # (Nov 5, Rauel: "still cartoonishly big"; was 0.47)
}
## The space it may fill, and how wide the base may get.
var area := Rect2(440, 372, 1150, 488)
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
	# Everyone's place and size in base pixels, and the group's bounds.
	var bounds := BASE_BOX
	var pics: Array = []
	for id in members():
		if not ResourceLoader.exists(DIR % id):
			continue
		var tex: Texture2D = load(DIR % id)
		var sp: Array = SPOTS[id]
		var b: Array = BOX.get(id, [0, 0, tex.get_width(), tex.get_height()])
		var k := float(sp[2])
		var solid := Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
		# Put the solid part's bottom middle on the spot.
		var origin := Vector2(float(sp[0]) - (solid.position.x + solid.size.x * 0.5) * k, float(sp[1]) - solid.end.y * k)
		pics.append([tex, origin, Vector2(tex.get_width(), tex.get_height()) * k, int(sp[3]), absf(float(sp[0]) - BASE.x * 0.5)])
		bounds = bounds.merge(Rect2(origin + solid.position * k, solid.size * k))
	var s := minf(area.size.y / bounds.size.y, area.size.x / bounds.size.x)
	size = bounds.size * s
	custom_minimum_size = size
	# Centred along the bottom of the area.
	position = Vector2(area.position.x + (area.size.x - size.x) * 0.5, area.end.y - size.y)
	var off := -bounds.position
	pics.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[3]) < int(b[3]) or (int(a[3]) == int(b[3]) and float(a[4]) > float(b[4])))
	var couch_done := false
	for p: Array in pics:
		if int(p[3]) >= 1 and not couch_done:
			couch_done = true
			_pic(load(DIR % "base"), off * s, BASE * s)
		_pic(p[0], ((p[1] as Vector2) + off) * s, (p[2] as Vector2) * s)
	if not couch_done:
		_pic(load(DIR % "base"), off * s, BASE * s)


func _pic(tex: Texture2D, pos: Vector2, sz: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = pos
	t.size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


## Puts the corner in `parent`, filling `area` (screen pixels).
static func place(parent: Control, area_rect := Rect2(440, 372, 1150, 488), all := false) -> HangoutCorner:
	var h := HangoutCorner.new()
	h.name = "Hangout"
	h.show_all = all
	h.area = area_rect
	parent.add_child(h)
	return h
