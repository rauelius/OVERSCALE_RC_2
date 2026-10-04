extends SceneTree
## Screenshot of the track select. Args: [focus index] [mode]
var f := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 1: RaceSetup.mode = a[1]
	if a.size() > 0: load("res://scripts/level_select.gd").set("last_selected", int(a[0]))
	change_scene_to_file("res://scenes/level_select.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/select_%s.png" % (OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "0"))
		return true
	return false
