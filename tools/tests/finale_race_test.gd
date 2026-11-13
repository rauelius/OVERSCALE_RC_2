extends SceneTree
## The Finale (Nov 10), raced for real: Chase (driven by the AI, on the main
## road only) against Ernesto in Doctrine, point to point to the finish.
## Checks Ernesto is there, Doctrine-sized and item-free, and that both get
## to the finish. Prints the times and where Ernesto was along the way.
## (Nov 10) The first over the line ends it: then Ernesto's scenes.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/finale_race_test.gd -- --no-dev
var f := 0
var rm: Node
var ernesto: RCCar
var failed := 0
var log_next := 10.0
var seen := false
# (Nov 12) The heaven gates and the estate's meteor, seen during the race.
var gates_open := false
var meteor_started := false
var meteor_boomed := false
var meteor_hidden_checked := false
var meteor_clear := INF       # the nearest its middle came to the road
var meteor_seen := 0          # how long (ticks) it was up
var meteor_ahead := 0         # ... and in front of the car
var beam_d := -1.0
var saucers_seen := 0
var blast_pos := 0.0
var music_dip := 0.0
var music_db0 := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
var route_len := 0.0
var meteor_near := ""
var gate: Node
var met: Node


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	OS.set_environment("NO_REPLAY", "1")
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	Finale.start(self)


func _process(_d: float) -> bool:
	f += 1
	# (A freed node equals null: the flag says the race had started.)
	if seen and not is_instance_valid(rm):
		# (Nov 10) The race is over: on to Ernesto's scenes, won or lost.
		var won := not Finale.queue.is_empty() and str(Finale.queue[0].get("scene", "")) == "fin_win_01"
		print("RACE OVER: %s" % ("the player won" if won else "Ernesto won"))
		_ok(gates_open, "the pearly gates opened as the cars came")
		print("meteor: started %s, shot down %s" % [meteor_started, meteor_boomed])
		_ok(not meteor_started or meteor_boomed, "the meteor, once it comes, is rammed by the saucers and blown up")
		_ok(saucers_seen >= 2, "saucers flew at it first (%d)" % saucers_seen)
		_ok(blast_pos > 12.0, "Rauel's blast plays from its roar (%.1f s in), not its quiet opening" % blast_pos)
		_ok(music_dip > 25.0, "the blast drowns out the music (down %.0f dB)" % music_dip)
		_ok(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - music_db0) < 0.2, "and the music comes back to where it was")
		if meteor_started:
			var flen := route_len
			_ok(meteor_clear > 90.0, "the meteor keeps off every road (nearest %.0f m from a road's middle: %s)" % [meteor_clear, meteor_near])
			_ok(meteor_seen > 0 and float(meteor_ahead) / meteor_seen > 0.8, "it's in front of the car most of the way down (%d%% of the time)" % int(100.0 * meteor_ahead / maxi(meteor_seen, 1)))
			_ok(flen - beam_d > 450.0, "shot down with the run to the estate still to drive (%.0f m before the finish)" % (flen - beam_d))
		_ok(Finale.story and not Finale.active, "the race hands over to Ernesto's scenes")
		DirAccess.remove_absolute(Finale.SAVE)
		print("FINALE_RACE_RESULT failed=%d" % failed)
		quit(failed)
		return false
	if rm == null:
		rm = get_first_node_in_group("race_manager")
		if rm:
			var ai := AIDriver.new()
			ai.name = "AIDriver"
			ai.car = rm.car
			ai.skill = 1.0
			ai.main_route = rm.main_route
			rm.car.bot = true
			rm.car.add_child(ai)
			if OS.has_environment("FAST_PLAYER"):
				# (a stand-in for a good player: boosts and short cuts)
				rm.car.max_speed *= 1.35
				rm.car.boost_speed *= 1.35
		return false
	if ernesto == null:
		for c in get_nodes_in_group("cars"):
			if c != rm.car and c.has_meta("finale_boss"):
				ernesto = c
		if ernesto and ernesto.is_inside_tree():
			seen = true
			var cap := (ernesto.get_node("Collision") as CollisionShape3D).shape as CapsuleShape3D
			_ok(rm.racers.size() == 2, "one on one: %d racers" % rm.racers.size())
			_ok(cap.radius > 1.5, "Doctrine is big: capsule radius %.2f" % cap.radius)
			_ok(ernesto.engine_voice == "dodge", "Doctrine sounds like Rauel's Dodge")
		return false
	if gate == null:
		gate = root.find_child("PearlyGates", true, false)
		met = root.find_child("Meteor", true, false)
	if gate and float(gate.get("_t")) >= 0.0:
		gates_open = true
	if met and met.get_script() != null:
		if float(met.get("_t")) >= 0.0:
			meteor_started = true
			# (Nov 12: it was hidden with the ground while up in the sky.)
			var rz := root.find_child("SkyRealm", true, false)
			if rz and not meteor_hidden_checked:
				meteor_hidden_checked = true
				rz.call("_switch", true)
				_ok((met as Node3D).is_visible_in_tree(), "the meteor is drawn while you're up in the sky realm")
				rz.call("_switch", false)
		if bool(met.get("_boomed")):
			if not meteor_boomed:
				beam_d = rm.main_route.curve.get_closest_offset(rm.main_route.to_local(rm.car.global_position))
			meteor_boomed = true
		saucers_seen = maxi(saucers_seen, (met.get("_ships") as Array).size())
		var bp = met.get("_blast_player")
		if bp != null and is_instance_valid(bp) and (bp as AudioStreamPlayer).playing:
			blast_pos = maxf(blast_pos, (bp as AudioStreamPlayer).get_playback_position())
		music_dip = maxf(music_dip, music_db0 - AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
		var rock = met.get("_meteor")
		if rock != null and is_instance_valid(rock):
			var mp: Vector3 = (rock as Node3D).global_position
			for path in root.find_children("*", "Path3D", true, false):
				var c: Curve3D = (path as Path3D).curve
				if c and c.get_baked_length() > 50.0:
					var cd := mp.distance_to((path as Path3D).to_global(c.get_closest_point((path as Path3D).to_local(mp))))
					if cd < meteor_clear:
						meteor_clear = cd
						meteor_near = "%s, meteor at %s, player at road distance %.0f" % [path.name, str(mp.round()), rm.main_route.curve.get_closest_offset(rm.main_route.to_local(rm.car.global_position))]
			meteor_seen += 1
			route_len = rm.main_route.curve.get_baked_length()
			var to: Vector3 = mp - rm.car.global_position
			var fwd: Vector3 = -rm.car.global_basis.z
			if absf(rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)))) < 40.0:
				meteor_ahead += 1
	var t: float = rm.race_time
	if t > log_next:
		log_next += 15.0
		print("  player pos %s v %.1f floor %s" % [rm.car.global_position.round(), rm.car.velocity.length(), rm.car.is_on_floor()])
		print("t=%3.0f  player d=%6.0f  ernesto d=%6.0f  ernesto speed %.1f  item '%s'" % [t, rm.main_route.curve.get_closest_offset(rm.main_route.to_local(rm.car.global_position)), rm.main_route.curve.get_closest_offset(rm.main_route.to_local(ernesto.global_position)), ernesto.velocity.length(), ernesto.item])
	var done := 0
	for r in rm.racers:
		if float(r.finish_time) >= 0.0:
			done += 1
	if done > 0 and log_next < 9000.0:
		log_next = 9999.0
		for r in rm.racers:
			print("RACER %s finish %.1f" % [r.name, float(r.finish_time)])
	if t > float(OS.get_environment("FINALE_T") if OS.has_environment("FINALE_T") else "320"):
		for r in rm.racers:
			print("RACER %s finish %.1f" % [r.name, float(r.finish_time)])
		_ok(done == 2, "both finished")
		_ok(ernesto.item == "", "Ernesto never holds an item")
		print("FINALE_RACE_RESULT failed=%d" % failed)
		quit(failed)
	return false
