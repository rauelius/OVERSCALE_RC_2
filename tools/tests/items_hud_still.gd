extends SceneTree
## (Nov 28) A still of the race HUD's three item slots (one picked on the
## left) and an item cube ahead: OUT (png).
##   xvfb-run -a godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/items_hud_still.gd
var main: Node
var rm: Node
var car: RCCar
var f := 0
var stage := 0

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func _process(_d: float) -> bool:
	if car == null:
		car = rm.get("car")
		return false
	if int(rm.get("state")) != RaceManager.State.RACING:
		return false
	f += 1
	if f == 2:
		for r in rm.get("racers"):
			if r.car != car:
				(r.car as Node).process_mode = Node.PROCESS_MODE_DISABLED
		car.controls_enabled = false
		car.give_item("dart")
		car.give_item("shield")
		car.give_item("combs")
		# Face the nearest item cube from 9 m.
		var best: Node3D = null
		for b in root.find_children("*", "ItemBox", true, false):
			if best == null or (b as Node3D).global_position.distance_to(car.global_position) < best.global_position.distance_to(car.global_position):
				best = b
		if best:
			var cam := Camera3D.new()
			main.add_child(cam)
			var p := best.global_position + Vector3(6, 2.5, 6)
			cam.global_transform = Transform3D(Basis.looking_at(best.global_position - p, Vector3.UP), p)
			cam.current = true
	if f == 160:
		car.select_slot(0)
	if f == 200:
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
