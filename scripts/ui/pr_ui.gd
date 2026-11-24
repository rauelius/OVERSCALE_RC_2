class_name PRUI
extends RefCounted
## The Pocket Racing menu look (from Rauel's concept screens): dark glassy
## panels, slanted orange headers, heavy italic condensed type, segmented
## orange stat bars, checkered accents and a controller hint bar.
## Fonts: Barlow Condensed (SIL Open Font License, assets/fonts/OFL.txt).

const ORANGE := Color(1.0, 0.46, 0.07)
const AMBER := Color(1.0, 0.7, 0.18)
const PANEL := Color(0.055, 0.055, 0.065, 0.88)
const PANEL_HI := Color(0.11, 0.08, 0.06, 0.95)
const LINE := Color(1, 1, 1, 0.09)
const DIM := Color(1, 1, 1, 0.62)
const SKEW := 0.18

const FONT_FILES := {
	"display": "res://assets/fonts/BarlowCondensed-BlackItalic.ttf",
	"heavy": "res://assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf",
	"body": "res://assets/fonts/BarlowCondensed-SemiBold.ttf",
	"medium": "res://assets/fonts/BarlowCondensed-Medium.ttf",
}
static var _fonts := {}


static func font(kind: String) -> Font:
	if not _fonts.has(kind):
		_fonts[kind] = load(FONT_FILES.get(kind, FONT_FILES.body))
	return _fonts[kind]


static func label(parent: Node, text: String, size: int, kind := "body", color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if kind == "display" or kind == "heavy":
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l


static func box(fill := PANEL, border := LINE, width := 2, skew := 0.0, radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.skew = Vector2(skew, 0)
	s.anti_aliasing = true
	return s


## A dark panel at `rect` (position and size in the 1600x900 layout).
static func panel(parent: Node, rect: Rect2, fill := PANEL, border := LINE, skew := 0.0) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", box(fill, border, 2, skew))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## A slanted orange tab with a heading in it ("CAR ACCESS", "NEXT UP").
static func tab(parent: Node, text: String, pos: Vector2, size := 24, chevrons := false) -> Panel:
	var l := label(null, text + ("  »" if chevrons else ""), size, "heavy", Color.WHITE)
	var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 36
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(w, size + 14)
	var st := box(ORANGE, Color(1, 0.75, 0.4, 0.6), 1, SKEW, 3)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	l.position = Vector2(18, 3)
	p.add_child(l)
	return p


## The game's logo (Oct 20, Rauel's final OVERSCALE RC art, made with
## Qwen-Image: assets/ui/logos/overscale_rc_logo_*.png) with the edition
## (EARLY ACCESS / DEMO) beside it. `scale` 1.0 = LOGO_WIDTH px wide. Falls
## back to the name in text if the picture is missing.
const LOGO_WIDTH := 330.0
const LOGO_ASPECT := 1361.0 / 2700.0


static func logo(parent: Node, pos: Vector2, scale := 1.0) -> Control:
	var c := Control.new()
	c.position = pos
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	var w := LOGO_WIDTH * scale
	var h := w * LOGO_ASPECT
	# (The nearest size at or above what's shown, so it stays sharp.)
	var src := "res://assets/ui/logos/overscale_rc_logo_%d.png" % (320 if w <= 320.0 else 640)
	if ResourceLoader.exists(src):
		var img := TextureRect.new()
		img.texture = load(src)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.size = Vector2(w, h)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(img)
	else:
		var a := label(c, "OVERSCALE", int(68 * scale), "display", Color.WHITE)
		a.position = Vector2(0, -2) * scale
		var b := label(c, "RC", int(76 * scale), "display", ORANGE)
		b.position = Vector2(18, 56) * scale
	var d := label(c, Edition.tag(), int(22 * scale), "heavy", AMBER)
	d.position = Vector2(w + 6.0 * scale, h * 0.66)
	return c


## A stat row: name, ten slanted segments, the number.
static func stat_row(parent: Node, stat_name: String, value: int, width := 300.0) -> SegBar:
	var row := Control.new()
	row.custom_minimum_size = Vector2(width, 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var n := label(row, stat_name.to_upper(), 19, "heavy", Color(1, 1, 1, 0.9))
	n.position = Vector2(0, -1)
	var bar := SegBar.new()
	bar.position = Vector2(92, 5)
	bar.size = Vector2(width - 92 - 34, 15)
	bar.value = value
	row.add_child(bar)
	var v := label(row, str(value), 20, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	v.position = Vector2(width - 30, -2)
	v.size = Vector2(30, 24)
	bar.set_meta("number", v)
	return bar


## The controller hints along the bottom: [[glyph, color, text], ...].
static func hint_bar(parent: Control, items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	h.offset_left = 44
	h.offset_top = -50
	h.offset_bottom = -14
	h.offset_right = 1200
	h.add_theme_constant_override("separation", 34)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	for it in items:
		var g := HBoxContainer.new()
		g.add_theme_constant_override("separation", 10)
		h.add_child(g)
		var dot := Glyph.new()
		dot.letter = str(it[0])
		dot.color = it[1]
		dot.custom_minimum_size = Vector2(30, 30)
		g.add_child(dot)
		var l := label(g, str(it[2]).to_upper(), 18, "heavy", Color(1, 1, 1, 0.85))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h


const A := ["A", Color(0.35, 0.85, 0.3)]
const B := ["B", Color(0.95, 0.25, 0.25)]
const X := ["X", Color(0.3, 0.55, 1.0)]
const Y := ["Y", Color(1.0, 0.8, 0.2)]


## A big slanted menu button: dark when idle, orange with chevrons when focused.
static func menu_button(parent: Node, text: String, width := 380.0) -> Button:
	var b := Button.new()
	b.text = "  " + text.to_upper()
	b.custom_minimum_size = Vector2(width, 64)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font("display"))
	b.add_theme_font_size_override("font_size", 40)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	var idle := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, SKEW, 2)
	idle.border_width_bottom = 1
	idle.border_color = Color(1, 1, 1, 0.08)
	var hot := box(ORANGE, Color(1, 0.8, 0.5, 0.7), 1, SKEW, 3)
	hot.shadow_color = Color(1, 0.4, 0.05, 0.35)
	hot.shadow_size = 10
	# (Nov 23) Room for the » at the right end, so a long label (PENULTIMATE
	# CHALLENGE) widens the button instead of running under it; labels that
	# fit keep the same width.
	idle.content_margin_right = 88.0
	hot.content_margin_right = 88.0
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, idle)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, hot)
	var chev := label(b, "»", 46, "display", Color.WHITE)
	chev.position = Vector2(width - 64, -2)
	b.resized.connect(func(): chev.position.x = b.size.x - 64)
	chev.visible = false
	b.focus_entered.connect(func(): chev.visible = true)
	b.focus_exited.connect(func(): chev.visible = false)
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	return b


## A card button (portraits, cars, tracks): dark frame, orange glow when focused.
static func card(parent: Node, size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var idle := box(Color(0.08, 0.08, 0.09, 0.9), Color(1, 1, 1, 0.1), 2, 0.0, 6)
	var hot := box(Color(0.16, 0.09, 0.04, 0.95), ORANGE, 4, 0.0, 6)
	hot.shadow_color = Color(1, 0.45, 0.05, 0.45)
	hot.shadow_size = 14
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("disabled", idle)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, hot)
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	return b


static func picture(parent: Node, tex: Texture2D, rect: Rect2, cover := true) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = tex
	t.position = rect.position
	t.size = rect.size
	t.custom_minimum_size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


static func car_picture(id: String) -> Texture2D:
	var p := "res://assets/ui/cars/%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null


## Ten slanted segments, filled up to `value` (orange to amber).
class SegBar extends Control:
	var value := 0:
		set(v):
			value = v
			queue_redraw()
			if has_meta("number"):
				(get_meta("number") as Label).text = str(v)

	func _draw() -> void:
		var n := 10
		var gap := 2.0
		var w := (size.x - gap * (n - 1)) / n
		var sk := minf(size.y * 0.3, w * 0.35)
		for i in n:
			var x := i * (w + gap)
			var on := i < value
			var c := ORANGE.lerp(AMBER, float(i) / (n - 1)) if on else Color(1, 1, 1, 0.12)
			draw_colored_polygon(PackedVector2Array([Vector2(x + sk, 0), Vector2(x + w + sk, 0), Vector2(x + w, size.y), Vector2(x, size.y)]), c)


## The orange checkered mark.
class Checker extends Control:
	var cell := 18.0

	func _draw() -> void:
		var cols := int(size.x / cell)
		var rows := int(size.y / cell)
		for r in rows:
			for c in cols:
				if (r + c) % 2 == 0:
					var a := 1.0 - float(r) / rows * 0.55
					var x := c * cell + (rows - r) * cell * 0.25
					draw_colored_polygon(PackedVector2Array([Vector2(x + cell * 0.25, r * cell), Vector2(x + cell * 1.25, r * cell), Vector2(x + cell, (r + 1) * cell), Vector2(x, (r + 1) * cell)]), Color(ORANGE, a))


## A round controller button glyph.
class Glyph extends Control:
	var letter := "A"
	var color := Color.GREEN

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		draw_circle(size * 0.5, r, Color(0, 0, 0, 0.55))
		draw_arc(size * 0.5, r - 1.5, 0, TAU, 32, color, 2.5, true)
		var f := PRUI.font("heavy")
		var fs := int(r * 1.15)
		var w := f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(size.x * 0.5 - w * 0.5, size.y * 0.5 + fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
