class_name FlagBackdrop
extends ColorRect
## (Nov 16, Rauel) The main menu's background on Android: an orange and
## black checkered flag waving across the screen, with a dim checker wall
## scrolling slower behind it. It replaces the race replays (MenuFootage),
## which took a while to load on the phone. One full-screen shader, no 3D.
## On PC the replays stay; `-- --flag-menu` shows this one there to look at.


static func wanted() -> bool:
	return OS.has_feature("mobile") or "--flag-menu" in OS.get_cmdline_user_args()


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
