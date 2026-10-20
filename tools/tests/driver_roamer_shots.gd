extends SceneTree
## Driver select's little pixel driver (Oct 20): opens the screen, moves the
## cursor (left) now and then, and saves the whole screen at a few moments plus the
## corner under the grid every half second (OUT/corner_NNN.png). Needs a renderer:
##   xvfb-run -a -s "-screen 0 800x450x24" godot --path . --fixed-fps 30 \
##     --resolution 800x450 --rendering-method gl_compatibility \
##     -s res://tools/tests/driver_roamer_shots.gd
## env: OUT (folder, default /tmp/driver_roamer), SECONDS (default 30).
var f := 0
var out := ""
var secs := 30


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/driver_roamer"
	secs = int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 30
	DirAccess.make_dir_recursive_absolute(out)
	RaceSetup.mode = "race"
	change_scene_to_file("res://scenes/driver_select.tscn")


func _press(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)


func _process(_d: float) -> bool:
	f += 1
	if f % 450 == 200:
		_press("ui_left", true)
	if f % 450 == 202:
		_press("ui_left", false)
	if f in [60, 205, 400]:
		root.get_texture().get_image().save_png(out.path_join("full_%04d.png" % f))
	if f % 15 == 0:
		var img := root.get_texture().get_image()
		var sx := img.get_width() / 1600.0
		var r := Rect2i(Vector2i(Vector2(20, 620) * sx), Vector2i(Vector2(740, 240) * sx))
		img.get_region(r).save_png(out.path_join("corner_%04d.png" % f))
	return f > secs * 30
