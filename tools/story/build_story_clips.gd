extends SceneTree
## (Nov 25, 2026) Rauel's animation library clips for the Basher Park story,
## into one small clip set per park (Rauel: "Only the clips used", "One per
## park"). StoryActor puts them onto each cast model when played.
##   godot --headless --path . -s res://tools/story/build_story_clips.gd -- <set>
## Reads design/story/basher_clips_<set>.tsv (name, file, kind, loop); the
## file column is the list name with every run of other characters made "_". The
## files are copied by hand from G:\Claude-Code\3D Animations 2026 into
## assets/animations/story_src/ (not committed; the raw files aren't shared)
## and imported once. Writes assets/animations/story/<set>.res.
##
## Each clip keeps its rotation tracks and the hips' position, with the hips'
## steady drift across the ground taken out, so walks and falls stay on the
## spot (Rauel Q9: "In place; the game moves them"). Meta on each clip: "rig"
## (the source skeleton, in the library's "rigs"), "loop" and "kind" (stand:
## feet kept on the ground; sit: left as made; free: never below the ground).

const SRC := "res://assets/animations/story_src/"
const OUT_DIR := "res://assets/animations/story/"


func _rig(s: Node, sk: Skeleton3D) -> Dictionary:
	var names: Array = []
	var parents: Array = []
	var rest: Array = []
	for b in sk.get_bone_count():
		names.append(sk.get_bone_name(b))
		parents.append(sk.get_bone_parent(b))
		rest.append(sk.get_bone_rest(b))
	# The skeleton's place inside the file (turns and scale), so the clip can
	# be read the same way on any model.
	var xf := Transform3D.IDENTITY
	var n: Node = sk
	while n != s and n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return {"names": names, "parents": parents, "rest": rest, "xf": xf}


func _clean(a: Animation, root_bone: String) -> Animation:
	var out := Animation.new()
	out.length = a.length
	for t in a.get_track_count():
		var bone := str(a.track_get_path(t)).get_slice(":", 1)
		var ty := a.track_get_type(t)
		if not (ty == Animation.TYPE_ROTATION_3D or (ty == Animation.TYPE_POSITION_3D and bone == root_bone)):
			continue
		var n := out.add_track(ty)
		out.track_set_path(n, NodePath("Skeleton3D:" + bone))
		out.track_set_interpolation_type(n, a.track_get_interpolation_type(t))
		var keys := a.track_get_key_count(t)
		var first = a.track_get_key_value(t, 0) if keys > 0 else null
		var last = a.track_get_key_value(t, keys - 1) if keys > 0 else null
		for k in keys:
			var v = a.track_get_key_value(t, k)
			var time := a.track_get_key_time(t, k)
			if ty == Animation.TYPE_POSITION_3D and keys > 1:
				# The steady drift goes; the sway stays.
				var drift: Vector3 = (last - first) * (time / maxf(a.length, 0.001))
				v = v - Vector3(drift.x, 0.0, drift.z) - Vector3(first.x, 0.0, first.z)
			out.track_insert_key(n, time, v)
	return out


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var set_name: String = args[0] if args.size() > 0 else "test"
	var f := FileAccess.open("res://design/story/basher_clips_%s.tsv" % set_name, FileAccess.READ)
	if f == null:
		push_error("no clip list for " + set_name)
		quit(1)
		return
	var lib := AnimationLibrary.new()
	var rigs := {}
	var header := true
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or header:
			header = false
			continue
		var c := line.split("\t")
		var path := SRC + c[1] + ".fbx"
		if not ResourceLoader.exists(path):
			push_error("missing " + path)
			quit(1)
			return
		var s := (load(path) as PackedScene).instantiate()
		var sk := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var ap := s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var rig_id := "lib_" + str(sk.get_bone_count())
		if not rigs.has(rig_id):
			rigs[rig_id] = _rig(s, sk)
		var clip := ""
		for a in ap.get_animation_list():
			if str(a) != "RESET":
				clip = str(a)
		var out := _clean(ap.get_animation(clip), sk.get_bone_name(0))
		out.set_meta("rig", rig_id)
		out.set_meta("loop", c[3] == "1")
		out.set_meta("kind", c[2])
		out.set_meta("title", c[0])
		# (Commas aren't allowed in clip names, so the file's name is used:
		# StoryActor.key() turns a list name into it.)
		lib.add_animation(c[1], out)
		s.free()
	lib.set_meta("rigs", rigs)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var out_path := OUT_DIR + set_name + ".res"
	print("clips ", lib.get_animation_list().size(), " -> ", out_path, " ", ResourceSaver.save(lib, out_path))
	quit()
