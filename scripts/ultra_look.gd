class_name UltraLook
extends RefCounted
## (Dec 8, Rauel: "tilt-shift subtle in races, stronger in replays and
## overview") How strong Ultra's far-distance blur is for what is on screen.
## Only tracks marked "ultra_look" (the mark on their WorldEnvironment) have
## the blur at all, and only on the Ultra quality (Settings._ultra_look).

static var view := "race"

## Metres before the far blur starts, and how strong it is, per view.
const BLUR := {
	"race": {"distance": 80.0, "transition": 110.0, "amount": 0.045},
	"replay": {"distance": 32.0, "transition": 75.0, "amount": 0.12},
	"overview": {"distance": 26.0, "transition": 65.0, "amount": 0.16},
}


## "race", "replay" or "overview".
static func set_view(tree: SceneTree, v: String) -> void:
	view = v if BLUR.has(v) else "race"
	if tree == null:
		return
	var b: Dictionary = BLUR[view]
	for we in tree.root.find_children("*", "WorldEnvironment", true, false):
		var ca := (we as WorldEnvironment).camera_attributes as CameraAttributesPractical
		if ca and we.has_meta("ultra_look") and ca.dof_blur_far_enabled:
			ca.dof_blur_far_distance = float(b.distance)
			ca.dof_blur_far_transition = float(b.transition)
			ca.dof_blur_amount = float(b.amount)


## The replay, overview and spectator cameras (the Cinematic Camera Kit) carry
## their own camera attributes, and a camera's own win over the track's, so
## the far blur would never show through them. On Ultra's own tracks they
## borrow the track's attributes instead (the kit's shots don't use exposure
## or a focus blur here). Anywhere else nothing changes.
static func lend(tree: SceneTree, cam: Camera3D) -> void:
	if tree == null or cam == null:
		return
	for we in tree.root.find_children("*", "WorldEnvironment", true, false):
		var ca := (we as WorldEnvironment).camera_attributes
		if ca != null and we.has_meta("ultra_look"):
			cam.attributes = ca
			return
