extends SceneTree
## Writes the two BoneMaps that let Quaternius's Universal Animation Library
## (Unreal-style skeleton) play on our MakeHuman characters (Mara, Rowan and
## every driver built from them). Both skeletons are mapped onto Godot's
## SkeletonProfileHumanoid; the scene importer then renames the bones and
## fixes the rest poses, so one set of clips plays on every character.
##
## Run: godot --headless --path . --script res://tools/characters/make_bone_maps.gd
## Unmapped MakeHuman bones (twist bones, spine05/03, neck02/03, shoulder01,
## toes, face) keep their rest pose under these clips.
##
## The characters must face +Z for this (run face_plus_z.py on each GLB).
## Tested Oct 12 by measuring lean angles against the mannequin
## (scratch measure script): with this map Rowan matches within 2 degrees in
## T-pose, idle, jog and sprint, and Mara's motion matches too, keeping her
## own posture (head about 15 degrees further forward). Leaving UpperChest
## unmapped halved the forward lean of runs, so all three spine slots are used.

const OUT_DIR := "res://assets/animations/"

const MAKEHUMAN := {
	"Hips": "root", "Spine": "spine04", "Chest": "spine02", "UpperChest": "spine01",
	"Neck": "neck01", "Head": "head", "LeftEye": "eye.L", "RightEye": "eye.R", "Jaw": "jaw",
}
const UAL := {
	"Root": "root", "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03",
	"Neck": "neck_01", "Head": "Head",
}


func _side(m: Dictionary, mh: bool) -> void:
	for side in ["Left", "Right"]:
		var s: String = (".L" if side == "Left" else ".R") if mh else ("_l" if side == "Left" else "_r")
		if mh:
			m[side + "Shoulder"] = "clavicle" + s
			m[side + "UpperArm"] = "upperarm01" + s
			m[side + "LowerArm"] = "lowerarm01" + s
			m[side + "Hand"] = "wrist" + s
			m[side + "UpperLeg"] = "upperleg01" + s
			m[side + "LowerLeg"] = "lowerleg01" + s
			m[side + "Foot"] = "foot" + s
			m[side + "ThumbMetacarpal"] = "finger1-1" + s
			m[side + "ThumbProximal"] = "finger1-2" + s
			m[side + "ThumbDistal"] = "finger1-3" + s
			var n := 2
			for f in ["Index", "Middle", "Ring", "Little"]:
				m[side + f + "Proximal"] = "finger%d-1%s" % [n, s]
				m[side + f + "Intermediate"] = "finger%d-2%s" % [n, s]
				m[side + f + "Distal"] = "finger%d-3%s" % [n, s]
				n += 1
		else:
			m[side + "Shoulder"] = "clavicle" + s
			m[side + "UpperArm"] = "upperarm" + s
			m[side + "LowerArm"] = "lowerarm" + s
			m[side + "Hand"] = "hand" + s
			m[side + "UpperLeg"] = "thigh" + s
			m[side + "LowerLeg"] = "calf" + s
			m[side + "Foot"] = "foot" + s
			m[side + "Toes"] = "ball" + s
			m[side + "ThumbMetacarpal"] = "thumb_01" + s
			m[side + "ThumbProximal"] = "thumb_02" + s
			m[side + "ThumbDistal"] = "thumb_03" + s
			for f in [["Index", "index"], ["Middle", "middle"], ["Ring", "ring"], ["Little", "pinky"]]:
				m[side + f[0] + "Proximal"] = "%s_01%s" % [f[1], s]
				m[side + f[0] + "Intermediate"] = "%s_02%s" % [f[1], s]
				m[side + f[0] + "Distal"] = "%s_03%s" % [f[1], s]


func _save(m: Dictionary, file: String) -> void:
	var bm := BoneMap.new()
	bm.profile = SkeletonProfileHumanoid.new()
	for k in m:
		bm.set_skeleton_bone_name(StringName(k), StringName(m[k]))
	var err := ResourceSaver.save(bm, OUT_DIR + file)
	print(file, " ", m.size(), " bones, save ", error_string(err))


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var mh := MAKEHUMAN.duplicate()
	_side(mh, true)
	_save(mh, "makehuman_bone_map.tres")
	var ual := UAL.duplicate()
	_side(ual, false)
	_save(ual, "ual_bone_map.tres")
	quit()
