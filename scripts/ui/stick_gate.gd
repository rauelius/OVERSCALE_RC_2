class_name StickGate
extends RefCounted
## (Nov 10, Rauel: menus "insanely over sensitive" on the analog stick) One
## step per push of the left stick. A held stick keeps sending small
## movements, and Godot counts every one of them as a fresh press of
## left / right / up / down, so a setting raced through its values. repeat()
## says which movements to ignore: everything after the first, until the
## stick comes back to the middle. Used by the online lobby, the track
## select screen's mode button and Music Mode's difficulty.

static var _held := {}
static var _last: InputEvent
static var _last_answer := false


## True for a left-stick movement that should be ignored (the stick is
## still held from a push already counted). Keys, buttons, the d-pad and
## the other sticks are never ignored. Asking twice about the same event
## gives the same answer.
static func repeat(event: InputEvent) -> bool:
	if event == _last:
		return _last_answer
	_last = event
	_last_answer = _check(event)
	return _last_answer


static func _check(event: InputEvent) -> bool:
	if not event is InputEventJoypadMotion:
		return false
	var m := event as InputEventJoypadMotion
	if m.axis != JOY_AXIS_LEFT_X and m.axis != JOY_AXIS_LEFT_Y:
		return false
	var dz := InputMap.action_get_deadzone("ui_up")
	var key := "%d:%d" % [m.device, m.axis]
	if absf(m.axis_value) < dz * 0.6:
		_held.erase(key)   # (back in the middle: the next push counts)
		return false
	if absf(m.axis_value) <= dz:
		return false
	if _held.get(key, 0.0) == signf(m.axis_value):
		return true
	_held[key] = signf(m.axis_value)
	return false
