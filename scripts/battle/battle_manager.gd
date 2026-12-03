class_name BattleManager
extends Node3D
## Battlesville: one elimination round in an arena (Rauel's "Battlesville
## Game Design" doc, Oct 8). Four cars: yours and three AI drivers (or 2 v 2
## in a team battle), each at a protected corner spawn (group
## battle_spawn) with a BattleRig. A countdown with no damage, then the
## last car (or team) running wins; no respawns, no time limit. If the
## last two wreck each other at once it's a draw. Wrecked, you watch the
## others (d-pad to switch); the results show who placed where, their
## eliminations, damage, specials, and how the last car was finished.
## Built into each arena scene by its builder.

@export var arena_id := "rooftop"
@export var arena_name := "Merry Den Mall Rooftop"   # (arena 1 uses the default; renamed Oct 11)
@export var arena_title := "Condemned"
@export var music_track := "mall"
@export var kill_height := -10.0

## Set by the Battlesville select screen: "ffa" (free for all) or "teams".
static var match_mode := "ffa"
## For tests: drive the player's car with the AI too.
static var autopilot := false

const SAVE := "user://battlesville.json"

var cars: Array[RCCar] = []
var player: RCCar
var hud: BattleHUD
var camera: Camera3D
const CAM_DISTANCE := 5.6    # (Nov 21, Rauel: closer again; was 5.95, first 7)
const CAM_HEIGHT := 2.1
## (Nov 21) The shake when a player's car takes a 25-point hit (metres;
## smaller hits less, at least half).
const HIT_SHAKE := 0.22
var running := false
var over := false
var result := ""          # "win" / "lose" / "draw"
var winner: RCCar
var order: Array[RCCar] = []   # wrecked, in order (first out first)
var finisher := ""
var _countdown := 0.0
var _count_shown := 0
var _overlay: Control
var _watch := 0
var _end_t := 0.0
var _tags := {}


func _ready() -> void:
	add_to_group("battle_manager")
	Tutorial.attach(self)   # (Nov 25: Amelia & Jozi's tutorial, when it's on)
	SpecialModels.warm()   # (Nov 16) no stall on the first missile or special
	if not NetBattle.online():
		hazards_hold = false
	_spawn.call_deferred()


func _exit_tree() -> void:
	hazards_hold = false


func _spawn() -> void:
	var spawns: Array[Node3D] = []
	for m in get_tree().get_nodes_in_group("battle_spawn"):
		spawns.append(m as Node3D)
	spawns.sort_custom(func(a, b): return str(a.name) < str(b.name))
	_spawns = spawns
	var P := get_node_or_null("/root/Players")
	var people := 1
	var online := NetBattle.online()
	if P and bool(P.call("multi")) and not CTTour.active and not online:
		people = mini(int(P.call("count")), 4)
	humans = people
	# Lives (Oct 8, Rauel): one player against the AI: you have 5, they
	# have 1. Two or three players: everyone 5. Four players: all players.
	# (The Connecticut Tour: CTTour.LIVES for you, 1 for each of them.)
	var human_lives := CTTour.LIVES if CTTour.active else 5
	var ai_lives := 1 if people == 1 else 5
	var taken: Array = []
	for k in people:
		taken.append(str(_driver_of(k).get("id", "")))
	var others: Array = []
	for d in Roster.DRIVERS:
		if not str(d.id) in taken:
			others.append(d)
	others.shuffle()
	var count := mini(4, maxi(spawns.size(), 1))
	if online:
		_build_online(spawns)
		count = 0
	elif CTTour.active:
		tour = TourDirector.new()
		tour.name = "TourDirector"
		tour.mgr = self
		add_child(tour)
		count = 1 + int(CTTour.info().start)
	if Tutorial.active():
		count = 1   # (Nov 25: just you; the steps bring their dummies)
	for i in count:
		var xf: Transform3D = spawns[i].global_transform if i < spawns.size() else (tour.spawn_spot(i) if tour else Transform3D.IDENTITY)
		var is_human := i < people
		var d: Dictionary = _driver_of(i) if is_human else others[(i - people) % others.size()]
		var skill := 0.9 if i == 0 else 0.6 + 0.1 * i
		if tour and not is_human:
			skill = tour.enemy_skill()
		_build_car(i, is_human, d, xf, human_lives if is_human else ai_lives, skill, people)
	if not online:
		player = cars[0]
	hud = BattleHUD.new()
	hud.name = "BattleHUD"
	if people == 1:
		camera = Camera3D.new()
		camera.name = "ChaseCamera"
		camera.set_script(load("res://scripts/chase_camera.gd"))
		camera.set("target", player)
		camera.far = 2500.0
		# (Nov 20, Rauel) About 15% closer than the chase camera's 7 m / 2.6 m.
		camera.set("distance", CAM_DISTANCE)
		camera.set("height", CAM_HEIGHT)
		get_parent().add_child(camera)
		camera.make_current()
		if camera.has_method("snap_to_target"):
			camera.call_deferred("snap_to_target")
		get_parent().add_child(hud)
		hud.watch(player.battle as BattleRig)
	else:
		var humans_cars: Array[RCCar] = []
		for k in people:
			humans_cars.append(cars[k])
		_split = BattleSplit.new()
		_split.name = "BattleSplit"
		get_parent().add_child(_split)
		_split.build(get_parent(), humans_cars)
		hud.role = "shared"
		get_parent().add_child(hud)
		for k in people:
			_watching.append(k)
	_update_left()
	hud.set_hint(hud_hint())
	var music := get_node_or_null("/root/Music")
	if music:
		# The arena's own song (Rauel's Battlesville list) when there is one.
		# (Nov 20, Rauel: in the tour's boss levels too; the boss's song
		# starts when the boss shows up: TourDirector._boss_arrives.)
		music.play_level("bv_" + arena_id if music.TRACKS.has("bv_" + arena_id) else music_track, "bv_" + arena_id)
	if arena_id == "daffodil":
		_see_through_flowers()
	if arena_id == "powder_ridge":
		var snow := load("res://scripts/battle/battle_snow.gd").new() as Node3D
		snow.name = "Snowfall"
		get_parent().add_child(snow)
	for c in cars:
		c.controls_enabled = false
	_countdown = 3.0
	_count_shown = 4
	var sub := "Free for all: last car running wins"
	if match_mode == "teams":
		sub = "Team battle: you two against the rest" if people == 2 else ("Team battle: you and %s against the rest" % str(cars[2].get_meta("driver_name")) if cars.size() > 2 else "")
	if online:
		sub = "Online free for all: last car running wins   ·   " + ("you have 5 lives, they have 1" if _net_people() == 1 else "5 lives each")
	elif people == 1:
		sub += "   ·   you have 5 lives, they have 1"
	else:
		sub += "   ·   5 lives each"
	if net:
		# Online: the host starts the countdown once everyone's arena is in.
		_countdown = 999.0
		net.local_ready()
		hud.message(arena_title.to_upper(), sub, PRUI.AMBER, 3.0)
		hud.set_hint("ONLINE  ·  " + hud_hint())
		return
	if tour:
		# (Shen's opening transmission first; A skips it.)
		tour.setup(self)
		_countdown = 3.0 + tour.intro_time()
		_update_left()
		return
	hud.message(arena_title.to_upper(), sub, PRUI.AMBER, 2.4)


static func hud_hint() -> String:
	return "RB gun   B weapon (d-pad: switch)   Y special (in the air: trick)   X turbo   A hop   LB drift   stick: gas / brake   Back: back on your wheels"


# ------------------------------------------------------------ online (Nov 7)
## The online match (NetBattle), else null.
var net: NetBattle
## (Tests) lives for every car online, when above 0.
static var net_lives_override := 0
## (Online, Nov 8) The arena's timed hazards wait for the start (Net sets
## it before an online arena loads, so they don't run while the others
## are still loading); then they all start together (group battle_net_sync).
static var hazards_hold := false


func _N() -> Node:
	return get_node_or_null("/root/Net")


## Players in the online match (not computer cars).
func _net_people() -> int:
	return (_N().roster as Array).filter(func(e): return int(e.peer) != 0).size()


## Online: every car in Net.roster at its corner: ours drives here (and, on
## the host, the computer cars, with their BattleAI); the rest are puppets
## (scripts/net/net_battle.gd).
func _build_online(spawns: Array[Node3D]) -> void:
	var roster: Array = _N().roster
	var me: int = _N().my_id()
	var hosting: bool = _N().is_host()
	var people := _net_people()
	for k in roster.size():
		var e: Dictionary = roster[k]
		var xf: Transform3D = spawns[k % spawns.size()].global_transform if not spawns.is_empty() else Transform3D.IDENTITY
		var is_bot := int(e.peer) == 0
		var ours := int(e.peer) == me or (is_bot and hosting)
		var c := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		c.use_garage = false
		c.name = ("Bot_" if is_bot else "Net_") + str(e.name).replace(" ", "") + str(k)
		Garage.apply(c, int(e.car))
		var paint: Color = e.paint
		if paint.a > 0.0:
			c.paint_color = paint
		var d := Roster.driver(str(e.driver))
		c.driver_id = str(e.driver)
		c.set_meta("driver_name", str(e.name))
		DriverTune.apply(c, d)
		c.player_index = -1
		if int(e.peer) == me:
			c.add_to_group("human_cars")
			c.player_index = 0
			player = c
			if autopilot:
				c.bot = true
		elif is_bot:
			c.bot = true
		else:
			c.add_to_group("human_cars")   # (another player: their lines play on their own computer)
		c.kill_height = kill_height - 20.0
		c.transform = xf
		get_parent().add_child(c)
		c.set_respawn_point(xf)
		var rig := BattleRig.new()
		rig.name = "BattleRig"
		c.add_child(rig)
		rig.kill_height_override = kill_height
		rig.lives = (5 if not is_bot else (1 if people == 1 else 5))
		if net_lives_override > 0:
			rig.lives = net_lives_override
		rig.max_lives = rig.lives
		rig.wrecked_by.connect(_on_wrecked.bind(c))
		rig.damaged.connect(_on_damaged.bind(c))
		rig.special_fired.connect(func(n): _on_special(c, n))
		if ours and c.bot:
			var ai := BattleAI.new()
			ai.name = "BattleAI"
			ai.skill = 0.75
			c.add_child(ai)
		if c != player:
			_tag(c)
		cars.append(c)
	net = NetBattle.new()
	net.name = "NetBattle"
	add_child(net)
	net.setup(self, cars.duplicate())


## Online: the host's GO is at `go` (host clock).
func net_countdown(go: float) -> void:
	_countdown = maxf(go - float(_N().host_time()), 0.05)
	_count_shown = 4


## Online: the host called the match; `alive` are the cars still in.
func net_over(alive: Array[RCCar]) -> void:
	if not over:
		_finish(alive)


## Online: another computer's car came back in.
func net_revived(_c: RCCar) -> void:
	_update_left()


## Online: a player left; their car is out of the match.
func net_car_left(c: RCCar) -> void:
	var rig := c.battle as BattleRig
	if rig and not rig.out:
		rig.out = true
		rig.wrecked = true
		rig.lives = 0
		order.append(c)
	c.visible = false
	c.collision_layer = 0
	c.collision_mask = 0
	c.remove_from_group("battle_cars")
	c.global_position = Vector3(0, -5000, 0)
	hud.feed(("%s left the game" % str(c.get_meta("driver_name"))).to_upper(), Color.WHITE)
	_update_left()
	if _N().is_host() and running and not over:
		_check_over()


## Is it over? (One car, or one team, left.) Online, only the host decides.
func _check_over() -> void:
	if net and not _N().is_host():
		return
	if Tutorial.active():
		return   # (Nov 25: the tutorial ends with its goodbye, not a winner)
	var left := _in_round()
	var teams_left := {}
	for a in left:
		var t := (a.battle as BattleRig).team
		teams_left[t if t >= 0 else a.get_instance_id()] = true
	if teams_left.size() <= 1:
		if net:
			net.send_over(left)
		_finish(left)


## One car into the round: yours (or a split-screen player's) or an AI
## driver's, with its BattleRig (and BattleAI), at `xf`.
func _build_car(i: int, is_human: bool, d: Dictionary, xf: Transform3D, lives: int, skill: float, people := 1) -> RCCar:
	var P := get_node_or_null("/root/Players")
	var c := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	c.use_garage = false
	if is_human:
		c.name = "Car%d" % (i + 1)
		var ci := _car_of(i)
		Garage.apply(c, ci)
		var paint := _paint_of(i, ci)
		if paint.a > 0.0:
			c.paint_color = paint
		c.add_to_group("human_cars")
		if people > 1:
			c.input_prefix = str(P.call("prefix", i))
		c.player_index = i
		if autopilot:
			c.bot = true
	else:
		c.name = "Bot_" + (str(d.first) if str(d.first) != "" else str(d.last))
		var pool := Garage.pool_for(d)
		var ci: int = pool[randi() % pool.size()] if not pool.is_empty() else 0
		# (A Connecticut Tour boss: its own car in its own colour.)
		var boss_car := Garage.index_of(str(d.get("boss_car", "")))
		if boss_car >= 0:
			ci = boss_car
		Garage.apply(c, ci)
		var paints := Garage.paints_of(Garage.CARS[ci])
		if boss_car >= 0:
			c.paint_color = Garage.CARS[ci].paint
		elif not paints.is_empty():
			c.paint_color = paints[randi() % paints.size()]
		c.bot = true
		c.player_index = -1
	c.driver_id = str(d.get("id", ""))
	var nm := str(d.first) if str(d.get("first", "")) != "" else str(d.get("last", ""))
	if people > 1 and is_human:
		nm = "P%d %s" % [i + 1, nm]
	c.set_meta("driver_name", nm)
	DriverTune.apply(c, d)
	c.kill_height = kill_height - 20.0
	c.transform = xf
	get_parent().add_child(c)
	c.set_respawn_point(xf)
	var rig := BattleRig.new()
	rig.name = "BattleRig"
	c.add_child(rig)
	rig.kill_height_override = kill_height
	rig.lives = lives
	rig.max_lives = rig.lives
	if match_mode == "teams" and not CTTour.active:
		# (Two players: the two of you against the AI.)
		rig.team = (0 if is_human else 1) if people == 2 else (0 if i % 2 == 0 else 1)
	rig.wrecked_by.connect(_on_wrecked.bind(c))
	rig.damaged.connect(_on_damaged.bind(c))
	rig.special_fired.connect(func(n): _on_special(c, n))
	if c.bot:
		var ai := BattleAI.new()
		ai.name = "BattleAI"
		ai.skill = skill
		c.add_child(ai)
	if not (is_human and people == 1):
		_tag(c)
	cars.append(c)
	return c


var humans := 1
## The Connecticut Tour's director (waves, Shen, the bosses, its results)
## when this round is a tour level (CTTour.active), else null.
var tour: TourDirector
var _split: BattleSplit
var _watching: Array[int] = []    # split screen: which car each player's view follows
var _spawns: Array[Node3D] = []


func _driver_of(i: int) -> Dictionary:
	var P := get_node_or_null("/root/Players")
	if P and bool(P.call("multi")) and i < (P.get("slots") as Array).size():
		return Roster.DRIVERS[int((P.get("slots") as Array)[i].driver)]
	return Roster.current()


func _car_of(i: int) -> int:
	var P := get_node_or_null("/root/Players")
	if P and bool(P.call("multi")) and i < (P.get("slots") as Array).size():
		return int((P.get("slots") as Array)[i].car)
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	return Garage.selected


func _paint_of(i: int, ci: int) -> Color:
	var P := get_node_or_null("/root/Players")
	if P and bool(P.call("multi")) and i < (P.get("slots") as Array).size():
		var paint: Color = (P.get("slots") as Array)[i].get("paint", Color(0, 0, 0, 0))
		if paint.a > 0.0:
			return paint
		var used := 0
		for j in i:
			if _car_of(j) == ci:
				used += 1
		var paints := Garage.paints_of(Garage.CARS[ci])
		return paints[used % paints.size()] if not paints.is_empty() else Color(0, 0, 0, 0)
	return Garage.paint


## The driver's name, a health bar and lives over a car.
func _tag(c: RCCar) -> void:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0018
	l.font_size = 30
	l.outline_size = 10
	l.position = Vector3(0, 2.4, 0)
	l.offset = Vector2(0, 24)   # (pixels: above the bar at any distance)
	l.text = str(c.get_meta("driver_name"))
	c.add_child(l)
	var img := Image.create(120, 14, false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(img)
	var bar := Sprite3D.new()
	bar.texture = tex
	bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bar.no_depth_test = true
	bar.fixed_size = true
	bar.pixel_size = 0.0018
	bar.position = Vector3(0, 2.4, 0)
	bar.render_priority = 1
	c.add_child(bar)
	_tags[c] = [l, bar, img, tex, -1]


func _draw_bar(t: Array, health: float, ally: bool) -> void:
	var img: Image = t[2]
	var w := img.get_width()
	var h := img.get_height()
	img.fill(Color(0.05, 0.05, 0.06, 0.85))
	var fw := int(round((w - 4) * clampf(health / 100.0, 0.0, 1.0)))
	var col := Color(0.45, 0.85, 1.0) if ally else (Color(0.3, 0.9, 0.35) if health > 50.0 else (PRUI.AMBER if health > 25.0 else Color(1, 0.3, 0.2)))
	if fw > 0:
		img.fill_rect(Rect2i(2, 2, fw, h - 4), col)
	(t[3] as ImageTexture).update(img)


# ------------------------------------------------------------ the rev-up
## (Nov 20, Rauel) Racing's charged start at FIGHT: gas pressed while "3" is
## up (or already down as it comes up) and held = a charged launch; just
## before FIGHT (or just after) a perfect start; otherwise nothing. Mostly
## the look (LaunchFx, its tremble and camera shake REV_SHAKE x racing's)
## with a small burst forward; no boost. Bots rev by skill.
const REV_SHAKE := 2.0
const REV_CAM_SHAKE := 8.0
const REV_TILT := 2.0
const REV_CHARGED := 0.4    ## of top speed
const REV_PERFECT := 0.25
var _rev_gas := {}          ## a player's car: countdown time gas was pressed
var _rev_bot := {}          ## a bot's car: [role, charge_at]
var _rev_done := {}
var _rev_go_t := 99.0
var _rev_ready := false
var launches := []          ## (for the tests) [car, kind]


func _rev_setup() -> void:
	_rev_ready = true
	launches.clear()
	for c in cars:
		var local := not c.bot and not c.net_puppet and not autopilot
		var fx := LaunchFx.attach(c, local)
		# (Nov 21, Rauel) The car rocks as it did (2x racing's); the camera
		# shakes 8x racing's (4 cm) and tilts up to REV_TILT degrees.
		fx.intensity = REV_SHAKE
		fx.cam_k = REV_CAM_SHAKE
		fx.tilt_deg = REV_TILT
		if local:
			_rev_gas[c] = 3.0 if Input.is_action_pressed(c.input_prefix + "accelerate") else INF
		elif c.bot and not c.net_puppet:
			var ai := c.get_node_or_null("BattleAI")
			var sk := float(ai.get("skill")) if ai and ai.get("skill") != null else 0.6
			var x := randf()
			var share := clampf(sk, 0.15, 0.9)
			_rev_bot[c] = ["charge" if x < share else ("perfect" if x < share + 0.2 else ""), randf_range(2.3, 2.95)]


func _rev_tick(delta: float) -> void:
	if _countdown > 900.0:
		return   # (online: waiting for the host)
	if not _rev_ready:
		_rev_setup()
	for c in _rev_gas:
		if not is_instance_valid(c):
			continue
		var ip: String = c.input_prefix + "accelerate"
		if Input.is_action_just_pressed(ip):
			_rev_gas[c] = minf(_countdown, 3.0)
		var t := float(_rev_gas[c])
		var charging := t > 2.0 and t <= 3.0 and Input.is_action_pressed(ip) and _countdown <= 3.0
		c.launch_charge = move_toward(c.launch_charge, 1.0, delta * 1.5) if charging else 0.0
		c.launch_rev = 1.0 if not charging and Input.is_action_pressed(ip) else 0.0
	for c in _rev_bot:
		var st: Array = _rev_bot[c]
		if is_instance_valid(c) and str(st[0]) == "charge" and _countdown <= float(st[1]):
			c.launch_charge = move_toward(c.launch_charge, 1.0, delta * 1.5)


func _rev_launch(c: RCCar, kind: String) -> void:
	_rev_done[c] = true
	if kind == "charged":
		c.charged_start(c.boost, REV_CHARGED, 0.0)
	else:
		c.start_boost(c.boost, REV_PERFECT, 0.0)
	launches.append([c, kind])


func _rev_go() -> void:
	_rev_go_t = 0.0
	for c in _rev_gas:
		if not is_instance_valid(c):
			continue
		var ip: String = c.input_prefix + "accelerate"
		var t := float(_rev_gas[c])
		_rev_done[c] = false
		if t > 2.0 and t <= 3.0 and Input.is_action_pressed(ip):
			_rev_launch(c, "charged")
		elif t <= RaceManager.START_EARLY and Input.is_action_pressed(ip):
			_rev_launch(c, "perfect")
		elif Input.is_action_pressed(ip):
			_rev_done[c] = true
		c.launch_charge = 0.0
		c.launch_rev = 0.0
	for c in _rev_bot:
		if not is_instance_valid(c):
			continue
		c.launch_charge = 0.0
		var role := str((_rev_bot[c] as Array)[0])
		if role != "":
			_rev_launch(c, "charged" if role == "charge" else "perfect")


func _rev_late(delta: float) -> void:
	if _rev_go_t > RaceManager.START_LATE:
		return
	_rev_go_t += delta
	for c in _rev_done:
		if not bool(_rev_done[c]) and is_instance_valid(c):
			if _rev_go_t > RaceManager.START_LATE:
				_rev_done[c] = true
			elif Input.is_action_just_pressed(c.input_prefix + "accelerate"):
				_rev_launch(c, "perfect")


func _physics_process(delta: float) -> void:
	if cars.is_empty():
		return
	if _countdown > 0.0:
		for c in cars:
			c.freeze()
		_rev_tick(delta)
		_countdown -= delta
		var n := int(ceil(_countdown))
		if n != _count_shown and n <= 3 and n >= 1:
			_count_shown = n
			hud.message(str(n), "", Color.WHITE, 0.9)
			_play("countdown")
		if _countdown <= 0.0:
			hud.message("FIGHT!", "", PRUI.ORANGE, 0.9)
			_play("go")
			_bark(_people().pick_random() if not _people().is_empty() else null, "start")
			running = true
			if net:
				# (Online, part 3b) The arena's hazards start now on every
				# computer, from the host's seed, so they go off together.
				hazards_hold = false
				get_tree().call_group("battle_net_sync", "net_sync", int(_N().settings.get("seed", 0)))
			for c in cars:
				c.controls_enabled = not c.net_puppet
				(c.battle as BattleRig).invulnerable = false
			_rev_go()
			if tour:
				tour.on_start()
		return
	_rev_late(delta)
	for c in _tags:
		var t: Array = _tags[c]
		var r := (c as RCCar).battle as BattleRig
		var ally := match_mode == "teams" and humans == 1 and r.team == (player.battle as BattleRig).team
		var l := t[0] as Label3D
		(t[1] as Sprite3D).visible = not r.wrecked
		l.text = "" if r.wrecked else (str(c.get_meta("driver_name")) + ("  x%d" % r.lives if r.max_lives > 1 else ""))
		l.modulate = Color(0.45, 0.85, 1.0) if ally else Color.WHITE
		var hp := int(ceil(r.health))
		if hp != int(t[4]):
			t[4] = hp
			_draw_bar(t, r.health, ally)
	if over:
		_end_t -= delta
		if _end_t <= 0.0 and _overlay == null:
			_results()
		return
	if not running:
		return
	# Out of lives: watch the others (d-pad switches).
	if autopilot:
		return
	if humans == 1:
		if (player.battle as BattleRig).out:
			if Input.is_action_just_pressed("battle_next") or Input.is_action_just_pressed("battle_prev"):
				_spectate(1 if Input.is_action_just_pressed("battle_next") else -1)
	else:
		var P := get_node_or_null("/root/Players")
		for k in humans:
			if not (cars[k].battle as BattleRig).out:
				continue
			var pre := str(P.call("prefix", k)) if P else ""
			if Input.is_action_just_pressed(pre + "battle_next") or Input.is_action_just_pressed(pre + "battle_prev"):
				_spectate_view(k, 1 if Input.is_action_just_pressed(pre + "battle_next") else -1)


func _alive() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in cars:
		if not (c.battle as BattleRig).wrecked:
			out.append(c)
	return out


## Still in the round: not out of lives (a car waiting to come back counts).
func _in_round() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in cars:
		if not (c.battle as BattleRig).out:
			out.append(c)
	return out


func _hud_of(c: RCCar) -> BattleHUD:
	var k := cars.find(c)
	if _split and k >= 0 and k < _split.huds.size():
		return _split.huds[k]
	return hud if c == player and humans == 1 else null


func _on_wrecked(by: Node, source: String, c: RCCar) -> void:
	if over:
		return
	var rig := c.battle as BattleRig
	if net and net.is_mine(c):
		net.send_wrecked(c, by, source)
	var who := str(c.get_meta("driver_name"))
	var killer := str(by.get_meta("driver_name")) if by != null and by != c and by.has_meta("driver_name") else ""
	var how: String = {"fall": "fell", "drop": "went over the edge", "ram": "rammed", "landing": "landed too hard"}.get(source, "")
	var text := ("%s wrecked %s" % [killer, who]) if killer != "" else ("%s %s" % [who, how if how != "" else "wrecked"])
	if rig.out:
		text += "  (OUT)"
		order.append(c)
	elif rig.max_lives > 1:
		text += "  (%d left)" % rig.lives
	var human_involved: bool = c.is_in_group("human_cars") or (by != null and (by as Node).is_in_group("human_cars"))
	hud.feed(text.to_upper(), PRUI.ORANGE if human_involved else Color.WHITE)
	finisher = _finisher_name(source)
	var h := _hud_of(c)
	if h and not autopilot:
		if rig.out:
			h.message("OUT!", "d-pad: watch the others" if _in_round().size() > 1 else "", Color(1, 0.35, 0.25), 2.2)
			if humans == 1:
				_spectate(1)
			else:
				_spectate_view(cars.find(c), 1)
		else:
			h.message("WRECKED", "%d %s left" % [rig.lives, "life" if rig.lives == 1 else "lives"], Color(1, 0.35, 0.25), 2.0)
	if by != null and by != c and (by as Node).is_in_group("human_cars"):
		var bh := _hud_of(by as RCCar)
		if bh:
			bh.message("WRECKED %s!" % who.to_upper(), "", PRUI.AMBER, 1.2)
	if not rig.out and not c.net_puppet:
		get_tree().create_timer(2.6, false).timeout.connect(_revive.bind(c))
	if tour:
		tour.on_wrecked(c, by, source)
		_update_left()
		return
	_update_left()
	_check_over()


## A hit landed: the attacker's face reacts (their HUD, if they're a player).
func _on_damaged(amount: float, by: Node, c: RCCar) -> void:
	# (Nov 21, Rauel) A player's screen shakes a bit when their car takes
	# damage, more for a bigger hit.
	if not over and c.is_in_group("human_cars") and amount > 0.0:
		var cam := _camera_of(c)
		if cam and cam.has_method("shake"):
			cam.call("shake", clampf(HIT_SHAKE * (0.5 + amount / 25.0), HIT_SHAKE * 0.5, HIT_SHAKE * 1.6))
	if over or by == null or by == c or not (by is RCCar):
		return
	var h := _hud_of(by as RCCar)
	if h:
		h.face_hit_enemy(amount)


## The match is over: every player's face shows the win or the loss.
## The camera following `c` (one player: `camera`; split screen: its own).
func _camera_of(c: RCCar) -> Camera3D:
	if camera and is_instance_valid(camera) and camera.get("target") == c:
		return camera
	for cam in RCRig.cameras:
		if is_instance_valid(cam) and cam.get("target") == c:
			return cam
	return null


func _faces_result(won_by: Callable) -> void:
	for c in cars:
		if not c.is_in_group("human_cars"):
			continue
		var h := _hud_of(c)
		if h == null:
			continue
		if won_by.call(c):
			h.face_won()
		else:
			h.face_lost_match()


## (Nov 27, Rauel) An enemy stuck in one spot for 7 s (BattleAI): put back
## in at the spawn furthest from its enemies, as it is (no life lost).
func unstick(c: RCCar) -> void:
	var rig := c.battle as BattleRig
	if over or rig == null or rig.out or rig.wrecked or c.net_puppet:
		return
	var best: Node3D = null
	var bs := -INF
	for sp in _spawns:
		var nearest := INF
		for o in cars:
			if o == c or (o.battle as BattleRig).wrecked or not BattleFX.is_enemy(c, o):
				continue
			nearest = minf(nearest, o.global_position.distance_to(sp.global_position))
		if nearest > bs:
			bs = nearest
			best = sp
	var xf: Transform3D = best.global_transform if best else c.respawn_point()
	if best == null and tour and tour.has_method("spawn_spot"):
		xf = tour.spawn_spot(randi() % 4)
	c.global_transform = xf
	c.velocity = Vector3.ZERO
	c.speed = 0.0
	c.reset_physics_interpolation()
	if OS.has_environment("BAI_TRACE"):
		print("UNSTUCK %s -> %s" % [c.name, xf.origin.round()])


## (Dec 2) The spawn furthest from `c`'s enemies (out of bounds, Back
## held): the same pick as a revive and the AI's unstick.
func far_spawn(c: RCCar) -> Transform3D:
	var best: Node3D = null
	var bs := -INF
	for sp in _spawns:
		var nearest := INF
		for o in cars:
			if o == c or (o.battle as BattleRig).wrecked or not BattleFX.is_enemy(c, o):
				continue
			nearest = minf(nearest, o.global_position.distance_to(sp.global_position))
		if nearest > bs:
			bs = nearest
			best = sp
	if best:
		return best.global_transform
	if tour and tour.has_method("spawn_spot"):
		return tour.spawn_spot(randi() % 4)
	return c.respawn_point()


## Back in for the next life at the spawn furthest from trouble.
func _revive(c: RCCar) -> void:
	var rig := c.battle as BattleRig
	if over or rig.out or not rig.wrecked:
		return
	var best: Node3D = null
	var bs := -INF
	for sp in _spawns:
		var nearest := INF
		for o in cars:
			if o == c or (o.battle as BattleRig).wrecked or not BattleFX.is_enemy(c, o):
				continue
			nearest = minf(nearest, o.global_position.distance_to(sp.global_position))
		if nearest > bs:
			bs = nearest
			best = sp
	var xf := best.global_transform if best else c.respawn_point()
	rig.revive(xf)
	if net:
		net.send_revived(c)
	var h := _hud_of(c)
	if h:
		h.message("BACK IN!", "", PRUI.ORANGE, 1.0)
		h.face_back_in()


func _update_left() -> void:
	if tour:
		hud.set_left(tour.enemies_left())
		return
	var left := _in_round()
	if humans == 1:
		var enemies := 0
		for a in left:
			if a != player and BattleFX.is_enemy(player, a):
				enemies += 1
		hud.set_left(enemies)
	else:
		hud.set_left_text("%d CARS LEFT" % left.size())


func _finisher_name(source: String) -> String:
	return {"gun": "machine gun", "missile": "missile", "homing": "homing rocket", "rear": "rear missile",
		"mine": "mine", "rocket": "rocket spread", "shell": "cannon shell", "ghost": "ghost missile",
		"seismic": "Seismic Slam", "sonic": "Sonic Pulse", "hammer": "Hammer Thyme",
		"not_today": "Not Today", "spikes": "Downtime", "fridge": "Fridge Is Open", "cane": "Old Man Speech", "heart": "Black Heart",
		"psychic": "Psychic Slam", "turret": "Funded Chaos", "bee": "Honey Bee", "hopper": "Hopper Drone",
		"tornado": "Tornado", "ram": "a ram", "fall": "a fall", "drop": "the drop", "landing": "a hard landing",
		"hazard": "the arena", "ricochet": "ricochet missile", "boss": "a boss attack", "collapse": "the roof coming down",
		"prop": "flying debris"}.get(source, source)


func _finish(alive: Array[RCCar]) -> void:
	running = false
	over = true
	_end_t = 2.5
	# Locked: nobody else gets wrecked now.
	for c in cars:
		(c.battle as BattleRig).invulnerable = true
	if alive.is_empty():
		result = "draw"
		hud.message("DRAW!", "the last cars wrecked each other", PRUI.AMBER, 2.4)
		_play("finish", -2.0)
	elif humans > 1:
		winner = alive[0]
		var human_won := false
		for a in alive:
			if a.is_in_group("human_cars"):
				human_won = true
		result = "win" if human_won else "lose"
		var winners := alive.filter(func(a): return a.is_in_group("human_cars"))
		_bark(winners[0] if human_won else _people().pick_random(), "win" if human_won else "lose")
		var who := str(winner.get_meta("driver_name")).to_upper()
		if match_mode == "teams" and alive.size() > 1:
			who = "TEAM " + ("BLUE" if (winner.battle as BattleRig).team == 0 else "ORANGE")
		hud.message("%s WINS!" % who, "finished with the %s" % finisher, PRUI.ORANGE, 2.4)
		_play("finish_win" if human_won else "finish", -2.0)
	else:
		winner = alive[0]
		var mine := (player.battle as BattleRig)
		var won := not mine.out or (match_mode == "teams" and (winner.battle as BattleRig).team == mine.team)
		result = "win" if won else "lose"
		_bark(player, "win" if won else "lose")
		hud.message("YOU WIN!" if won else "%s WINS" % str(winner.get_meta("driver_name")).to_upper(), "finished with the %s" % finisher, PRUI.ORANGE if won else Color.WHITE, 2.4)
		_play("finish_win" if won else "finish", -2.0)
		if won and not autopilot and not net:
			_record_win()
			# (Nov 6) The Demo: a win earns Vincenzo.
			var got := Edition.earn("battle")
			if got != "":
				get_tree().create_timer(2.6).timeout.connect(func(): hud.message(Edition.unlocked_line(got), "now playable in the Demo", PRUI.ORANGE, 3.0))
	_faces_result(func(c: RCCar) -> bool: return _won(c))


## Whether `c` is on the winning side (the winner, or the winner's team).
func _won(c: RCCar) -> bool:
	if winner == null:
		return false
	if c == winner:
		return true
	var wt := (winner.battle as BattleRig).team
	return match_mode == "teams" and wt >= 0 and (c.battle as BattleRig).team == wt


## The Connecticut Tour: the level's won (every enemy out) or lost (you're
## out of lives). The director records it and shows the results.
func end_tour(won: bool, text: String, sub_text := "") -> void:
	if over:
		return
	running = false
	over = true
	_end_t = 3.2
	for c in cars:
		(c.battle as BattleRig).invulnerable = true
	result = "win" if won else "lose"
	winner = player if won else null
	hud.message(text, sub_text, PRUI.ORANGE if won else Color(1, 0.35, 0.25), 3.0)
	_faces_result(func(c: RCCar) -> bool: return won)
	_play("finish_win" if won else "finish", -2.0)


func _spectate(dir: int) -> void:
	var alive := _in_round()
	if alive.is_empty() or camera == null:
		return
	_watch = posmod(_watch + dir, alive.size())
	camera.set("target", alive[_watch])
	hud.watch(alive[_watch].battle as BattleRig)


## Split screen: player k's view follows the next car still in.
func _spectate_view(k: int, dir: int) -> void:
	if _split == null or k < 0 or k >= _split.cameras.size():
		return
	var alive := _in_round()
	if alive.is_empty():
		return
	var cur := alive.find(_split.cameras[k].get("target"))
	var nxt := alive[posmod(cur + dir, alive.size())]
	_split.cameras[k].set("target", nxt)
	_split.huds[k].watch(nxt.battle as BattleRig)


func _on_special(c: RCCar, n: String) -> void:
	if c != player:
		hud.feed("%s: %s" % [str(c.get_meta("driver_name")).to_upper(), n], Color(1, 0.8, 0.4))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _overlay == null and (running or _countdown > 0.0):
		get_viewport().set_input_as_handled()
		_pause_menu()


## (Nov 6) The players' cars, for the drivers' lines.
func _people() -> Array:
	return cars.filter(func(c): return c.is_in_group("human_cars"))


## A player's driver says a line (DriverVoice; not in the menu's demo match).
## (Nov 25, Rauel Q9) A win is about any related driver in the match.
func _bark(c: RCCar, moment: String) -> void:
	if c and not autopilot and not c.bot:
		DriverVoice.say(c.driver_id, moment, -1, cars if moment == "win" else null)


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


# ------------------------------------------------------------ records
func _record_win() -> void:
	var data := _load_all()
	var rec: Dictionary = data.get(arena_id, {})
	rec["wins"] = int(rec.get("wins", 0)) + 1
	var mine := player.battle as BattleRig
	rec["best_kills"] = maxi(int(rec.get("best_kills", 0)), mine.kills)
	data[arena_id] = rec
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


# ------------------------------------------------------------ screens
## Placings: the winner (or last ones standing), then the wrecked in
## reverse order.
func placings() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in _in_round():
		out.append(c)
	for i in range(order.size() - 1, -1, -1):
		out.append(order[i])
	return out


func _results() -> void:
	if tour:
		_overlay = tour.show_results()
		return
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	_overlay.add_child(dim)
	var p := PRUI.panel(_overlay, Rect2(330, 110, 940, 660), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var head: String = {"win": "VICTORY", "lose": "DEFEATED", "draw": "DRAW"}[result]
	if humans > 1 and result != "draw" and winner:
		head = "%s WINS" % str(winner.get_meta("driver_name")).to_upper()
	var t := PRUI.label(p, head, 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(940, 80)
	t.position = Vector2(0, 16)
	var s := PRUI.label(p, "%s  ·  %s   —   finished with the %s" % [arena_name.to_upper(), arena_title, finisher], 20, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	s.size = Vector2(940, 30)
	s.position = Vector2(0, 96)
	var cols := [["", 50], ["DRIVER", 110], ["WRECKS", 480], ["DAMAGE", 620], ["SPECIALS", 770]]
	for cdef in cols:
		var h := PRUI.label(p, cdef[0], 20, "heavy", PRUI.DIM)
		h.position = Vector2(cdef[1], 150)
	var y := 190.0
	var place := 1
	for c in placings():
		var r := c.battle as BattleRig
		var col := PRUI.AMBER if c == player else Color.WHITE
		var vals := ["%d" % place, str(c.get_meta("driver_name")) + ("  (you)" if c == player and humans == 1 else "") + ("" if r.out else "  ★"), str(r.kills), str(int(r.damage_dealt)), str(r.specials_used)]
		for k in vals.size():
			var l := PRUI.label(p, vals[k], 30, "heavy", col)
			l.position = Vector2(cols[k][1], y)
		y += 56.0
		place += 1
	var row := HBoxContainer.new()
	row.position = Vector2(150, 560)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	if net:
		_online_buttons(row)
	else:
		var again := PRUI.menu_button(row, "Rematch" if result != "lose" else "Retry", 280.0)
		again.pressed.connect(func(): get_tree().reload_current_scene())
		var out := PRUI.menu_button(row, "Battlesville", 280.0)
		out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/battle_select.tscn"))
		again.grab_focus()
	# The winner's face, bottom left, on its victory pose (Oct 17). A draw:
	# yours, on the lost-a-life face.
	var who: RCCar = winner if result != "draw" and winner != null else (player if humans == 1 else null)
	if who and BattleHUD.FACE.has_art(who.driver_id):
		var f := BattleHUD.FACE.new()
		f.name = "ResultFace"
		f.width = 320.0
		_overlay.add_child(f)
		f.set_character(who.driver_id)
		if who == winner:
			f.won()
		else:
			f.lost_match()


## Online results: the host picks a rematch or the lobby; the others wait
## (or leave).
func _online_buttons(row: HBoxContainer) -> void:
	if _N().is_host():
		var again := PRUI.menu_button(row, "Rematch", 280.0)
		again.pressed.connect(func(): _N().start_race())
		var lobby := PRUI.menu_button(row, "Lobby", 280.0)
		lobby.pressed.connect(func(): _N().back_to_lobby())
		again.grab_focus()
	else:
		var wait := PRUI.label(row, "WAITING FOR THE HOST...", 26, "heavy", PRUI.AMBER)
		wait.custom_minimum_size = Vector2(320, 60)
		var out := PRUI.menu_button(row, "Leave the game", 280.0)
		out.pressed.connect(func(): _N().leave())
		out.grab_focus()


## Online: the match goes on behind this menu (the others are still playing).
func _online_pause() -> void:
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
	col.position = Vector2(600, 260)
	col.add_theme_constant_override("separation", 8)
	_overlay.add_child(col)
	var t := PRUI.label(col, "ONLINE", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(400, 70)
	var close := func():
		layer.queue_free()
		_overlay = null
	var resume := PRUI.menu_button(col, "Resume", 400.0)
	resume.pressed.connect(close)
	var wheels := PRUI.menu_button(col, "Back on your wheels", 400.0)
	wheels.pressed.connect(func():
		close.call()
		var rig := player.battle as BattleRig
		if rig and not rig.wrecked:
			rig.right_car())
	var leave := PRUI.menu_button(col, "Close the game" if _N().is_host() else "Leave the game", 400.0)
	leave.pressed.connect(func(): _N().leave())
	resume.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_overlay)


func _pause_menu() -> void:
	if net:
		_online_pause()
		return
	if tour:
		tour.on_pause()
	var select_text := "Connecticut Tour" if tour else "Battlesville"
	var select_scene := "res://scenes/battle_tour.tscn" if tour else "res://scenes/battle_select.tscn"
	if tour and StoryBattle.active:
		# (Oct 31) Story Mode: out to the BattlesVille menu (the story keeps
		# the levels already won).
		select_text = "Quit the story"
		select_scene = "res://scenes/menu.tscn"
		load("res://scripts/menu.gd").set("back_to_sub", true)   # (Nov 6: loaded when needed, so this script doesn't need the menu to compile: the Demo build check)
	var m := ModePause.open(self, "Restart the level" if tour else "Restart the round", select_text, select_scene, [["Back on your wheels", func():
		for c in get_tree().get_nodes_in_group("human_cars"):
			var rig: Node = (c as RCCar).battle
			if rig and not bool(rig.get("wrecked")):
				rig.call("right_car")]])
	_overlay = m.get_child(0) as Control
	m.closed.connect(func(): _overlay = null)


## Daffodil Festival (Oct 11, Rauel): the daffodils go see-through near the
## camera, so a car driving through them stays in view. Every material with
## a daffodil colour (stem, yellow and white petals, trumpet) fades out
## close to the camera and back in a few metres on.
const DAFFODIL_COLOURS := [Color(0.22, 0.48, 0.16), Color(1.0, 0.86, 0.18), Color(0.98, 0.96, 0.85), Color(1.0, 0.6, 0.08)]


func _see_through_flowers() -> void:
	var done := {}
	for n in get_parent().find_children("*", "GeometryInstance3D", true, false):
		var mats: Array[Material] = []
		var gi := n as GeometryInstance3D
		if gi.material_override:
			mats.append(gi.material_override)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			var mi := gi as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m:
					mats.append(m)
		for m in mats:
			var sm := m as StandardMaterial3D
			if sm == null or done.has(sm):
				continue
			for c: Color in DAFFODIL_COLOURS:
				var a := sm.albedo_color
				if absf(a.r - c.r) + absf(a.g - c.g) + absf(a.b - c.b) < 0.03:
					sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					sm.distance_fade_min_distance = 3.5
					sm.distance_fade_max_distance = 9.0
					done[sm] = true
					break

