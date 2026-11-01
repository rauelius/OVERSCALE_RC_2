extends SceneTree
## Crash check (Nov 1, Rauel's report): in the Connecticut Tour, break the
## steam props (the rooftop's HVAC units: a steam puff for 10 s) and a
## sparks prop if there is one, then quit to the menu 1 s later and wait
## past every cleanup (16 s). It used to crash: "Invalid assignment of
## property 'emitting' ... on Nil" (tour_prop.gd, a SceneTree timer firing
## on the freed puff).
##   godot --headless --path . --fixed-fps 60 -s res://tools/tests/tour_prop_quit_test.gd 2> log.txt
## Prints TOUR_PROP_QUIT_RESULT broke=N; then grep the log for SCRIPT ERROR.

var f := 0
var broke := 0


func _initialize() -> void:
	CTTour.reset("user://ct_tour_prop_quit_test.json")
	CTTour.begin(0)
	change_scene_to_file(CTTour.scene_of(0))


func _process(_d: float) -> bool:
	f += 1
	if f == 120:
		for n in root.find_children("*", "", true, false):
			if n is TourProp and str((n as TourProp).effect) in ["steam", "sparks"]:
				(n as TourProp).smash(null)
				broke += 1
		print("TOUR_PROP_QUIT broke %d steam/sparks props" % broke)
	if f == 180:
		print("TOUR_PROP_QUIT quitting to the menu")
		CTTour.stop()
		change_scene_to_file("res://scenes/menu.tscn")
	if f == 180 + 60 * 18:
		print("TOUR_PROP_QUIT_RESULT broke=%d" % broke)
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ct_tour_prop_quit_test.json"))
		quit(0 if broke > 0 else 1)
	return false
