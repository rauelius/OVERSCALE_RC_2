extends SceneTree
## Rauel's dances (Oct 26, 2026) into one animation library per side of the
## cast, for TripoDancer to retarget onto any driver's Tripo model.
##   godot --headless --path . --script res://tools/dance/extract_dances.gd
## Sources, imported from assets/animations/dance_src/ (copied in by hand,
## not committed):
##   female_studio.glb: Game_Helpers_GODOT amelia-dance-studio Amelia_Dance.glb
##   male_studio.glb:   Game_Helpers_GODOT chase-dance-studio Chase_Dance.glb
##   amelia_*_0N.glb:   Assets3 animations-3d (Rauel's own, made in Blender)
## Writes assets/animations/dances_female.res and dances_male.res. Each
## animation keeps its rotation tracks (and the hips' position) under the
## bone's name ("Skeleton3D:<bone>"), and has meta "rig" naming the source
## skeleton; the library's meta "rigs" holds each rig's rest pose
## {rig: {"names": [...], "parents": [...], "rest": [Transform3D, ...]}}.
## Meta "loop" says whether a clip loops.

const SRC := "res://assets/animations/dance_src/"
const EXTRAS := ["amelia_stretch_arms_up_01", "amelia_arms_out_turn_02", "amelia_dance_03", "amelia_groove_04",
	"amelia_arm_swing_loop_05", "amelia_footwork_dance_06", "amelia_knee_lift_dance_07"]
## The extras that loop (the rest play once).
const EXTRA_LOOPS := ["amelia_arm_swing_loop_05"]


func _rig(sk: Skeleton3D) -> Dictionary:
	var names: Array = []
	var parents: Array = []
	var rest: Array = []
	for b in sk.get_bone_count():
		names.append(sk.get_bone_name(b))
		parents.append(sk.get_bone_parent(b))
		rest.append(sk.get_bone_rest(b))
	return {"names": names, "parents": parents, "rest": rest}


## A copy of `a` with only rotation tracks and the root's position, paths
## "Skeleton3D:<bone>".
func _clean(a: Animation, root_bone: String) -> Animation:
	var out := Animation.new()
	out.length = a.length
	for t in a.get_track_count():
		var p := str(a.track_get_path(t))
		var bone := p.get_slice(":", 1)
		var ty := a.track_get_type(t)
		if not (ty == Animation.TYPE_ROTATION_3D or (ty == Animation.TYPE_POSITION_3D and bone == root_bone)):
			continue
		var n := out.add_track(ty)
		out.track_set_path(n, NodePath("Skeleton3D:" + bone))
		out.track_set_interpolation_type(n, a.track_get_interpolation_type(t))
		for k in a.track_get_key_count(t):
			out.track_insert_key(n, a.track_get_key_time(t, k), a.track_get_key_value(t, k))
	return out


func _add(lib: AnimationLibrary, rigs: Dictionary, file: String, rig_id: String, names: Dictionary, loops: bool) -> void:
	var s := (load(SRC + file + ".glb") as PackedScene).instantiate()
	var sk := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	rigs[rig_id] = _rig(sk)
	var root := sk.get_bone_name(0)
	for clip in ap.get_animation_list():
		if clip == "RESET":
			continue
		var nm: String = names.get(str(clip), str(clip))
		var a := _clean(ap.get_animation(clip), root)
		a.set_meta("rig", rig_id)
		a.set_meta("loop", loops or EXTRA_LOOPS.has(nm))
		lib.add_animation(nm, a)
	s.free()


func _initialize() -> void:
	var female := AnimationLibrary.new()
	var frigs := {}
	_add(female, frigs, "female_studio", "amelia_studio", {}, true)
	for e: String in EXTRAS:
		_add(female, frigs, e, "rauel_" + e, {"My Animation": e}, false)
	female.set_meta("rigs", frigs)
	var male := AnimationLibrary.new()
	var mrigs := {}
	_add(male, mrigs, "male_studio", "chase_studio", {}, true)
	male.set_meta("rigs", mrigs)
	print("female ", female.get_animation_list().size(), " ", ResourceSaver.save(female, "res://assets/animations/dances_female.res"))
	print("male ", male.get_animation_list().size(), " ", ResourceSaver.save(male, "res://assets/animations/dances_male.res"))
	quit()
