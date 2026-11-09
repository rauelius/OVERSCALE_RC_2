extends SceneTree
## Wheel-Ball online (Nov 8; part 1: 1v1, part 2: teams): copies of the game
## on this computer (run by tools/tests/net_soc_test.sh: a host and joiners).
## Env: NET=host|join  ARENA (default trinity_stadium)  OUT  DRIVER
##   SIZE (1-3: the match)  TEAM (this copy's: 0 Blue, 1 Orange)  PLAYERS
## Computer players fill each team (the host drives them).
## Each copy drives at the ball. The host shoots the ball into Orange's goal
## at GOAL_AT seconds (twice), then runs the clock down. Both must start
## together, agree on the score, the goals and the end, see the other's car
## move smoothly, and the joiner's ball must follow the host's (both log
## where it was, by host time, for the shell script to compare). The host
## counts the joiner's car touching the ball.

const SF := preload("res://scripts/soccar/soc_field.gd")

var net: Node
var role := ""
var started := false
var mgr: SocManager
var ns: NetSoc
var t := 0.0
var max_t := 150.0
var out := ""
var _begun := false
var go_seen := -1.0
var play_t := 0.0
var shots := 0
var clock_cut := false
var over_at := -1.0
var ball_log: Array = []
var last_pos := {}
var hops := {}
var frames := {}
var joiner_touches := 0
var _team_asked := false
## (Nov 9, Rauel: after a goal, cars not in the kickoff formation, his car
## in the goal) Each kickoff, 0.4 s into the countdown: every car on this
## screen at one of its team's kickoff spots?
var rolls := 0
var kick_checks := 0
var kick_bad: Array = []
var _cd_t := -1.0
var spots := {}
var _full_t := -1.0
## (Part 3, Nov 9) Contact, between the host and the first joiner (IDX=1):
## the host gives the joiner's car the ball, the joiner passes it on (its
## powerslide button); the host carries it, the joiner tackles the carrier
## (the ball comes loose on the host); the joiner's supersonic hit tackles
## the host's car (its doors open on both screens).
var p3 := {}
var _carry_frames := 0
var _host_carry_frames := 0
var _drift_held := 0


func _initialize() -> void:
	role = OS.get_environment("NET")
	out = OS.get_environment("OUT")
	if OS.get_environment("MAX") != "":
		max_t = float(OS.get_environment("MAX"))
	var drv := OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else ("chase" if role == "host" else "amelia")
	Roster.selected = Roster.index_of(drv)
	Garage.selected = Garage.pool_for(Roster.current())[0]
	Garage.paint = Color(0, 0, 0, 0)
	net = root.get_node("Net")


func _begin() -> void:
	if role == "host":
		print("NET host: ", error_string(net.host()))
		net.set_options({"mode": "soccar", "wb_arena": OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "trinity_stadium",
			"wb_size": int(OS.get_environment("SIZE")) if OS.get_environment("SIZE") != "" else 1})
	else:
		print("NET join: ", error_string(net.join("127.0.0.1")))
	net.session_ended.connect(func(why): print("NET session ended: ", why))


func _process(delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		return false
	t += delta
	if t > max_t:
		print("NET TIMEOUT at %.0f s" % t)
		_report(false)
		return true
	# Our team (once we're in the lobby).
	if not _team_asked and OS.get_environment("TEAM") != "" and net.players.has(net.my_id()):
		_team_asked = true
		net.want_team(int(OS.get_environment("TEAM")))
	if role == "host" and not started:
		var want := int(OS.get_environment("PLAYERS")) if OS.get_environment("PLAYERS") != "" else 2
		if net.players.size() >= want:
			if _full_t < 0.0:
				_full_t = t
			elif t - _full_t > 2.0:   # (the team picks in)
				started = true
				print("NET teams: ", net.team_counts(), " fit=", net.teams_fit())
				net.start_race()
	if mgr == null or not is_instance_valid(mgr):
		mgr = get_first_node_in_group("soc_manager") as SocManager
		return false
	if mgr.net == null:
		return false
	if ns == null and role == "host":
		mgr.ball.touched.connect(func(c):
			if c is RCCar and (c as RCCar).net_puppet and mgr.state == "play":
				joiner_touches += 1)
	ns = mgr.net
	if mgr.state == "play":
		play_t += delta
		# Drive at the ball.
		var c: RCCar = mgr.human
		var to := mgr.ball.global_position - c.global_position
		var fwd := -c.global_basis.z
		var side := fwd.cross(to.normalized()).y
		_drive(clampf(side * 3.0, 0.0, 1.0), clampf(-side * 3.0, 0.0, 1.0))
		if role == "host" and shots == 0:
			_host_part3()
		if role == "host":
			# Two shots into Orange's goal, then the clock nearly out.
			if shots < 2 and play_t > 6.0 + shots * 0.5:
				shots += 1
				play_t = 0.0
				mgr.ball.reset_to(Vector3(40, 3, 0), Vector3(35, 0, 0))
				# (Credited to a player: the first shot the host's, the
				# second a joiner's, so each gets a victory roll.)
				for id in ns.cars:
					var sc := ns.car_of(id)
					if sc and (sc == mgr.human if shots == 1 else (sc.net_puppet and sc.get_node_or_null("SocAI") == null and not ns.bots.has(id))):
						mgr.ball.last_touch = sc
						break
			elif shots >= 2 and not clock_cut and play_t > 6.0:
				clock_cut = true
				mgr.time_left = 2.0
	if mgr.state == "goal" and mgr.victory_car == mgr.human:
		# The victory roll: into the goal Blue scores in (Rauel's car ended
		# up there at the next kickoff).
		var vc: RCCar = mgr.human
		var to2 := Vector3(70, 0, 0) - vc.global_position
		var side2 := (-vc.global_basis.z).cross(to2.normalized()).y
		_drive(clampf(side2 * 3.0, 0.0, 1.0), clampf(-side2 * 3.0, 0.0, 1.0))
		rolls += 1
	if mgr.state == "over" and over_at < 0.0:
		over_at = t
		print("NET over at %.1f s: %s" % [t, mgr.score])
	if over_at >= 0.0 and t - over_at > (5.0 if role == "host" else 3.0):
		_report(true)
		return true
	return false


## A player's buttons, as a controller would press them (not bot_input):
## the throttle stays down all the time, kickoff countdowns too.
func _drive(left: float, right: float) -> void:
	Input.action_press("accelerate", 1.0)
	if left > 0.0:
		Input.action_press("steer_left", left)
	else:
		Input.action_release("steer_left")
	if right > 0.0:
		Input.action_press("steer_right", right)
	else:
		Input.action_release("steer_right")


## Host (Part 3): the joiner's car gets the ball at 1.5 s, ours at 3.5 s.
func _host_part3() -> void:
	var jc := ns.car_of(_first_joiner_id())
	if jc == null or not jc.net_puppet:
		return
	# (Given again if it's knocked loose some other way before the joiner's
	# turn: both cars drive at the ball, and a poke frees it.)
	if play_t > 1.5 and play_t < 3.4 and int(ns.events_in.get("fling", 0)) == 0 and mgr.ball.carrier == null:
		if _give_ball(jc):
			p3["gave_joiner"] = int(p3.get("gave_joiner", 0)) + 1
	elif play_t > 3.5 and play_t < 5.8 and int(ns.events_in.get("fumble_ask", 0)) == 0 and mgr.ball.carrier == null:
		if _give_ball(mgr.human):
			p3["gave_host"] = int(p3.get("gave_host", 0)) + 1


func _first_joiner_id() -> int:
	var roster: Array = net.roster
	var best := -1
	var low := -1
	for i in roster.size():
		var peer := int(roster[i].peer)
		if peer != 1 and peer != 0 and (low < 0 or peer < low):
			low = peer
			best = i
	return best


func _host_id() -> int:
	var roster: Array = net.roster
	for i in roster.size():
		if int(roster[i].peer) == 1:
			return i
	return -1


## (What SocBall._static_pull does on a catch.)
func _give_ball(c: RCCar) -> bool:
	var b: SocBall = mgr.ball
	if b.carrier or not c.visible:
		return false
	b.global_position = c.global_transform * SocBall.CARRY
	b.linear_velocity = c.velocity
	b.carrier = c
	(mgr.rigs[c] as SocRig).carrying = true
	b.last_touch = c
	return true


func _physics_part3() -> void:
	var me: RCCar = mgr.human
	var my_rig := mgr.rigs[me] as SocRig
	if role == "host":
		var cid := ns.id_of(mgr.ball.carrier)
		if cid != int(p3.get("_c", -1)):
			print("NET carrier %d -> %d at %.2f (fumbles %d, tackles %d)" % [int(p3.get("_c", -1)), cid, t, mgr.fumbles, mgr.tackles])
			p3["_c"] = cid
		var jid := _first_joiner_id()
		if p3.has("gave_joiner") and not p3.has("joiner_flung") and int(ns.events_in.get("fling", 0)) > 0 and mgr.ball.carrier != ns.car_of(jid):
			p3["joiner_flung"] = true
		if my_rig.is_tackled():
			p3["host_tackled"] = true
		if p3.has("gave_host") and mgr.ball.carrier == null and int(ns.events_in.get("fumble_ask", 0)) > 0:
			p3["host_fumbled"] = true
		return
	if OS.get_environment("IDX") != "1" or mgr.state != "play":
		return
	# Carrying (the host's ball says so): our charge, then a pass.
	if _drift_held > 0:
		_drift_held -= 1
		if _drift_held == 0:
			Input.action_release("drift")
	if ns.carrier_id == ns.my_id:
		_carry_frames += 1
		if my_rig.carrying:
			p3["carried"] = true
		if _carry_frames == 26 and not p3.has("pressed"):
			p3["pressed"] = true
			Input.action_press("drift")
			_drift_held = 3
	elif p3.has("pressed") and not p3.has("let_go"):
		p3["let_go"] = not my_rig.carrying and my_rig.static_left <= 0.0
	# The host's car carrying: tackle it (a boosted hit, sure to knock it loose).
	var hid := _host_id()
	var hc := ns.car_of(hid)
	if hc and ns.carrier_id == hid:
		_host_carry_frames += 1
		if _host_carry_frames == 6 and not p3.has("tackle_asked"):
			var dir := hc.global_position - me.global_position
			dir.y = 0.0
			me.velocity = dir.normalized() * 20.0
			mgr._boost_ago[me] = 0.0
			mgr.fumble_roll = 0.0
			mgr._on_rammed(me, hc, 30.0)
			mgr.fumble_roll = -1.0
			p3["tackle_asked"] = true
	if p3.has("tackle_asked") and int(ns.events_in.get("fumble", 0)) > 0:
		p3["fumble_seen"] = mgr.fumbles
	# Then a supersonic hit on the host's car (SocManager._check_demos).
	if hc and p3.has("fumble_seen") and not p3.has("demo") and ns.carrier_id == -1:
		var at := hc.global_position
		at.y = me.global_position.y
		if at.distance_to(me.global_position) > 0.5:
			me.global_transform = me.global_transform.looking_at(at, Vector3.UP)
			me.speed = SocRig.BOOST_BASE
			mgr._demo_contacts.append([me, hc, 30.0])
			mgr._check_demos()
			p3["demo"] = mgr.tackles
	if hc and (mgr.rigs[hc] as SocRig).is_tackled():
		p3["saw_host_tackled"] = true


func _physics_process(_delta: float) -> bool:
	if mgr == null or ns == null:
		return false
	_physics_part3()
	if mgr.state == "countdown" and mgr._t < 100.0:
		if _cd_t < 0.0:
			_cd_t = 0.0
		_cd_t += _delta
		if _cd_t >= 0.4 and _cd_t - _delta < 0.4:
			kick_checks += 1
			for c in mgr.cars:
				var best := 999.0
				var which := -1
				var ls := SF.lanes(int(mgr.teams[c]))
				for li in ls.size():
					var l: Vector3 = ls[li]
					var d := Vector2(c.global_position.x - l.x, c.global_position.z - l.z).length()
					if d < best:
						best = d
						which = li
				# (Nov 9, Rauel: the same spot every kickoff.)
				if best <= 1.5:
					if not spots.has(c):
						spots[c] = which
					elif int(spots[c]) != which:
						kick_bad.append([kick_checks, str(c.driver_id), "moved from spot %d to %d" % [int(spots[c]), which]])
				if best > 1.5:
					kick_bad.append([kick_checks, str(c.driver_id), "me" if c == mgr.human else ("puppet" if c.net_puppet else "ai"), snappedf(best, 0.1), snappedf(c.global_position.x, 0.1), snappedf(c.global_position.z, 0.1)])
	else:
		if _cd_t >= 0.0 and mgr.state == "play":
			# And again at GO.
			for c in mgr.cars:
				var best := 999.0
				for l in SF.lanes(int(mgr.teams[c])):
					best = minf(best, Vector2(c.global_position.x - l.x, c.global_position.z - l.z).length())
				if best > 1.5:
					kick_bad.append(["GO %d" % kick_checks, str(c.driver_id), "me" if c == mgr.human else ("puppet" if c.net_puppet else "ai"), snappedf(best, 0.1), snappedf(c.global_position.x, 0.1), snappedf(c.global_position.z, 0.1)])
		_cd_t = -1.0
	if go_seen < 0.0 and mgr.state == "play":
		go_seen = float(net.host_time())
		print("NET go at %.2f" % go_seen)
	# Where the ball is shown, by host time (both sides).
	if mgr.state == "play":
		var bp := mgr.ball.global_position
		ball_log.append([snappedf(float(net.host_time()), 0.001), snappedf(bp.x, 0.01), snappedf(bp.y, 0.01), snappedf(bp.z, 0.01)])
	for id in ns.cars:
		var c := ns.car_of(id)
		if c == null or not c.net_puppet:
			continue
		var p := c.global_position
		if last_pos.has(id) and mgr.state == "play":
			var moved := (p - (last_pos[id] as Vector3)).length()
			var expect := c.velocity.length() * _delta
			frames[id] = int(frames.get(id, 0)) + 1
			if moved > expect * 2.5 + 0.35 and moved < NetSoc.SNAP_DIST:
				hops[id] = int(hops.get(id, 0)) + 1
		last_pos[id] = p
	return false


func _report(ok: bool) -> void:
	var res := {"role": role, "ok": ok and over_at >= 0.0, "time": t, "go": go_seen}
	if mgr:
		res["score"] = [mgr.score[0], mgr.score[1]]
		res["goals"] = mgr.goals_log.size()
		res["goals_log"] = mgr.goals_log
		res["state"] = mgr.state
		res["kickoff_late"] = mgr.kickoff_late
		res["frozen_ball_joiner"] = mgr.ball.freeze if role != "host" else null
		var line := []
		for c in mgr.cars:
			line.append([str(c.driver_id), int(mgr.teams[c]), "me" if c == mgr.human else ("ai" if c.get_node_or_null("SocAI") else ("puppet" if c.net_puppet else "?"))])
		res["lineup"] = line
	if ns:
		res["me"] = ns.my_id
		res["snaps_in"] = ns.snaps_in
		res["ball_snaps_in"] = ns.ball_snaps_in
		res["events_in"] = ns.events_in
		var puppets := {}
		for id in ns.cars:
			var c := ns.car_of(id)
			if c and c.net_puppet:
				puppets[str(id)] = {"hops": int(hops.get(id, 0)), "frames": int(frames.get(id, 0)), "ai": c.get_node_or_null("SocAI") != null}
		res["puppets"] = puppets
	res["joiner_touches"] = joiner_touches
	res["kick_checks"] = kick_checks
	res["rolls"] = rolls
	res["kick_bad"] = kick_bad
	res["ball_log"] = ball_log
	res["p3"] = p3
	if mgr:
		res["fumbles"] = mgr.fumbles
		res["tackles"] = mgr.tackles
	print("NET RESULT ", JSON.stringify({"role": role, "ok": res.ok, "score": res.get("score"), "goals": res.get("goals")}))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res))
		f.close()
