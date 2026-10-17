class_name RhythmStars
extends Control
## A row of five stars (Music Mode's song list and results): `count` filled
## in amber, the rest as dark outlines; gold when every note was hit. Drawn,
## not a font glyph, so it looks the same everywhere.

@export_range(0, 5) var count := 0:
	set(v):
		count = clampi(v, 0, 5)
		queue_redraw()
@export var gold := false:
	set(v):
		gold = v
		queue_redraw()
@export var star_size := 22.0:
	set(v):
		star_size = v
		custom_minimum_size = Vector2(star_size * 5.0 + gap * 4.0, star_size)
		queue_redraw()
@export var gap := 4.0

const AMBER := Color(1.0, 0.72, 0.18)
const GOLD := Color(1.0, 0.86, 0.35)
const EMPTY := Color(1, 1, 1, 0.16)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(star_size * 5.0 + gap * 4.0, star_size)


func _draw() -> void:
	var r := star_size * 0.5
	for i in 5:
		var c := Vector2(r + i * (star_size + gap), size.y * 0.5)
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI * 0.5 + k * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
		if i < count:
			draw_colored_polygon(pts, GOLD if gold else AMBER)
			if gold:
				pts.append(pts[0])
				draw_polyline(pts, Color(1, 1, 1, 0.7), 1.5, true)
		else:
			pts.append(pts[0])
			draw_polyline(pts, EMPTY, 1.5, true)
