class_name FlagBackdrop
extends ColorRect
## (Nov 16, Rauel) The main menu's background: an orange and black
## checkered flag waving across the screen, with a dim checker wall
## scrolling slower behind it. One full-screen shader, no 3D. It replaced
## the race replays (MenuFootage), first on Android (they loaded slowly
## there), then everywhere (Rauel: "the PC version does hang with that car
## intro, and the flag looks better"). `-- --replay-menu` brings the
## replays back on PC, to compare.


static func wanted() -> bool:
	return not "--replay-menu" in OS.get_cmdline_user_args()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flag_backdrop.gdshader")
	material = m
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if size.y > 0.0:
		(material as ShaderMaterial).set_shader_parameter("aspect", size.x / size.y)
