class_name ArticulatedMotionRetargeter
extends RefCounted
## Bakes native rotation/position tracks against a target's actual rest skeleton.

const ALIASES := {
	"Root": ["Root", "root", "RootMotion"],
	"Hips": ["Hips", "pelvis", "spine05", "hip"],
	"Spine": ["Spine", "spine04", "Spine1"],
	"Chest": ["Chest", "UpperChest", "Spine2", "spine03", "spine02", "spine01"],
	"Neck": ["Neck", "neck01", "neck02"], "Head": ["Head", "head"],
	"LeftShoulder": ["LeftShoulder", "shoulder01.L", "clavicle.L", "shoulder.L"],
	"RightShoulder": ["RightShoulder", "shoulder01.R", "clavicle.R", "shoulder.R"],
	"LeftUpperArm": ["LeftUpperArm", "LeftArm", "upperarm01.L", "upper_arm.L"],
	"RightUpperArm": ["RightUpperArm", "RightArm", "upperarm01.R", "upper_arm.R"],
	"LeftLowerArm": ["LeftLowerArm", "LeftForeArm", "lowerarm01.L", "forearm.L"],
	"RightLowerArm": ["RightLowerArm", "RightForeArm", "lowerarm01.R", "forearm.R"],
	"LeftHand": ["LeftHand", "wrist.L", "hand.L"], "RightHand": ["RightHand", "wrist.R", "hand.R"],
	"LeftUpperLeg": ["LeftUpperLeg", "LeftUpLeg", "upperleg01.L", "thigh.L"],
	"RightUpperLeg": ["RightUpperLeg", "RightUpLeg", "upperleg01.R", "thigh.R"],
	"LeftLowerLeg": ["LeftLowerLeg", "LeftLeg", "lowerleg01.L", "shin.L"],
	"RightLowerLeg": ["RightLowerLeg", "RightLeg", "lowerleg01.R", "shin.R"],
	"LeftFoot": ["LeftFoot", "foot.L"], "RightFoot": ["RightFoot", "foot.R"],
	"LeftToes": ["LeftToes", "LeftToeBase", "toe1-1.L", "toe.L"],
	"RightToes": ["RightToes", "RightToeBase", "toe1-1.R", "toe.R"]
}
const OPTIONAL := ["Root", "Neck", "LeftShoulder", "RightShoulder", "LeftToes", "RightToes", "LeftHand", "RightHand", "Weapon", "LeftHindUpperLeg", "LeftHindLowerLeg", "LeftHindFoot", "LeftHindToes", "RightHindUpperLeg", "RightHindLowerLeg", "RightHindFoot", "RightHindToes"]

static func normalize(name: String) -> String:
	return name.to_lower().replace("mixamorig", "").replace(":", "").replace("_", "").replace(".", "").replace("-", "").replace(" ", "")

static func resolve(skeleton: Skeleton3D, profile: ArticulatedMotionBoneMap = null) -> Dictionary:
	var normalized: Dictionary = {}
	for i in skeleton.get_bone_count(): normalized[normalize(skeleton.get_bone_name(i))] = i
	var map: Dictionary = {}
	var missing: Array[String] = []
	var invalid: Array[String] = []
	var used: Array[int] = []
	for bone in ArticulatedMotionData.data().bones:
		var role: String = bone[0]
		var index := -1
		if profile != null and profile.bone_names.has(role):
			index = skeleton.find_bone(str(profile.bone_names[role]))
			if index < 0: invalid.append(role)
		else:
			for alias in ALIASES.get(role,[role]):
				var candidate: int = normalized.get(normalize(alias), -1)
				if candidate >= 0 and candidate not in used: index = candidate; break
		if index in used:
			invalid.append(role); index = -1
		if index >= 0: map[role] = index; used.append(index)
		elif role not in OPTIONAL: missing.append(role)
	var scale := 1.0
	if map.has("Head") and map.has("LeftFoot"):
		scale = absf(skeleton.get_bone_global_rest(map.Head).origin.y - skeleton.get_bone_global_rest(map.LeftFoot).origin.y) / 1.51
	if profile != null and profile.translation_scale > 0: scale = profile.translation_scale
	return {"map": map, "missing_required": missing, "invalid_overrides": invalid, "scale": clampf(scale, 0.01, 20), "compatible": missing.is_empty() and invalid.is_empty()}

static func _axis(role: String) -> Vector3:
	if role.ends_with("Foot"): return Vector3(0,-.05,-.16).normalized()
	if role.ends_with("Toes"): return Vector3.FORWARD
	if role.contains("Arm") or role.ends_with("Hand") or role.ends_with("Shoulder"):
		return Vector3.RIGHT if role.begins_with("Left") else Vector3.LEFT
	if role.contains("Leg"): return Vector3.DOWN
	return Vector3.UP

static func _end_role(role: String) -> String:
	var fixed := {"Root":"Hips", "Hips":"Spine", "Spine":"Chest", "Chest":"Neck", "Neck":"Head"}
	if fixed.has(role): return fixed[role]
	for pair in [["Shoulder","UpperArm"],["UpperArm","LowerArm"],["LowerArm","Hand"],["UpperLeg","LowerLeg"],["LowerLeg","Foot"],["Foot","Toes"]]:
		if role.ends_with(pair[0]): return role.trim_suffix(pair[0]) + pair[1]
	return ""

## path points from the AnimationPlayer root node to the skeleton.
static func build_library(skeleton: Skeleton3D, path: NodePath, profile: ArticulatedMotionBoneMap = null, mechanical: bool = false, in_place: bool = true, mirrored: bool = false, only: PackedStringArray = PackedStringArray(), fps: int = 30) -> Dictionary:
	var report := resolve(skeleton, profile)
	if not report.compatible: return {"library": null, "report": report}
	var map: Dictionary = report.map
	var by_index: Dictionary = {}
	var corrections: Dictionary = {}
	var model := Basis(Vector3.UP, deg_to_rad(profile.forward_yaw_degrees if profile != null else 0.0))
	for role in map:
		var index: int = map[role]
		by_index[index] = role
		var rest := skeleton.get_bone_global_rest(index)
		var end := _end_role(role)
		var target_axis := rest.basis * _axis(role)
		if map.has(end): target_axis = skeleton.get_bone_global_rest(map[end]).origin - rest.origin
		if target_axis.length_squared() < 0.000001: target_axis = model * _axis(role)
		var correction := Basis(Quaternion(target_axis.normalized(), (model * _axis(role)).normalized())) * rest.basis.orthonormalized()
		corrections[role] = correction
	var library := AnimationLibrary.new()
	var selected := ArticulatedMotionData.names() if only.is_empty() else only
	for name in selected:
		var c := ArticulatedMotionData.clip(name)
		if c.is_empty(): return {"library": null, "report": {"error": "Unknown animation: " + name}}
		var animation := Animation.new()
		animation.length = float(c.duration)
		animation.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE
		var tracks: Dictionary = {}
		for index in by_index:
			var track := animation.add_track(Animation.TYPE_ROTATION_3D)
			animation.track_set_path(track, NodePath(str(path) + ":" + skeleton.get_bone_name(index)))
			tracks[index] = track
		var moving_role := "Root" if map.has("Root") else "Hips"
		var moving_index: int = map[moving_role]
		var position_track := animation.add_track(Animation.TYPE_POSITION_3D)
		animation.track_set_path(position_track, NodePath(str(path) + ":" + skeleton.get_bone_name(moving_index)))
		var weapon_track := -1
		if map.has("Weapon"):
			weapon_track = animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(weapon_track,NodePath(str(path)+":"+skeleton.get_bone_name(map.Weapon)))
		var effective_fps := clampi(fps,60,120)
		if c.get("grounded",false) and animation.length < .85: effective_fps = maxi(effective_fps,60)
		if c.get("grounded",false) and animation.length < .6: effective_fps = maxi(effective_fps,120)
		var steps := maxi(2, ceili(animation.length * effective_fps))
		var first := ArticulatedMotionData.vec(c.keys[0].root)
		var last := ArticulatedMotionData.vec(c.keys[-1].root)
		if mirrored: first.x = -first.x; last.x = -last.x
		var previous: Dictionary = {}
		for sample in range(steps+1):
			var t := float(sample) / steps
			var pose := ArticulatedMotionData.sample(name, t, mechanical, mirrored)
			var global := ArticulatedMotionData.global_rotations(pose)
			var posed: Array[Basis] = []
			var positions: Array[Vector3] = []
			for i in skeleton.get_bone_count():
				var parent := skeleton.get_bone_parent(i)
				var parent_basis := posed[parent] if parent >= 0 else Basis.IDENTITY
				var local_rest := skeleton.get_bone_rest(i).basis.orthonormalized()
				var desired := parent_basis * local_rest
				positions.append(skeleton.get_bone_rest(i).origin if parent < 0 else positions[parent]+parent_basis*skeleton.get_bone_rest(i).origin)
				if by_index.has(i):
					var role: String = by_index[i]
					desired = model * global[role] * model.inverse() * corrections[role]
					if profile != null and profile.rotation_offsets_degrees.has(role):
						desired = desired * Basis.from_euler(profile.rotation_offsets_degrees[role] * PI / 180)
					var local := (parent_basis.inverse() * desired).orthonormalized().get_rotation_quaternion().normalized()
					if previous.has(i) and previous[i].dot(local) < 0: local = -local
					previous[i] = local
					animation.rotation_track_insert_key(tracks[i], t * animation.length, local)
				posed.append(desired)
			var root: Vector3 = pose.root
			# Remove net horizontal travel but retain jumps, crouches and weight changes.
			if in_place:
				root.x -= lerpf(first.x, last.x, t)
				root.z -= lerpf(first.z, last.z, t)
			else: root -= Vector3(first.x, 0, first.z)
			if c.get("grounded",false) and map.has("LeftFoot") and map.has("RightFoot"):
				var rest_floor := minf(skeleton.get_bone_global_rest(map.LeftFoot).origin.y,skeleton.get_bone_global_rest(map.RightFoot).origin.y)
				var pose_floor := minf(positions[map.LeftFoot].y,positions[map.RightFoot].y)
				for hind in ["LeftHindFoot","RightHindFoot"]:
					if map.has(hind):
						pose_floor = minf(pose_floor,positions[map[hind]].y)
						rest_floor = minf(rest_floor,skeleton.get_bone_global_rest(map[hind]).origin.y)
				root.y = (rest_floor-pose_floor)/float(report.scale)
			var root_parent := skeleton.get_bone_parent(moving_index)
			var parent_rest := skeleton.get_bone_global_rest(root_parent).basis if root_parent >= 0 else Basis.IDENTITY
			var position := skeleton.get_bone_rest(moving_index).origin + parent_rest.inverse() * model * root * float(report.scale)
			animation.position_track_insert_key(position_track, t * animation.length, position)
			if weapon_track >= 0:
				animation.position_track_insert_key(weapon_track,t*animation.length,skeleton.get_bone_rest(map.Weapon).origin+pose.weapon_offset*float(report.scale))
		animation.set_meta("events", c.events)
		animation.set_meta("category", c.category)
		animation.set_meta("paired", c.paired)
		animation.set_meta("style", "mechanical" if mechanical else "human")
		library.add_animation(name, animation)
	# A complete RESET track prevents stale transforms when changing animation sets.
	var reset := Animation.new()
	reset.length = 0.01
	for i in skeleton.get_bone_count():
		var bone_path := NodePath(str(path) + ":" + skeleton.get_bone_name(i))
		var rotation := reset.add_track(Animation.TYPE_ROTATION_3D)
		reset.track_set_path(rotation, bone_path)
		reset.rotation_track_insert_key(rotation, 0, skeleton.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion())
		var position := reset.add_track(Animation.TYPE_POSITION_3D)
		reset.track_set_path(position, bone_path)
		reset.position_track_insert_key(position, 0, skeleton.get_bone_rest(i).origin)
	library.add_animation("RESET", reset)
	return {"library": library, "report": report}
