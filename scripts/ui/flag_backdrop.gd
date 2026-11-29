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


## (Nov 28, Rauel Q29-Q32) Each mode's page recolours the flag (the main
## menu and its options keep the orange), the new colour sweeping across.
const ORANGE := Color(1.0, 0.46, 0.07)
const MODE_COLORS := {
	"racing": Color(0.96, 0.96, 0.96),        # white (the squares stay black)
	"battle": Color(0.62, 0.04, 0.05),        # blood red
	"basher": Color(0.76, 0.63, 0.17),        # grungy yellow
	"soccar": Color(0.1, 0.45, 1.0),          # striking blue
	"music": Color(0.47, 0.17, 0.86),         # royal purple
	"music_battles": Color(0.47, 0.17, 0.86),
}
const WAVE_TIME := 0.8
## The colour showing (kept across menu visits: back on a mode's page it's
## already that colour).
static var shown := ORANGE
var _tw: Tween


## The flag's colour for menu page `which` ("" = the main menu).
func set_mode(which: String, instant := false) -> void:
	var to: Color = MODE_COLORS.get(which, ORANGE)
	var m := material as ShaderMaterial
	if _tw:
		_tw.kill()
	if instant or m == null:
		shown = to
		if m:
			m.set_shader_parameter("orange", to)
			m.set_shader_parameter("to_color", to)
			m.set_shader_parameter("progress", 1.0)
		return
	if to.is_equal_approx(shown):
		return
	m.set_shader_parameter("orange", shown)
	m.set_shader_parameter("to_color", to)
	m.set_shader_parameter("progress", 0.0)
	shown = to
	_tw = create_tween()
	_tw.tween_method(func(p: float): m.set_shader_parameter("progress", p), 0.0, 1.0, WAVE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flag_backdrop.gdshader")
	m.set_shader_parameter("orange", shown)
	m.set_shader_parameter("to_color", shown)
	m.set_shader_parameter("progress", 1.0)
	material = m
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if size.y > 0.0:
		(material as ShaderMaterial).set_shader_parameter("aspect", size.x / size.y)
