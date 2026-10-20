extends SceneTree
## The cast's pixel sprites on the race results (Oct 20): the winner's
## victory (then their victory dance) and your defeat pose, on the race HUD.
## Saves a picture now and then. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/tests/pixel_pose_shots.gd
## env: OUT (folder, default /tmp/pixel_poses), WIN / LOSE (driver ids),
## PODIUM=1 for the 2nd-or-3rd pose instead of the sad one.
var f := 0
var out := ""


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/pixel_poses"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.13, 0.16)
	bg.size = Vector2(1600, 900)
	root.add_child(bg)
	hud = RaceHUD.new()
	root.add_child(hud)


var hud: RaceHUD


func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		hud.show_victory(OS.get_environment("WIN") if OS.get_environment("WIN") != "" else "tabitha", "YOU WIN!")
		var lose := OS.get_environment("LOSE") if OS.get_environment("LOSE") != "" else "noah"
		if OS.get_environment("PODIUM") != "":
			hud.show_podium(lose)   # (2nd or 3rd)
		else:
			hud.show_defeat(lose)
	if f in [10, 40, 90, 150]:
		root.get_texture().get_image().save_png(out.path_join("poses_%03d.png" % f))
	return f > 152
