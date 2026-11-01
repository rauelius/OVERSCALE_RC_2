extends SceneTree
## The 3D Summers Brew stage on its own (no song, no clock: the band plays at
## 110 bpm), photographed from fixed spots: the game's view, close-ups of the
## left and right of the stage, a boost, then the win (everyone dances).
##   RHYTHM_BAND=chase,lucius_jozi,tyrone,amelia xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 -s res://tools/tests/stage3d_pose_shots.gd -- <out dir>
var out := "/tmp"
var st: RhythmStage3D
var f := 0
var t := 0.0
const VIEWS := {
	"left": [Vector3(-2.7, 1.5, -0.6), Vector3(-2.7, 1.0, -3.7)],
	"right": [Vector3(2.9, 1.5, -0.6), Vector3(2.9, 1.0, -4.3)],
}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	var band := Array(OS.get_environment("RHYTHM_BAND").split(",", false))
	if band.is_empty():
		band = ["chase", "lucius_jozi", "tyrone", "amelia"]
	var c := RhythmChart.new()
	c.bpm = 110.0
	st = RhythmStage3D.new()
	root.add_child(st)
	st.setup(c, str(band[0]), band.slice(1))
	print("STAGE3D lineup ", st.lineup())


func _shot(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("SHOT ", n)


func _process(_d: float) -> bool:
	f += 1
	t += 1.0 / 30.0
	st.update(t, 1.0 / 30.0, f > 200 and f < 240)
	if f == 60:
		_shot("game_view")
		st.hold_camera = true
	for k in VIEWS:
		var at: int = {"left": 70, "right": 100}[k]
		if f == at - 4:
			st._cam.look_at_from_position(VIEWS[k][0], VIEWS[k][1])
		if f == at:
			_shot(k)
	if f == 130:
		st.hold_camera = false
	if f == 230:
		_shot("boost")
	if f == 250:
		st.finish(true)
	if f == 330:
		_shot("win")
		quit()
	return false
