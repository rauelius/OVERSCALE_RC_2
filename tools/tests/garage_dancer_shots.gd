extends SceneTree
## The garage with each driver's 3D model dancing beside the car (Oct 26).
## env OUT (prefix), IDS (comma list). Needs a renderer:
##   xvfb-run -a godot --path . --resolution 1280x720 --rendering-method gl_compatibility -s res://tools/tests/garage_dancer_shots.gd
var f := 0
var ids: PackedStringArray
var i := 0
var bd: GarageBackdrop

func _initialize() -> void:
	root.get_node("Players").call("_ready")
	ids = (OS.get_environment("IDS") if OS.has_environment("IDS") else "amelia,chase,noah,tabitha").split(",")
	change_scene_to_file.call_deferred("res://scenes/garage.tscn")

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		bd = current_scene.find_children("*", "GarageBackdrop", true, false)[0] as GarageBackdrop
	if f >= 20 and (f - 20) % 60 == 0 and i < ids.size():
		# Their own car (the garage's "all cars" view shows its owner).
		var d: Dictionary = Roster.DRIVERS[Roster.DRIVERS.find_custom(func(x): return str(x.id) == ids[i])]
		var idx := Garage.CARS.find_custom(func(c): return str(c.id) == str(d.cars[0]))
		current_scene.call("_show", idx)
	if f >= 20 and (f - 20) % 60 == 50 and i < ids.size():
		var tex := bd.get_child(0) as SubViewport
		root.get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), ids[i]])
		print("shot ", ids[i], " ", bd._driver.name if bd._driver else "none")
		i += 1
	return i >= ids.size()
