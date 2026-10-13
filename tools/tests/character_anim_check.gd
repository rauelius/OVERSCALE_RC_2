extends SceneTree
## Checks the shared character rig setup (Oct 12):
## 1. every character's skeleton is the retargeted "GeneralSkeleton" and its
##    own Idle / Walk_InPlace clips still play;
## 2. the Universal Animation Library clips play on each character and the
##    body lean matches the library's mannequin. Lean = angle from vertical,
##    + = forward. We compare the *change* from T-pose so each body keeps its
##    own posture; Rowan must also match in absolute terms;
## 3. characters with a face rig expose the 10 shared face controls.
##
## Run: godot --headless --path . --script res://tools/tests/character_anim_check.gd
## Exit code 1 on failure.

const CHARS := ["res://assets/models/characters/mara.glb", "res://assets/models/characters/rowan.glb", "res://assets/models/characters/amelia.glb", "res://assets/models/characters/noah.glb", "res://assets/models/characters/chase.glb", "res://assets/models/characters/olivia.glb", "res://assets/models/characters/tyrone.glb", "res://assets/models/characters/snakes.glb", "res://assets/models/characters/vincenzo.glb", "res://assets/models/characters/tabitha.glb", "res://assets/models/characters/wilson.glb", "res://assets/models/characters/casandra.glb", "res://assets/models/characters/anthony.glb", "res://assets/models/characters/samantha.glb"]
const MANNEQUIN := "res://assets/animations/ual/UAL1_Standard.glb"
const LIB := "res://assets/animations/ual_library.res"
const CLIPS := {"Idle": 0.5, "Jog_Fwd": 0.25, "Sprint": 0.2, "Dance": 0.5}
const FACE := ["Blink_Left", "Blink_Right", "Smile", "Frown", "Surprised", "Angry", "Mouth_Open", "Viseme_AH", "Viseme_OH", "Viseme_EE"]
const TOL := 6.0

var fails := 0


func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1


func _lean(sk: Skeleton3D, a: String, b: String) -> float:
	var pa := sk.get_bone_global_pose(sk.find_bone(a)).origin
	var pb := sk.get_bone_global_pose(sk.find_bone(b)).origin
	return rad_to_deg(atan2(pb.z - pa.z, pb.y - pa.y))


func _pose(path: String, tpose_clip: String) -> Dictionary:
	# Returns {clip: [torso lean, head lean]} plus "_rest" for the T-pose.
	var c := (load(path) as PackedScene).instantiate()
	get_root().add_child(c)
	var ap := c.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if not ap.has_animation_library("ual"):
		ap.add_animation_library("ual", load(LIB))
	var sk := c.get_node_or_null("%GeneralSkeleton") as Skeleton3D
	var out := {}
	if sk == null:
		c.free()
		return out
	for clip in ["_rest"] + CLIPS.keys():
		if clip == "_rest":
			ap.play(tpose_clip); ap.seek(0.0, true); ap.pause()
		else:
			ap.play("ual/" + clip); ap.seek(CLIPS[clip], true); ap.pause()
		await process_frame
		await process_frame
		out[clip] = [_lean(sk, "Hips", "Neck"), _lean(sk, "Neck", "Head")]
	c.free()
	return out


func _init() -> void:
	# The mannequin's own (un-retargeted) T-pose clip is the reference rest.
	await process_frame
	var ref: Dictionary = await _pose(MANNEQUIN, "A_TPose")
	_check(ref.size() > 0, "mannequin skeleton is GeneralSkeleton")
	for path in CHARS:
		var name: String = path.get_file().get_basename()
		var c := (load(path) as PackedScene).instantiate()
		var sk := c.get_node_or_null("%GeneralSkeleton") as Skeleton3D
		_check(sk != null and sk.find_bone("Hips") >= 0 and sk.find_bone("LeftUpperArm") >= 0, name + ": retargeted skeleton with humanoid bone names")
		var ap := c.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		_check(ap.has_animation("Idle") and ap.has_animation("Walk_InPlace"), name + ": own Idle and Walk_InPlace clips kept")
		var shapes := {}
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var mesh := (m as MeshInstance3D).mesh
			for i in mesh.get_blend_shape_count():
				shapes[str(mesh.get_blend_shape_name(i))] = true
		if shapes.size() > 0:
			var missing := FACE.filter(func(f): return not shapes.has(f))
			_check(missing.is_empty(), name + ": shared face controls present " + str(missing))
		c.free()
		# The library's A_TPose clip is the shared reference pose.
		var p: Dictionary = await _pose(path, "ual/A_TPose")
		for clip in CLIPS:
			for k in 2:
				var d_ref: float = ref[clip][k] - ref["_rest"][k]
				var d: float = p[clip][k] - p["_rest"][k]
				_check(absf(d - d_ref) <= TOL, "%s %s %s: change %.0f vs mannequin %.0f" % [name, clip, ["torso", "head"][k], d, d_ref])
				if name == "rowan":
					_check(absf(p[clip][k] - ref[clip][k]) <= TOL, "%s %s %s absolute: %.0f vs %.0f" % [name, clip, ["torso", "head"][k], p[clip][k], ref[clip][k]])
	print("character_anim_check: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
