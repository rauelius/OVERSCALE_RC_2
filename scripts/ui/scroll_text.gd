class_name ScrollText
extends Control
## Wrapped text in a fixed box that scrolls itself when it's longer than the
## box (Oct 18: the driver bios and car stories): a pause at the top, a slow
## glide down, a pause at the bottom, then back to the top.

const SPEED := 14.0      ## pixels per second
const PAUSE := 2.5       ## seconds at each end
## Headroom above the text: the game's fonts draw a little above a label's
## top, and the clip would cut the first line (Oct 18).
const PAD := 8.0

var label: Label
var _t := 0.0
var _phase := 0          ## 0 top pause, 1 gliding down, 2 bottom pause


static func make(parent: Node, rect: Rect2, font_size: int, kind := "medium", color := Color.WHITE) -> ScrollText:
	var s := ScrollText.new()
	s.position = rect.position - Vector2(0, PAD)
	s.size = rect.size + Vector2(0, PAD)
	s.clip_contents = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)
	s.label = PRUI.label(s, "", font_size, kind, color)
	s.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.label.size = Vector2(rect.size.x, 0)
	return s


func set_text(t: String) -> void:
	label.text = t
	label.size = Vector2(size.x, 0)   # (shrinks to the wrapped height)
	label.position.y = PAD
	_t = 0.0
	_phase = 0


func _process(delta: float) -> void:
	var over := label.get_combined_minimum_size().y + PAD - size.y
	if over <= 1.0:
		label.position.y = PAD
		return
	_t += delta
	match _phase:
		0:
			label.position.y = PAD
			if _t > PAUSE:
				_phase = 1
				_t = 0.0
		1:
			label.position.y = PAD - minf(_t * SPEED, over)
			if _t * SPEED >= over:
				_phase = 2
				_t = 0.0
		2:
			if _t > PAUSE:
				_phase = 0
				_t = 0.0
