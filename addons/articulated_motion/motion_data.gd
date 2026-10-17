class_name ArticulatedMotionData
extends RefCounted
## Semantic pose data in metres with +Y up and -Z forward.

static var _data: Dictionary = {}
static var _by_name: Dictionary = {}
const DATABASE = preload("res://addons/articulated_motion/motion_database.tres")

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(DATABASE.json_text)
		for clip in _data.clips: _by_name[clip.name] = clip
	return _data

static func names() -> PackedStringArray:
	data()
	return PackedStringArray(_by_name.keys())

static func clip(name: String) -> Dictionary:
	data()
	return _by_name.get(name, {})

static func sample(name: String, normalized: float, mechanical: bool = false, mirrored: bool = false) -> Dictionary:
	var c := clip(name)
	if c.is_empty(): return {}
	var t := clampf(normalized, 0, 1)
	var keys: Array = c.keys
	var left: Dictionary = keys[0]
	var right: Dictionary = keys[-1]
	for i in range(1, keys.size()):
		if float(keys[i].t) >= t:
			left = keys[i-1]; right = keys[i]; break
	var weight := clampf((t - float(left.t)) / maxf(float(right.t) - float(left.t), 0.00001), 0, 1)
	# Mechanical timing uses dwell then a rapid controlled servo transfer.
	if mechanical: weight = clampf((weight - 0.12) / 0.7, 0, 1)
	weight = weight * weight * (3.0 - 2.0 * weight)
	var rotations: Dictionary = {}
	for bone in data().bones:
		var role: String = bone[0]
		var a := vec(left.rotations.get(role, [0,0,0]))
		var b := vec(right.rotations.get(role, [0,0,0]))
		var angles := a.lerp(b, weight)
		var output_role := mirror_role(role) if mirrored else role
		if mirrored: angles = Vector3(angles.x, -angles.y, -angles.z)
		rotations[output_role] = Basis.from_euler(angles * PI / 180)
	var root := vec(left.root).lerp(vec(right.root), weight)
	if mirrored: root.x = -root.x
	var offset := vec(left.get("weapon_offset",[0,0,0])).lerp(vec(right.get("weapon_offset",[0,0,0])),weight)
	if mirrored: offset.x = -offset.x
	var result := {"rotations": rotations, "root": root,"weapon_offset":offset}
	_grip(result,str(c.get("grip","two")),mirrored)
	return result

## Analytic two-segment reach in canonical space; unreachable targets clamp safely.
static func _grip(pose: Dictionary, grip: String, mirrored: bool) -> void:
	var frames: Dictionary = {}
	for bone in data().bones:
		var local := Transform3D(pose.rotations[bone[0]],vec(bone[2]))
		if bone[0] == "Weapon": local.origin += pose.weapon_offset
		frames[bone[0]] = frames.get(bone[1],Transform3D.IDENTITY)*local
	var weapon: Transform3D = frames.Weapon
	# Project the grip centre into both arm reach spheres before solving elbows.
	for iteration in 12:
		for side in ["Left","Right"]:
			if grip == "right" and side == ("Right" if mirrored else "Left"): continue
			var sign_value := 1.0 if side=="Left" else -1.0
			var centre: Vector3 = frames[side+"UpperArm"].origin-weapon.basis*Vector3(sign_value*.30,0,0)
			var delta := weapon.origin-centre
			if delta.length()>.53: weapon.origin=centre+delta.normalized()*.53
	pose.weapon_offset = frames.Chest.basis.inverse()*(weapon.origin-frames.Chest.origin)-Vector3(0,-.04,-.42)
	for side in ["Left","Right"]:
		var free_side := "Right" if mirrored else "Left"
		if grip == "right" and side == free_side: continue
		var sign_value := 1.0 if side == "Left" else -1.0
		var shoulder: Vector3 = frames[side+"UpperArm"].origin
		var target := weapon * Vector3(sign_value*.30,0,0)
		var delta := target-shoulder
		var distance := clampf(delta.length(),.045,.535)
		var direction := delta.normalized()
		var along := (.29*.29-.25*.25+distance*distance)/(2*distance)
		var height := sqrt(maxf(.29*.29-along*along,0))
		var bend := Vector3.DOWN-direction*direction.dot(Vector3.DOWN)
		if bend.length_squared()<.0001: bend=Vector3.BACK-direction*direction.dot(Vector3.BACK)
		var elbow := shoulder+direction*along+bend.normalized()*height
		var wrist := shoulder+direction*distance
		var axis := Vector3(sign_value,0,0)
		var upper := Basis(Quaternion(axis,(elbow-shoulder).normalized()))
		var lower := Basis(Quaternion(axis,(wrist-elbow).normalized()))
		pose.rotations[side+"UpperArm"] = (frames[side+"Shoulder"].basis.inverse()*upper).orthonormalized()
		pose.rotations[side+"LowerArm"] = (upper.inverse()*lower).orthonormalized()
		pose.rotations[side+"Hand"] = (lower.inverse()*weapon.basis).orthonormalized()

static func vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))

static func mirror_role(role: String) -> String:
	return role.replace("Left", "TEMP").replace("Right", "Left").replace("TEMP", "Right")

static func global_rotations(pose: Dictionary) -> Dictionary:
	var output: Dictionary = {}
	for bone in data().bones:
		var parent: String = bone[1]
		output[bone[0]] = output.get(parent, Basis.IDENTITY) * pose.rotations[bone[0]]
	return output

static func root_at(name: String, seconds: float, mechanical: bool = false, mirrored: bool = false) -> Vector3:
	var c := clip(name)
	if c.is_empty(): return Vector3.ZERO
	return sample(name, seconds / maxf(float(c.duration), 0.01), mechanical, mirrored).root
