@tool
class_name ArticulatedWorkshop
extends Resource
## Persisted pose shelf plus an editable native animation. Works on any Skeleton3D.
@export var poses: Dictionary = {}
@export var animation: Animation = Animation.new()

static func capture(skeleton: Skeleton3D) -> Dictionary:
	var result: Dictionary = {}
	for i in skeleton.get_bone_count():
		result[skeleton.get_bone_name(i)] = {"position":skeleton.get_bone_pose_position(i),"rotation":skeleton.get_bone_pose_rotation(i),"scale":skeleton.get_bone_pose_scale(i)}
	return result

static func restore(skeleton: Skeleton3D, pose: Dictionary) -> void:
	for name in pose:
		var i := skeleton.find_bone(name)
		if i<0: continue
		skeleton.set_bone_pose_position(i,pose[name].position)
		skeleton.set_bone_pose_rotation(i,pose[name].rotation)
		skeleton.set_bone_pose_scale(i,pose[name].scale)

## Root / body / legs / arms / prop are independent passes; names may be overridden with a substring filter.
static func in_pass(name: String, pass_name: String, custom: String = "") -> bool:
	var n := name.to_lower()
	if not custom.is_empty(): return custom.to_lower() in n
	match pass_name:
		"Root": return n in ["root","rootmotion","hips","pelvis"]
		"Body": return n.contains("spine") or n.contains("chest") or n.contains("neck") or n.contains("head")
		"Legs": return n.contains("leg") or n.contains("foot") or n.contains("toe") or n.contains("thigh") or n.contains("shin")
		"Arms": return n.contains("arm") or n.contains("hand") or n.contains("shoulder") or n.contains("clavicle")
		"Prop": return n.contains("weapon") or n.contains("prop")
	return true

func stamp(skeleton: Skeleton3D, path: NodePath, seconds: float, pass_name: String = "All", custom: String = "", interpolation: int = Animation.INTERPOLATION_LINEAR) -> void:
	var snapshot := capture(skeleton)
	var t := maxf(0,seconds)
	animation.length = maxf(animation.length,t+.001)
	for name in snapshot:
		if not in_pass(name,pass_name,custom): continue
		var bone_path := NodePath(str(path)+":"+name)
		for pair in [[Animation.TYPE_POSITION_3D,"position"],[Animation.TYPE_ROTATION_3D,"rotation"],[Animation.TYPE_SCALE_3D,"scale"]]:
			var track := animation.find_track(bone_path,pair[0])
			if track<0:
				track=animation.add_track(pair[0]); animation.track_set_path(track,bone_path)
			animation.track_set_interpolation_type(track,interpolation)
			var existing := animation.track_find_key(track,t,Animation.FIND_MODE_NEAREST)
			if existing>=0 and absf(animation.track_get_key_time(track,existing)-t)<.0001: animation.track_remove_key(track,existing)
			animation.track_insert_key(track,t,snapshot[name][pair[1]])

func retime(factor: float) -> void:
	if factor<=0: return
	# Moving backwards from the end avoids ordering collisions when keys expand.
	for track in animation.get_track_count():
		var keys: Array = []
		for k in animation.track_get_key_count(track): keys.append([animation.track_get_key_time(track,k)*factor,animation.track_get_key_value(track,k),animation.track_get_key_transition(track,k)])
		for k in range(animation.track_get_key_count(track)-1,-1,-1): animation.track_remove_key(track,k)
		for key in keys: animation.track_insert_key(track,key[0],key[1],key[2])
	animation.length *= factor

func library(action_name: String = "custom_action") -> AnimationLibrary:
	var result := AnimationLibrary.new()
	result.add_animation(action_name,animation.duplicate(true))
	return result
