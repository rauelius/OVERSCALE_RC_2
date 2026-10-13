extends SceneTree
## Fires each driver's Battlesville special from the player's car in an
## arena and photographs what it spawned (visual check of the special
## models). Env: SCENE (default rooftop), IDS (comma list, default all 12),
## OUT (file prefix, PNGs <OUT>_<id>.png), WAIT (seconds after firing, 0.45).
## Run with a renderer (xvfb-run, not --headless).

var main: Node
var cam: Camera3D
var ids: PackedStringArray


func _initialize() -> void:
	main = load(OS.get_environment("SCENE") if OS.has_environment("SCENE") else "res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)
	ids = (OS.get_environment("IDS") if OS.has_environment("IDS") else "amelia,tabitha,samantha,tyrone,casandra,vincenzo,chase,wilson,noah,olivia,anthony,snakes").split(",")
	_run()


func _player() -> RCCar:
	for c in get_nodes_in_group("battle_cars"):
		if not (c as RCCar).bot:
			return c
	return null


func _run() -> void:
	for k in 90:
		await process_frame
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.far = 2000.0
	main.add_child(cam)
	var wait := float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 0.45
	for id in ids:
		var car := _player()
		if car == null or car.battle == null:
			push_error("no player car")
			quit(1)
			return
		car.driver_id = id
		var world := car.get_parent()
		var before := {}
		for c in world.get_children():
			before[c] = true
		var fired := BattleSpecials.fire(car.battle)
		# Projectiles are quick; the hand waits half a second before it falls.
		await create_timer({"chase": 0.08, "noah": 0.08, "wilson": 0.25, "casandra": 0.85}.get(id, wait)).timeout
		if OS.has_environment("DEBUG"):
			for c in world.get_children():
				if not before.has(c): print("  new: ", c.get_class(), " ", c.name, " meshes=", c.find_children("*", "MeshInstance3D", true, false).size())
		var focus: Node3D = null
		for c in world.get_children():
			if before.has(c) or not (c is Node3D) or (c is GPUParticles3D) or (c is AudioStreamPlayer3D):
				continue
			if (c as Node).find_children("*", "MeshInstance3D", true, false).size() > 0 or c is MeshInstance3D:
				focus = c
				break
		var at: Vector3 = focus.global_position if focus else car.global_position
		var fwd := -car.global_basis.z
		var side := fwd.cross(Vector3.UP).normalized()
		var dist := 9.0 if id in ["tyrone", "casandra", "olivia"] else 5.0
		cam.current = true
		cam.look_at_from_position(at + side * dist + Vector3.UP * dist * 0.45 - fwd * dist * 0.4, at + Vector3.UP * 0.5, Vector3.UP)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), id])
		print("shot ", id, " (", fired, ") focus=", focus.get_class() if focus else "none", " ", focus.name if focus else "")
		await create_timer(1.0).timeout
	quit()
