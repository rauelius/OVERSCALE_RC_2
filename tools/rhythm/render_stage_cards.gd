extends SceneTree
## (Nov 22, Rauel: design/nov22-lounge-stages.md, Q30) The stage picker's
## pictures, rendered from the game: a band playing on the stage, seen from
## the venue's card_cam, saved to assets/ui/rhythm/stages/<id>.jpg (960x540).
##   xvfb-run -a -s "-screen 0 960x540x24" godot --path . --resolution 960x540 --rendering-driver opengl3 --fixed-fps 30 -s res://tools/rhythm/render_stage_cards.gd -- <stage id> [out.jpg]

var id := "summers_brew"
var out := ""
var st: RhythmStage3D
var f := 0
var t := 24.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	id = a[0] if a.size() > 0 else id
	out = a[1] if a.size() > 1 else ProjectSettings.globalize_path("res://assets/ui/rhythm/stages/%s.jpg" % id)
	RhythmSession.start_time = 20.0
	var chart := RhythmChart.load_song("race")
	st = RhythmStage3D.new()
	st.venue_id = id
	root.add_child(st)
	st.setup(chart, "chase", ["lucius_jozi", "tyrone", "amelia"])


func _process(d: float) -> bool:
	f += 1
	t += d
	st.update(t, d, false)
	if f == 60:
		st.hold_camera = true
		var c: Array = st.venue.card_cam
		st._cam.look_at_from_position(c[0], c[1])
	if f == 150:
		var img := root.get_texture().get_image()
		if img.get_width() != 960:
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(out, 0.86)
		print("CARD ", out)
		quit()
	return false
