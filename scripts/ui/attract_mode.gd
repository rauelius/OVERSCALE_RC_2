class_name AttractMode
extends CanvasLayer
## (Nov 21, Rauel) The main menu's attract mode, like an arcade cabinet:
## after IDLE seconds with no button, key, stick or mouse, the menu fades
## through black into the replays (MenuFootage: racing, BattlesVille and
## WheelBall shuffled, CLIP seconds each), with the logo, a blinking
## "PRESS ANY BUTTON" and the mode and place for a few seconds when each one
## starts. The main menu's song carries on. Any press fades back to the menu
## (and doesn't pick anything); the replays are freed. PC only (phones keep
## the flag menu: the replays load slowly there).

const IDLE := 30.0
const FADE := 0.75
const CLIP := 25.0
const CAPTION_TIME := 5.0

var state := "off"            ## off, in, on, out
var idle := 0.0
var _black: ColorRect
var _box: SubViewportContainer
var _vp: SubViewport
var _footage: MenuFootage
var _ui: Control
var _press: Label
var _caption: Label
var _caption_t := 0.0
var _t := 0.0


static func wanted() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless" and not "--no-attract" in OS.get_cmdline_user_args()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)


func _input(event: InputEvent) -> void:
	if not _counts(event):
		return
	idle = 0.0
	if state != "off":
		get_viewport().set_input_as_handled()   # (the press doesn't pick anything)
		if state == "on" or state == "in":
			state = "out"
			_t = 0.0


func _counts(event: InputEvent) -> bool:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		return event.is_pressed()
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > 0.35
	if event is InputEventMouseMotion:
		return (event as InputEventMouseMotion).relative.length() > 3.0
	return false


func _process(delta: float) -> void:
	_t += delta
	match state:
		"off":
			idle += delta
			if idle >= IDLE:
				start()
		"in":
			_black.color.a = minf(_t / FADE, 1.0)
			if _t >= FADE and _footage == null:
				_build()
			# Up once the first place is on screen (MenuFootage keeps its own
			# black until then).
			if _footage and _footage.fade and _footage.fade.color.a < 0.99:
				_black.color.a = 0.0
				state = "on"
		"on":
			_press.modulate.a = 0.35 + 0.65 * absf(sin(_t * 2.2))
			if _caption_t > 0.0:
				_caption_t -= delta
				_caption.modulate.a = clampf(_caption_t, 0.0, 1.0)
		"out":
			_black.color.a = maxf(_black.color.a, minf(_t / FADE, 1.0))
			if _t >= FADE:
				_free_footage()
				state = "back"
				_t = 0.0
		"back":
			_black.color.a = maxf(1.0 - _t / FADE, 0.0)
			if _t >= FADE:
				state = "off"
				idle = 0.0


func start() -> void:
	if state != "off":
		return
	state = "in"
	_t = 0.0


func _build() -> void:
	_box = SubViewportContainer.new()
	_box.stretch = true
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	move_child(_box, 0)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.audio_listener_enable_3d = false
	var rv := get_viewport()
	_vp.msaa_3d = rv.msaa_3d
	_vp.screen_space_aa = rv.screen_space_aa
	_vp.scaling_3d_scale = rv.scaling_3d_scale
	_box.add_child(_vp)
	_footage = MenuFootage.new()
	_footage.all_modes = true
	_footage.cycle = CLIP
	_vp.add_child(_footage)
	_footage.clip_started.connect(_on_clip)
	_footage.fade.color.a = 1.0
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	move_child(_ui, 1)
	_ui.add_child(_footage.fade)
	PRUI.logo(_ui, Vector2(40, 16), 0.8)
	_press = PRUI.label(_ui, "PRESS ANY BUTTON", 40, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_press.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_press.offset_left = -400
	_press.offset_right = 400
	_press.offset_top = -120
	_press.offset_bottom = -70
	_press.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_press.add_theme_constant_override("outline_size", 10)
	_caption = PRUI.label(_ui, "", 26, "heavy", Color(1, 1, 1, 0.95))
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.offset_left = 40
	_caption.offset_right = 900
	_caption.offset_top = -64
	_caption.offset_bottom = -30
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.modulate.a = 0.0


## "RACING  ·  Berlin Turnpike" for a few seconds when each place starts.
func _on_clip(place: Dictionary) -> void:
	_caption.text = caption_for(place)
	_caption_t = CAPTION_TIME
	_caption.modulate.a = 1.0


static func caption_for(place: Dictionary) -> String:
	var id := str(place.get("id", ""))
	match str(place.get("kind", "")):
		"battle":
			var nm := id.capitalize()
			for a in load("res://scripts/battle/battle_select.gd").ARENAS:
				if str(a.id) == id:
					nm = str(a.name)
			return "BATTLESVILLE  ·  " + nm
		"wheelball":
			return "WHEELBALL  ·  VIM Stadium"
	return "RACING  ·  " + str(TrackCatalog.find(id).get("name", id.capitalize()))


func _free_footage() -> void:
	if _box:
		_box.queue_free()
	if _ui:
		_ui.queue_free()
	if _footage and _footage.fade and is_instance_valid(_footage.fade):
		_footage.fade.queue_free()
	_box = null
	_vp = null
	_footage = null
	_ui = null
