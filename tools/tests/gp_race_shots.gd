extends SceneTree
## A Grand Prix race's end, on screen (Oct 20: Rauel saw a double results
## screen): starts cup CUP (default 0), loads its first track, ends the race
## a few seconds after GO (the AI racers get the times they were on course
## for) and saves pictures as the results, the overview and the rest come up.
## Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --fixed-fps 30 \
##     --rendering-method gl_compatibility -s res://tools/tests/gp_race_shots.gd
## env: OUT (folder, default /tmp/gp_race), DRIVER, CUP.
var f := 0
var out := ""
var main: Node
var rm: Node
var done_at := -1


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/gp_race"
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("INTRO", "0")
	Roster.selected = Roster.index_of(OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else "tabitha")
	Garage.selected = Garage.pool_for(Roster.current())[0]
	RaceSetup.mode = "grand_prix"
	GrandPrix.start(int(OS.get_environment("CUP")) if OS.get_environment("CUP") != "" else 0)
	main = load("res://scenes/tracks/%s.tscn" % GrandPrix.track_id()).instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")


func _process(_d: float) -> bool:
	f += 1
	if done_at < 0 and rm.get("state") == RaceManager.State.RACING and float(rm.get("race_time")) > 4.0:
		rm.call("_finish")
		done_at = f
		print("GP_RACE racers=%d" % (rm.get("racers") as Array).size())
	if done_at > 0 and (f - done_at) in [5, 45, 150, 300]:
		root.get_texture().get_image().save_png(out.path_join("gp_%03d.png" % (f - done_at)))
	return done_at > 0 and f - done_at > 302
