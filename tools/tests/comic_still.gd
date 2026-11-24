extends SceneTree
## (Nov 24) Stills of a pre-cup vignette: a panel with its text box, and the
## star swipe halfway into the next panel.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/comic_still.gd -- <scene id> <line from 1> <out_line.png> <out_swipe.png>
var f := 0
var a: PackedStringArray
var _t := 0.0


func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	Cinematics.queue = [{"scene": a[0]}]
	Cinematics.active = true
	change_scene_to_file("res://scenes/story.tscn")


func _shot(path: String) -> void:
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(path)
	print("SHOT ", path)


func _process(d: float) -> bool:
	f += 1
	var sp := current_scene
	if f == 10:
		sp.set("_li", int(a[1]) - 2)
		sp.call("_next_line")
	if f == 60:
		sp.set("_typing", false)
		(sp.get("_text") as Label).visible_ratio = 1.0
	if f == 70:
		_shot(a[2])
		# On to the next panel, with the star.
		var li := int(a[1]) - 1
		sp.set("_li", (li / 3) * 3 + 2)
		sp.set("_swipe_mode", -1)
		sp.call("_next_line")
		((sp.get("_swipe") as ColorRect).material as ShaderMaterial).set_shader_parameter("mode", 4)
		_t = 0.0
	if f > 70:
		_t += d
		var st: Array = sp.call("swipe_state")
		if float(st[2]) >= 0.2:
			var tw: Tween = sp.get("_swipe_tween")
			if tw:
				tw.kill()
			_shot(a[3])
			print("SWIPE ", st)
			quit()
	if f > 400:
		quit()
	return false
