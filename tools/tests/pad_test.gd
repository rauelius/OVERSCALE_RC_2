extends SceneTree
## Simulates a controller: D-pad in the menu, A to start, Start to pause,
## B to resume, Start + D-pad + A to pick "Main menu".
var f := 0
var log := []
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	e.device = 0
	Input.parse_input_event(e)
func tap(button: JoyButton) -> void:
	pad(button, true)
func focus() -> String:
	var c := root.get_viewport().gui_get_focus_owner()
	return (c as Button).text if c is Button else "none"
func _process(_d: float) -> bool:
	f += 1
	match f:
		10: print("menu focus: ", focus()); tap(JOY_BUTTON_DPAD_DOWN)
		11: pad(JOY_BUTTON_DPAD_DOWN, false)
		14: print("after D-pad down: ", focus()); tap(JOY_BUTTON_DPAD_UP)
		15: pad(JOY_BUTTON_DPAD_UP, false)
		18: print("after D-pad up: ", focus()); tap(JOY_BUTTON_A)
		19: pad(JOY_BUTTON_A, false)
		40: print("A pressed -> scene: ", current_scene.name)
		60: tap(JOY_BUTTON_START)
		61: pad(JOY_BUTTON_START, false)
		64: print("Start -> paused: ", paused, " focus: ", focus())
		66: tap(JOY_BUTTON_B)
		67: pad(JOY_BUTTON_B, false)
		70: print("B -> paused: ", paused)
		72: tap(JOY_BUTTON_START)
		73: pad(JOY_BUTTON_START, false)
		76: tap(JOY_BUTTON_DPAD_DOWN)
		77: pad(JOY_BUTTON_DPAD_DOWN, false)
		79: tap(JOY_BUTTON_DPAD_DOWN)
		80: pad(JOY_BUTTON_DPAD_DOWN, false)
		83: print("pause menu focus: ", focus()); tap(JOY_BUTTON_A)
		84: pad(JOY_BUTTON_A, false)
		110:
			print("A on Main menu -> scene: ", current_scene.name, " paused: ", paused)
			return true
	return false
