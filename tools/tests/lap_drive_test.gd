extends SceneTree
## (Nov 21, Rauel: the drone looped on Backyard Canyon, grabbing cars on
## the road) The AI drives the player's car one lap of each track; the
## player's off-track rules still apply. Any rescue drone is reported (where,
## how far along the main road), and fails the track.
##   TRACKS=a,b timeout 1500 $G --headless --path . --fixed-fps 60 -s tools/tests/lap_drive_test.gd
## Ends "LAP_DRIVE_RESULT failed=n".
const RescueDrone := preload("res://scripts/rescue_drone.gd")
var fails := 0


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
		var n := 0
		while rm == null and n < 600:
			await physics_frame
			n += 1
			rm = get_first_node_in_group("race_manager")
		var car := rm.get("car") as RCCar
		var ai := AIDriver.new()
		ai.name = "AIDriver"
		ai.car = car
		ai.skill = 1.0
		ai.main_route = rm.get("main_route")
		car.add_child(ai)
		car.bot = true
		car.kill_rescue = true
		n = 0
		while int(rm.get("state")) != 1 and n < 60 * 30:
			await physics_frame
			n += 1
		var route := rm.get("main_route") as Path3D
		var rescues: Array[String] = []
		var was := false
		var laps := 0
		n = 0
		while n < 60 * 200:
			await physics_frame
			n += 1
			var busy := RescueDrone.busy(car)
			if busy and not was:
				var along := route.curve.get_closest_offset(route.to_local(car.global_position))
				rescues.append("%.0f m along at %s" % [along, car.global_position.round()])
			was = busy
			var r: Dictionary = rm.call("_racer_of", car)
			laps = int(r.get("laps_done", 0))
			if laps >= 1:
				break
		var ok := rescues.is_empty() and laps >= 1
		if not ok:
			fails += 1
		print("%s %s: lap %s in %.0f s, rescues %d %s" % ["PASS" if ok else "FAIL", id, "done" if laps >= 1 else "NOT done", n / 60.0, rescues.size(), str(rescues)])
		main.queue_free()
		await process_frame
		await process_frame
	print("LAP_DRIVE_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
