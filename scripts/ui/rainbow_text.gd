class_name RainbowText
extends Node
## (Nov 26, Rauel) Makes its parent Button's text shine through the rainbow:
## the mode menus' "Tutorial" until that mode's tutorial has been started
## (it replaced the "Try the tutorial?" pop-up).

const SPEED := 0.35        # rainbow turns per second

var _t := 0.0


func _process(delta: float) -> void:
	var b := get_parent() as Button
	if b == null:
		return
	_t = fposmod(_t + delta * SPEED, 1.0)
	var c := Color.from_hsv(_t, 0.75, 1.0)
	for k in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, c)
