class_name MirrorView
extends RefCounted
## (Dec 7, Rauel's idea; answers Q21-Q38 in the project doc
## claude/game-answers-dec7-8cars-mirror-40q.md) Mirror Mode: every track
## raced as if seen in a mirror, left turns become right turns.
##
## The picture is mirrored, not the track: a layer just above the 3D view
## (under every HUD) draws the screen flipped left to right, so the tracks,
## physics and AI are exactly as they always are and it costs one screen
## copy a frame. Players' steering swaps to match what they see
## (RCCar.mirror_steer), the sound's left and right swap (a listener that
## follows the camera, flipped), the mini-map is drawn flipped, and a small
## MIRROR tag sits on the HUD. Words and signs in the world read backwards,
## like a real mirror (Rauel: "perfectly acceptable").
##
## Where: Arcade Quick Race and Grand Prix (Q23/Q24; not Time Trial, not
## Story, the tutorial or the Finale), split screen (every view, Q30), and
## online when the host turns it on (Q31). The intro fly-over, countdown and
## replay are mirrored too (Q32/Q33). Racing only (Q37).
## Opens by beating St. Germain's Penultimate Challenge (Q21); always open in
## the developer build; never in the Demo (Q22).

## Is this race mirrored? Set by the RaceManager when the race is built.
static var on := false

const CARD_PICTURE := "res://assets/ui/cards/mirror_mode_unlocked.png"


## Has this player opened Mirror Mode?
static func unlocked() -> bool:
	if Edition.is_demo():
		return false
	if Edition.is_dev():
		return true
	return bool(StoryRacing.save_data().get("beaten", {}).get(StoryRacing.SECRET_BOSS, false))


## Should a race set up like this one be mirrored? (`online_mirror`: the
## host's lobby setting.)
static func wanted(mode: String, gp: bool, online: bool, online_mirror: bool) -> bool:
	if online:
		return online_mirror
	if Finale.active or StoryRacing.active or Tutorial.active():
		return false
	if gp:
		return GrandPrix.mirror   # (picked when the cup started)
	if mode != "race":
		return false
	return RaceSetup.mirror and unlocked()


## Mirrors what `viewport_root` draws: a layer just over the 3D (inside a
## split-screen view, put it in that view), a flipped sound listener, and the
## MIRROR tag.
static func attach(viewport_root: Node) -> void:
	var layer := CanvasLayer.new()
	layer.name = "MirrorLayer"
	layer.layer = -50   # over the 3D, under every HUD (they're 0 and up)
	var rect := ColorRect.new()
	rect.name = "Flip"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _flip_shader()
	rect.material = m
	layer.add_child(rect)
	viewport_root.add_child.call_deferred(layer)   # (the race is still being built)
	var ear := MirrorListener.new()
	ear.name = "MirrorListener"
	viewport_root.add_child.call_deferred(ear)   # (the race is still being built)
	var tags := CanvasLayer.new()
	tags.name = "MirrorTag"
	tags.layer = 2
	var tag := PRUI.label(tags, "MIRROR", 22, "heavy", Color(0.75, 0.9, 1.0, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tag.offset_left = -120
	tag.offset_right = 120
	tag.offset_top = 6
	tag.offset_bottom = 36
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tag.add_theme_constant_override("outline_size", 6)
	viewport_root.add_child.call_deferred(tags)   # (the race is still being built)


static var _shader: Shader

static func _flip_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() {
	COLOR = vec4(texture(screen_tex, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y)).rgb, 1.0);
}
"""
	return _shader


## A sound listener that sits where the viewport's camera is, mirrored, so a
## car passing on the left of the (flipped) picture is heard on the left.
class MirrorListener extends AudioListener3D:
	func _ready() -> void:
		process_priority = 1000   # after the cameras have moved
		make_current()

	func _process(_delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var xf := cam.global_transform
		xf.basis.x = -xf.basis.x
		global_transform = xf
		if not is_current():
			make_current()


## (Q35/Q36) Once per save, on the main menu after Mirror Mode opens (old
## saves that already beat St. Germain too): a card saying it's open. The
## picture (Rauel's idea: Grey today and Grey in his Elvis days, a faint
## reptile between) shows once it's delivered to CARD_PICTURE; text only
## until then. True if it's showing (the menu stops building).
static func news_check() -> bool:
	if Edition.is_demo() or not unlocked():
		return false
	var data := StoryRacing.save_data()
	if bool(data.get("mirror_told", false)):
		return false
	data["mirror_told"] = true
	StoryRacing.write()
	StoryRacing.active = true
	StoryRacing.driver = ""
	StoryRacing.queue = [card()]
	StoryRacing.then = "menu"
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://scenes/story.tscn")
	return true


## The unlock card (a StoryRacing queue item).
static func card() -> Dictionary:
	return {"card": "MIRROR MODE UNLOCKED", "sub": "Every track, as seen in a mirror. Turn MIRROR on in Arcade's Quick Race or on the Grand Prix cup select.",
		"picture": CARD_PICTURE}
