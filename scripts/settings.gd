extends Node
## Player settings: volume levels and button mapping. Registered as the
## autoload "Settings". Loads from user://settings.cfg at startup and applies
## right away; the Settings menu (settings_menu.gd) changes and saves them.

const FILE := "user://settings.cfg"

## Volume sliders: setting name -> audio bus.
const VOLUMES := {"master": "Master", "music": "Music", "sfx": "SFX", "ambience": "Ambience"}
const VOLUME_LABELS := {"master": "Master", "music": "Music", "sfx": "Sound effects", "ambience": "Ambience (crowd, wind)"}

## Actions you can remap, in menu order, with their labels.
const ACTIONS := [
	["accelerate", "Drive"],
	["brake", "Brake / reverse"],
	["steer_left", "Steer left"],
	["steer_right", "Steer right"],
	["drift", "Drift (tap in the air: slam)"],
	["boost", "Boost"],
	["jump", "Jump (again in the air: hover)"],
	["use_item", "Use item"],
	["aim_back", "Fire backward (hold)"],
	["aim_ahead", "Throw ahead (hold: balloon, gum drop)"],
	["pitch_down", "Flip forward (in the air)"],
	["pitch_up", "Flip backward (in the air)"],
	["dump_item", "Drop item (throw it away)"],
	["reset", "Reset to the track"],
	["look_back", "Look back (hold)"],
	["cam_left", "Camera: swing left"],
	["cam_right", "Camera: swing right"],
	["pause", "Pause"],
]

const PAD_BUTTONS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "Left stick click", JOY_BUTTON_RIGHT_STICK: "Right stick click",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}

## 0..100 for each slider.
var volume := {"master": 100.0, "music": 100.0, "sfx": 100.0, "ambience": 100.0}
## The race announcer ("3, 2, 1, go!", "you win"). "off", "male" or "female".
var announcer := "male"
## Basher Park's camera when you flip: "watch" (it stays upright and you see
## the car flip) or "follow" (it turns over with the car).
var basher_cam := "watch"


func announcer_on() -> bool:
	return announcer != "off"
var _bus_base_db := {}   # each bus's own level from the project (100% = this)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in VOLUMES:
		var i := AudioServer.get_bus_index(VOLUMES[key])
		_bus_base_db[key] = AudioServer.get_bus_volume_db(i) if i >= 0 else 0.0
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	for key in volume:
		volume[key] = clampf(float(cfg.get_value("audio", key, volume[key])), 0.0, 100.0)
	apply_volumes()
	announcer = str(cfg.get_value("audio", "announcer", announcer))
	basher_cam = str(cfg.get_value("gameplay", "basher_cam", basher_cam))
	if cfg.has_section("controls"):
		for action in cfg.get_section_keys("controls"):
			if InputMap.has_action(action):
				var codes: Array = cfg.get_value("controls", action, [])
				_set_events(action, codes)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)   # keep the other sections (the garage's car, ...)
	for key in volume:
		cfg.set_value("audio", key, volume[key])
	cfg.set_value("audio", "announcer", announcer)
	cfg.set_value("gameplay", "basher_cam", basher_cam)
	if cfg.has_section("controls"):
		cfg.erase_section("controls")
	var defaults := _default_events()
	for pair in ACTIONS:
		var action: String = pair[0]
		var now := _codes(InputMap.action_get_events(action))
		if now != defaults.get(action, []):
			cfg.set_value("controls", action, now)
	cfg.save(FILE)


# ------------------------------------------------------------ volume

func set_volume(key: String, value: float) -> void:
	volume[key] = clampf(value, 0.0, 100.0)
	apply_volumes()


func apply_volumes() -> void:
	for key in VOLUMES:
		var i := AudioServer.get_bus_index(VOLUMES[key])
		if i < 0:
			continue
		var v: float = volume[key] / 100.0
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, float(_bus_base_db.get(key, 0.0)) + linear_to_db(maxf(v, 0.001)))


# ------------------------------------------------------------ controls

## Replace an action's keyboard (pad = false) or controller (pad = true)
## binding with `event`, keeping the other kind as it is.
func rebind(action: String, event: InputEvent, pad: bool) -> void:
	var keep: Array[InputEvent] = []
	for e in InputMap.action_get_events(action):
		if _is_pad(e) != pad:
			keep.append(e)
	InputMap.action_erase_events(action)
	for e in keep:
		InputMap.action_add_event(action, e)
	InputMap.action_add_event(action, _clean(event))


func reset_controls() -> void:
	InputMap.load_from_project_settings()


## What's bound to an action, as text: keyboard or controller side.
func binding_text(action: String, pad: bool) -> String:
	var names: Array[String] = []
	for e in InputMap.action_get_events(action):
		if _is_pad(e) == pad:
			names.append(event_name(e))
	return ", ".join(names) if not names.is_empty() else "—"


static func event_name(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		if k.physical_keycode != KEY_NONE:
			return OS.get_keycode_string(k.physical_keycode)
		return OS.get_keycode_string(k.keycode)
	if e is InputEventJoypadButton:
		return PAD_BUTTONS.get((e as InputEventJoypadButton).button_index, "Button %d" % (e as InputEventJoypadButton).button_index)
	if e is InputEventJoypadMotion:
		var m := e as InputEventJoypadMotion
		var neg := m.axis_value < 0.0
		match m.axis:
			JOY_AXIS_LEFT_X: return "Left stick " + ("left" if neg else "right")
			JOY_AXIS_LEFT_Y: return "Left stick " + ("up" if neg else "down")
			JOY_AXIS_RIGHT_X: return "Right stick " + ("left" if neg else "right")
			JOY_AXIS_RIGHT_Y: return "Right stick " + ("up" if neg else "down")
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
		return "Axis %d" % m.axis
	if e is InputEventMouseButton:
		return "Mouse %d" % (e as InputEventMouseButton).button_index
	return e.as_text()


static func _is_pad(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion


## A plain copy of an event for the input map (any device, no pressure).
static func _clean(e: InputEvent) -> InputEvent:
	if e is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = (e as InputEventKey).physical_keycode if (e as InputEventKey).physical_keycode != KEY_NONE else (e as InputEventKey).keycode
		return k
	if e is InputEventJoypadButton:
		var b := InputEventJoypadButton.new()
		b.button_index = (e as InputEventJoypadButton).button_index
		b.device = -1
		return b
	if e is InputEventJoypadMotion:
		var m := InputEventJoypadMotion.new()
		m.axis = (e as InputEventJoypadMotion).axis
		m.axis_value = 1.0 if (e as InputEventJoypadMotion).axis_value > 0.0 else -1.0
		m.device = -1
		return m
	return e


# Saved form: "key:<physical keycode>", "btn:<index>", "axis:<axis>:<+1/-1>".
static func _codes(events: Array) -> Array:
	var out := []
	for e in events:
		if e is InputEventKey:
			var k := e as InputEventKey
			out.append("key:%d" % (k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode))
		elif e is InputEventJoypadButton:
			out.append("btn:%d" % (e as InputEventJoypadButton).button_index)
		elif e is InputEventJoypadMotion:
			var m := e as InputEventJoypadMotion
			out.append("axis:%d:%d" % [m.axis, 1 if m.axis_value > 0.0 else -1])
	return out


func _set_events(action: String, codes: Array) -> void:
	InputMap.action_erase_events(action)
	for c in codes:
		var parts := str(c).split(":")
		var e: InputEvent = null
		match parts[0]:
			"key":
				var k := InputEventKey.new()
				k.physical_keycode = int(parts[1]) as Key
				e = k
			"btn":
				var b := InputEventJoypadButton.new()
				b.button_index = int(parts[1]) as JoyButton
				b.device = -1
				e = b
			"axis":
				var m := InputEventJoypadMotion.new()
				m.axis = int(parts[1]) as JoyAxis
				m.axis_value = float(parts[2])
				m.device = -1
				e = m
		if e:
			InputMap.action_add_event(action, e)


func _default_events() -> Dictionary:
	var out := {}
	for pair in ACTIONS:
		var setting = ProjectSettings.get_setting("input/" + pair[0])
		out[pair[0]] = _codes(setting["events"]) if setting else []
	return out
