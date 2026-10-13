class_name RhythmInput
extends RefCounted
## The five lane buttons (approved by Rauel, Oct 13, 2026):
##   keyboard  D  F  Space  J  K
##   pad       LT LB  A    RB RT
##
## The actions are added at run time, only if project.godot doesn't already
## have them, so the branch leaves project.godot alone. At merge they move
## into project.godot (and the Controls screen) with Rauel's OK; this code
## then does nothing.
##
## An instance also turns the events into "lane newly pressed", which works
## the same for keys, buttons and the analogue triggers (a trigger sends many
## motion events while it's held; only the first one past half-way counts).

const ACTIONS: Array[String] = ["rhythm_lane_1", "rhythm_lane_2", "rhythm_lane_3", "rhythm_lane_4", "rhythm_lane_5"]
const KEY_NAMES: Array[String] = ["D", "F", "SPACE", "J", "K"]
const PAD_NAMES: Array[String] = ["LT", "LB", "A", "RB", "RT"]
const DEADZONE := 0.5

var _held := PackedByteArray([0, 0, 0, 0, 0])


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
		var pad: InputEvent
		match i:
			0:
				pad = _axis(JOY_AXIS_TRIGGER_LEFT)
			1:
				pad = _button(JOY_BUTTON_LEFT_SHOULDER)
			2:
				pad = _button(JOY_BUTTON_A)
			3:
				pad = _button(JOY_BUTTON_RIGHT_SHOULDER)
			4:
				pad = _axis(JOY_AXIS_TRIGGER_RIGHT)
		InputMap.action_add_event(action, pad)


static func _axis(axis: JoyAxis) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = -1   # any controller
	e.axis = axis
	e.axis_value = 1.0
	return e


static func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1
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


func release_all() -> void:
	_held.fill(0)
