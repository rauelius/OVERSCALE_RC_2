extends SceneTree
## (Nov 25) A still of a tutorial's talking box over the mode's HUD, for
## overlap checks. Phone shape: add --phone-text and 2400x1080.
## Add --pause to shoot the pause menu instead.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/tutorial_still.gd -- MODE OUT.png [STEP]
var t := 0
var args := OS.get_cmdline_user_args()
var shot_at := -1


func _initialize() -> void:
	Roster.choose(0)
	Garage.choose(0)
	TutorialRunner.test_fast = false
	Tutorial.mode = args[0]
	Tutorial.launch(self)


func _process(_d: float) -> bool:
	t += 1
	var r := current_scene.find_child("TutorialRunner", true, false) as TutorialRunner if current_scene else null
	if r and shot_at < 0 and args.size() > 2 and not str(args[2]).begins_with("--") and r.phase == "intro":
		r.queue.clear()
		r.playing = []
		r.phase = "step"
		r._start_step(r.step_index(args[2]))
	if r and shot_at < 0 and r._box.visible:
		shot_at = t + 50
	if t == shot_at - 20 and args.has("--pause"):
		var hud := current_scene.find_child("RaceHUD", true, false)
		if hud == null:
			for n in current_scene.find_children("*", "CanvasLayer", true, false):
				if n.has_method("_set_paused"):
					hud = n
		if hud:
			hud._set_paused(true)
		else:
			var mp := current_scene.find_children("*", "", true, false).filter(func(n): return n.has_method("open"))
			if mp.size() > 0:
				mp[0].open()
	if t == shot_at:
		var img := root.get_texture().get_image()
		img.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.save_png(args[1])
		return true
	return t > 2000
