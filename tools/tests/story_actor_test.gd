extends SceneTree
## (Nov 25, 2026) The Basher Park story's 3D cast playing library clips
## (Rauel Q27): each test clip on the Vice Dean and T-Henny loads, no elbow,
## forearm or hand ends up inside the body (more than 1 cm at real size),
## "stand" clips keep the lower foot on the ground, idles loop and gestures
## don't.
##   godot --headless --path . -s res://tools/tests/story_actor_test.gd
const LIB := "res://assets/animations/story/test.res"
const WHO := ["vice_dean", "thenny"]
const LOOPS := ["Breathing Idle", "Talking (General Conversation)", "Swagger Walk (Walking With A Swagger)"]
const ONCE := ["Pointing (Pointing With Arm Bent)", "Cheering (Male Cheering With Two Fists Pump)"]
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var lib := load(LIB) as AnimationLibrary
	check(lib != null and lib.get_animation_list().size() == 10, "the test clip set has 10 clips")
	check(StoryActor.key("Male Dynamic Pose (Floating, Left Leg Bent, Hands Spread)") == "Male_Dynamic_Pose_Floating_Left_Leg_Bent_Hands_Spread", "list names turn into clip names")
	for id in WHO:
		var a := StoryActor.make(id)
		check(a != null, "%s: has a model" % id)
		if a == null:
			continue
		root.add_child(a)
		a.use(LIB)
		check(a._body.size() == StoryActor.SLICES and a._arm_r > 0.0, "%s: body measured" % id)
		for k in lib.get_animation_list():
			var title := str((lib.get_animation(k) as Animation).get_meta("title"))
			var out := a.retarget(str(k))
			check(out != null and out.get_track_count() > 50, "%s %s: plays" % [id, title])
			check(float(a.stats.after) <= 0.01, "%s %s: arms clear of the body (before %.3f m, after %.3f m, %d/%d frames hit)" % [id, title, a.stats.before, a.stats.after, a.stats.hit_frames, a.stats.frames])
			if str(out.get_meta("kind", "")) == "stand":
				check(float(a.stats.feet) <= 0.01, "%s %s: feet on the ground (%.3f m)" % [id, title, a.stats.feet])
		for title in LOOPS:
			check(a.play(title).loop_mode == Animation.LOOP_LINEAR, "%s %s: loops" % [id, title])
		for title in ONCE:
			check(a.play(title).loop_mode == Animation.LOOP_NONE, "%s %s: plays once" % [id, title])
		var height: float = a._mpos(a.bone("Head")).y * a._model.scale.y
		check(height > 2.5 * float(TripoDancer.HEIGHT_CM[id]) / 178.0 and height < 4.5 * float(TripoDancer.HEIGHT_CM[id]) / 178.0, "%s: sized to the park (head at %.2f m)" % [id, height])
	print("STORY ACTOR TEST: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(0 if fails == 0 else 1)
