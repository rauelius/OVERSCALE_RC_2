extends SceneTree
## (Nov 21, Rauel: "on a few tracks during races when the player goes out of
## bounds they just appear back on the track instead of being rescued by
## the drone") On the tracks whose kill height is only a few metres under
## the road, a player falling there is fetched by the drone:
##   1. falling just above the kill height -> the drone comes, no put-back first
##   2. already under it (a fast fall) -> the drone still comes
##   timeout 600 $G --headless --path . --fixed-fps 60 -s tools/tests/kill_rescue_test.gd
## env TRACKS (default: the shallow ones). Ends "KILL_RESCUE_RESULT failed=n".

const RescueDrone := preload("res://scripts/rescue_drone.gd")
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	var list := OS.get_environment("TRACKS")
	var tracks := (list if list != "" else "hubbard_park,hammonasset_beach,meriden_city_hall,jesters_courtyard").split(",")
	for id in tracks:
		print("== ", id)
		RaceSetup.mode = "race"
		var main := (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
		root.add_child(main)
		var car := main.get_node("Car") as RCCar
		var rm := main.get_node("RaceManager")
		var t0 := Time.get_ticks_msec()
		while int(rm.get("state")) != 1 and Time.get_ticks_msec() - t0 < 30000:
			await process_frame
		await _secs(1.0)
		_ok(car.kill_rescue, "the player's falls go to the drone")
		for below in [false, true]:
			var n := [0]
			var cb := func(): n[0] += 1
			car.respawned.connect(cb)
			var p := car.global_position + Vector3(0, 0, 0)
			p.y = car.kill_height + (-0.5 if below else 2.0)
			car.global_position = p
			car.velocity = Vector3(0, -12.0, 0)
			var t1 := Time.get_ticks_msec()
			while not RescueDrone.busy(car) and n[0] == 0 and Time.get_ticks_msec() - t1 < 1500:
				await physics_frame
			_ok(RescueDrone.busy(car) and n[0] == 0, "%s: the drone comes, no sudden put-back (drone %s, put back %d)" % ["under the kill height" if below else "falling just above it", RescueDrone.busy(car), n[0]])
			t1 = Time.get_ticks_msec()
			while RescueDrone.busy(car) and Time.get_ticks_msec() - t1 < 8000:
				await process_frame
			_ok(n[0] == 1 and car.global_position.y > car.kill_height + 3.0, "...and it's put back once, on the track (%d, y %.1f)" % [n[0], car.global_position.y])
			car.respawned.disconnect(cb)
			await _secs(0.5)
		main.queue_free()
		await _secs(0.5)
	print("KILL_RESCUE_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
