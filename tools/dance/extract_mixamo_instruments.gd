extends SceneTree
## The 4 instrument clips of Rauel's Mixamo set (Nov 1, 2026: the 3D Music
## Lounge test at Summers Brew) into their own library, in the same format as
## dances_mixamo.res, for TripoDancer to retarget onto any driver.
##   godot --headless --path . --script res://tools/dance/extract_mixamo_instruments.gd
## Source: assets/animations/dance_src/chase_dances.glb, copied in by hand from
## Assets3 3d-models/chase/chase_dances.glb (not committed).
## Writes assets/animations/instruments_mixamo.res: Guitar_Playing,
## BASS_PLAYING, Playing_Drums (seated) and Microphone1, all loops.

const SRC := "res://assets/animations/dance_src/"
const OUT := "res://assets/animations/instruments_mixamo.res"
const CLIPS := ["BASS_PLAYING", "Guitar_Playing", "Microphone1", "Playing_Drums"]


func _rig(sk: Skeleton3D) -> Dictionary:
	var names: Array = []
	var parents: Array = []
	var rest: Array = []
	for b in sk.get_bone_count():
		names.append(sk.get_bone_name(b))
		parents.append(sk.get_bone_parent(b))
		rest.append(sk.get_bone_rest(b))
	return {"names": names, "parents": parents, "rest": rest}


## A copy of `a` with only rotation tracks and the root's position. A clip
## that doesn't loop and travels (Breakdance_Freeze_Var_3 moves 1.1 m) has the
## hips' sideways drift taken out, so the dancer stays on their spot.
func _clean(a: Animation, root_bone: String, loops: bool) -> Animation:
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
			if ty == Animation.TYPE_POSITION_3D and not loops and keys > 1:
				var drift: Vector3 = (last - first) * (time / maxf(a.length, 0.001))
				v = v - Vector3(drift.x, 0.0, drift.z)
			out.track_insert_key(n, time, v)
	return out


func _add(lib: AnimationLibrary, rigs: Dictionary, file: String, rig_id: String, only: Array) -> void:
	var s := (load(SRC + file + ".glb") as PackedScene).instantiate()
	var sk := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	rigs[rig_id] = _rig(sk)
	var root := sk.get_bone_name(0)
	for clip in ap.get_animation_list():
		var c := str(clip)
		if c == "RESET" or (not only.is_empty() and not only.has(c)):
			continue
		var src := ap.get_animation(c)
		var loops := src.loop_mode != Animation.LOOP_NONE
		var nm := c
		var a := _clean(src, root, loops)
		a.set_meta("rig", rig_id)
		a.set_meta("loop", loops)
		lib.add_animation(nm, a)
	s.free()


func _initialize() -> void:
	var lib := AnimationLibrary.new()
	var rigs := {}
	_add(lib, rigs, "chase_dances", "chase_tripo", CLIPS)
	lib.set_meta("rigs", rigs)
	print("clips ", lib.get_animation_list())
	print("saved ", ResourceSaver.save(lib, OUT))
	quit()
