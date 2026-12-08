extends SceneTree
## Race against the AI: the player car is on autopilot (main road, no boost)
## and we watch every bot for 3 laps. Args: [max_seconds] [player: auto|idle]
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var max_frames := 60 * 260
var player_mode := "auto"
var respawns := {}
var knocks := {}   # name -> [wall hits, car bumps]
var grinds := {}
var highs := {}
var items := {}
var hits := {}
var shields := {}
var last_place := 0
var events: Array = []
var trace_name := ""
var trace_left := 0
var gap_min_y := {}
var jumps := {}
var trace_from := -1
var last_pos := {}
var _spike_pos := {}
var _spike_cool := {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: max_frames = int(a[0]) * 60
	if a.size() > 1: player_mode = a[1]
	if a.size() > 2: trace_name = a[2]
	if a.size() > 3: trace_from = int(a[3])
	RaceSetup.mode = "race"
	# OPP=<n> (Dec 7): how many AI racers in an Arcade race (default 7).
	if OS.get_environment("OPP") != "":
		RaceSetup.opponents = int(OS.get_environment("OPP"))
	# (No replay after the finish here: it stops every car. REPLAY=1 keeps it.)
	if not OS.has_environment("REPLAY"):
		OS.set_environment("NO_REPLAY", "1")
	# DRIVER / CAR (env): race as that driver in that car (else the plain car).
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	if OS.get_environment("CAR") != "":
		Garage.selected = Garage.index_of(OS.get_environment("CAR"))
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon"
	# GP=<cup 0..4> [GP_RACE=<0..4>]: a Grand Prix race (12 racers, points).
	if OS.get_environment("GP") != "":
		GrandPrix.start(int(OS.get_environment("GP")))
		GrandPrix.race = int(OS.get_environment("GP_RACE")) if OS.get_environment("GP_RACE") != "" else 0
		RaceSetup.mode = "grand_prix"
		if OS.get_environment("TRACK") == "":
			track = GrandPrix.track_id()
		print("GP cup %s race %d track %s nemesis %s rivals %s" % [GrandPrix.current_cup().name, GrandPrix.race, track, GrandPrix.nemesis, GrandPrix.field.filter(func(e): return e.rival).map(func(e): return e.id)])
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")

func steer_toward(path: Path3D, lookahead: float) -> void:
	var c := path.curve
	var off := c.get_closest_offset(path.to_local(car.global_position))
	var target := path.to_global(c.sample_baked(fposmod(off + lookahead, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)

var _perf_phys := 0.0
var _perf_proc := 0.0
var _perf_n := 0

func _physics_process(_d: float) -> bool:
	f += 1
	# PERF=1: average physics / process time (ms) every 2 s, with where you are.
	if OS.has_environment("PERF"):
		_perf_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_perf_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_perf_n += 1
		if f % 120 == 0:
			print("PERF f=%d phys %.2f ms proc %.2f ms objects %d at %s cp %d" % [f, _perf_phys / _perf_n, _perf_proc / _perf_n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), car.global_position.round(), rm.racers[0].next])
			_perf_phys = 0.0
			_perf_proc = 0.0
			_perf_n = 0
	# Mix checks (with --write-movie): MIX_SOLO=music|sfx|ambience mutes the
	# other buses so each one's level can be measured on its own (re-applied
	# every frame, since the settings can reset the buses).
	var solo := OS.get_environment("MIX_SOLO")
	if solo != "":
		for b in ["Music", "SFX", "Ambience"]:
			var bi := AudioServer.get_bus_index(b)
			if bi >= 0:
				AudioServer.set_bus_mute(bi, b.to_lower() != solo)
	# SPIKE=1: report any car going much faster than its boost speed, or
	# jumping further than it could have driven, with what it was doing.
	if OS.has_environment("SPIKE") and f > 3:
		for r in rm.racers:
			var c := r.car as RCCar
			if not c.is_inside_tree():
				continue
			var nm: String = r.name
			var sp := c.velocity.length()
			var prev: Vector3 = _spike_pos.get(nm, c.global_position)
			var jump := prev.distance_to(c.global_position)
			_spike_pos[nm] = c.global_position
			var cool := int(_spike_cool.get(nm, 0))
			if (sp > c.boost_speed * 1.6 or jump > maxf(c.boost_speed * 1.6, 60.0) / 60.0 * 1.5) and f > cool:
				_spike_cool[nm] = f + 30
				print("SPIKE f=%d %s speed %.0f (boost %.0f) jump %.1f at %s vel %s floor %s grind %s wallride %.1f held %.1f cannon %.1f hyper %s sus %s ext %s surf %s speedvar %.0f air %.1f" % [f, nm, sp, c.boost_speed, jump, c.global_position.round(), c.velocity.round(), c.is_on_floor(), c.is_grinding, c.wall_ride_left, c.held_left, c.cannon_left, c.is_hyper, c.is_sus(), c.external_velocity.round(), c.surface, c.speed, c.air_time() if c.has_method("air_time") else -1.0])
	# LAUNCH=1: report any car thrown well up into the air (more than 4 m
	# over the road below it) where it isn't on a cannon flight.
	if OS.has_environment("LAUNCH") and f > 3 and f % 6 == 0:
		for r in rm.racers:
			var c := r.car as RCCar
			if not c.is_inside_tree() or c.is_on_floor() or c.cannon_left > 0.0:
				continue
			var nm: String = r.name
			var off := route.curve.get_closest_offset(route.to_local(c.global_position))
			var rp := route.to_global(route.curve.sample_baked(off))
			var h := c.global_position.y - rp.y
			if h > 4.0 and Vector2(rp.x - c.global_position.x, rp.z - c.global_position.z).length() < 20.0 and f > int(_spike_cool.get(nm + "L", 0)):
				_spike_cool[nm + "L"] = f + 120
				print("LAUNCH f=%d %s %.1f m up at %s (road offset %.0f) vel %s air %.1f" % [f, nm, h, c.global_position.round(), off, c.velocity.round(), c.air_time()])
	if f == 2:
		for r in rm.racers:
			var nm: String = r.name
			respawns[nm] = 0
			grinds[nm] = 0
			highs[nm] = false
			events.append("f=%d %s: driver %s, car %s (%s) %s" % [f, nm, (r.car as RCCar).driver_id, (r.car as RCCar).model.resource_path.get_file() if (r.car as RCCar).model else "-", (r.car as RCCar).car_class, DriverTune.describe(r.car)])
			(r.car as RCCar).respawned.connect(func(): respawns[nm] += 1; events.append("f=%d %s RESPAWN near %s (was at %s)" % [f, nm, (r.car as Node3D).global_position.round(), last_pos.get(nm, Vector3.ZERO)]); if nm == trace_name and trace_left <= 0: trace_left = 300)
			(r.car as RCCar).grind_started.connect(func(): grinds[nm] += 1)
			knocks[nm] = [0, 0]
			(r.car as RCCar).wall_hit.connect(func(_v): knocks[nm][0] += 1)
			(r.car as RCCar).car_bumped.connect(func(_v): knocks[nm][1] += 1)
			(r.car as RCCar).hyper_changed.connect(func(on): events.append("f=%d %s hyper %s (speed %.1f)" % [f, nm, "ON" if on else "off", (r.car as RCCar).speed]))
			items[nm] = {}
			hits[nm] = 0
			shields[nm] = 0
			(r.car as RCCar).item_changed.connect(func(it): if it != "": items[nm][it] = items[nm].get(it, 0) + 1)
			(r.car as RCCar).item_used.connect(func(it): events.append("f=%d %s used %s" % [f, nm, it]))
			(r.car as RCCar).hit_taken.connect(func(): hits[nm] += 1; events.append("f=%d %s HIT (spin out)" % [f, nm]))
			(r.car as RCCar).shield_changed.connect(func(up): if up: shields[nm] += 1)
	if f > 2:
		for r in rm.racers:
			last_pos[r.name] = (r.car as Node3D).global_position.round()
	if player_mode == "auto":
		Input.action_press("accelerate")
		if car.item != "" and f % 120 == 0:
			Input.action_press("use_item")
		elif f % 120 == 2:
			Input.action_release("use_item")
		steer_toward(route, maxf(16.0, car.velocity.length() * 0.45))
	if main.name == "DirtStadium" and f > 2:
		# The crossover jump: did each racer clear the central straight?
		for r in rm.racers:
			var p: Vector3 = (r.car as Node3D).global_position
			var inside := p.x > 85.0 and p.x < 115.0 and p.z > -26.0 and p.z < 8.0
			var nm: String = r.name
			if inside:
				gap_min_y[nm] = minf(gap_min_y.get(nm, 99.0), p.y)
			elif gap_min_y.has(nm):
				var made := float(gap_min_y[nm]) > 2.5
				jumps[nm] = jumps.get(nm, "") + ("✓" if made else "✗")
				gap_min_y.erase(nm)
	if f > 2 and f % 60 == 0:
		for r in rm.racers:
			var ai: Node = (r.car as Node).get_node_or_null("AIDriver")
			if ai and ai.get("_on_high") and not highs[r.name]:
				highs[r.name] = true
				events.append("f=%d %s on the HIGH ROAD" % [f, r.name])
	if f == trace_from: trace_left = int(OS.get_environment("TRACE_LEN")) if OS.get_environment("TRACE_LEN") != "" else 120
	if trace_left > 0:
		trace_left -= 1
		for r in rm.racers:
			if r.name == trace_name and trace_left % 10 == 0:
				var c: RCCar = r.car
				events.append("   trace %s f=%d pos=%s spd=%.1f vel=%.1f floor=%s drift=%s in=%s held=%.1f ctl=%s spin=%s" % [r.name, f, c.global_position.snapped(Vector3.ONE*0.1), c.speed, c.velocity.length(), c.is_on_floor(), c.is_drifting, c.bot_input, c.held_left, c.controls_enabled, c.is_spinning()])
				if c.get_slide_collision_count() > 0:
					var col := c.get_slide_collision(0)
					events.append("      hit %s at %s n=%s" % [(col.get_collider() as Node).name, col.get_position().round(), col.get_normal().snapped(Vector3.ONE*0.01)])
	if rm.place != last_place and f > 200:
		events.append("f=%d t=%.1f you are P%d" % [f, rm.race_time, rm.place])
		last_place = rm.place
	if f % 1200 == 0:
		var line := "f=%d t=%.0f |" % [f, rm.race_time]
		for r in rm.racers:
			line += " %s L%d cp%d p=%.0f spd=%.0f%s |" % [r.name, r.laps_done, r.next, r.progress, (r.car as RCCar).velocity.length(), (" @" + str((r.car as Node3D).global_position.round())) if OS.has_environment("POS") else ""]
		events.append(line)
	# Anyone crawling? Say where (every 5 s).
	if f > 400 and f % 300 == 0:
		for r in rm.racers:
			var c: RCCar = r.car
			if r.finish_time < 0.0 and c.velocity.length() < 4.0 and c.controls_enabled:
				var col := ""
				if c.get_slide_collision_count() > 0:
					var k := c.get_slide_collision(0)
					col = " touching %s n=%s" % [(k.get_collider() as Node).get_path(), k.get_normal().snapped(Vector3.ONE * 0.01)]
				events.append("f=%d SLOW %s at %s%s" % [f, r.name, c.global_position.snapped(Vector3.ONE * 0.1), col])
	var all_done := true
	for r in rm.racers:
		if r.finish_time < 0.0: all_done = false
	if all_done or f >= max_frames:
		for e in events: print("  ", e)
		print("RESULTS (race_time %.1f):" % rm.race_time)
		for line in rm.call("_standings_lines"): print("  ", line)
		for r in rm.racers:
			print("  %-10s laps=%d finish=%.2f respawns=%d grinds=%d high=%s items=%s hits=%d shields=%d jumps=%s knocks=%s" % [r.name, r.laps_done, r.finish_time, respawns.get(r.name, 0), grinds.get(r.name, 0), highs.get(r.name, ""), items.get(r.name, 0), hits.get(r.name, 0), shields.get(r.name, 0), jumps.get(r.name, ""), knocks.get(r.name, [])])
		if GrandPrix.active and not GrandPrix.last_results.is_empty():
			print("GP RACE POINTS: ", GrandPrix.last_results.map(func(r): return "%s +%d" % [r.name, r.points]))
		print("  puddles left on track: ", main.get_tree().get_nodes_in_group("cars").size(), " cars; projectiles alive: ", main.find_children("*", "FoamDart", true, false).size())
		return true
	return false
