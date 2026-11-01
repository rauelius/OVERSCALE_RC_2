extends SceneTree
## Screenshots of the 3D Summers Brew stage test (Nov 1): a song started on
## it, shots at FRAMES, then a "won" finish (everyone dances).
##   RHYTHM_BAND=lucius_jozi,tyrone,amelia xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 -s res://tools/tests/stage3d_shots.gd -- <out dir> [song] [lead]
## Prints STAGE3D lineup ... and SHOT lines; the 3D choice is put back after.

var out := "/tmp"
var f := 0
var was := false
const FRAMES := [90, 150, 240]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	was = RhythmSave.stage_3d()
	RhythmSave.set_stage_3d(true)
	RhythmSession.song_id = a[1] if a.size() > 1 else "race"
	RhythmSession.lead_id = a[2] if a.size() > 2 else "chase"
	RhythmSession.start_time = 20.0
	change_scene_to_file(RhythmSession.GAME_SCENE)


func _process(_d: float) -> bool:
	f += 1
	var g := current_scene
	if f == 30 and g:
		var b = g.get("band")
		print("STAGE3D lineup ", b.lineup() if b and b.has_method("lineup") else "none")
	if f == 60 and OS.get_environment("CAM") != "" and g and g.get("band"):
		# CAM="x,y,z;tx,ty,tz": a fixed close-up.
		var v := OS.get_environment("CAM").split(";")
		var a := v[0].split(",")
		var b := v[1].split(",")
		var st = g.get("band")
		st.hold_camera = true
		st._cam.look_at_from_position(Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(b[0]), float(b[1]), float(b[2])))
		g.get("_highway").visible = false
	if f in FRAMES:
		root.get_texture().get_image().save_png("%s/stage_%d.png" % [out, f])
		print("SHOT ", f)
	if f == FRAMES[-1] + 2 and g and g.get("band"):
		g.get("band").finish(true)
	if f == FRAMES[-1] + 90:
		root.get_texture().get_image().save_png("%s/stage_win.png" % out)
		print("SHOT win")
		RhythmSave.set_stage_3d(was)
		quit()
	return false
