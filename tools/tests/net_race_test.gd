extends SceneTree
## Online race between copies of the game on this computer (run by
## tools/tests/net_race_test.sh, which starts a host and a joiner).
## Env: NET=host|join  PLAYERS (host starts when this many are in)
##      TRACK  AI (AI racers)  LAPS  MAX (seconds)  OUT (results JSON)
##      DRIVER (this copy's driver)  FORCE_ITEM (every box gives this)
## Each copy's car drives itself (an AIDriver, items and all) to the end.
## Results: every car's finish time and place as this copy saw them, how
## many messages came in, and how smoothly the other cars moved.

var net: Node
var role := ""
var started := false
var rm: RaceManager
var piloted := false
var t := 0.0
var max_t := 400.0
var finished_at := -1.0
var out := ""
var last_pos := {}
var hops := {}        # net id -> frames a puppet moved much more than its speed explains
var frames := {}      # net id -> frames watched
var max_err := {}
var hits_taken := 0
var items_used := {}
var bumps := 0
var left_race := false
var races_done := 0
var races_wanted := 1
var restarted := {}


func _initialize() -> void:
	role = OS.get_environment("NET")
	races_wanted = 2 if OS.get_environment("AGAIN") == "1" else 1
	out = OS.get_environment("OUT")
	if OS.get_environment("MAX") != "":
		max_t = float(OS.get_environment("MAX"))
	OS.set_environment("NO_REPLAY", "1")
	OS.set_environment("INTRO", "0")
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
		Garage.selected = Garage.pool_for(Roster.current())[0]
	else:
		Roster.selected = Roster.index_of("samantha" if role == "host" else "noah")
		Garage.selected = Garage.pool_for(Roster.current())[0]
	Garage.paint = Color(0, 0, 0, 0)
	net = root.get_node("Net")


## (Net isn't in the tree yet during _initialize: start on the first frame.)
func _begin() -> void:
	if OS.get_environment("SHOTS") != "":
		# (Draw the track once first, so its shaders are compiled before the race.)
		var tr := TrackCatalog.find(OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon")
		var warm: Node = load(TrackCatalog.scene_path(tr)).instantiate()
		root.add_child(warm)
		for i in 30:
			await process_frame
		warm.queue_free()
		await process_frame
	if role == "host":
		var err: int = net.host()
		print("NET host: ", error_string(err))
		net.set_settings(OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon",
			int(OS.get_environment("AI")) if OS.get_environment("AI") != "" else 2)
	else:
		var err: int = net.join(OS.get_environment("ADDRESS") if OS.get_environment("ADDRESS") != "" else "127.0.0.1")
		print("NET join: ", error_string(err))
	net.session_ended.connect(func(why): print("NET session ended: ", why))


var _begun := false

func _process(delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		return false
	t += delta
	if t > max_t:
		print("NET TIMEOUT at %.0f s (state %s)" % [t, str(rm.state) if rm else "no race"])
		_report(false)
		return true
	if role == "host" and not started:
		var want := int(OS.get_environment("PLAYERS")) if OS.get_environment("PLAYERS") != "" else 2
		if net.players.size() >= want:
			started = true
			print("NET players in: ", net.players.size(), " -> starting")
			net.start_race()
	if rm == null or not is_instance_valid(rm) or not rm.is_inside_tree():
		var was := rm
		rm = current_scene.get_node_or_null("RaceManager") as RaceManager if current_scene else null
		if rm != was:
			piloted = false
			finished_at = -1.0
			last_pos.clear()
		if rm and OS.get_environment("LAPS") != "":
			rm.laps = int(OS.get_environment("LAPS"))
	# LEAVE_AT (a joiner): quit the game this many seconds into the race.
	if rm and role == "join" and OS.get_environment("LEAVE_AT") != "" and rm.state == RaceManager.State.RACING and rm.race_time >= float(OS.get_environment("LEAVE_AT")):
		print("NET leaving mid-race at %.1f s" % rm.race_time)
		left_race = true
		_report(true)
		return true
	if rm and not piloted and rm.net != null and rm.car.is_inside_tree():
		piloted = true
		_autopilot()
	# SHOTS=<folder> (run with a display): pictures of the start and the race.
	if rm and OS.get_environment("SHOTS") != "" and rm.net:
		_shots()
	if rm and rm.state == RaceManager.State.FINISHED:
		if finished_at < 0.0:
			finished_at = t
			races_done += 1
			print("NET race %d over at %.1f s" % [races_done, t])
		elif races_done < races_wanted:
			# AGAIN=1: the host picks "Race again" (everyone, same track).
			if role == "host" and t - finished_at > 4.0 and not restarted.has(races_done):
				restarted[races_done] = true
				print("NET race again")
				rm.restart()
		elif (role == "host" and t - finished_at > 14.0) or (role != "host" and (t - finished_at > 10.0 or (t - finished_at > 2.0 and rm.racers.all(func(r): return float(r.finish_time) >= 0.0)))):
			# (The host last: leaving ends it for everyone. A joiner stays until
			# every car's time is in, up to 10 s: Oct 18, an AI car crossing 3 s
			# after the race was called was missed by a joiner that left at 2.)
			_report(true)
			return true
	return false


func _physics_process(delta: float) -> bool:
	if rm == null or rm.net == null or rm.state != RaceManager.State.RACING:
		return false
	var nr: NetRace = rm.net
	for i in nr.cars.size():
		var c := nr.cars[i] as RCCar
		if not is_instance_valid(c) or not c.net_puppet or not c.is_inside_tree():
			continue
		var p := c.global_position
		if last_pos.has(i):
			var moved := (p - (last_pos[i] as Vector3)).length()
			var expect := c.velocity.length() * delta
			frames[i] = int(frames.get(i, 0)) + 1
			# (a jump much bigger than its speed explains, not a respawn)
			if moved > expect * 2.5 + 0.35 and moved < NetRace.SNAP_DIST:
				hops[i] = int(hops.get(i, 0)) + 1
				if OS.has_environment("HOP_LOG") and int(hops[i]) % 5 == 1:
					print("NET HOP car %d at %.2f s: moved %.2f, speed says %.2f, frozen %.2f shrink %.2f bee %s flags %d" % [i, rm.race_time, moved, expect, c.frozen_left, c.shrink_left, c.bee != null, c.net_flags()])
		last_pos[i] = p
	return false


func _autopilot() -> void:
	var c := rm.car
	c.bot = true
	var ai := AIDriver.new()
	ai.name = "AIDriver"
	ai.car = c
	ai.plan = "main"
	ai.skill = 1.0
	# PACE (e.g. 0.6): this copy's car slower, so the others finish well
	# before it and watch it race (Oct 18: spectating).
	if OS.get_environment("PACE") != "":
		ai.skill = float(OS.get_environment("PACE"))
	ai.lane = 0.0
	ai.main_route = rm.main_route
	ai.high_route = rm.high_route
	ai.others = rm.racers.map(func(r): return r.car)
	c.add_child(ai)
	c.hit_taken.connect(func(): hits_taken += 1)
	c.item_used.connect(func(it): items_used[it] = int(items_used.get(it, 0)) + 1)
	c.car_bumped.connect(func(_i): bumps += 1)
	print("NET autopilot on (%s, id %d)" % [c.name, int(c.get_meta("net_id", -1))])


func _report(ok: bool) -> void:
	var res := {"role": role, "ok": ok, "time": t, "left": left_race, "races": races_done}
	if rm and rm.net:
		var nr: NetRace = rm.net
		var cars := []
		var order := rm.racers.duplicate()
		order.sort_custom(rm._ahead_of)
		for i in nr.cars.size():
			var r: Dictionary = nr.racers[i]
			cars.append({"id": i, "name": str(net.roster[i].name), "mine": nr.mine(i),
				"finish": snappedf(float(r.finish_time), 0.001), "laps": int(r.laps_done),
				"place": order.find(r) + 1, "hops": int(hops.get(i, 0)), "frames": int(frames.get(i, 0))})
		res["cars"] = cars
		res["snaps_in"] = nr.snaps_in
		res["events_in"] = nr.events_in
		res["ping_ms"] = net.ping_ms()
	res["hits_taken"] = hits_taken
	# (Oct 18) The cameras on the others after this copy finished, if it did first.
	if rm and rm._spectate:
		res["spectate"] = rm._spectate.shots_used
	res["items_used"] = items_used
	res["bumps"] = bumps
	var s := JSON.stringify(res, "  ")
	print("NET RESULT ", JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(s)
	net.leave(false)
	quit(0 if ok else 1)


var _shot_n := 0
var _go_t := -1.0

var _spec_shot_t := -99.0
var _spec_n := 0


func _shots() -> void:
	if rm.state == RaceManager.State.COUNTDOWN and rm._countdown < 2.0 and _shot_n == 0:
		_save()
	if rm.state == RaceManager.State.RACING:
		if _go_t < 0.0:
			_go_t = t
		for at in [3.0, 8.0, 14.0, 22.0]:
			if _shot_n < 5 and t - _go_t >= at and _shot_n == [3.0, 8.0, 14.0, 22.0].find(at) + 1:
				_save()
	if rm.state == RaceManager.State.FINISHED and _shot_n == 5:
		_save()
	# Watching the others after finishing first: one every 2.5 s.
	if rm._spectate and rm._spectate.active and t - _spec_shot_t > 2.5:
		_spec_shot_t = t
		_spec_n += 1
		root.get_texture().get_image().save_png("%s/%s_watch_%d.png" % [OS.get_environment("SHOTS"), role, _spec_n])


func _save() -> void:
	_shot_n += 1
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%d.png" % [OS.get_environment("SHOTS"), role, _shot_n])
