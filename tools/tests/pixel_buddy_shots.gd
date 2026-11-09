extends SceneTree
## (Nov 9) The newest pixel drivers, and Rob-E beside Mr. E (PixelActor.BUDDY):
## Mr. E in a row of moves (facing both ways), then Winona and Grey. Saves
## OUT/buddy_NNN.png a few times. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/tests/pixel_buddy_shots.gd
const MOVES := ["idle", "talk", "walk", "jump", "victory", "defeat", "guitar_strum", "drums_beat", "dance_spin", "mic_miss"]
var f := 0
var out := ""


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/pixel_buddy"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.13, 0.16)
	bg.size = Vector2(1600, 900)
	root.add_child(bg)
	for row in 2:
		for i in MOVES.size():
			_actor("mr_e", MOVES[i], Vector2(i * 160, 20 + row * 260), row == 1)
	var others := ["winona", "grey", "lucius_jozi", "thenny"]
	for i in others.size():
		_actor(others[i], "guitar_strum" if i % 2 == 0 else "dance_groove", Vector2(i * 200, 560), false)


func _actor(id: String, m: String, at: Vector2, flipped: bool) -> void:
	var a := PixelActor.new()
	a.position = at
	a.size = Vector2(160, 240)
	a.pixel_scale = 2
	a.flip = flipped
	root.add_child(a)
	a.set_driver(id)
	a.play(m)
	var l := Label.new()
	l.text = "%s %s%s" % [id, m, " (flip)" if flipped else ""]
	l.position = at + Vector2(4, 240)
	l.add_theme_font_size_override("font_size", 12)
	root.add_child(l)


func _process(_d: float) -> bool:
	f += 1
	if f in [20, 60]:
		root.get_texture().get_image().save_png(out.path_join("buddy_%03d.png" % f))
	return f > 62
