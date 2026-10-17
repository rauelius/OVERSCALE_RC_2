class_name RhythmInput
extends RefCounted
## The five lane buttons (Rauel, Oct 13, 2026; pad layout changed after
## his first try):
##   keyboard  D   F             Space  J   K
##   pad       LB  D-pad right   X      RB  B
## Boost (Rauel, Oct 16): RT on the pad, L on the keyboard (next to K).
##
## The actions are added at run time, only if project.godot doesn't already
## have them, so the branch leaves project.godot alone. At merge they move
## into project.godot (and the Controls screen) with Rauel's OK; this code
## then does nothing.
##
## An instance also turns the events into "lane newly pressed", which works
## the same for keys and buttons (and for an analogue trigger, should one be
## mapped later: it sends many motion events while it's held, and only the
## first one past half-way counts).

const ACTIONS: Array[String] = ["rhythm_lane_1", "rhythm_lane_2", "rhythm_lane_3", "rhythm_lane_4", "rhythm_lane_5"]
const KEY_NAMES: Array[String] = ["D", "F", "SPACE", "J", "K"]
const PAD_NAMES: Array[String] = ["LB", "D-RIGHT", "X", "RB", "B"]
const PAD_BUTTONS: Array[JoyButton] = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B]
const BOOST_ACTION := "rhythm_boost"
const BOOST_KEY_NAME := "L"
const BOOST_PAD_NAME := "RT"
const DEADZONE := 0.5

var _held := PackedByteArray([0, 0, 0, 0, 0])
var _boost_held := false


static func ensure_actions() -> void:
	var keys := [KEY_D, KEY_F, KEY_SPACE, KEY_J, KEY_K]
	for i in ACTIONS.size():
		var action := ACTIONS[i]
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		var k := InputEventKey.new()
		k.physical_keycode = keys[i]
		InputMap.action_add_event(action, k)
		InputMap.action_add_event(action, _button(PAD_BUTTONS[i]))
	if not InputMap.has_action(BOOST_ACTION):
		InputMap.add_action(BOOST_ACTION, DEADZONE)
		var k := InputEventKey.new()
		k.physical_keycode = KEY_L
		InputMap.action_add_event(BOOST_ACTION, k)
		var rt := InputEventJoypadMotion.new()
		rt.device = -1
		rt.axis = JOY_AXIS_TRIGGER_RIGHT
		rt.axis_value = 1.0
		InputMap.action_add_event(BOOST_ACTION, rt)


## True when this event newly presses boost (a held trigger counts once).
func boost_pressed(event: InputEvent) -> bool:
	if not event.is_action(BOOST_ACTION) or (event is InputEventKey and (event as InputEventKey).echo):
		return false
	var down := event.is_action_pressed(BOOST_ACTION, true)
	if down and not _boost_held:
		_boost_held = true
		return true
	if not down:
		_boost_held = false
	return false


static func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1   # any controller
	e.button_index = button
	return e


## The lane (0-4) this event newly presses, or -1.
func pressed_lane(event: InputEvent) -> int:
	if event is InputEventKey and (event as InputEventKey).echo:
		return -1
	for i in ACTIONS.size():
		if not event.is_action(ACTIONS[i]):
			continue
		# Pressed = past the action's deadzone (a trigger's *strength* is
		# rescaled from the deadzone up, so it isn't the right test).
		var down := event.is_action_pressed(ACTIONS[i], true)
		if down and _held[i] == 0:
			_held[i] = 1
			return i
		if not down:
			_held[i] = 0
		return -1
	return -1


func is_held(lane: int) -> bool:
	return _held[lane] != 0


func release_all() -> void:
	_held.fill(0)
	_boost_held = false
