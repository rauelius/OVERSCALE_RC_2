class_name SocManager
extends Node3D
## WheelBall (called Soc-Car until Oct 15; the ids, files and scenes keep
## "soccar"): runs one match in an arena (Rauel's Soc-Car design doc, Oct 9).
## Blue (you and any team-mates) defends the -X goal, orange the +X goal.
##   kickoffs from the mirrored lanes, facing the ball, 33 boost each, a
##     3-2-1 with the controls held
##   five minutes; a goal (1) when the whole ball is over the line; a
##     3-POINTER (Oct 15) when it's all the way into the small mouth in the
##     wall above the goal (SocField.goal_points); then both teams and the
##     ball reset for the next kickoff
##   VICTORY ROLL (Oct 15): from a goal to the next kickoff the scorer (you;
##     not an own goal, not an AI) keeps driving: boost, jumps, flips. The
##     ball's dead in the net meanwhile and everyone else coasts
##   TACKLE (Oct 15): an opponent who's boosting (or was within
##     FUMBLE_BOOST_WINDOW) and rams the ball carrier may knock it loose,
##     more likely the harder the hit (fumble_chance); without boost, never
##   at 0:00 play goes on until a goal or the ball next touches the floor;
##     tied then: sudden-death overtime (the clock counts up)
##   boost: the 33 at each kickoff, then powersliding (SocRig.SLIDE_CHARGE;
##     Rauel, Oct 11: no boost pads; USE_PADS brings the 4 full + 10 small
##     back)
##   hit someone at supersonic speed (near top boost speed): they're TACKLED
##     (Nov 1; was demolished): doors open, smoke, slow, no boost or
##     powerslide for 5 s (SocRig.tackle)
##   PRACTICE: just you and the ball, unlimited boost, no clock; BACK resets
##     to a kickoff, D-pad up sets up a shot to hit
## Built into each WheelBall arena scene by its builder (all arenas share the
## same field: SocField).

const F := preload("res://scripts/soccar/soc_field.gd")
## Boost pads on the field (off since Oct 11: powerslides charge the boost).
const USE_PADS := false

## Set by the WheelBall menu before the arena loads.
static var team_size := 1
static var practice := false
static var skill := 0.6
## (Nov 1) Story Mode's teams: {"blue": [driver, driver] (your two team-mates),
## "orange": [driver, ...]}. A driver here may be a made-up player for the
## story's teams: {"id": "", "first": "PATRICIA", "car": "<garage id>"}.
## Empty: the usual random drivers.
static var lineup := {}
## (Nov 8, Rauel) Local multiplayer (split screen, 2-4 players): each
## player's team by seat (0 blue, 1 orange), from the team screen
## (SocTeamPick). A team's empty spots are computer players.
static var human_teams: Array = []

@export var arena_name := "VIM Stadium"
@export var music_track := "stadium"
@export var match_seconds := 300.0

var ball: SocBall
var cars: Array[RCCar] = []
var rigs := {}          # car -> SocRig
var teams := {}         # car -> 0 / 1
var ais: Array[SocAI] = []
var pads: Array[SocPad] = []
var human: RCCar
var camera: SocCamera
var hud: SocHUD
## (Nov 8) Every human's car, camera and HUD, by seat (one each when alone:
## human, camera, hud are Player 1's).
var humans: Array[RCCar] = []
var cameras: Array[SocCamera] = []
var huds: Array[SocHUD] = []
var _split: CanvasLayer
## (Nov 8) Online (scripts/net/net_soc.gd): null when not.
var net: NetSoc
var score: Array[int] = [0, 0]
var time_left := 300.0
var state := "start"    # countdown, play, goal, over
var overtime := false
var zero_ball := false
var _t := 0.0
var _count_shown := 0
var _kickoff_touched := false
var _demo := {}         # car -> seconds until it's back
var _demo_guard := {}   # car -> seconds of protection after spawning
var _demo_contacts: Array = []
var _overlay: Control
var _role_t := 0.0
var _attackers := {}     # retain the attacker until another car is clearly closer
var _drill := 0
var _autoplay := OS.has_environment("SOC_AUTOPLAY")
var _tags := {}         # car -> its team marker
var _ptags := {}        # (Nov 8) car -> its player's "P2" tag (split screen)
## The scorer driving on between a goal and the kickoff (null: nobody).
var victory_car: RCCar = null
var last_goal_points := 0
## Seconds since each car last boosted (for tackles).
var _boost_ago := {}
## Each car's velocity at the start of this tick, before the cars move (the
## manager runs first): a tackle's "driving into the carrier" is judged on
## it, since by the time a car reports a ram its own move has already slid
## the speed into the other car away.
var _pre_vel := {}
var fumble_rng := RandomNumberGenerator.new()
## Tests: >= 0 replaces the random roll (a fumble when roll < chance).
var fumble_roll := -1.0
var fumbles := 0
var tackles := 0
## Goals this match, [team, scorer's driver id] (tests, the story).
var goals_log: Array = []


func _ready() -> void:
	add_to_group("soc_manager")
	Tutorial.attach(self)   # (Nov 25: Amelia & Jozi's tutorial, when it's on)
	fumble_rng.randomize()
	time_left = match_seconds
	_setup.call_deferred()


func _setup() -> void:
	var world := get_parent()
	F.add_goal_transitions(world)
	F.round_goal_interiors(world)
	F.add_upper_goals(world)
	# The pads.
	for p: Array in (F.pads() if USE_PADS else []):
		var pad := SocPad.new()
		pad.setup(bool(p[2]))
		pad.name = "Pad"
		pad.position = Vector3(float(p[0]), 0.0, float(p[1]))
		world.add_child(pad)
		pads.append(pad)
	# The ball.
	ball = SocBall.new()
	ball.name = "Ball"
	world.add_child(ball)
	ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
	# The 3-point goals' screens stop cars, not the ball.
	for n in get_tree().get_nodes_in_group("soc_ball_pass"):
		if n is PhysicsBody3D and world.is_ancestor_of(n):
			ball.add_collision_exception_with(n)
			ball.pass_through.append((n as PhysicsBody3D).get_rid())
	ball.touched.connect(_on_touched)
	ball.floor_hit.connect(_on_ball_floor)
	if NetSoc.online():
		_setup_online()
	# The cars: you (blue), team-mates, the other team.
	var others: Array = []
	for d in Roster.DRIVERS:
		if str(d.id) != str(Roster.current().get("id", "")):
			others.append(d)
	others.shuffle()
	var n := 1 if practice else clampi(team_size, 1, 3)
	var k := 0
	if local_multi():
		_setup_multi(n, others)
	if net:
		n = maxi(team_size, 1)
	for team in (0 if local_multi() or net else 2):
		if practice and team == 1:
			break
		var set_list: Array = lineup.get("blue" if team == 0 else "orange", []) if not practice else []
		for i in (n if set_list.is_empty() else (set_list.size() + (1 if team == 0 else 0))):
			var is_human := team == 0 and i == 0
			var d: Dictionary = Roster.current() if is_human else (others[k % others.size()] if set_list.is_empty() else set_list[i - (1 if team == 0 else 0)])
			var c := _make_car(is_human, d, team, k)
			if not is_human:
				k += 1
			cars.append(c)
	if not lineup.is_empty():
		n = maxi((lineup.get("blue", []) as Array).size() + 1, (lineup.get("orange", []) as Array).size())
	ball.cars = cars
	# Camera and HUD (one each per player).
	for h in humans:
		var cam := SocCamera.new()
		cam.name = "SocCamera" if cameras.is_empty() else "SocCamera%d" % (cameras.size() + 1)
		cam.car = h
		cam.rig = rigs[h]
		cam.ball = ball
		world.add_child(cam)
		cameras.append(cam)
		var hd := SocHUD.new()
		hd.name = "SocHUD" if huds.is_empty() else "SocHUD%d" % (huds.size() + 1)
		hd.car = h
		hd.rig = rigs[h]
		world.add_child(hd)
		hd.set_face(h.driver_id)
		hd.set_score(0, 0)
		huds.append(hd)
	camera = cameras[0]
	hud = huds[0]
	camera.make_current()
	if huds.size() > 1:
		# (Nov 8) Split screen: Basher Park Hang-Out's (two one above the
		# other, three or four in quarters).
		_split = load("res://scripts/stunt/stunt_split.gd").new()
		_split.name = "SocSplit"
		world.add_child(_split)
		_split.call("build", cameras, huds)
		# (The split screen's "P2" goes top left: the boost dial has the
		# bottom right corner here.)
		for i in huds.size():
			for l in huds[i].get_children():
				if l is Label and (l as Label).text == "P%d" % (i + 1):
					(l as Label).set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
					(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
					(l as Label).offset_left = 30
					(l as Label).offset_top = 16
					(l as Label).offset_right = 200
					(l as Label).offset_bottom = 80
	if practice:
		hud.set_clock(0.0)
		hud.set_names("PRACTICE  ·  %s" % arena_name.to_upper())
		hud.set_hint("D-pad up: set up a shot   X boost (unlimited)   A jump, again + stick: dodge   Y in the air: trick   LB powerslide   SELECT ball cam")
		(rigs[human] as SocRig).infinite_boost = true
	else:
		for hd in huds:
			hd.set_clock(time_left)
			hd.set_names("%dv%d  ·  %s" % [n, n, arena_name.to_upper()])
		hud.set_hint("RT gas   LT brake   X boost   A jump, again + stick: dodge   Y in the air: trick   LB powerslide (circle at full boost: charge)   SELECT ball cam")
	# Who's on which team, by the crests (Oct 14, Rauel): yours first.
	var rosters := [[], []]
	for c in cars:
		var nm := str(c.get_meta("driver_name", "")).to_upper()
		if c == human and humans.size() == 1:
			rosters[int(teams[c])].push_front(nm + " (YOU)")
		elif humans.has(c):
			rosters[int(teams[c])].push_front(nm + " (P%d)" % (c.player_index + 1))
		else:
			rosters[int(teams[c])].append(nm)
	for hd in huds:
		hd.set_teams(rosters[0], rosters[1])
	var music := get_node_or_null("/root/Music")
	if music:
		# The arena's own song (Rauel's Soc-Car list), by its name in snake case.
		var own := "sc_" + arena_id_of(arena_name)
		music.play_track(own if music.TRACKS.has(own) else music_track)
	_msg("WHEELBALL", arena_name, PRUI.AMBER, 2.0)
	_kickoff(true)
	if net:
		net.local_ready()


# ------------------------------------------------------------ online
## (Nov 8) Online: the cars from the lobby's roster (every computer the same:
## ids, teams, drivers, cars, paints). Ours is driven here, the others are
## puppets (NetSoc).
func _setup_online() -> void:
	net = NetSoc.new()
	net.name = "NetSoc"
	net.manager = self
	add_child(net)
	var N := NetSoc._net()
	var roster: Array = N.roster
	var most := [0, 0]
	for i in roster.size():
		var e: Dictionary = roster[i]
		var team := int(e.get("team", i % 2))
		most[team] += 1
		var mine := int(e.peer) == int(N.my_id())
		# (Part 2) A computer player: the host drives it, it's a puppet elsewhere.
		var host_bot: bool = int(e.peer) == 0 and N.is_host()
		var c := _make_car(mine, Roster.driver(str(e.driver)), team, i, 0, e)
		if host_bot:
			c.bot = true
			_add_ai(c, team)
		cars.append(c)
		net.add_car(i, c, mine, host_bot)
	team_size = maxi(maxi(most[0], most[1]), 1)


## (Tests) How late a joiner's worst kickoff message came (s past its GO).
var kickoff_late := -9.0


## A joiner, not the host: the host runs the ball, the clock and the score.
func net_client() -> bool:
	return net != null and not net.is_host()


## Host: everyone's in, the first kickoff.
func net_begin() -> void:
	_kickoff(true)


## Joiner: the host's kickoff, GO at host time `go`.
func net_kickoff(go: float, first: bool, s0: int, s1: int) -> void:
	score = [s0, s1]
	for hd in huds:
		hd.set_score(score[0], score[1])
	_kickoff(first)
	_t = maxf(go - net.host_time(), 0.05)
	kickoff_late = maxf(kickoff_late, net.host_time() - go)


## Joiner: the host's goal (its scorer, its score).
func net_goal(team: int, points: int, scorer: RCCar, s0: int, s1: int) -> void:
	ball.last_touch = scorer
	_goal(team, points)
	score = [s0, s1]
	for hd in huds:
		hd.set_score(score[0], score[1])


func net_clock(t: float, zb: bool, ot: bool) -> void:
	time_left = t
	zero_ball = zb
	overtime = ot
	if state == "play":
		for hd in huds:
			hd.set_clock(time_left, overtime, zero_ball)


func net_time_up(s0: int, s1: int) -> void:
	score = [s0, s1]
	_start_overtime_soon()


func net_overtime() -> void:
	overtime = true
	zero_ball = false
	time_left = 0.0
	_msg("OVERTIME", "next goal wins", PRUI.AMBER, 2.4)


func net_over(s0: int, s1: int) -> void:
	score = [s0, s1]
	for hd in huds:
		hd.set_score(score[0], score[1])
	if state != "over":
		_end_match()


## Someone left: their car goes. In a 1v1 that's the match (the host ends it).
func net_left(c: RCCar, who: String) -> void:
	_msg("%s LEFT" % who.to_upper(), "", PRUI.AMBER, 2.4)
	if c:
		c.visible = false
	if net and net.is_host() and state != "over":
		var left := [0, 0]
		for car in cars:
			if car.visible:
				left[int(teams[car])] += 1
		if left[0] == 0 or left[1] == 0:
			_end_match()


## (Nov 8) Local multiplayer: 2-4 players on one screen, in a normal match
## (not Story Mode or Practice).
func local_multi() -> bool:
	return _P().multi() and not practice and lineup.is_empty() and not SocStory.active


## Each team: its players (their own drivers, cars and buttons), then
## computer players for the spots left (none of them a player's driver).
func _setup_multi(n: int, others: Array) -> void:
	var nh: int = _P().count()
	var ht := default_teams(nh, n, human_teams)
	var mine := {}
	for i in nh:
		mine[str(Roster.DRIVERS[int(_P().slots[i].driver)].get("id", ""))] = true
	var pool: Array = others.filter(func(d): return not mine.has(str(d.get("id", ""))))
	var k := 0
	for team in 2:
		var seats := 0
		for i in nh:
			if int(ht[i]) == team:
				cars.append(_make_car(true, Roster.DRIVERS[int(_P().slots[i].driver)], team, i, i))
				seats += 1
		for j in maxi(n - seats, 0):
			cars.append(_make_car(false, pool[k % pool.size()], team, k))
			k += 1
	# (By seat: P1's view top left, P2's next, ...)
	humans.sort_custom(func(a: RCCar, b: RCCar): return a.player_index < b.player_index)


## Where the players start: last time's teams if they still fit, otherwise
## P1 and P3 blue, P2 and P4 orange (the rest wherever there's room).
static func default_teams(n: int, size: int, last: Array) -> Array:
	if last.size() == n and fits(last, size):
		return last.duplicate()
	var out: Array = []
	var room := [size, size]
	for i in n:
		var want := i % 2
		if room[want] <= 0:
			want = 1 - want
		room[want] -= 1
		out.append(want)
	return out


## No team has more players than its size.
static func fits(t: Array, size: int) -> bool:
	return t.count(0) <= size and t.count(1) <= size


## A big message on every player's screen.
func _msg(text: String, sub := "", color := Color.WHITE, seconds := 1.6) -> void:
	for hd in huds:
		hd.message(text, sub, color, seconds)


## The HUD of the player driving `c` (null: a computer player).
func hud_of(c: RCCar) -> SocHUD:
	var i := humans.find(c)
	return huds[i] if i >= 0 and i < huds.size() else null


func _make_car(is_human: bool, d: Dictionary, team: int, idx: int, seat := 0, net_e := {}) -> RCCar:
	var c := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	c.use_garage = false
	if not net_e.is_empty():
		# (Nov 8) Online: the roster's car and paint; ours or a puppet.
		c.name = "Net_%d" % idx
		Garage.apply(c, int(net_e.car))
		var np: Color = net_e.get("paint", Color(0, 0, 0, 0))
		if np.a > 0.0:
			c.paint_color = np
		if is_human:
			c.add_to_group("human_cars")
			c.player_index = 0
			human = c
			humans.append(c)
		else:
			c.player_index = -1
	elif is_human and local_multi() and seat < _P().slots.size():
		# (Nov 8) This seat's player: their car, paint and buttons.
		var slot: Dictionary = _P().slots[seat]
		c.name = "Car%d" % (seat + 1)
		Garage.apply(c, int(slot.car))
		var sp: Color = slot.get("paint", Color(0, 0, 0, 0))
		if sp.a > 0.0:
			c.paint_color = sp
		c.add_to_group("human_cars")
		c.input_prefix = _P().prefix(seat)
		c.player_index = seat
		humans.append(c)
		if seat == 0:
			human = c
	elif is_human:
		c.name = "Car1"
		if Garage.selected < 0:
			Garage.selected = Garage.load_choice()
		Garage.apply(c, Garage.selected)
		if Garage.paint.a > 0.0:
			c.paint_color = Garage.paint
		c.add_to_group("human_cars")
		c.player_index = 0
		human = c
		humans.append(c)
		if _autoplay:
			c.bot = true
	else:
		c.name = "Bot_%d" % idx
		var pool := Garage.pool_for(d)
		var ci: int = pool[randi() % pool.size()] if not pool.is_empty() else 0
		if d.has("car") and Garage.index_of(str(d.car)) >= 0:
			ci = Garage.index_of(str(d.car))
		Garage.apply(c, ci)
		c.bot = true
		c.player_index = -1
	# Team colours (Oct 14, Rauel): every car, yours too, in its own shade of
	# its team's colour (was: bots flat blue / orange, yours unchanged).
	c.paint_color = team_paint(c.paint_color, team)
	c.driver_id = str(d.get("id", ""))
	c.set_meta("driver_name", str(d.first) if str(d.get("first", "")) != "" else str(d.get("last", "")))
	DriverTune.apply(c, d)
	c.kill_height = -30.0
	get_parent().add_child(c)
	var rig := SocRig.new()
	rig.name = "SocRig"
	rig.team = team
	c.add_child(rig)
	rigs[c] = rig
	teams[c] = team
	c.rammed.connect(func(other: Node, closing: float):
		if other is RCCar and c.speed >= SocRig.BOOST_BASE * 0.97:
			_demo_contacts.append([c, other, closing]))
	c.rammed.connect(func(other: Node, closing: float): _on_rammed(c, other, closing))
	if c.bot:
		_add_ai(c, team, is_human)
	if is_human and local_multi():
		# (Nov 8) Split screen: "P2" over each player's car, in their team's colour.
		var lt := Label3D.new()
		lt.name = "PlayerTag"
		lt.text = "P%d" % (seat + 1)
		lt.font_size = 80
		lt.pixel_size = 0.012
		lt.outline_size = 20
		lt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lt.no_depth_test = true
		lt.modulate = Color(0.55, 0.78, 1.0) if team == 0 else Color(1.0, 0.68, 0.3)
		lt.top_level = true
		c.add_child(lt)
		_ptags[c] = lt
	# A team marker over the car (a blue / orange arrow, seen through walls).
	if not is_human:
		var tag := MeshInstance3D.new()
		tag.name = "TeamTag"
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, 0.7, 0.2)
		tag.mesh = pm
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.albedo_color = Color(0.4, 0.65, 1.0) if team == 0 else Color(1.0, 0.6, 0.2)
		tm.no_depth_test = true
		tm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		tag.material_override = tm
		tag.top_level = true      # (stays above the car, upright, as it flips)
		tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(tag)
		_tags[c] = tag
	return c


## A computer player's brain (SocAI).
func _add_ai(c: RCCar, team: int, is_human := false) -> void:
	var ai := SocAI.new()
	ai.name = "SocAI"
	ai.skill = skill if not is_human else 0.8
	ai.rig = rigs[c]
	ai.ball = ball
	ai.team = team
	ai.manager = self
	c.add_child(ai)
	ais.append(ai)


## A car's paint turned into its team's colour, keeping as much of its own
## as it can (Oct 14, Rauel: Chase's dark blue stays on blue, and turns
## burgundy on orange). The hue moves to the nearest in the team's range
## (blue: sky to deep blue; orange: red to orange), the shade and most of
## the strength stay; greys and whites take the middle of the range.
static func team_paint(base: Color, team: int) -> Color:
	var lo := 0.55 if team == 0 else -0.03     # (hues, 0..1 round the wheel)
	var hi := 0.69 if team == 0 else 0.085
	var h := base.h
	var s := base.s
	var v := base.v
	if s < 0.18:
		h = (lo + hi) * 0.5
	else:
		var hh := h if team == 0 or h < 0.5 else h - 1.0   # (reds either side of 0)
		if hh < lo or hh > hi:
			var to_lo := absf(fposmod(hh - lo + 0.5, 1.0) - 0.5)
			var to_hi := absf(fposmod(hh - hi + 0.5, 1.0) - 0.5)
			hh = lo if to_lo < to_hi else hi
		h = fposmod(hh, 1.0)
	s = clampf(maxf(s, 0.6), 0.6, 1.0)
	v = clampf(v, 0.32, 0.95)
	return Color.from_hsv(h, s, v)


## Everyone to their kickoff lanes facing the ball, the ball in the middle,
## 33 boost, then 3-2-1.
func _kickoff(first := false) -> void:
	state = "countdown"
	_t = 3.0 if not first else 4.5
	_count_shown = 4
	_kickoff_touched = false
	_attackers.clear()
	_role_t = 0.0
	_end_victory_roll()
	_demo_contacts.clear()
	_face("back_in")
	ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
	ball.freeze = true
	for p in pads:
		p.reset()
	var by_team := [[], []]
	for c in cars:
		by_team[int(teams[c])].append(c)
	for team in 2:
		var lanes := F.lanes(team)
		var order := F.lane_order(maxi((by_team[team] as Array).size(), 1))
		# (Nov 9, Rauel: "Starting positions should be FIXED for both sides.
		# No swapping of car positions after scoring.") Each car keeps its
		# spot every kickoff.
		for i in (by_team[team] as Array).size():
			var c: RCCar = by_team[team][i]
			var lane: Vector3 = lanes[order[i % order.size()]]
			_place(c, lane)
	for ai in ais:
		ai.kickoff = true
	_launch_setup()
	if net:
		# (Online: the host's countdown, everyone's GO at the same moment.)
		if net.is_host() and net.started():
			net.send_kickoff(net.host_time() + _t, first, score[0], score[1])
		else:
			_t = 9999.0


func _place(c: RCCar, at: Vector3) -> void:
	var face := (Vector3(0, at.y, 0) - at)
	face.y = 0.0
	var xf := Transform3D(Basis.looking_at(face.normalized(), Vector3.UP), at)
	c.global_transform = xf
	c.set_respawn_point(xf)
	c.freeze()
	if rigs.has(c):
		(rigs[c] as SocRig).reset_motion()
	c.visible = true
	c.controls_enabled = false
	c._set_boost(33.0)
	c.process_mode = Node.PROCESS_MODE_INHERIT
	_demo.erase(c)
	_demo_guard[c] = 2.0


func _physics_process(delta: float) -> void:
	if ball == null:
		return
	match state:
		"countdown":
			for c in cars:
				c.freeze()
			_launch_tick(delta)
			_t -= delta
			var n := int(ceil(_t))
			if n != _count_shown and n <= 3 and n >= 1:
				_count_shown = n
				_msg(str(n), "", Color.WHITE, 0.9)
				_play("countdown")
			if _t <= 0.0:
				_msg("GO!", "", PRUI.ORANGE, 0.8)
				_play("go")
				if score[0] + score[1] == 0 and not practice:
					_bark("start")   # (Nov 6: the first kickoff only)
				if not net_client():
					ball.freeze = false
				for c in cars:
					c.controls_enabled = true
				state = "play"
				_launch_go()
		"play":
			_late_start(delta)
			_tick_play(delta)
		"goal":
			_t -= delta
			_tick_pads()
			# (Only the scorer drives; everyone else stays hands-off.)
			for c in cars:
				if c != victory_car:
					c.controls_enabled = false
			if _t <= 0.0 and not net_client():
				if _forfeit_due():
					forfeited = SocStory._title_case(str(SocStory.MATCHES[SocStory.current()].team))
					_end_match()
				elif overtime or (zero_ball and score[0] != score[1]):
					_end_match()
				elif zero_ball:
					_start_overtime()
				else:
					_kickoff()
	_tick_demos(delta)
	for c in cars:
		_pre_vel[c] = c.velocity
		var r := rigs.get(c) as SocRig
		if c.is_boosting or (r and r.is_supersonic()):
			_boost_ago[c] = 0.0
		else:
			_boost_ago[c] = float(_boost_ago.get(c, 9.0)) + delta
	for c in _tags:
		var tg := _tags[c] as Node3D
		tg.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), (c as Node3D).global_position + Vector3.UP * 2.7)
		tg.visible = (c as Node3D).visible
	for c in _ptags:
		var pt := _ptags[c] as Node3D
		pt.global_position = (c as Node3D).global_position + Vector3.UP * 2.4
		pt.visible = (c as Node3D).visible


func _tick_play(delta: float) -> void:
	if net_client():
		# (Online, a joiner: the host's clock, goals and ball.)
		_tick_pads()
		return
	if not practice:
		if overtime:
			time_left += delta
			for hd in huds:
				hd.set_clock(time_left, true)
		elif not zero_ball:
			time_left -= delta
			if time_left <= 0.0:
				time_left = 0.0
				zero_ball = true
				_play("finish", -4.0)
				# Ball on the floor right now: it's over.
				if ball.on_main_floor():
					_on_ball_floor()
					return
			for hd in huds:
				hd.set_clock(time_left, false, zero_ball)
	_tick_pads()
	_tick_roles(delta)
	_check_demos()
	# A goal: the whole ball over the line, inside the goal (1), or all the
	# way into a 3-point mouth above it (3).
	var bp := ball.global_position
	var pts := F.goal_points(bp)
	if pts > 0:
		_goal(0 if bp.x > 0.0 else 1, pts)
		return
	# Out of the arena somehow: back to the middle.
	if bp.y < -10.0 or absf(bp.x) > F.L * 0.5 + F.GOAL_D + 4.0 or absf(bp.z) > F.W * 0.5 + 4.0:
		ball.reset_to(Vector3(0, 8, 0))
	if practice:
		var ip := human.input_prefix
		# (Nov 20, Rauel: Select is the ball cam now; the kickoff restart is
		# in the pause menu.)
		if Input.is_action_just_pressed(ip + "dump_item"):
			_shot_drill()


func _tick_pads() -> void:
	for c in cars:
		if not c.visible:
			continue
		var p := c.global_position
		if p.y > 3.5 or c.boost >= 99.9:
			continue
		for pad in pads:
			if not pad.available():
				continue
			var d := Vector2(p.x - pad.global_position.x, p.z - pad.global_position.z).length()
			if d < pad.radius():
				var add := pad.take()
				c._set_boost(minf(c.boost + add, 100.0))
				if humans.has(c):
					_play("pad", -8.0 if not pad.full else -2.0)


func nearest_full_pad(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for pad in pads:
		if pad.full and pad.available():
			var d := from.distance_to(pad.global_position)
			if d < bd:
				bd = d
				best = pad.global_position
	return best


## Who goes for the ball: per team, nearest attacks, next supports, the
## rest cover (you count, so team-mates play round you).
func _tick_roles(delta: float) -> void:
	_role_t -= delta
	if _role_t > 0.0:
		return
	_role_t = 0.3
	var bp := ball.global_position
	for team in 2:
		var mine: Array = []
		for c in cars:
			if int(teams[c]) == team and c.visible:
				mine.append(c)
		mine.sort_custom(func(a, b): return (a as Node3D).global_position.distance_to(bp) < (b as Node3D).global_position.distance_to(bp))
		if not mine.is_empty():
			var previous = _attackers.get(team)
			if is_instance_valid(previous) and mine.has(previous) and _kickoff_touched:
				var nearest: RCCar = mine[0]
				if previous.global_position.distance_to(bp) <= nearest.global_position.distance_to(bp) + 4.0:
					mine.erase(previous)
					mine.push_front(previous)
			_attackers[team] = mine[0]
		for i in mine.size():
			var ai := (mine[i] as Node).get_node_or_null("SocAI") as SocAI
			if ai:
				ai.role = "attack" if i == 0 else ("support" if i == 1 else "cover")
				if ai.kickoff and i > 0:
					ai.kickoff = false
					ai.role = "support" if i == 1 else "cover"


## TACKLES (Oct 15, Rauel: "the car carrying the ball can be rammed and the
## ball knocked out of it ... the car hitting it to have boosted ... the
## more momentum they hit the ball holder with, the higher the chance the
## ball is dropped"; on Oct 14 any hard hit knocked it loose). The hitter
## must be boosting, or have been within FUMBLE_BOOST_WINDOW (supersonic
## counts), and driving into the carrier. Its momentum into the carrier is
## the closing speed along the contact x the hitter's mass over the
## carrier's: nothing under FUMBLE_MIN, rising straight to FUMBLE_MAX at
## FUMBLE_FULL (a solid boosted hit, ~18.5 m/s closing, is about even; a
## supersonic hit head-on, 28+ m/s, is FUMBLE_MAX).
const FUMBLE_BOOST_WINDOW := 0.3
const FUMBLE_MIN := 9.0          # (SocBall.KNOCK_CLOSING)
const FUMBLE_FULL := 28.0        # (top boost speed into a car standing still)
const FUMBLE_MAX := 0.95


## The chance a hit knocks the ball loose: `boosted` (the hitter), the
## closing speed (m/s) and the hitter's mass over the carrier's.
static func fumble_chance(boosted: bool, closing: float, mass_ratio := 1.0) -> float:
	if not boosted:
		return 0.0
	var momentum := closing * clampf(mass_ratio, 0.5, 2.0)
	return FUMBLE_MAX * clampf((momentum - FUMBLE_MIN) / (FUMBLE_FULL - FUMBLE_MIN), 0.0, 1.0)


## Whether `c` counts as boosting for a tackle right now.
func boosted_recently(c: RCCar) -> bool:
	var r := rigs.get(c) as SocRig
	return c.is_boosting or (r != null and r.is_supersonic()) or float(_boost_ago.get(c, 9.0)) <= FUMBLE_BOOST_WINDOW


func _on_rammed(a: RCCar, b: Node, closing: float) -> void:
	var carrier := carrier_car()
	if ball == null or carrier == null or state != "play":
		return
	if not (b is RCCar) or not teams.has(b) or not teams.has(a) or int(teams[a]) == int(teams[b]):
		return
	var hitter: RCCar
	if carrier == b:
		hitter = a
	elif carrier == a:
		hitter = b as RCCar
	else:
		return
	if net and hitter.net_puppet:
		return   # (online: the hitter's own computer decides, Nov 9)
	try_tackle(hitter, carrier, closing)


## Who has the ball (online, a joiner: the host's ball says, NetSoc).
func carrier_car() -> RCCar:
	if ball == null:
		return null
	if net_client():
		return net.car_of(net.carrier_id)
	return ball.carrier


## A hit on the carrier: roll for a fumble. Returns true if it came loose.
func try_tackle(hitter: RCCar, carrier: RCCar, closing: float) -> bool:
	if ball == null or carrier_car() != carrier or hitter == carrier:
		return false
	var dir := carrier.global_position - hitter.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -hitter.global_basis.z
		dir.y = 0.0
	dir = dir.normalized()
	# The hitter has to be driving into the carrier (not just be run into).
	var hv: Vector3 = _pre_vel.get(hitter, hitter.velocity)
	var into := maxf(maxf(hv.dot(dir), hitter.velocity.dot(dir)), hitter.speed * (-hitter.global_basis.z).dot(dir))
	if into < 3.0:
		return false
	var chance := fumble_chance(boosted_recently(hitter), closing, hitter.mass / maxf(carrier.mass, 0.01))
	if chance <= 0.0:
		return false
	var roll := fumble_roll if fumble_roll >= 0.0 else fumble_rng.randf()
	if roll >= chance:
		return false
	if net_client():
		# (Online, Nov 9: the host has the ball; it knocks it loose and
		# tells everyone, "fumble".)
		net.send("fumble_ask", [net.id_of(carrier), net.id_of(hitter), dir, closing])
		return true
	ball.fumble(hitter, dir, closing)
	if net:
		net.send("fumble", [net.id_of(carrier), net.id_of(hitter)])
	_fumble_fx(hitter, carrier)
	return true


## Online, the host: a joiner's car knocked the ball off its carrier.
func net_fumble_ask(carrier: RCCar, hitter: RCCar, dir: Vector3, closing: float) -> void:
	if ball == null or carrier == null or hitter == null or ball.carrier != carrier or state != "play":
		return
	ball.fumble(hitter, dir, closing)
	net.send("fumble", [net.id_of(carrier), net.id_of(hitter)])
	_fumble_fx(hitter, carrier)


## A fumble: the count, the messages, the bump and the crowd.
func _fumble_fx(hitter: RCCar, carrier: RCCar) -> void:
	if hitter == null or carrier == null:
		return
	fumbles += 1
	var by := str(hitter.get_meta("driver_name", ""))
	var off := str(carrier.get_meta("driver_name", ""))
	var col := Color(0.45, 0.7, 1.0) if int(teams.get(hitter, 0)) == 0 else Color(1.0, 0.6, 0.25)
	if hud:
		for hd in huds:
			hd.message("FUMBLE!" if carrier == hd.car else "TACKLE!", "%s knocks it off %s" % [by, off] if by != "" and off != "" else "", col, 1.3)
	Weapons.play_at(get_parent(), carrier.global_position, "car_bump", 2.0)
	_play("crowd_cheer", -6.0)


func _on_touched(c: RCCar) -> void:
	if is_instance_valid(c):
		c.cancel_air_trick()   # (Nov 20, Rauel: a trick never spoils a touch)
	if not _kickoff_touched:
		_kickoff_touched = true
		for ai in ais:
			ai.kickoff = false


func _on_ball_floor() -> void:
	# Zero clock: the next time the ball touches the main floor, it's over
	# (or overtime if level).
	if state != "play" or not zero_ball or overtime or net_client():
		return
	if score[0] == score[1]:
		_start_overtime_soon()
	else:
		_end_match()


func _start_overtime_soon() -> void:
	if net and net.is_host():
		net.send("time_up", [score[0], score[1]])
	state = "goal"
	_t = 2.0
	_msg("TIME!", "Level at %d - %d" % [score[0], score[1]], Color.WHITE, 2.0)
	for c in cars:
		c.controls_enabled = false


func _start_overtime() -> void:
	if net and net.is_host():
		net.send("overtime")
	overtime = true
	zero_ball = false
	time_left = 0.0
	_msg("OVERTIME", "next goal wins", PRUI.AMBER, 2.4)
	_kickoff()


## (Nov 5, Rauel) Story Mode: five goals up and the other team forfeits.
const FORFEIT_LEAD := 5
var forfeited := ""   # (the team that gave up)


func _forfeit_due() -> bool:
	return SocStory.active and not practice and not _autoplay and score[0] - score[1] >= FORFEIT_LEAD


## A goal for `team` worth `points` (1, or 3 in the mouth above).
func _goal(team: int, points := 1) -> void:
	state = "goal"
	last_goal_points = points
	_t = 3.2 if not practice else 2.0
	if not practice:
		score[team] += points
	for hd in huds:
		hd.set_score(score[0], score[1])
	if net and net.is_host():
		net.send_goal(team, points, ball.last_touch, score[0], score[1])
	var who := ""
	var scorer: RCCar = null
	if ball.last_touch and is_instance_valid(ball.last_touch):
		var t2 := int(teams.get(ball.last_touch, team))
		who = str(ball.last_touch.get_meta("driver_name", ""))
		if t2 != team:
			who += " (own goal)"
		else:
			scorer = ball.last_touch
	var col := Color(0.45, 0.7, 1.0) if team == 0 else Color(1.0, 0.6, 0.25)
	var sub := ("%s scores" % who) if who != "" else ""
	if points > 1:
		sub = ("%s  ·  +%d" % [sub, points]) if sub != "" else "+%d" % points
	_msg("3-POINTER!" if points > 1 else "GOAL!", sub, col, 2.6)
	# (Nov 25, Rauel) Relationship lines: a goal is about the other team (a
	# related driver on it); a related teammate may cheer instead (Q6/Q34:
	# a coin flip); an opponent's goal line is about the players it beat.
	var beaten: Array = cars.filter(func(c): return int(teams.get(c, -1)) != team)
	if scorer and not _autoplay and _team_of_humans(team) and _cheer(scorer, team):
		pass
	elif scorer and humans.has(scorer):
		_bark("overtake", scorer, beaten)   # (Nov 6: a goal of yours, a taunt)
	elif scorer and not _autoplay and _team_of_humans(team):
		# (Nov 11, Rauel: teammates were mute) A computer teammate's goal:
		# they cheer too.
		DriverVoice.say(scorer.driver_id, "overtake", -1, beaten)
	elif scorer and not _autoplay:
		# (Nov 21, Rauel) An opponent's goal: their victory line, under the
		# usual rules (one voice, a line every 3 s at most). Story-mode
		# opponents who aren't drivers use "wb_<name>" (lines requested:
		# claude/story-request-wheelball-goal-lines-nov21.md).
		DriverVoice.say(voice_id(scorer), "win", 0, humans.filter(func(h): return int(teams.get(h, -1)) != team))
	# (Nov 1) The scorer celebrating, and your face. (Nov 5) In the story,
	# the other team's goal: all three of them in one picture, once it's in.
	var team_pic := SocStory.team_art(SocStory.current()) if SocStory.active and not practice and human and team != int(teams.get(human, 0)) else ""
	if team_pic != "" and ResourceLoader.exists(team_pic):
		hud.celebrate_art(team_pic, 2.6)
	elif scorer:
		# (Out of the goal: where the ball went in, on screen.)
		var from := Vector2(-1, -1)
		var cam := get_viewport().get_camera_3d()
		if cam and not cam.is_position_behind(ball.global_position):
			from = cam.unproject_position(ball.global_position) * (Vector2(1600, 900) / get_viewport().get_visible_rect().size)
		for hd in huds:
			hd.celebrate(scorer.driver_id, 2.6, from if huds.size() == 1 else Vector2(-1, -1))
	if not practice:
		for h in humans:
			_face("won" if int(teams.get(h, 0)) == team else "got_hit", hud_of(h))
	goals_log.append([team, scorer.driver_id if scorer else ""])
	BattleFX.boom(get_parent(), ball.global_position, 9.0 if points == 1 else 12.0, col)
	_play("crowd_cheer_big", -2.0 if points == 1 else 1.0)
	_play("goal_net", 2.0)   # the ball into the net (Rauel's recording)
	# The ball's dead: in the net, hidden, nobody's carrying it.
	ball.release(false)
	ball.freeze = true
	ball.visible = false
	for c in cars:
		c.controls_enabled = false
	# The victory roll: you scored, you keep driving till the kickoff.
	if scorer and humans.has(scorer) and scorer.visible and not _autoplay:
		_start_victory_roll(scorer)
	if not practice and (overtime or zero_ball):
		_t = 3.0
	await get_tree().create_timer(_t - 0.2).timeout
	if is_instance_valid(ball):
		ball.visible = true


# ------------------------------------------------------------ kickoff launch
## (Nov 20, Rauel's 40 answers: design/wheelball-tricks-nov20.md) Racing's
## start at every kickoff: gas pressed while "3" is up (or already down as
## it comes up) and held to GO is a charged launch; pressed within
## RaceManager.START_EARLY before GO (or START_LATE after) a perfect start;
## any other time nothing (no penalty). The boost stays at the kickoff's 33:
## the launch is only a speed burst, smaller than Racing's. Racing's look
## and sound (LaunchFx). Bots charge by skill.
const LAUNCH_CHARGED := 0.5       ## of top speed (Racing's: 0.85)
const LAUNCH_PERFECT := 0.3       ## (Racing's: 0.6)
## (Nov 21) The rev-up shake: BattlesVille's (2.0 / 8.0 / 2.0), toned down
## (Rauel, Nov 21: 1.8 / 7.0 / 1.7 was "a bit much").
const REV_SHAKE := 1.4
const REV_CAM_SHAKE := 5.0
const REV_TILT := 1.2
var _gas_t := {}                  ## a player's car: countdown time gas was first pressed
var _bot_start := {}              ## a bot's car: [role, charge_at, charge_max]
var _start_done := {}
var _go_t := 0.0
var launches := []                ## (for the tests) [car, kind] this kickoff


func _local_player(c: RCCar) -> bool:
	return humans.has(c) and not c.bot and not c.net_puppet and not _autoplay


func _launch_setup() -> void:
	launches.clear()
	_gas_t.clear()
	_bot_start.clear()
	_start_done.clear()
	for c in cars:
		if not is_instance_valid(c):
			continue
		var fx := LaunchFx.attach(c, _local_player(c))
		fx.intensity = REV_SHAKE
		fx.cam_k = REV_CAM_SHAKE
		fx.tilt_deg = REV_TILT
		c.launch_charge = 0.0
		c.launch_rev = 0.0
		if _local_player(c):
			_gas_t[c] = 3.0 if Input.is_action_pressed(c.input_prefix + "accelerate") else INF
		elif c.bot and not c.net_puppet:
			var sk := 0.6
			for ai in ais:
				if ai.car == c:
					sk = ai.skill
			var share := clampf(lerpf(0.1, 0.9, (sk - 0.3) / 0.5), 0.1, 0.9)
			var x := randf()
			var role := "charge" if x < share else ("perfect" if x < share + 0.2 else "")
			_bot_start[c] = [role, randf_range(2.3, 2.97), randf_range(0.8, 1.0)]


func _gas_held(c: RCCar) -> bool:
	return Input.is_action_pressed(c.input_prefix + "accelerate")


func _charging(c: RCCar) -> bool:
	var t := float(_gas_t.get(c, INF))
	return t > 2.0 and t <= 3.0 and _gas_held(c)


func _launch_tick(delta: float) -> void:
	if _t > 900.0:
		return   # (online: waiting for the host's countdown)
	for c in _gas_t:
		if not is_instance_valid(c):
			continue
		if Input.is_action_just_pressed(c.input_prefix + "accelerate"):
			_gas_t[c] = minf(_t, 3.0)   # (before "3" shows: counts as at "3")
		var charging := _charging(c) and _t <= 3.0
		c.launch_charge = move_toward(c.launch_charge, 1.0, delta * 1.5) if charging else 0.0
		c.launch_rev = 1.0 if not charging and _gas_held(c) else 0.0
	for c in _bot_start:
		var st: Array = _bot_start[c]
		if is_instance_valid(c) and str(st[0]) == "charge" and _t <= float(st[1]):
			c.launch_charge = move_toward(c.launch_charge, float(st[2]), delta * 1.5)


func _launch(c: RCCar, kind: String) -> void:
	_start_done[c] = true
	if kind == "charged":
		c.charged_start(c.boost, LAUNCH_CHARGED, 0.0)
	else:
		c.start_boost(c.boost, LAUNCH_PERFECT, 0.0)
	launches.append([c, kind])


func _launch_go() -> void:
	_go_t = 0.0
	for c in _gas_t:
		if not is_instance_valid(c):
			continue
		_start_done[c] = false
		if _charging(c):
			_launch(c, "charged")
		elif float(_gas_t[c]) <= RaceManager.START_EARLY and _gas_held(c):
			_launch(c, "perfect")
		elif _gas_held(c):
			_start_done[c] = true   # (held down too early: nothing)
		c.launch_charge = 0.0
		c.launch_rev = 0.0
		_gas_t[c] = INF
	for c in _bot_start:
		if not is_instance_valid(c):
			continue
		c.launch_charge = 0.0
		c.launch_rev = 0.0
		match str((_bot_start[c] as Array)[0]):
			"charge":
				_launch(c, "charged")
			"perfect":
				_launch(c, "perfect")


## Gas first pressed just after GO still counts as a perfect start.
func _late_start(delta: float) -> void:
	if _go_t > RaceManager.START_LATE:
		return
	_go_t += delta
	for c in _start_done:
		if not bool(_start_done[c]) and is_instance_valid(c):
			if _go_t > RaceManager.START_LATE:
				_start_done[c] = true
			elif Input.is_action_just_pressed(c.input_prefix + "accelerate"):
				_launch(c, "perfect")


# ------------------------------------------------------------ victory roll
func _start_victory_roll(c: RCCar) -> void:
	victory_car = c
	c.controls_enabled = true
	var r := rigs.get(c) as SocRig
	if r:
		r.lose_charge(false)
	for cam in cameras:
		if cam.car == c:
			cam.celebrate = true


func _end_victory_roll() -> void:
	if victory_car and is_instance_valid(victory_car):
		victory_car.controls_enabled = false
	victory_car = null
	for cam in cameras:
		cam.celebrate = false


# ------------------------------------------------------------ demolitions
func _check_demos() -> void:
	for contact: Array in _demo_contacts:
		var a: RCCar = contact[0]
		var b: RCCar = contact[1]
		if not a.visible or not b.visible or not teams.has(b) or teams[a] == teams[b]:
			continue
		if can_demolish(a, b, b.global_position - a.global_position, float(contact[2])):
			if _tackle(b, a) and net:
				# (Online, Nov 9: the hitter's computer decides; the others
				# show it, and the victim's computer slows it down.)
				net.send("car_tackle", [net.id_of(b), net.id_of(a)])
	_demo_contacts.clear()


## Your face box (SocHUD.face): one of its reactions.
## (Nov 8) `on`: that player's HUD (default: Player 1's; "back_in": everyone's).
func _face(what: String, on: SocHUD = null) -> void:
	if on == null and what == "back_in" and huds.size() > 1:
		for hd in huds:
			_face(what, hd)
		return
	var h := on if on else hud
	if h == null or h.face == null or not h.face.visible:
		return
	match what:
		"got_hit":
			h.face.got_hit(30.0)
		"hit_enemy":
			h.face.hit_enemy(30.0)
		"won":
			h.face.won()
		"lost_match":
			h.face.lost_match()
		"back_in":
			h.face.back_in()


## Closing speed a demolition needs (was 26 at the old 34 boost; scaled
## with the slower cars).
const DEMO_CLOSING := 21.5


func can_demolish(a: RCCar, b: RCCar, d: Vector3, closing := -1.0) -> bool:
	if float(_demo_guard.get(a, 0.0)) > 0.0 or float(_demo_guard.get(b, 0.0)) > 0.0:
		return false
	if d.length() < 0.01 or closing < DEMO_CLOSING:
		return false
	var toward := d.normalized()
	return a.speed >= SocRig.BOOST_BASE * 0.97 and (-a.global_basis.z).dot(toward) > 0.85


## (Nov 1, Rauel) The supersonic hit TACKLES instead of demolishing: the
## car stays on the field, knocked aside with its doors and hood open,
## smoking, slow, and with no powerslide or boost for SocRig.TACKLE_TIME
## (see SocRig.tackle). A carrier drops the ball. _demolish is kept, unused.
func _tackle(victim: RCCar, by: RCCar) -> bool:
	var rig := rigs.get(victim) as SocRig
	if rig == null or by == null or rig.is_tackled():
		return false
	if ball and ball.carrier == victim and not net_client():
		var dir := victim.global_position - by.global_position
		dir.y = 0.0
		ball.fumble(by, dir.normalized() if dir.length() > 0.01 else -by.global_basis.z, DEMO_CLOSING)
	if not victim.net_puppet:
		rig.tackle()   # (online, another computer's car: its own snapshots open its doors)
	# Knocked aside and up a little.
	var push := victim.global_position - by.global_position
	push.y = 0.0
	push = push.normalized() if push.length() > 0.01 else -by.global_basis.z
	victim.velocity += push * 9.0 + Vector3.UP * 5.0
	if victim.rc_rig:
		victim.rc_rig.kick(-4.0, 3.0)
	_demo_guard[victim] = 1.0
	BattleFX.boom(get_parent(), victim.global_position, 2.0, Color(1.0, 0.75, 0.4))
	Weapons.play_at(get_parent(), victim.global_position, "car_bump", 4.0)
	tackles += 1
	var line := str(by.get_meta("driver_name", "")) + " flattens " + str(victim.get_meta("driver_name", ""))
	var hv := hud_of(victim)
	var hb := hud_of(by)
	if hv:
		hv.message("TACKLED!", line, Color(1, 0.5, 0.3), 1.4)
		_face("got_hit", hv)
	if hb:
		hb.message("TACKLE!", line, Color(1, 0.5, 0.3), 1.4)
		_face("hit_enemy", hb)
	return true


## Online: another computer's car tackled one (its "car_tackle").
func net_car_tackle(victim: RCCar, by: RCCar) -> void:
	if victim and by and state == "play":
		_tackle(victim, by)


func _demolish(victim: RCCar, by: RCCar) -> void:
	BattleFX.boom(get_parent(), victim.global_position, 5.0, Color(1.0, 0.55, 0.15))
	victim.visible = false
	victim.controls_enabled = false
	victim.freeze()
	victim.global_position = Vector3(0, -200, 0)
	victim.process_mode = Node.PROCESS_MODE_DISABLED
	_demo[victim] = 3.0
	if victim == human or by == human:
		hud.message("DEMOLISHED!" if victim == human else "DEMOLITION!", str(by.get_meta("driver_name", "")) + " got " + str(victim.get_meta("driver_name", "")), Color(1, 0.5, 0.3), 1.4)


func _tick_demos(delta: float) -> void:
	for c in _demo_guard.keys():
		_demo_guard[c] = maxf(float(_demo_guard[c]) - delta, 0.0)
		if float(_demo_guard[c]) <= 0.0:
			_demo_guard.erase(c)
	for c in _demo.keys():
		var car := c as RCCar
		_demo[c] = float(_demo[c]) - delta
		if float(_demo[c]) <= 0.0:
			_demo.erase(c)
			var team := int(teams[car])
			var lane: Vector3 = F.lanes(team)[randi() % 3]
			lane.x *= 1.15
			_place(car, lane)
			car.controls_enabled = state == "play"


# ------------------------------------------------------------ practice
## A shot to hit: the ball rolled or lobbed in front of you toward the
## other goal, a different one each press.
func _shot_drill() -> void:
	_drill += 1
	var p := human.global_position
	var fwd := -human.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var to_goal := (F.own_goal(1) - p)
	to_goal.y = 0.0
	to_goal = to_goal.normalized()
	match _drill % 3:
		0:   # a rolling pass across you
			var at := p + fwd * 22.0 + fwd.cross(Vector3.UP) * 14.0
			ball.reset_to(Vector3(at.x, SocBall.RADIUS + 0.1, at.z), -fwd.cross(Vector3.UP) * 12.0)
		1:   # a high lob landing ahead
			var at := p + fwd * 10.0
			ball.reset_to(Vector3(at.x, 4.0, at.z), fwd * 9.0 + Vector3.UP * 16.0)
		_:   # off the side wall
			var side := signf(p.z) if absf(p.z) > 1.0 else 1.0
			ball.reset_to(Vector3(p.x + to_goal.x * 18.0, 6.0, side * (F.W * 0.5 - 8.0)), Vector3(to_goal.x * 6.0, 8.0, side * 14.0))
	hud.message("SHOT %d" % (_drill % 3 + 1), ["rolling pass", "high lob", "off the wall"][_drill % 3], PRUI.AMBER, 1.0)


# ------------------------------------------------------------ the end
func _end_match() -> void:
	if net and net.is_host() and state != "over":
		net.send("over", [score[0], score[1]])
	state = "over"
	_end_victory_roll()
	for c in cars:
		c.controls_enabled = false
	# (Nov 8) "won": Player 1's team (blue when alone). The banner says
	# which colour won.
	var p1_team := int(teams.get(human, 0)) if human else 0
	var blue_won := score[0] > score[1]
	var won := score[p1_team] > score[1 - p1_team]
	if won and not practice and not _autoplay and net == null:
		_record_win()
	var earned := Edition.earn("soccar") if won and not practice and not _autoplay and net == null else ""   # (online: nothing's saved)   # (Nov 6: the Demo, Anthony)
	for h in humans:
		var ht := int(teams.get(h, 0))
		_face("won" if score[ht] > score[1 - ht] else "lost_match", hud_of(h))
	if not practice:
		_bark("win" if won else "lose")
	var story := SocStory.active and not practice
	if story:
		SocStory.after_match(won)
	_play("finish_win" if won else "finish", -2.0)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	_overlay.add_child(dim)
	# (Nov 28, Rauel Q27) The buttons in a column like racing's (one », even
	# spacing, nothing running past the panel): a taller panel.
	var p := PRUI.panel(_overlay, Rect2(500, 160, 600, 560), PRUI.PANEL, Color(0.45, 0.7, 1.0) if blue_won else Color(1.0, 0.6, 0.25), 0.0)
	if earned != "":
		var u := PRUI.label(_overlay, Edition.unlocked_line(earned) + "  Now playable in the Demo.", 34, "display", Color(1.0, 0.82, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
		u.position = Vector2(300, 140)
		u.size = Vector2(1000, 50)
	var t := PRUI.label(p, "BLUE WINS!" if blue_won else ("ORANGE WINS!" if humans.size() > 1 else "ORANGE WINS"), 70, "display", Color(0.5, 0.75, 1.0) if blue_won else Color(1.0, 0.62, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(600, 90)
	t.position = Vector2(0, 30)
	var s := PRUI.label(p, "%d  -  %d" % [score[0], score[1]], 90, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	s.size = Vector2(600, 110)
	s.position = Vector2(0, 130)
	var how := "after overtime" if overtime else "full time"
	if forfeited != "":
		how = "%s forfeits" % forfeited
	var sub := PRUI.label(p, how + "  ·  " + arena_name, 26, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.size = Vector2(600, 40)
	sub.position = Vector2(0, 250)
	var row := VBoxContainer.new()
	row.position = Vector2(90, 320)
	row.custom_minimum_size = Vector2(420, 0)
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	if story:
		# (Nov 1) Story Mode: on with the story, the match again, or out.
		var first: Button = null
		first = PRUI.menu_button(row, "Story", 420.0)
		if won:
			first.pressed.connect(func(): SocStory.carry_on())
		else:
			# (Nov 3) A loss: the other team's scene, then the match card.
			first.pressed.connect(func(): SocStory.after_loss())
		var again_s := PRUI.menu_button(row, "Retry", 420.0)
		again_s.pressed.connect(func(): get_tree().reload_current_scene())
		var quit_s := PRUI.menu_button(row, "Quit story", 420.0)
		quit_s.pressed.connect(func(): SocStory.quit())
		(first if first else again_s).grab_focus()
		return
	if net:
		# (Online: the host picks a rematch or the lobby.)
		var N := NetSoc._net()
		if N.is_host():
			var again_n := PRUI.menu_button(row, "Rematch", 420.0)
			again_n.pressed.connect(func(): N.start_race())
			var lobby := PRUI.menu_button(row, "Lobby", 420.0)
			lobby.pressed.connect(func(): N.back_to_lobby())
			again_n.grab_focus()
		else:
			var wait := PRUI.label(row, "WAITING FOR THE HOST...", 24, "heavy", PRUI.AMBER)
			wait.custom_minimum_size = Vector2(240, 60)
			var leave := PRUI.menu_button(row, "Leave", 420.0)
			leave.pressed.connect(func(): N.leave())
			leave.grab_focus()
		return
	var again := PRUI.menu_button(row, "Rematch", 420.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "WheelBall", 420.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/soccar_select.tscn"))
	again.grab_focus()


## Wins per arena (Oct 17, Rauel: a win unlocks the arena's song in Music
## Mode): user://wheelball.json, {"<arena id>": {"wins": n}}, the arena id
## being its name in snake case ("trinity_stadium", as in Edition). A new
## file; only matches you win (not practice, not SOC_AUTOPLAY tests).
const SAVE := "user://wheelball.json"


## (Oct 24, Rauel's renames: the arenas keep their old ids, for saves,
## songs and art.)
const RENAMED := {"VIM Stadium": "trinity_stadium", "Mythic Bay Aquarium": "mystic_aquarium"}

static func arena_id_of(arena: String) -> String:
	if RENAMED.has(arena):
		return RENAMED[arena]
	return arena.to_lower().replace("'", "").replace(" ", "_")


func _record_win() -> void:
	var data := _load_all()
	var id := arena_id_of(arena_name)
	var rec: Dictionary = data.get(id, {})
	rec["wins"] = int(rec.get("wins", 0)) + 1
	data[id] = rec
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))


static func _load_all() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d if d is Dictionary else {}


static func progress(id: String) -> Dictionary:
	return _load_all().get(id, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _overlay == null and state != "over":
		get_viewport().set_input_as_handled()
		_pause_menu()


func _pause_menu() -> void:
	if net:
		_net_pause()
		return
	var story := SocStory.active and not practice
	if story:
		load("res://scripts/menu.gd").set("back_to_sub", true)   # (Nov 6: loaded when needed, so this script doesn't need the menu to compile: the Demo build check)   # (Nov 1: out of the story, to the Wheel-Ball menu)
	var extras := []
	if practice:
		extras.append(["Restart the kickoff", func():
			_kickoff()
			_t = 1.0])
	var m := ModePause.open(self, "Restart the match", "Quit the story" if story else "WheelBall", "res://scenes/menu.tscn" if story else "res://scenes/soccar_select.tscn", extras)
	_overlay = m.get_child(0) as Control
	m.closed.connect(func(): _overlay = null)


## Online, the match goes on behind the menu (the other computers play on).
func _net_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	_overlay.add_child(dim)
	var col := VBoxContainer.new()
	col.position = Vector2(600, 300)
	col.add_theme_constant_override("separation", 8)
	_overlay.add_child(col)
	var t := PRUI.label(col, "ONLINE", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(400, 70)
	var close := func():
		layer.queue_free()
		_overlay = null
	var resume := PRUI.menu_button(col, "Resume", 400.0)
	resume.pressed.connect(close)
	var N := NetSoc._net()
	var leave := PRUI.menu_button(col, "Close the game" if N.is_host() else "Leave the game", 400.0)
	leave.pressed.connect(func(): N.leave())
	resume.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_overlay)


## A team with someone playing on this computer in it.
func _team_of_humans(team: int) -> bool:
	for h in humans:
		if is_instance_valid(h) and int(teams.get(h, -1)) == team:
			return true
	return false


## (Nov 21) Whose recordings a car speaks with: its driver's, or for a
## story opponent who isn't a driver "wb_" + their name ("wb_mr_scrumbles").
static func voice_id(c: RCCar) -> String:
	if c.driver_id != "":
		return c.driver_id
	var n := str(c.get_meta("driver_name", "")).to_lower()
	var out := ""
	for ch in n:
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.strip_edges().trim_prefix("_").trim_suffix("_")
	return "wb_" + out if out != "" else ""


## (Nov 6) Your driver says a line (DriverVoice; not in the menu's demo).
## (Nov 8) `who`: a player's car (default Player 1).
## (Nov 25) `about`: who it's about (relationship lines); a win is about
## anyone related in the match.
func _bark(moment: String, who: RCCar = null, about: Variant = null) -> void:
	var c := who if who else human
	if c and is_instance_valid(c) and not _autoplay and not c.bot:
		DriverVoice.say(c.driver_id, moment, -1, cars if moment == "win" and about == null else about)


## (Nov 25, Rauel Q6/Q34) A teammate (computer or player) scored: half the
## time a player on that team whose driver has "cheer" lines for the scorer
## cheers them instead of the scorer's own line. True if they did.
func _cheer(scorer: RCCar, team: int) -> bool:
	var fans := humans.filter(func(h): return h != scorer and is_instance_valid(h) and int(teams.get(h, -1)) == team \
			and not DriverVoice.related(h.driver_id, "cheer", scorer).is_empty())
	if fans.is_empty() or randf() >= DriverVoice.ABOUT_CHANCE:
		return false
	DriverVoice.say((fans.pick_random() as RCCar).driver_id, "cheer", -1, scorer, 1.0)
	return true


func _play(sound: String, db := 0.0) -> void:
	var path := "res://assets/sfx/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = "SFX"
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## The Players autoload, looked up (not named: this script also compiles in
## tools that load it before the autoloads exist, as StuntManager does).
static func _P():
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
