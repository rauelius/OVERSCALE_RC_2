extends SceneTree
## (Nov 25, 2026) A still of the Basher Park Story in a park: the missions
## before `mission` marked done, the car driven up to its giver, the shot
## taken while their first line plays (the talking box and the camera cut),
## for overlap checks.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/basher_story_still.gd -- PARK MISSION OUT.png [--free]
## --free: the driving view near the giver instead (no talking); with
## --far the car starts 120 m off, facing away (the NEXT line, arrow, beam).
## --pause: the pause menu with its help (after the mission's lines).
## --spark: Spark Powers on, once the mission is running.
## (Nov 26) --who=ID: drive up to that cast member (a cameo, a bonus giver);
## --from=X,Y,Z: the car's start relative to them; --ms=N: the shot N ms
## into the talking (default 1500).
var args := OS.get_cmdline_user_args()
var t := 0
var park: BasherStoryPark
var shot_at := -1
var talk_ms := -1
var paused_at := -1


func _initialize() -> void:
	BasherStory.save_path = "user://basher_story_still.json"
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	BasherStory.reload_save()
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(0)
	BasherStory.driver = "chase"
	var pk: String = args[0]
	var r := BasherStory.park_rec(pk)
	for m: Dictionary in BasherStoryPark.PARKS[pk].missions:
		if str(m.id) == args[1]:
			break
		(r.done as Array).append(str(m.id))
	for p in BasherStory.ORDER:
		if p == pk:
			break
		BasherStory.park_rec(str(p))["finished"] = true
	BasherStory.play_park(pk)


func _process(_d: float) -> bool:
	t += 1
	if park == null:
		park = current_scene.find_child("BasherStoryPark", true, false) as BasherStoryPark if current_scene else null
		return t > 3000
	if not park._hooked:
		return false
	if shot_at < 0:
		var m := park._next_mission()
		var a: Node3D = park.actors.get(str((m.cast[0] as Array)[0]))
		var who := _arg("--who")
		if who != "":
			a = park.actors.get(who)
		var c := park.car()
		var from := Vector3(9, 0.6, 3) if not args.has("--free") else Vector3(-18, 0.8, 4)
		if args.has("--far"):
			from = Vector3(-120, 0.8, 30)
		if _arg("--from") != "":
			var v := _arg("--from").split(",")
			from = Vector3(float(v[0]), float(v[1]), float(v[2]))
		c.global_position = a.global_position + from
		c.look_at(a.global_position + Vector3(0, 0.6, 0), Vector3.UP)
		if args.has("--away"):
			c.rotate_y(PI * 0.6)
		c.velocity = Vector3.ZERO
		if args.has("--free"):
			BasherStoryPark.test_fast = false
			park._away_needed = true
		shot_at = t + 60
	# The shot: 1.5 s into the talking (or 1 s after arriving with --free).
	if not args.has("--free") and park.state == "talk" and talk_ms < 0:
		talk_ms = Time.get_ticks_msec()
	var ms := int(_arg("--ms")) if _arg("--ms") != "" else 1500
	var ready := (talk_ms > 0 and Time.get_ticks_msec() - talk_ms > ms) if not args.has("--free") else (shot_at > 0 and t >= shot_at)
	if (args.has("--pause") or args.has("--spark")) and not args.has("--free"):
		# Wait for the mission to run (the lines skipped), then pause / spark.
		if park.state == "talk":
			park._queue.clear()
			park._line = []
			park._voice.stop()
		ready = false
		if park.state == "active" and talk_ms > 0:
			if args.has("--spark") and not BasherHelp.spark_on:
				BasherHelp.spark_on = true
				talk_ms = Time.get_ticks_msec()
			elif args.has("--pause") and paused_at < 0:
				park.sm.call("_pause_menu")
				paused_at = Time.get_ticks_msec()
			ready = Time.get_ticks_msec() - (paused_at if paused_at > 0 else talk_ms) > 1200
	if ready:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(args[2])
		if FileAccess.file_exists(BasherStory.save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
		return true
	return false


func _arg(k: String) -> String:
	for x in args:
		if str(x).begins_with(k + "="):
			return str(x).get_slice("=", 1)
	return ""
