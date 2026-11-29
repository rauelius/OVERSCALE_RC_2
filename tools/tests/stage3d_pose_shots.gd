extends SceneTree
## The 3D Summers Brew stage and its show on their own (no song, no clock:
## 110 bpm, a made-up chart that gets busier), photographed in each of the
## camera director's shots: the opening, a sweep, the four close-ups, the
## tracking, high, behind and push-in shots, a boost, and the ending.
##   RHYTHM_BAND=chase,lucius_jozi,tyrone,amelia xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 -s res://tools/tests/stage3d_pose_shots.gd -- <out dir>
## Prints STAGE3D lineup and SHOT <name> lines.
var out := "/tmp"
var st: RhythmStage3D
var f := 0
var t := 0.0
var plan: Array = [["opening", ""], ["sweep", "sweep"], ["solo_1", "solo"], ["solo_2", "solo"], ["solo_3", "solo"], ["solo_4", "solo"],
	["track", "track"], ["high", "high"], ["behind", "behind"], ["group_in", "group_in"], ["boost", "boost"], ["ending", "end"]]
var step := 0
const EACH := 26


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	var band := Array(OS.get_environment("RHYTHM_BAND").split(",", false))
	if band.is_empty():
		band = ["chase", "lucius_jozi", "tyrone", "amelia"]
	var c := RhythmChart.new()
	c.bpm = 110.0
	# (Quiet at first, busier later: the mood follows.)
	for i in 400:
		c.notes.append({"t": 2.0 + i * (0.6 if i < 40 else 0.15), "lane": i % 5})
	RhythmSession.start_time = 1.0
	st = RhythmStage3D.new()
	st.venue_id = OS.get_environment("RHYTHM_VENUE")   # (Nov 29: "" = the last pick)
	root.add_child(st)
	st.setup(c, str(band[0]), band.slice(1))
	print("STAGE3D lineup ", st.lineup())


func _shot(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("SHOT ", n)


func _process(_d: float) -> bool:
	f += 1
	t += 1.0 / 30.0
	# (After the opening, jump ahead to the busy part.)
	var song_t := t if step == 0 else t + 20.0
	st.update(song_t, 1.0 / 30.0, plan[step][1] == "boost")
	if f % EACH == 0:
		_shot(str(plan[step][0]))
		step += 1
		if step >= plan.size():
			quit()
			return false
		var k := str(plan[step][1])
		if k == "boost":
			st.on_boost()
			st.on_hit(100)
		elif k == "end":
			st.finish(true)
		elif k != "":
			st.show._cut(k)
	return false
