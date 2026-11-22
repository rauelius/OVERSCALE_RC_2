extends SceneTree
## (Nov 21, Rauel: Falcon Field's end put you back where you couldn't make
## the jump) Every gap in each track's main road: a car that falls in it is
## put back at the last checkpoint before it, at a standstill. From there,
## does the AI make the jump? Report only.
##   TRACKS=a,b timeout 2400 $G --headless --path . --fixed-fps 60 -s tools/tests/jump_trap_report.gd
## Lines: "TRAP <track> gap <from>-<to> m, put back at <cp> m (run-up <n> m): made it | FELL"
const RescueDrone := preload("res://scripts/rescue_drone.gd")


func _gaps(route: Path3D, space: PhysicsDirectSpaceState3D) -> Array:
	var c := route.curve
	var L := c.get_baked_length()
	var out := []
	var start := -1.0
	var d := 0.0
	while d < L:
		var p := route.to_global(c.sample_baked(d))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, 1))
		var gap := hit.is_empty()
		if gap and start < 0.0:
			start = d
		elif not gap and start >= 0.0:
			if d - start >= 8.0:
				out.append(Vector2(start, d))
			start = -1.0
		d += 2.0
	return out


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	var list := OS.get_environment("TRACKS")
	var tracks: PackedStringArray
	if list != "":
		tracks = list.split(",")
	else:
		for f in DirAccess.get_files_at("res://scenes/tracks"):
			if f.ends_with(".tscn") and f != "finale.tscn":
				tracks.append(f.get_basename())
	for id in tracks:
		RaceSetup.mode = "race"
		var main := (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
		root.add_child(main)
		var rm: Node = null
		while rm == null:
			await physics_frame
			rm = get_first_node_in_group("race_manager")
		var car := rm.get("car") as RCCar
		var n := 0
		while int(rm.get("state")) != 1 and n < 60 * 30:
			await physics_frame
			n += 1
		var route := rm.get("main_route") as Path3D
		var c := route.curve
		var L := c.get_baked_length()
		var gaps := _gaps(route, car.get_world_3d().direct_space_state)
		var cps: Array = rm.get("_checkpoints")
		if gaps.is_empty():
			print("TRAP %s: no gaps in the main road" % id)
		for g in gaps:
			# The last checkpoint before the gap.
			var best_cp: Node3D = null
			var best_back := INF
			for cp in cps:
				var cd := c.get_closest_offset(route.to_local((cp as Node3D).global_position))
				var back := fposmod(g.x - cd, L)
				if back < best_back:
					best_back = back
					best_cp = cp
			var made := "?"
			if best_cp:
				var ai := AIDriver.new()
				ai.car = car
				ai.skill = 1.0
				ai.main_route = route
				car.bot = true
				var resp := [0]
				var cb := func(): resp[0] += 1
				car.respawned.connect(cb)
				car.warp_to(best_cp.global_transform)
				car.velocity = Vector3.ZERO
				car.speed = 0.0
				car.add_child(ai)
				resp[0] = 0
				made = "FELL"
				n = 0
				while n < 60 * 30:
					await physics_frame
					n += 1
					if resp[0] > 0 or RescueDrone.busy(car):
						break
					var a := c.get_closest_offset(route.to_local(car.global_position))
					var past := fposmod(a - g.y, L)
					if car.is_on_floor() and past > 5.0 and past < 60.0:
						made = "made it"
						break
				if made == "FELL" and n >= 60 * 30:
					made = "didn't get there in 30 s"
				car.respawned.disconnect(cb)
				ai.queue_free()
				await physics_frame
			print("TRAP %s gap %.0f-%.0f m (%.0f m long), put back at the checkpoint %.0f m before (standstill): %s" % [id, g.x, g.y, g.y - g.x, best_back, made])
		main.queue_free()
		await process_frame
		await process_frame
	print("TRAP done")
	quit()
