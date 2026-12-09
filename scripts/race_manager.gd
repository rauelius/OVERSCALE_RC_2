class_name RaceManager
extends Node
## Runs a race: countdown, checkpoints in order, laps, timing, splits against
## your best lap, wrong-way warning, and the finish.
##
## Two modes (RaceSetup.mode, picked on the menu):
##   time_trial: just you, with a ghost of your best lap; records are saved.
##   race:       you against AI racers from a starting grid, with positions.
##
## Checkpoints are the Area3D children of Checkpoints Root, in order. The
## first one is the start/finish line. Each checkpoint's position and facing
## is also where a car respawns after passing it (press reset or fall off).

@export var track_id := "backyard_canyon"
@export var track_name := "Backyard Canyon"
## 0 = point to point: one run from the start line to the last checkpoint
## (the finish line); the main road isn't a loop.
@export var laps := 3
## Which song plays (a key in Music.TRACKS: "race", "stadium", "park").
@export var music_track := "race"
@export var car: RCCar
@export var checkpoints_root: Node3D
## The main road: used for positions, the wrong-way warning and AI driving.
@export var main_route: Path3D
## The high road (AI racers with the "high" or "rail" plan use it).
@export var high_route: Path3D
@export var hud: RaceHUD
@export var ghost: GhostCar
## Wind, crowd murmur and the lap roar (optional).
@export var ambience: TrackAmbience
## Respawn with some speed so you're not crawling after a mistake.
@export var respawn_speed := 18.0
## Starting grid: distance between rows, and between the two columns.
@export var grid_row_gap := 9.0
@export var grid_column_gap := 10.0
## Item box rows across the main road (races only): how far along the lap
## each row is, as a fraction between two checkpoints [from, to, fraction].
@export var item_rows := [[0, 1, 0.45], [1, 2, 0.62], [2, 3, 0.5], [3, 4, 0.6], [6, 7, 0.5]]
## Boxes per row (odd, so there's always one in the middle).
@export var boxes_per_row := 5

## Extra boost pads down the long straights (on top of the track's own).
@export var auto_pads := true

@export_group("Hazards and Show")
## Fields of snake holes on the main road (races and time trials):
## [from checkpoint, to checkpoint, fraction between them, rows, holes per row].
@export var snake_fields := []
## The giant snake: on this lap (0 = never) it rises out of the sand beside
## the road as you start the lap, then keeps hopping across the road just
## ahead of you for the rest of the lap, dropping eggs that pop.
@export var giant_snake_lap := 0
## Where it rises: this far past the start line, this far to the side (+ right).
@export var giant_snake_rise_ahead := 120.0
@export var giant_snake_rise_side := 48.0
@export var giant_snake_leap_cp := 2
## How far past that checkpoint it leaps over the road, and how wide the arc is.
@export var giant_snake_leap_ahead := 70.0
@export var giant_snake_leap_span := 75.0
## The hops: how far ahead of you (min, max), seconds between them, eggs per hop.
@export var giant_snake_hop_ahead := Vector2(45.0, 65.0)
@export var giant_snake_hop_every := 4.0
@export var giant_snake_hop_eggs := 3

## (Nov 21, Rauel) Each air trick adds this much to the boost meter (of 100;
## the next in the same jump 2 more each, as before).
const TRICK_BOOST := 15.75
## The AI racers: name, car (index into Garage.CARS), paint, route plan,
## skill (throttle, 1 = flat out) and preferred lane.
const BOTS := [
	{"name": "Sprocket", "car": 1, "paint": Color(1.0, 0.8, 0.1), "plan": "main", "skill": 1.0, "lane": -4.0},
	{"name": "Nitro Nell", "car": 2, "paint": Color(0.92, 0.92, 0.95), "plan": "high", "skill": 1.0, "lane": 3.0},
	{"name": "Gizmo", "car": 3, "paint": Color(0.6, 0.25, 0.9), "plan": "main", "skill": 0.97, "lane": 4.0},
	{"name": "Dash", "car": 0, "paint": Color(0.1, 0.75, 0.75), "plan": "rail", "skill": 1.0, "lane": -2.0},
	{"name": "Pip", "car": 1, "paint": Color(1.0, 0.4, 0.65), "plan": "main", "skill": 0.94, "lane": 0.0},
	# Grand Prix fields have 11 AI racers: these fill the rest of the grid.
	{"name": "Bolt", "car": 0, "paint": Color(0.9, 0.2, 0.2), "plan": "main", "skill": 0.98, "lane": -5.0},
	{"name": "Rivet", "car": 2, "paint": Color(0.3, 0.8, 0.3), "plan": "high", "skill": 0.97, "lane": 5.0},
	{"name": "Sparky", "car": 3, "paint": Color(0.2, 0.4, 1.0), "plan": "main", "skill": 0.96, "lane": -3.0},
	{"name": "Torque", "car": 1, "paint": Color(0.9, 0.6, 0.1), "plan": "main", "skill": 0.96, "lane": 2.0},
	{"name": "Widget", "car": 0, "paint": Color(0.7, 0.7, 0.75), "plan": "rail", "skill": 0.95, "lane": -1.0},
	{"name": "Gasket", "car": 2, "paint": Color(0.6, 0.3, 0.1), "plan": "main", "skill": 0.95, "lane": 1.0},
]

## (INTRO last, so the others keep their numbers: tests read them.)
enum State { COUNTDOWN, RACING, FINISHED, INTRO }

var state := State.COUNTDOWN
var race_time := 0.0
var lap := 1
var lap_times: Array[float] = []
## Every car in the race (you first). Each entry: car, name, next checkpoint,
## laps done, progress (distance driven along the main road), finish time.
var racers: Array[Dictionary] = []
## Your place right now (1 = leading).
var place := 1

var _checkpoints: Array[Area3D] = []
## Each checkpoint's distance down the road from the start line.
var _cp_rel: Array[float] = []
var _lap_start := 0.0
var _splits := PackedFloat32Array()
var _best_lap := INF
var _best_total := INF
var _best_splits := PackedFloat32Array()
var _best_ghost := PackedFloat32Array()
var _recording := PackedFloat32Array()
var _tick := 0
var _countdown := 0.0
var _sfx: AudioStreamPlayer
var _sounds := {}
var _is_race := false
var _route_len := 1.0
var _start_offset := 0.0
var _finish_order: Array[Dictionary] = []
var _pace_timer := 0.0
var _finish_refresh := 0.0
## The people playing (split screen: up to 4; player 1 is `car`). Each:
## {i, racer, car, hud (their RaceHUD), lap, crossed, lap_start, splits,
## lap_times, place, wrong, off_time, off_far, off_tick, done}.
var humans: Array[Dictionary] = []
## Split screen: everyone's done, or this long after the last bot finished
## with someone still out there, the race is over.
const STRAGGLER_WAIT := 30.0
var _straggler_t := -1.0
var _split: SplitScreen


func _ready() -> void:
	ItemOdds.reset()   # (Nov 18: the item limits' clocks)
	add_to_group("race_manager")
	Tutorial.attach(self)   # (Nov 25: Amelia & Jozi's tutorial, when it's on)
	print("Overscale RC: %s, %s" % [track_name, RaceSetup.mode])
	var music := get_node_or_null("/root/Music")
	if music:
		# Each track has its own song; a cup's boss race has the boss's
		# (Nov 13, Rauel: boss songs in boss encounters only).
		var boss := ""
		if StoryRacing.active and StoryRacing.boss_race:
			var c := int(StoryRacing.run().get("cup", 0))
			if StoryRacing.secret_race:
				boss = StoryRacing.SECRET_BOSS   # (Nov 19: "The Seat of Earth")
			elif c >= 0 and c < StoryRacing.BOSSES.size():
				boss = str(StoryRacing.BOSSES[c].id)
		music.play_level(music_track, track_id, boss)
	_is_race = RaceSetup.mode == "race" or _gp() or _multi() or _online()
	if (RaceSetup.mode == "race" or _gp()) and not Finale.active and not _online():
		_diff = RaceDifficulty.level()
		_show_diff = true
	elif _online():
		# (Nov 19, Rauel) Online: the host's pick in the lobby (its computer
		# drives the AI racers). No rival online.
		var net := get_node_or_null("/root/Net")
		_diff = clampi(int(net.settings.get("race_diff", RaceDifficulty.level())), 0, 2) if net else 0
		_show_diff = true
	if high_route == null:
		high_route = get_parent().find_child("HighRoad", true, false) as Path3D
	for child in checkpoints_root.get_children():
		if child is Area3D:
			_checkpoints.append(child)
	for i in _checkpoints.size():
		_checkpoints[i].body_entered.connect(_on_checkpoint.bind(i))
	var rec := Records.load_track(track_id)
	_best_lap = rec.best_lap
	_best_total = rec.best_total
	_best_splits = rec.best_splits
	if not _is_race:
		_best_ghost = Records.load_ghost(track_id)
	ghost.setup_from(car)
	car.respawn_speed = respawn_speed
	if main_route:
		_route_len = main_route.curve.get_baked_length()
		_start_offset = _offset_of(_checkpoints[0].global_position)
		for cp in _checkpoints:
			_cp_rel.append(fposmod(_offset_of(cp.global_position) - _start_offset, _route_len))
		_twin_checkpoints()

	_place_snake_holes()
	if auto_pads:
		_place_straight_pads.call_deferred()
	_P().build_actions()   # (the controls may have been rebound since)
	_P().lock_menus_to(null)
	if _is_race:
		RaceWarmup.start(get_parent())   # (Nov 17: the items' looks, drawn once now)
		TrackPrep.start(get_parent(), main_route)   # (Nov 20: the track's looks, Q18-Q21)
	racers.append(_new_racer(car, "You" if not _multi() else _P().label(0), true))
	if _online():
		racers[0]["net_human"] = true
	humans.append(_new_human(0, racers[0], hud))
	if _multi():
		car.input_prefix = _P().prefix(0)
		car.player_index = 0
		car.add_to_group("human_cars")
		var d0: Dictionary = Roster.DRIVERS[int(_P().slots[0].driver)]
		if car.driver_id == "":
			DriverTune.apply(car, d0)   # (no saved driver: player 1's pick)
		car.driver_id = d0.id
	if _is_race:
		if _online():
			_build_grid_online()
		else:
			_build_grid()
		_place_item_boxes()
		_place_combs()   # (Nov 17; Nov 19: online too, the same rows everywhere)
	for r in racers:
		(r.car as RCCar).air_tricks = true   # (Nov 17: Y in the air does tricks)
		(r.car as RCCar).air_trick_boost = TRICK_BOOST   # (Nov 21, Rauel: was 8)
	for h in humans:
		(h.car as RCCar).kill_rescue = true   # (Nov 21: the drone, not a sudden put-back)
	for h in humans:
		# (Nov 18, Rauel) The crowd cheers a player landing after tricks
		# (the big cheer for 3 or more).
		(h.car as RCCar).air_trick_landed.connect(func(n: int):
			if ambience:
				ambience.cheer(n >= 3))
	for h in humans:
		if _is_race:
			(h.car as RCCar).slots_changed.connect((h.hud as RaceHUD).set_slots)   # (Nov 28: three slots)
			(h.car as RCCar).slot_revealed.connect((h.hud as RaceHUD).reveal_slot)
			(h.car as RCCar).item_count_changed.connect((h.hud as RaceHUD).set_item_count)
			(h.car as RCCar).coffee_splashed.connect(func(): (h.hud as RaceHUD).coffee_splotch(3.0))
		(h.hud as RaceHUD).set_item("")

	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "SFX"
	_sfx.volume_db = -4.0
	add_child(_sfx)
	_fireworks = AudioStreamPlayer.new()
	_fireworks.bus = "SFX"
	_fireworks.volume_db = -6.0
	add_child(_fireworks)
	if ResourceLoader.exists("res://assets/sfx/fireworks.wav"):
		_fireworks.stream = load("res://assets/sfx/fireworks.wav")
	for n in ["countdown", "go", "checkpoint", "lap", "finish", "finish_win"]:
		var path := SfxPath.sfx(n)
		if ResourceLoader.exists(path):
			_sounds[n] = load(path)
	# The announcer (Kenney voiceover pack): its own player so it doesn't cut
	# the beeps off. Settings can turn it off (audio/announcer).
	_voice = AudioStreamPlayer.new()
	# (Nov 29, Rauel: on the Voices slider, so the effects' lower level
	# doesn't take him down with it.)
	TourVoice.ensure_buses()
	_voice.bus = TourVoice.BUS
	_voice.volume_db = -3.0
	add_child(_voice)

	hud.retry_pressed.connect(restart)
	hud.reset_pressed.connect(func(): if state == State.RACING: car.respawn())
	hud.replay_pressed.connect(func(): _start_replay(false))
	car.respawned.connect(func(): humans[0].off_time = 0.0)
	hud.menu_pressed.connect(go_to_menu)
	hud.set_track(track_name, laps, _best_lap)
	hud.set_place_visible(_is_race)
	if _online():
		hud.set_online(_N().is_host())
	# (Dec 7, Rauel Q21-Q38) Mirror Mode: the picture flipped, the players'
	# steering with it (MirrorView). Before the intro, so it's mirrored too.
	var net_node := get_node_or_null("/root/Net")
	MirrorView.on = _is_race and MirrorView.wanted(RaceSetup.mode, _gp(), _online(),
		bool(net_node.settings.get("mirror", false)) if net_node and _online() else false)
	if MirrorView.on:
		for h in humans:
			(h.car as RCCar).mirror_steer = true
	if _multi():
		# Split screen: each player's own view and HUD; the full-screen
		# RaceHUD keeps the countdown, the results and the pause menu.
		_setup_split.call_deferred()
	else:
		hud.watch_player.call_deferred(car)   # the car picks its driver in its _ready
		if MirrorView.on:
			MirrorView.attach(get_parent())
	# Cars held on the grid until the intro (the fly-over and the logo) is
	# done, then the countdown. Restarts skip it (so does INTRO=0, for tests).
	state = State.INTRO
	for r in racers:
		(r.car as RCCar).controls_enabled = false
	_start_intro.call_deferred()


## A Grand Prix race (12 racers, points, next track after).
func _gp() -> bool:
	return RaceSetup.mode == "grand_prix" and GrandPrix.active


func _p2p() -> bool:
	return laps == 0


## Split screen (more than one player on this computer).
func _multi() -> bool:
	return _P().multi()


## Online (scripts/net/): this computer's player against the others, each on
## their own computer (Net.roster is the field).
func _online() -> bool:
	var n := _N()
	return n != null and n.racing()


## Split screen with no AI racers ("Versus": the time trial slot).
func _versus() -> bool:
	return _multi() and RaceSetup.mode == "time_trial"


func _new_human(i: int, r: Dictionary, h: RaceHUD) -> Dictionary:
	r["human"] = i
	# (Nov 29, Rauel) Mega-boost: the players' cars in every race (never the
	# AI; not the tutorial).
	(r.car as RCCar).mega_enabled = RaceSetup.mode != "tutorial"
	# (Dec 1, Rauel Q19-Q29) RB uses items too in racing (not Time Trial).
	(r.car as RCCar).item_alt = RaceSetup.mode != "time_trial"
	return {"i": i, "racer": r, "car": r.car, "hud": h, "lap": 1, "crossed": false, "lap_start": 0.0,
		"splits": PackedFloat32Array(), "lap_times": [] as Array[float], "place": 1, "wrong": 0.0,
		"off_time": 0.0, "off_far": false, "off_tick": i * 2, "done": false}


func _human_of(c: RCCar) -> Dictionary:
	for h in humans:
		if h.car == c:
			return h
	return {}


## Builds the split screen once every car is in the scene.
func _setup_split() -> void:
	_split = SplitScreen.new()
	_split.name = "SplitScreen"
	get_parent().add_child(_split)
	var cars: Array[RCCar] = []
	for h in humans:
		cars.append(h.car as RCCar)
	var huds := _split.build(get_parent(), cars, hud)
	for k in humans.size():
		var h: Dictionary = humans[k]
		var ph: RaceHUD = huds[k]
		if _is_race:
			(h.car as RCCar).slots_changed.disconnect((h.hud as RaceHUD).set_slots)
			(h.car as RCCar).slots_changed.connect(ph.set_slots)
			(h.car as RCCar).slot_revealed.disconnect((h.hud as RaceHUD).reveal_slot)
			(h.car as RCCar).slot_revealed.connect(ph.reveal_slot)
			(h.car as RCCar).item_count_changed.disconnect((h.hud as RaceHUD).set_item_count)
			(h.car as RCCar).item_count_changed.connect(ph.set_item_count)
		h.hud = ph
		ph.set_track(track_name, laps, _best_lap)
		ph.set_place_visible(_is_race)
		ph.set_item("")
		ph.watch_player(h.car as RCCar)
	hud.set_role("shared")
	if MirrorView.on:
		for vp in _split.views:
			MirrorView.attach(vp)   # (Q30: every view)


func _exit_tree() -> void:
	MirrorView.on = false   # (Dec 7: only while a mirrored race is up)


func _laps_needed() -> int:
	return maxi(laps, 1)


func _new_racer(c: RCCar, racer_name: String, is_player: bool) -> Dictionary:
	c.max_combs = _comb_cap()
	return {"car": c, "name": racer_name, "player": is_player, "next": 0, "crossed": false,
		"laps_done": 0, "progress": 0.0, "rel": 0.0, "finish_time": -1.0, "lap_start": 0.0}


## (Nov 27, Rauel) How many honeycombs everyone can hold: by the race's
## difficulty (online: the host's pick). The Finale keeps the old 10.
func _comb_cap() -> int:
	if Finale.active:
		return RCCar.MAX_COMBS
	var lvl := RaceDifficulty.level()
	if _online():
		var net := get_node_or_null("/root/Net")
		lvl = clampi(int(net.settings.get("race_diff", lvl)), 0, 2) if net else lvl
	return int(RaceDifficulty.COMB_CAPS[clampi(lvl, 0, 2)])


# ------------------------------------------------------------ grid and bots

func _build_grid() -> void:
	# Two columns behind the start line. You start near the back.
	var people: int = _P().count()
	var bots_n := mini(RaceSetup.opponents, BOTS.size())
	if Finale.active:
		bots_n = 1   # (Nov 10: the Finale, one on one with Ernesto)
	if _multi():
		bots_n = 0 if _versus() else maxi(MULTI_FIELD - people, 0)
	var gp_field: Array = []
	if _gp():
		# (Never a player's own driver, and never more than the field holds.)
		var taken: Array = [car.driver_id]
		for i in range(1, people):
			taken.append(str(Roster.DRIVERS[int(_P().slots[i].driver)].id))
		gp_field = GrandPrix.field.filter(func(e): return not str(e.id) in taken)
		bots_n = mini(mini(gp_field.size(), BOTS.size()), maxi(GrandPrix.field_size() - people, 0))
		gp_field = gp_field.slice(0, bots_n)
	var count := bots_n + people
	var start := car.global_transform
	# You start near the back; split screen, the players side by side at the back.
	var human_slots: Array[int] = []
	for i in people:
		human_slots.append(clampi(count - people + i, 0, count - 1) if people > 1 else clampi(count - 2, 0, count - 1))
	var player_slot := human_slots[0]
	var slot_xf := []
	# Big fields line up three across (staggered) so the grid stays short.
	var cols := 3 if count > 6 else 2
	var col_gap := grid_column_gap
	if cols == 3:
		# Keep all three columns well inside the road (and its start line).
		var width := 16.0
		if main_route and main_route.has_method("width_at"):
			var d0 := main_route.curve.get_closest_offset(main_route.to_local(start.origin))
			width = float(main_route.call("width_at", d0))
		col_gap = clampf(width * 0.27, 3.0, grid_column_gap * 0.72)
	var row_gap := grid_row_gap * (0.8 if cols == 3 else 1.0)
	for k in count:
		slot_xf.append(_grid_slot(start, k, cols, col_gap, row_gap))
	car.warp_to(slot_xf[player_slot])
	car.freeze()
	var scene: PackedScene = load("res://scenes/car.tscn")
	for i in range(1, people):
		_add_human(i, scene, slot_xf[human_slots[i]])

	var kicks := _kicker_spots()
	var drivers := _bot_drivers(bots_n)
	if _gp():
		drivers = []
		for e in gp_field:
			var d := Roster.driver(str(e.id)).duplicate()
			d["gp"] = e
			drivers.append(d)
	# (Dec 7, Rauel Q1-Q18) Fodder: in an 8-car field, the 2 cars past the old
	# six (the Grand Prix marks them; Arcade's are its last 2 drivers). They
	# start just ahead of you (Q15). Not online (Q3), not the Finale.
	var fodder_n := 0
	if not Finale.active:
		if _gp():
			fodder_n = drivers.filter(func(d): return bool(d.get("gp", {}).get("fodder", false))).size()
		else:
			fodder_n = clampi(count - GrandPrix.CORE_FIELD, 0, GrandPrix.FODDER)
	var is_fod := func(i: int) -> bool:
		if i >= drivers.size():
			return false
		if _gp():
			return bool(drivers[i].get("gp", {}).get("fodder", false))
		return i >= bots_n - fodder_n
	var order := _fodder_order(count, human_slots, bots_n, is_fod, fodder_n)
	# Racers sharing a car get its other factory colours (player's car first).
	var car_uses := {}
	for h in humans:
		var hc := Garage.index_of((h.car as RCCar).get_meta("garage_id", "")) if (h.car as RCCar).has_meta("garage_id") else (Garage.selected if h.i == 0 else -1)
		if hc >= 0:
			car_uses[hc] = int(car_uses.get(hc, 0)) + 1
	for k in count:
		if k in human_slots:
			continue
		var b := int(order[k])
		var info: Dictionary = BOTS[b]
		var who: Dictionary = drivers[b] if b < drivers.size() else {}
		var fodder: bool = is_fod.call(b)
		var bot := scene.instantiate() as RCCar
		var shown := str(info.name)
		if who.is_empty():
			Garage.apply(bot, int(info.car))
			bot.paint_color = info.paint
		else:
			# One of the other drivers, in one of their own cars, with their tune.
			shown = str(who.first) if str(who.first) != "" else str(who.last)
			var pool: Array = who.cars
			var gp: Dictionary = who.get("gp", {})
			var ci := int(gp.car) if not gp.is_empty() else Garage.index_of(str(pool[_bot_rng.randi() % pool.size()]))
			Garage.apply(bot, ci)
			var used := int(car_uses.get(ci, 0))
			var paints := Garage.paints_of(Garage.CARS[ci])
			bot.paint_color = paints[used % paints.size()] if gp.is_empty() else gp.paint
			car_uses[ci] = used + 1
			bot.driver_id = who.id
			DriverTune.apply(bot, who)
			if not gp.is_empty():
				# Later cups are quicker; the slower half of the field is a step behind.
				var gk := GrandPrix.pace() * (1.0 if bool(gp.rival) else (GrandPrix.FODDER_PACE if fodder else GrandPrix.FILLER_PACE)) * float(gp.get("pace", 1.0))   # ("pace": St. Germain, Nov 19)
				bot.max_speed *= gk
				bot.boost_speed *= gk
			elif fodder:
				bot.max_speed *= GrandPrix.FODDER_PACE   # (Dec 7, Q5: Arcade's fodder too)
				bot.boost_speed *= GrandPrix.FODDER_PACE
			if not gp.is_empty() and bool(gp.rival):
				bot.set_meta("gp_rival", true)
			if not gp.is_empty() and bool(gp.nemesis):
				_nemesis = bot
				_nemesis_base = Vector2(bot.max_speed, bot.boost_speed)
				# (Nov 28, Rauel Q10/Q11) In their boss races these five look
				# 25% bigger (the look only: same body, same handling).
				if StoryRacing.boss_race and BIG_BOSSES.has(str(who.id)):
					bot.ready.connect(func(): bot.call_deferred("set_look_scale", BOSS_LOOK), CONNECT_ONE_SHOT)
		if Finale.active:
			shown = "Ernesto"
			Finale.make_ernesto(bot)
		bot.name = "Bot_" + shown.replace(" ", "")
		bot.use_garage = false
		bot.bot = true
		bot.kill_height = car.kill_height
		bot.respawn_speed = respawn_speed
		bot.transform = slot_xf[k]
		var ai := AIDriver.new()
		ai.name = "AIDriver"
		ai.car = bot
		ai.plan = info.plan
		ai.skill = info.skill
		if Finale.active:
			ai.skill = Finale.SKILL
		if who.has("gp"):
			ai.skill = 1.0 if bool(who.gp.rival) else GrandPrix.FILLER_SKILL
		if fodder:
			# (Dec 7, Q6-Q10) Cheap: thinks every 2nd step; looks, sound and
			# effects only near a camera (FodderLod); fewer items (ItemBox).
			ai.skill = minf(ai.skill, GrandPrix.FILLER_SKILL)
			ai.think_every = 2
			bot.set_meta("fodder", true)
			bot.add_child(FodderLod.new())
		ai.lane = info.lane
		ai.level = _diff
		if _diff >= RaceDifficulty.TUFF_E and ai.plan == "main" and high_route and float(kicks.high_d) >= 0.0 \
				and _bot_rng.randf() < 0.5:
			ai.plan = "high"   # (Tuff-E and up: more of them take the short cuts)
		ai.main_route = main_route
		ai.high_route = high_route
		ai.high_kick_d = kicks.high_d
		ai.high_kick_lateral = kicks.high_lat
		ai.rail_kick_d = kicks.rail_d
		ai.rail_kick_lateral = kicks.rail_lat
		bot.add_child(ai)
		_bot_base[bot] = Vector2(bot.max_speed, bot.boost_speed)
		get_parent().add_child.call_deferred(bot)
		racers.append(_new_racer(bot, shown, false))
	if _diff == RaceDifficulty.FREAKIN:
		_pick_rival()
	if Finale.active:
		for r in racers:
			if (r.car as Node).has_meta("finale_boss"):
				Finale.pace(r.car, car, main_route)
	var all_cars := racers.map(func(r): return r.car)
	for r in racers:
		var ai := (r.car as Node).get_node_or_null("AIDriver")
		if ai:
			ai.others = all_cars
	_quiet_bots.call_deferred()


## Split screen: how many cars in an Arcade race, players included (each
## extra view draws the whole track again, so fewer than solo).
const MULTI_FIELD := 8   # (Dec 7, Rauel Q2: 8 for everyone; was 6)


## The NetRace (online only).
var net: NetRace


## (Nov 27, Rauel: "Starting grid should NOT go off the road. Even if you
## have to have the cars turn down the road ALL the cars should be ON THE
## ROAD.") Grid slot `k`: its row goes back along the main road from the
## start (not in a straight line, so a grid on a bend follows the bend),
## facing along the road there, its column across the road, kept inside the
## road's width at that row. Straight back when there's no main road (or
## past the start of a point-to-point one).
func _grid_slot(start: Transform3D, k: int, cols: int, col_gap: float, row_gap: float) -> Transform3D:
	var row := k / cols
	var col := float(k % cols) - (cols - 1) * 0.5
	var back := row * row_gap + (k % cols) * row_gap * 0.33 * float(cols == 3)
	var straight := start
	straight.origin = start.origin + start.basis.x * col * col_gap + start.basis.z * back
	if main_route == null or main_route.curve == null or back < 0.5:
		return straight
	var curve := main_route.curve
	var L := curve.get_baked_length()
	var d0 := curve.get_closest_offset(main_route.to_local(start.origin))
	var d := d0 - back
	if d < 1.0 and _p2p():
		return straight
	d = fposmod(d, L)
	var on := main_route.to_global(curve.sample_baked(d, true))
	var ahead := main_route.to_global(curve.sample_baked(fposmod(d + 2.0, L), true))
	var fwd := ahead - on
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return straight
	fwd = fwd.normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	if right.dot(start.basis.x) < 0.0:
		right = -right
	# Where the start sits across the road (it may not be the middle).
	var on0 := main_route.to_global(curve.sample_baked(d0, true))
	var lateral := (start.origin - on0).dot(start.basis.x)
	var half := float(main_route.call("width_at", d)) * 0.5 if main_route.has_method("width_at") else 8.0
	var x := clampf(lateral + col * col_gap, -half + 1.6, half - 1.6)
	var xf := Transform3D(Basis.looking_at(fwd, Vector3.UP), on + right * x)
	xf.origin.y = on.y + (start.origin.y - on0.y)
	return xf


## Online: the field the host sent (Net.roster), on the same grid on every
## computer. Our player's car is the track's Car; the AI racers drive here
## on the host and are puppets (shown where the host says) everywhere else,
## like the other players' cars.
func _build_grid_online() -> void:
	var roster: Array = _N().roster
	var count := roster.size()
	var start := car.global_transform
	var cols := 3 if count > 6 else 2
	var col_gap := grid_column_gap
	if cols == 3:
		var width := 16.0
		if main_route and main_route.has_method("width_at"):
			var d0 := main_route.curve.get_closest_offset(main_route.to_local(start.origin))
			width = float(main_route.call("width_at", d0))
		col_gap = clampf(width * 0.27, 3.0, grid_column_gap * 0.72)
	var row_gap := grid_row_gap * (0.8 if cols == 3 else 1.0)
	var slot_xf := []
	for k in count:
		slot_xf.append(_grid_slot(start, k, cols, col_gap, row_gap))
	var scene: PackedScene = load("res://scenes/car.tscn")
	var kicks := _kicker_spots()
	var by_id: Array = []
	var racer_by_id: Array = []
	var me: int = _N().my_id()
	var hosting: bool = _N().is_host()
	for k in count:
		var e: Dictionary = roster[k]
		if int(e.peer) == me:
			car.warp_to(slot_xf[k])
			car.freeze()
			car.set_deferred("paint_color", e.paint)   # (same colour as on everyone else's screen; after the car's own _ready)
			by_id.append(car)
			racer_by_id.append(racers[0])
			continue
		var c := scene.instantiate() as RCCar
		var is_bot := int(e.peer) == 0
		c.name = ("Bot_" if is_bot else "Net_") + str(e.name).replace(" ", "") + str(k)
		Garage.apply(c, int(e.car))
		c.paint_color = e.paint
		c.use_garage = false
		if str(e.driver) != "":
			c.driver_id = str(e.driver)
			DriverTune.apply(c, Roster.driver(str(e.driver)))
		c.kill_height = car.kill_height
		c.respawn_speed = respawn_speed
		c.transform = slot_xf[k]
		if is_bot and hosting:
			c.bot = true
			var ai := AIDriver.new()
			ai.name = "AIDriver"
			ai.car = c
			ai.plan = str(e.plan)
			ai.skill = float(e.skill)
			ai.lane = float(e.lane)
			ai.main_route = main_route
			ai.high_route = high_route
			ai.high_kick_d = kicks.high_d
			ai.high_kick_lateral = kicks.high_lat
			ai.rail_kick_d = kicks.rail_d
			ai.rail_kick_lateral = kicks.rail_lat
			ai.level = _diff   # (Nov 19: the host's pick)
			_bot_base[c] = Vector2(c.max_speed, c.boost_speed)
			c.add_child(ai)
		else:
			c.net_puppet = true
			c.controls_enabled = false
		get_parent().add_child.call_deferred(c)
		var r := _new_racer(c, str(e.name), not is_bot)
		if not is_bot:
			r["net_human"] = true
		racers.append(r)
		by_id.append(c)
		racer_by_id.append(r)
	var all_cars := racers.map(func(r): return r.car)
	for r in racers:
		var ai := (r.car as Node).get_node_or_null("AIDriver")
		if ai:
			ai.others = all_cars
	_quiet_bots.call_deferred()
	net = NetRace.new()
	net.name = "NetRace"
	add_child(net)
	net.setup(self, by_id, racer_by_id)


## Online: a car another computer drives crossed the line.
func net_racer_finished(r: Dictionary) -> void:
	if not r in _finish_order:
		_finish_order.append(r)
	if state == State.FINISHED:
		return
	if _N().is_host():
		net_check_over()


## Online: a player left; their car is out of the race.
func net_racer_left(r: Dictionary) -> void:
	r["left"] = true
	racers.erase(r)
	var all_cars := racers.map(func(x): return x.car)
	for x in racers:
		var ai := (x.car as Node).get_node_or_null("AIDriver")
		if ai:
			ai.others = all_cars


## Online (host): is the race over? Everyone still here is over the line.
func net_check_over() -> void:
	if not _N().is_host() or state != State.RACING:
		return
	var people := racers.filter(func(r): return bool(r.get("net_human", false)))
	if people.is_empty() or people.all(func(r): return float(r.finish_time) >= 0.0):
		_N().send_event("race_over", [_N().race.final_times() if _N().race else []])
		_finish()


## Online: the host called the race over.
func net_race_over() -> void:
	if state == State.RACING:
		for h in humans:
			h.done = true
			(h.car as RCCar).controls_enabled = false
		_finish()


## Online: the host's GO is at `go` (host clock): the 3 s countdown starts 3 s before.
func net_countdown(go: float) -> void:
	var wait: float = go - 3.0 - float(_N().host_time())
	if wait > 0.01:
		get_tree().create_timer(wait).timeout.connect(_start_countdown)
	else:
		_start_countdown()
		_countdown = maxf(go - float(_N().host_time()), 0.05)


## Player i (split screen) on the grid: their driver, car and paint, their
## controller's actions.
func _add_human(i: int, scene: PackedScene, xf: Transform3D) -> void:
	var slot: Dictionary = _P().slots[i]
	var c := scene.instantiate() as RCCar
	c.name = "Car%d" % (i + 1)
	c.use_garage = false
	var ci := int(slot.car)
	Garage.apply(c, ci)
	c.set_meta("garage_id", str(Garage.CARS[ci].id))
	var paint: Color = slot.get("paint", Color(0, 0, 0, 0))
	if paint.a <= 0.0:
		# Same car as someone ahead of them in the list: the next factory colour.
		var used := 0
		for j in i:
			if int(_P().slots[j].car) == ci:
				used += 1
		var paints := Garage.paints_of(Garage.CARS[ci])
		paint = paints[used % paints.size()]
	c.paint_color = paint
	var d: Dictionary = Roster.DRIVERS[int(slot.driver)]
	c.driver_id = d.id
	DriverTune.apply(c, d)
	c.input_prefix = _P().prefix(i)
	c.player_index = i
	c.kill_height = car.kill_height
	c.respawn_speed = respawn_speed
	c.transform = xf
	c.add_to_group("human_cars")
	get_parent().add_child.call_deferred(c)
	var r := _new_racer(c, _P().label(i), true)
	racers.append(r)
	humans.append(_new_human(i, r, hud))
	c.respawned.connect(func(): _human_of(c).off_time = 0.0)


var _bot_rng := RandomNumberGenerator.new()
var _nemesis: RCCar
const BIG_BOSSES := ["samantha", "olivia", "casandra", "wilson", "snakes"]
const BOSS_LOOK := 1.25
## (Nov 18, Phase 4) RaceDifficulty for this race (EZPZ in the Finale, online,
## time trials). Each AI racer's own top speeds (for Tuff-E's pack), and
## Freakin Hard's rival (see _update_rival).
var _diff := 0
var _show_diff := false   # (on the results)
var _bot_base := {}
var _rival: RCCar
var _rival_extra := 0.0
var _nemesis_base := Vector2.ZERO


## The AI field: the other drivers (not you), shuffled. BOT_SEED (env)
## makes a test race repeatable.
func _bot_drivers(n: int) -> Array:
	if OS.has_environment("BOT_SEED"):
		_bot_rng.seed = int(OS.get_environment("BOT_SEED"))
	else:
		_bot_rng.randomize()
	var mine: Array = [str(Roster.DRIVERS[Roster.selected].id) if Roster.selected >= 0 else ""]
	if _multi():
		for sl in _P().slots:
			mine.append(str(Roster.DRIVERS[int(sl.driver)].id))
	var pool: Array = []
	for d in Roster.DRIVERS:
		if not d.id in mine:
			pool.append(d)
	for i in range(pool.size() - 1, 0, -1):
		var j := _bot_rng.randi() % (i + 1)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return pool.slice(0, n)


## (Dec 7, Rauel Q15) Which driver (index into the AI list) takes each grid
## slot: fodder in the slots just ahead of the players, everyone else in
## order in the rest. -1 for the players' own slots.
func _fodder_order(count: int, human_slots: Array[int], bots_n: int, is_fod: Callable, fodder_n: int) -> Array:
	var order: Array = []
	order.resize(count)
	order.fill(-1)
	var free: Array[int] = []
	for k in count:
		if not k in human_slots:
			free.append(k)
	var front := count
	for k in human_slots:
		front = mini(front, k)
	# The fodder's slots: the free ones nearest in front of the first player.
	var fod_slots: Array[int] = []
	for k in range(front - 1, -1, -1):
		if fod_slots.size() >= fodder_n:
			break
		fod_slots.append(k)
	var fods: Array[int] = []
	var rest: Array[int] = []
	for i in bots_n:
		if fodder_n > 0 and is_fod.call(i) and fods.size() < fod_slots.size():
			fods.append(i)
		else:
			rest.append(i)
	for k in free:
		if k in fod_slots and not fods.is_empty():
			order[k] = fods.pop_front()
		elif not rest.is_empty():
			order[k] = rest.pop_front()
		elif not fods.is_empty():
			order[k] = fods.pop_front()
	return order


## Bots' engines a bit quieter than yours, so you can still hear your own car.
func _quiet_bots() -> void:
	await get_tree().process_frame
	for r in racers:
		if int(r.get("human", -1)) >= 0:
			continue   # (this computer's players; online, the others' cars are quieter too)
		var big := (r.car as Node).has_meta("finale_boss")
		for p in (r.car as Node).find_children("*", "AudioStreamPlayer3D", true, false):
			# (Nov 10) Doctrine, a real car: loud, and heard from further off.
			(p as AudioStreamPlayer3D).max_db = 6.0 if big else -4.0
			if big:
				(p as AudioStreamPlayer3D).unit_size *= 2.5


## Where the crest kicker and the rail kicker are, along and across the main road.
func _kicker_spots() -> Dictionary:
	var out := {"high_d": -1.0, "high_lat": 8.0, "rail_d": -1.0, "rail_lat": 5.0}
	var root := get_parent()
	for pair in [["CrestKicker", "high"], ["RailKicker", "rail"]]:
		var k := root.find_child(pair[0], true, false) as Node3D
		if k == null or main_route == null:
			continue
		var d := _offset_of(k.global_position)
		var p := main_route.to_global(main_route.curve.sample_baked(d))
		var t := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 1.0, _route_len))) - p
		var right := t.normalized().cross(Vector3.UP).normalized()
		out[pair[1] + "_d"] = d
		out[pair[1] + "_lat"] = (k.global_position - p).dot(right)
	return out


var _snake_rose := false
var _snake_leapt := false
var _hop_wait := 0.0
var _hop_side := 1.0


## Point, right vector and width of the main road `d` units along it.
func _road_at(d: float) -> Array:
	d = fposmod(d, _route_len)
	var p := main_route.to_global(main_route.curve.sample_baked(d))
	var ahead := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 1.0, _route_len)))
	var right := (ahead - p).normalized().cross(Vector3.UP).normalized()
	var width := 20.0
	if main_route.has_method("width_at"):
		width = float(main_route.call("width_at", d))
	return [p, right, width]


func _place_snake_holes() -> void:
	if snake_fields.is_empty() or main_route == null:
		return
	var cp_d: Array[float] = []
	for cp in _checkpoints:
		cp_d.append(_offset_of(cp.global_position))
	var holder := Node3D.new()
	holder.name = "SnakeHoles"
	get_parent().add_child.call_deferred(holder)
	for field in snake_fields:
		var a := cp_d[int(field[0]) % cp_d.size()]
		var b := cp_d[int(field[1]) % cp_d.size()]
		var d0 := fposmod(a + fposmod(b - a, _route_len) * float(field[2]), _route_len)
		var rows := int(field[3])
		var per_row := int(field[4])
		for r in rows:
			var d := d0 + r * 11.0
			var info := _road_at(d)
			var p: Vector3 = info[0]
			var right: Vector3 = info[1]
			var spread := minf(float(info[2]) - 6.0, 15.0)
			for k in per_row:
				# Stagger alternate rows so there's no straight clean line.
				var u := (float(k) + (0.5 if r % 2 == 1 else 0.0)) / maxf(per_row - (0 if r % 2 == 1 else 1), 1)
				var lateral := (u - 0.5) * spread
				var hole := SnakeHole.new()
				hole.name = "SnakeHole"
				var fwd := right.cross(Vector3.UP)
				hole.transform = Transform3D(Basis(right, Vector3.UP, fwd), p + right * lateral + Vector3.UP * 0.03)
				holder.add_child(hole)


func _giant_snake_rise() -> void:
	var info := _road_at(_start_offset + giant_snake_rise_ahead)
	var road: Vector3 = info[0]
	var spot: Vector3 = road + (info[1] as Vector3) * giant_snake_rise_side
	var snake := GiantSnake.new()
	get_parent().add_child(snake)
	snake.rise(spot, road + Vector3.UP * 4.0)


## Boost pads on the long straights: wherever the main road runs straight
## and level for a good while with no pad on it already, put one in, then
## another every so often while it stays straight. Only where there's really
## road under it (not over a jump's gap).
func _place_straight_pads() -> void:
	if main_route == null:
		return
	await get_tree().physics_frame
	var curve := main_route.curve
	var length := curve.get_baked_length()
	var existing: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("boost_pads"):
		existing.append((n as Node3D).global_position)
	var root := car.owner if car.owner else get_parent()
	for n in root.find_children("*", "BoostPad", true, false):
		existing.append((n as Node3D).global_position)
	var holder := Node3D.new()
	holder.name = "StraightPads"
	get_parent().add_child(holder)
	var space := car.get_world_3d().direct_space_state
	var step := 5.0
	var window := 70.0
	var run := 0.0
	var since := 999.0
	var d := 0.0
	var placed := 0
	while d < length - window:
		var a := main_route.to_global(curve.sample_baked(d))
		var b := main_route.to_global(curve.sample_baked(d + window * 0.5))
		var c := main_route.to_global(curve.sample_baked(d + window))
		var h1 := Vector2(b.x - a.x, b.z - a.z)
		var h2 := Vector2(c.x - b.x, c.z - b.z)
		var straight := h1.length() > window * 0.45 and h2.length() > window * 0.45 \
				and absf(h1.angle_to(h2)) < deg_to_rad(8.0) \
				and absf((b.y - a.y) - (c.y - b.y)) < 1.2
		run = run + step if straight else 0.0
		since += step
		var from_start := fposmod(d - _start_offset, length)
		if run >= 20.0 and since >= 110.0 and from_start > 80.0 and from_start < length - 40.0:
			var p := main_route.to_global(curve.sample_baked(d))
			var crowded := false
			for e in existing:
				if e.distance_to(p) < 55.0:
					crowded = true
					break
			if not crowded and _road_under(space, p):
				var ahead := main_route.to_global(curve.sample_baked(d + 2.0))
				var pad := BoostPad.new()
				pad.name = "Pad%d" % placed
				holder.add_child(pad)
				var fwd := (ahead - p).normalized()
				pad.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3.UP * 0.03)
				existing.append(p)
				placed += 1
				since = 0.0
		d += step


func _road_under(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 1.5)
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	var n := hit.collider as Node
	while n:
		if n is RoadPath:
			return true
		n = n.get_parent()
	return false


## Last lap: the snake hops across the road ahead of you, over and over.
func _snake_hops(delta: float) -> void:
	_hop_wait -= delta
	if _hop_wait > 0.0:
		return
	_hop_wait = giant_snake_hop_every
	var info := _road_at(_offset_of(car.global_position) + randf_range(giant_snake_hop_ahead.x, giant_snake_hop_ahead.y))
	var road: Vector3 = info[0]
	var right: Vector3 = info[1] * _hop_side
	var half: float = float(info[2]) * 0.5
	_hop_side = -_hop_side
	var span := half + 20.0
	var from := _ground_below(road - right * span, road.y)
	var to := _ground_below(road + right * span, road.y)
	var snake := GiantSnake.new()
	snake.segments = 30
	snake.head_radius = 3.4
	get_parent().add_child(snake)
	snake.hop(from, to, road, 9.0, 2.8, giant_snake_hop_eggs)


## The ground under a point (terrain or road), or `fallback` high if none.
func _ground_below(p: Vector3, fallback: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 80.0)
	q.collision_mask = 1
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return Vector3(p.x, fallback - 6.0, p.z)
	return hit.position


func _giant_snake_leap() -> void:
	var cp_pos := _checkpoints[giant_snake_leap_cp].global_position
	var info := _road_at(_offset_of(cp_pos) + giant_snake_leap_ahead)
	var road: Vector3 = info[0]
	var right: Vector3 = info[1]
	var snake := GiantSnake.new()
	get_parent().add_child(snake)
	snake.leap(road - right * giant_snake_leap_span, road + right * giant_snake_leap_span)


## Rows of item boxes across the main road.
func _place_item_boxes() -> void:
	var cp_d: Array[float] = []
	for cp in _checkpoints:
		cp_d.append(_offset_of(cp.global_position))
	var holder := Node3D.new()
	holder.name = "ItemBoxes"
	get_parent().add_child.call_deferred(holder)
	for row in item_rows:
		var a := cp_d[int(row[0]) % cp_d.size()]
		var b := cp_d[int(row[1]) % cp_d.size()]
		var d_mid := fposmod(a + fposmod(b - a, _route_len) * float(row[2]), _route_len)
		# Staggered, not a wall across the road: each box a few metres further
		# on than the last, zig-zagging from side to side.
		const ACROSS := [0.0, 0.75, 0.3, 1.0, 0.55, 0.15, 0.9]
		for k in boxes_per_row:
			var d := fposmod(d_mid + (float(k) - (boxes_per_row - 1) * 0.5) * 6.5, _route_len)
			var p := main_route.to_global(main_route.curve.sample_baked(d))
			var ahead := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 1.0, _route_len)))
			var right := (ahead - p).normalized().cross(Vector3.UP).normalized()
			var width := 20.0
			if main_route.has_method("width_at"):
				width = float(main_route.call("width_at", d))
			var spread := clampf(width - 7.0, 2.0, 18.0)
			var box := ItemBox.new()
			box.name = "ItemBox"
			var lateral := (float(ACROSS[k % ACROSS.size()]) - 0.5) * spread
			box.position = p + right * lateral + Vector3.UP * 1.4
			holder.add_child(box)


## (Nov 17, Rauel) Honeycombs: rows of COMBS_PER_ROW along the main road,
## about every COMB_GAP metres, kept clear of the start line and the item
## box rows. Each row is either a line down the middle, down one side, or a
## gentle diagonal across the road.
const COMB_GAP := 140.0
const COMBS_PER_ROW := 5
const COMB_STEP := 3.4

func _place_combs() -> void:
	var cp_d: Array[float] = []
	for cp in _checkpoints:
		cp_d.append(_offset_of(cp.global_position))
	var box_d: Array[float] = []
	for row in item_rows:
		var a := cp_d[int(row[0]) % cp_d.size()]
		var b := cp_d[int(row[1]) % cp_d.size()]
		box_d.append(fposmod(a + fposmod(b - a, _route_len) * float(row[2]), _route_len))
	# (Online: measured from the pole car, the same on every computer.)
	var start_d := _offset_of((racers[0].car as RCCar).global_position if _online() and not racers.is_empty() else car.global_position)
	var holder := Node3D.new()
	holder.name = "Honeycombs"
	get_parent().add_child.call_deferred(holder)
	var rows := maxi(4, roundi(_route_len / COMB_GAP))
	var gap := _route_len / rows
	var kind := 0
	for r in rows:
		var d_mid := fposmod(start_d + gap * (r + 0.5), _route_len)
		var clear := true
		for bd in box_d:
			var dd := absf(fposmod(d_mid - bd + _route_len * 0.5, _route_len) - _route_len * 0.5)
			if dd < 24.0:
				clear = false
		var ds := absf(fposmod(d_mid - start_d + _route_len * 0.5, _route_len) - _route_len * 0.5)
		if ds < 40.0 or not clear:
			d_mid = fposmod(d_mid + gap * 0.5, _route_len)   # (try a bit further on)
		kind = (kind + 1) % 4
		for k in COMBS_PER_ROW:
			var along := (float(k) - (COMBS_PER_ROW - 1) * 0.5) * COMB_STEP
			var d := fposmod(d_mid + along, _route_len)
			var p := main_route.to_global(main_route.curve.sample_baked(d))
			var ahead := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 1.0, _route_len)))
			var right := (ahead - p).normalized().cross(Vector3.UP).normalized()
			var width := 20.0
			if main_route.has_method("width_at"):
				width = float(main_route.call("width_at", d))
			var spread := clampf(width - 7.0, 2.0, 14.0)
			var t := float(k) / (COMBS_PER_ROW - 1)
			var lateral := 0.0
			match kind:
				1: lateral = -0.3 * spread
				2: lateral = 0.3 * spread
				3: lateral = lerpf(-0.25, 0.25, t) * spread
			var comb := Honeycomb.new()
			comb.name = "Honeycomb"
			comb.net_index = r * COMBS_PER_ROW + k
			comb.position = p + right * lateral + Vector3.UP * 0.9
			holder.add_child(comb)


## Place (1 = leading) of any car in the race.
func place_of(c: RCCar) -> int:
	var order := racers.duplicate()
	order.sort_custom(_ahead_of)
	for i in order.size():
		if order[i].car == c:
			return i + 1
	return racers.size()


# ------------------------------------------------------------ race flow

## Set by restart(): the next load of this track goes straight to the countdown.
static var skip_intro_once := false
var _intro: RaceIntro


func _start_intro() -> void:
	# (A physics step first, so the new cars and the ground answer raycasts.)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var root := get_parent() as Node3D
	var start := _checkpoints[0].global_transform if not _checkpoints.is_empty() else car.global_transform
	start.basis = car.global_basis   # (the car faces down the road; a checkpoint box may not)
	var width := 16.0
	if main_route and main_route.has_method("width_at"):
		width = float(main_route.call("width_at", _offset_of(start.origin)))
	var sign := RaceIntro.place_logo(root, track_id, start, width, main_route as Path3D)
	var skip := skip_intro_once or OS.get_environment("INTRO") == "0"
	skip_intro_once = false
	if skip:
		_after_intro()
		return
	var subtitle := ""
	if _gp() and StoryRacing.boss_race:
		subtitle = "BOSS RACE  ·  %s" % GrandPrix.display_name(GrandPrix.nemesis).to_upper()
	elif _gp():
		subtitle = "%s  ·  RACE %d OF 5" % [str(GrandPrix.current_cup().name).to_upper(), GrandPrix.race + 1]
	elif _versus():
		subtitle = "VERSUS"
	elif _online():
		subtitle = "ONLINE RACE"
	elif not _is_race:
		subtitle = "TIME TRIAL"
	_intro = RaceIntro.new()
	_intro.name = "RaceIntro"
	root.add_child(_intro)
	_intro.finished.connect(_after_intro)
	_intro.reveal.connect(func(): if _split: _split.set_rendering(true))
	var cars: Array = racers.map(func(r): return r.car)
	var chase := root.get_node_or_null("ChaseCamera") as Camera3D
	if _split:
		_split.set_rendering(false)   # (nothing to see in the views yet)
	_intro.play(root, main_route, start, sign, cars, chase, _multi(), subtitle)


func _after_intro() -> void:
	# (Nov 25) A tutorial's intro lines first: the countdown waits.
	while Tutorial.hold_start and is_inside_tree():
		await get_tree().process_frame
	if _split:
		_split.set_rendering(true)
	if _gp() and not StoryRacing.boss_race:
		hud.show_gp_intro(str(GrandPrix.current_cup().name), GrandPrix.race, GrandPrix.display_name(GrandPrix.nemesis))
	if net:
		# Online: the host starts the countdown once everyone's intro is done.
		state = State.COUNTDOWN
		_countdown = 999.0
		net.local_ready()
		return
	_start_countdown()


## The start boost window: from this long before GO...
const START_EARLY := 0.3
## ...to this long after it.
const START_LATE := 0.15

## (Nov 17) A charged launch: gas first pressed while "3" was up (and not
## let go since: a new press moves gas_t) and still held now.
func _charging(h: Dictionary) -> bool:
	var t := float(h.get("gas_t", INF))
	return t > 2.0 and t <= 3.0 and Input.is_action_pressed((h.car as RCCar).input_prefix + "accelerate")


var _count_drones: Array = []


func _start_countdown() -> void:
	state = State.COUNTDOWN
	_countdown = 3.0
	for r in racers:
		(r.car as RCCar).controls_enabled = false
		(r.car as RCCar).launch_charge = 0.0
		(r.car as RCCar).launch_rev = 0.0
		_start_role(r)
	for h in humans:
		# Gas already down as "3" comes up counts as pressed at "3".
		h["gas_t"] = 3.0 if Input.is_action_pressed((h.car as RCCar).input_prefix + "accelerate") else INF
	car.freeze()
	# (Nov 17, Rauel) The race drone shows the countdown on its tablet, in
	# front of each player's car, instead of the big numbers.
	_count_drones.clear()
	if not humans.is_empty():
		# (Rauel, Nov 18) One drone for everyone, over the middle of the road
		# above the start line, in front of the pack.
		var fl := _finish_line()
		var line := fl.origin
		if main_route:
			line = main_route.to_global(main_route.curve.sample_baked(_offset_of(fl.origin)))
		_count_drones.append(RaceDrone.start_countdown(humans[0].car as RCCar, line, -fl.basis.z))
	_play("countdown")
	_say("3")


func _physics_process(delta: float) -> void:
	match state:
		State.INTRO:
			for r in racers:
				if (r.car as Node).is_inside_tree():
					(r.car as RCCar).freeze()
		State.COUNTDOWN:
			for r in racers:
				if (r.car as Node).is_inside_tree():
					(r.car as RCCar).freeze()
			# A perfect start: gas pressed just as GO comes up (see _go).
			# (Nov 17) A charged launch: gas pressed during "3" and held:
			# the rear wheels spin up and glow until GO.
			for h in humans:
				var hc := h.car as RCCar
				if Input.is_action_just_pressed(hc.input_prefix + "accelerate"):
					h["gas_t"] = _countdown
				var charging := _charging(h)
				hc.launch_charge = move_toward(hc.launch_charge, 1.0, delta * 1.5) if charging else 0.0
				# (Nov 19) Gas held too late to charge: a little throttle shudder.
				hc.launch_rev = 1.0 if not charging and Input.is_action_pressed(hc.input_prefix + "accelerate") else 0.0
			# (Nov 19, Rauel) Bots that charge: each from its own moment, to its
			# own strength (not in sync).
			for r in racers:
				if str(r.get("start_role", "")) == "charge" and _countdown <= float(r.get("charge_at", 3.0)):
					var bc := r.car as RCCar
					bc.launch_charge = move_toward(bc.launch_charge, float(r.get("charge_max", 1.0)), delta * 1.5)
			if _countdown > 900.0:
				return   # (online: waiting for the host's countdown)
			var before := ceili(_countdown)
			_countdown -= delta
			var after := ceili(_countdown)
			if _countdown <= 0.0:
				_go()
			elif after != before:
				for d in _count_drones:
					if is_instance_valid(d):
						(d as RaceDrone).show_number(after)
				_play("countdown")
				_say(str(after))
		State.RACING, State.FINISHED:
			race_time += delta
			if state == State.RACING and race_time < START_LATE:
				for h in humans:
					if not h.get("start_done", false) and Input.is_action_just_pressed((h.car as RCCar).input_prefix + "accelerate"):
						h["start_done"] = true
						(h.car as RCCar).start_boost()
			if state == State.RACING and _snake_rose and lap == giant_snake_lap:
				_snake_hops(delta)
			if state == State.RACING:
				if not _is_race:
					_record_ghost()
				for h in humans:
					if h.done:
						continue
					_check_wrong_way(h, delta)
					_check_off_track(h, delta)
					(h.hud as RaceHUD).update_times(h.lap, race_time - float(h.lap_start), race_time)
				ghost.set_time(race_time - _lap_start)
				_check_stragglers(delta)
			if _is_race:
				_update_positions(delta)
			_sync_p1()


## The old single-player fields (other scripts and the tests read them).
## Seconds after you cross the line before the cars go and the track
## overview comes up (the replay records your finish meanwhile).
const END_VIEW_AFTER := 2.6
var _overview: RaceOverview


## The race is over for you: a dip to black, the cars go, and the camera
## circles over the empty track behind the results. (The AI racers still
## out there finish their race unseen and unheard, so the results fill in
## as before; anyone not in when the replay starts gets the time they were
## on course for.)
func _end_view() -> void:
	if not is_inside_tree() or _overview != null:
		return
	if _replay and _replay.playing:
		# (Watch replay pressed straight away: the cars mustn't go mid-replay.)
		if not _replay.done.is_connected(_end_view):
			_replay.done.connect(_end_view, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var fade := CanvasLayer.new()
	fade.layer = 0   # (over the track, under the results)
	add_child(fade)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.add_child(black)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.45)
	tw.tween_callback(func():
		_clear_field()
		_overview = RaceOverview.new()
		_overview.name = "Overview"
		get_parent().add_child(_overview)
		_overview.start(main_route, _finish_line(), track_id)
		if _replay and not OS.has_environment("NO_REPLAY"):
			_wait_for_field())
	tw.tween_property(black, "color:a", 0.0, 0.7)
	tw.tween_callback(fade.queue_free)


## The start/finish line, facing the way the cars drive.
func _finish_line() -> Transform3D:
	var p := _checkpoints[0].global_position if not _checkpoints.is_empty() else car.global_position
	var fwd := -car.global_basis.z
	if main_route:
		var d := _offset_of(p)
		var a := main_route.to_global(main_route.curve.sample_baked(d))
		var b := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 3.0, _route_len)))
		if b.distance_to(a) > 0.5:
			fwd = (b - a).normalized()
	fwd.y = 0.0
	return Transform3D(Basis.looking_at(fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD, Vector3.UP), p)


## Every car off the track: hidden and silent (no engines, no items, no
## sparks or tyre marks). Yours stops; the AI racers drive on unseen.
func _clear_field() -> void:
	for r in racers:
		var c := r.car as RCCar
		c.visible = false
		c.blocked_actions["use_item"] = true
		c.blocked_actions["dump_item"] = true
		if int(r.get("human", -1)) >= 0:
			c.controls_enabled = false
			c.freeze()
			c.set_physics_process(false)
		for ch in c.get_children():
			if ch is CarEffects:
				ch.set_process(false)
		RaceReplay.set_car_bus(c, RaceReplay.BUS_HIDDEN)   # (heard again in the replay)
		if not c.respawned.is_connected(_keep_hidden.bind(c)):
			c.respawned.connect(_keep_hidden.bind(c))   # (a reset shows the car again)
	if ghost:
		ghost.stop()
		ghost.visible = false
	# The results over a clean picture: no lap times, item slot, place,
	# boost meter or map behind them (Rauel, Oct 16).
	hud.set_results_mode()
	for n in get_parent().find_children("*", "CanvasLayer", false, false):
		if n != hud and (n.name == "HUD" or (n.get_script() and str((n.get_script() as Script).resource_path).ends_with("scripts/hud.gd"))):
			(n as CanvasLayer).visible = false


func _keep_hidden(c: RCCar) -> void:
	if is_instance_valid(c) and not (_replay and _replay.playing):
		c.visible = false


## The replay is starting (it freezes every car): anyone still racing gets
## the time they were on course for (their pace so far over what's left),
## marked "~" in the results. Their places stay where they were.
func _estimate_unfinished() -> void:
	var total := _route_len * _laps_needed()
	var changed := false
	for r in racers:
		if float(r.finish_time) < 0.0 and race_time > 1.0:
			var pace := maxf(float(r.progress) / race_time, 1.0)
			r.finish_time = race_time + maxf(total - float(r.progress), 0.0) / pace
			r["estimated"] = true
			changed = true
	if changed and _is_race and not _gp():
		hud.show_race_finish(_standings_lines(), place, false, "")


## The finishing order fills in as the others cross the line: wait for them
## (at most REPLAY_WAIT seconds), then RESULTS_HOLD more, then the replay.
const REPLAY_WAIT := 12.0

func _wait_for_field(waited := 0.0) -> void:
	if not is_inside_tree():
		return
	var all_in := racers.all(func(r): return float(r.finish_time) >= 0.0)
	if all_in or waited >= REPLAY_WAIT:
		get_tree().create_timer(RESULTS_HOLD if all_in else 2.0).timeout.connect(_start_replay)
		return
	get_tree().create_timer(1.0).timeout.connect(_wait_for_field.bind(waited + 1.0))


var _replay_seen := false

## (auto: the timed start after the results; skipped once it's been seen.)
func _start_replay(auto := true) -> void:
	if not is_inside_tree() or _replay == null or _replay.playing or state != State.FINISHED:
		return
	if auto and _replay_seen:
		return
	_replay_seen = true
	_estimate_unfinished()
	if not _replay.done.is_connected(_after_replay):
		_replay.done.connect(_after_replay)
	if _overview:
		_overview.hold(true)   # (its next shot would take the camera mid-replay)
	_replay.play(car, get_parent() as Node3D, _standings_lines())


func _after_replay() -> void:
	if _overview:
		_overview.hold(false)
	hud.refocus_results()


func _sync_p1() -> void:
	var h: Dictionary = humans[0]
	lap = h.lap
	place = h.place
	lap_times = h.lap_times
	_lap_start = h.lap_start


## The replay (RaceReplay): recorded from GO; plays this long after the
## finishing order goes up (single player).
const RESULTS_HOLD := 3.0
var _replay: RaceReplay


func _go() -> void:
	state = State.RACING
	if _replay == null:
		_replay = RaceReplay.new()
		_replay.name = "Replay"
		add_child(_replay)
	var rc: Array = []
	for r in racers:
		rc.append(r.car)
	_replay.start_recording(rc)
	for r in racers:
		(r.car as RCCar).controls_enabled = true
		if not (r.car as RCCar).respawning.is_connected(_missed_checkpoint):
			(r.car as RCCar).respawning.connect(_missed_checkpoint.bind(r))
	race_time = 0.0
	for h in humans:
		h.lap_start = 0.0
		h.lap = 1
		h.crossed = false
		(h.splits as PackedFloat32Array).clear()
	_sync_p1()
	_splits = humans[0].splits
	_recording.clear()
	if not _is_race:
		ghost.start(_best_ghost)
	for d in _count_drones:
		if is_instance_valid(d):
			(d as RaceDrone).go()
	_count_drones.clear()
	_play("go")
	_say("go")
	if _is_race:
		DriverVoice.say((humans.pick_random().car as RCCar).driver_id, "start")
	# The start boost: gas first pressed within START_EARLY of GO (and still
	# held), or within START_LATE after it. Bots get one now and then.
	for h in humans:
		var c := h.car as RCCar
		h["start_done"] = false
		if _charging(h):
			h["start_done"] = true
			c.charged_start()   # (Nov 17: pressed at "3" and held: the bigger launch)
		elif float(h.get("gas_t", INF)) <= START_EARLY and Input.is_action_pressed(c.input_prefix + "accelerate"):
			h["start_done"] = true
			c.start_boost()
		elif Input.is_action_pressed(c.input_prefix + "accelerate"):
			h["start_done"] = true   # (held down too early: no boost)
		h["gas_t"] = INF
	for r in racers:
		var bc := r.car as RCCar
		bc.launch_charge = 0.0
		bc.launch_rev = 0.0
		# (Nov 19, Rauel) A bot's start (_start_role): a charged launch, a
		# perfect start, or nothing.
		match str(r.get("start_role", "")):
			"charge":
				bc.charged_start()
			"perfect":
				bc.start_boost()


## (Nov 19, Rauel; design/launch-charge-nov19.md) The countdown: each racer
## gets the start's look (LaunchFx), and each bot (driven here) a start:
## EZPZ 20% / Tuff-E 40% / Freakin Hard 60% charge (and get the charged
## launch), 30% a perfect start, the rest nothing; story bosses (and St.
## Germain) always charge; Freakin Hard's rival most of the time; not the
## Finale's Ernesto.
const CHARGE_SHARE := [0.2, 0.4, 0.6]


func _start_role(r: Dictionary) -> void:
	var c := r.car as RCCar
	r["start_role"] = ""
	if c.has_meta("finale_boss"):
		return
	# (Nov 27, Rauel: "During Time-Trials the car does NOT do the animations
	# it does for the other racing modes when it charges to start.") The
	# start's look for every racer, Time Trial too; the bots' start roles
	# only in races.
	LaunchFx.attach(c, humans.any(func(h): return h.car == c))
	if not _is_race or int(r.get("human", -1)) >= 0 or c.net_puppet:
		return
	var role := ""
	var x := randf()
	if StoryRacing.boss_race and c == _nemesis:
		role = "charge"
	elif c == _rival:
		role = "charge" if x < 0.85 else ""
	elif x < float(CHARGE_SHARE[clampi(_diff, 0, 2)]):
		role = "charge"
	elif x < float(CHARGE_SHARE[clampi(_diff, 0, 2)]) + 0.3:
		role = "perfect"
	r["start_role"] = role
	r["charge_at"] = randf_range(2.3, 2.97)
	r["charge_max"] = randf_range(0.8, 1.0)


## A car about to be reset that is already past its next checkpoint (it
## slipped by the box: a hop, a wide line, a corner cut) goes back to that
## checkpoint, not the one before it. It still has to drive through it
## (it's put back inside the box, so it counts then). Not when the respawn
## point is already further on (portals and drop resets set their own).
func _missed_checkpoint(r: Dictionary) -> void:
	if main_route == null or state != State.RACING or r.finish_time >= 0.0:
		return
	var n: int = r.next
	if n < 0 or n >= _checkpoints.size():
		return
	var c := r.car as RCCar
	# (Nov 27, Rauel) While the HUD says you missed one, Select (or a tap)
	# puts you right back at the checkpoint you missed, however far on.
	var h := _human_of(c)
	if not h.is_empty() and bool(h.get("missed_shown", false)):
		c.set_respawn_point(_checkpoints[n].global_transform)
		return
	var cp_d := _offset_of(_checkpoints[n].global_position)
	var after_d := _offset_of(_checkpoints[(n + 1) % _checkpoints.size()].global_position)
	var seg := fposmod(after_d - cp_d, _route_len)
	var past := fposmod(_offset_of(c.global_position) - cp_d, _route_len)
	var spawn_back := fposmod(cp_d - _offset_of(c.respawn_point().origin), _route_len)
	if past > 3.0 and past < seg - 3.0 and spawn_back > 3.0 and spawn_back < _route_len * 0.5:
		c.set_respawn_point(_checkpoints[n].global_transform)


## Side roads (shortcuts, the high road, ramps over a set piece) that leave
## the main road and rejoin it further on skip any checkpoint in between: a
## car taking one would miss it, not count the lap, and drop down the order
## at the line. Each such checkpoint gets a twin box on the side road, the
## same fraction of the way along it, that counts as the same checkpoint.
func _twin_checkpoints() -> void:
	var roads := main_route.get_parent()
	if roads == null:
		return
	var made := 0
	for n in roads.get_children():
		var sr := n as Path3D
		if sr == null or sr == main_route or sr.curve == null:
			continue
		var c := sr.curve
		var len := c.get_baked_length()
		if len < 20.0:
			continue
		var a := sr.to_global(c.sample_baked(0.0))
		var b := sr.to_global(c.sample_baked(len))
		var da := _offset_of(a)
		var db := _offset_of(b)
		if a.distance_to(main_route.to_global(main_route.curve.sample_baked(da))) > 25.0 \
				or b.distance_to(main_route.to_global(main_route.curve.sample_baked(db))) > 25.0:
			continue   # (doesn't join the main road at both ends)
		var ra := fposmod(da - _start_offset, _route_len)
		var span := fposmod(fposmod(db - _start_offset, _route_len) - ra, _route_len)
		if span < 10.0 or span > _route_len * 0.5:
			continue
		for i in range(1, _checkpoints.size()):
			var k := fposmod(_cp_rel[i] - ra, _route_len)
			if k <= 3.0 or k >= span - 3.0:
				continue
			var cpp := _checkpoints[i].global_position
			var near := sr.to_global(c.sample_baked(c.get_closest_offset(sr.to_local(cpp))))
			if near.distance_to(cpp) < 6.0:
				continue   # (it passes through the box anyway)
			var d := clampf(k / span * len, 1.0, len - 1.0)
			var p := sr.to_global(c.sample_baked(d))
			var q := sr.to_global(c.sample_baked(minf(d + 1.0, len)))
			var w := float(sr.call("width_at", d)) if sr.has_method("width_at") else 12.0
			var twin := Area3D.new()
			twin.name = "Checkpoint%dTwin%d" % [i, made]
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(w + 3.0, 14.0, 4.0)
			cs.shape = box
			cs.position = Vector3(0, 5, 0)
			twin.add_child(cs)
			twin.collision_mask = _checkpoints[i].collision_mask
			checkpoints_root.add_child(twin)
			var fwd := (q - p)
			fwd.y = 0.0
			twin.global_transform = Transform3D(Basis.looking_at(fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD, Vector3.UP), p)
			twin.body_entered.connect(_on_checkpoint.bind(i))
			made += 1
	if made > 0:
		print("  %d checkpoint twin(s) on side roads" % made)


## A portal moved a car from `from` to `to` (Portal). Any checkpoints the
## jump goes over, in order from the car's next one, count as passed; its
## place along the road jumps with it.
func teleported(c: RCCar, from: Vector3, to: Vector3) -> void:
	var hc := _human_of(c)
	if not hc.is_empty():
		hc["prog_reset"] = true   # (for the off-track check: a jump, not a fall)
	if main_route == null or state != State.RACING:
		return
	var r := _racer_of(c)
	if r.is_empty() or r.finish_time >= 0.0:
		return
	var ra := fposmod(_offset_of(from) - _start_offset, _route_len)
	var rb := fposmod(_offset_of(to) - _start_offset, _route_len)
	# Into somewhere off the map (Dudleytown's cursed passage): remember where
	# it left the course; coming back out, the jump is from there.
	var from_on := from.distance_to(main_route.to_global(main_route.curve.sample_baked(_offset_of(from)))) < 40.0
	var to_on := to.distance_to(main_route.to_global(main_route.curve.sample_baked(_offset_of(to)))) < 30.0
	if from_on and not to_on:
		r["portal_from"] = ra
		return
	if not to_on:
		return
	if not from_on:
		ra = float(r.get("portal_from", -1.0))
		r.erase("portal_from")
		if ra < 0.0:
			return
	var span := fposmod(rb - ra, _route_len)
	if span > _route_len * 0.5:
		return   # (backwards, or the far side of the map: leave it)
	for _k in _checkpoints.size():
		var n: int = r.next
		if n <= 0 or n >= _cp_rel.size():
			break
		var k := fposmod(_cp_rel[n] - ra, _route_len)
		if k > span:
			break
		_on_checkpoint(c, n)
		if int(r.next) == n:
			break   # (it didn't take)
	r.rel = rb
	r["raw_last"] = rb
	r["jump_t"] = 0.0


## A car that drives past its next checkpoint without touching the box
## (shoved wide round a boulder, a hop over it) still gets it, as long as it
## really went by along the road (not through a shortcut far from it). Not
## the start line: laps stay counted by the line itself.
const BESIDE := 10.0

func _passed_beside(r: Dictionary, was: float, now: float) -> void:
	var n: int = r.next
	if n <= 0 or n >= _cp_rel.size() or r.finish_time >= 0.0 or now <= was or now - was > 30.0:
		return
	var at := _cp_rel[n]
	if not (was < at + 1.5 and now >= at + 1.5):
		return
	var c := r.car as RCCar
	var on := main_route.to_global(main_route.curve.sample_baked(fposmod(at + _start_offset, _route_len)))
	var half := float(main_route.call("width_at", fposmod(at + _start_offset, _route_len))) * 0.5 if main_route.has_method("width_at") else 8.0
	var flat := c.global_position - on
	# (A grind rail can cut well across the inside of a bend, off the road:
	# Flurry Ridge's terrain-park rail passes 20 m from the checkpoint.)
	var beside := BESIDE + (25.0 if c.is_grinding or float(c.get("_grind_cooldown_left")) > 0.0 else 0.0)
	if Vector2(flat.x, flat.z).length() < half + beside and absf(flat.y) < 30.0:
		_on_checkpoint(c, n)


func _racer_of(body: Node3D) -> Dictionary:
	for r in racers:
		if r.car == body:
			return r
	return {}


func _on_checkpoint(body: Node3D, index: int) -> void:
	if state == State.COUNTDOWN or state == State.INTRO:
		return
	if body is RCCar and (body as RCCar).net_puppet:
		return   # (online: that car's own computer counts its laps)
	var r := _racer_of(body)
	if r.is_empty() or index != r.next or r.finish_time >= 0.0:
		return
	(r.car as RCCar).set_respawn_point(_checkpoints[index].global_transform)
	var hi := int(r.get("human", -1))
	if _p2p() and index == _checkpoints.size() - 1:
		r.laps_done = 1
		r.finish_time = race_time
		_finish_order.append(r)
		if hi >= 0:
			_human_checkpoint(humans[hi], index)
		elif Finale.active and state == State.RACING:
			# (Nov 10) Ernesto got to the Estate first: the race is his.
			for h in humans:
				h.done = true
				(h.car as RCCar).controls_enabled = false
			_finish()
		return
	if index == 0:
		if not r.crossed:
			r.crossed = true   # crossing the line right after GO isn't a lap
		else:
			r.laps_done += 1
			if r.laps_done >= _laps_needed():
				r.finish_time = race_time
				_finish_order.append(r)
		r.next = 1 % _checkpoints.size()
	else:
		r.next = (index + 1) % _checkpoints.size()
	if hi >= 0:
		_human_checkpoint(humans[hi], index)


func _human_checkpoint(h: Dictionary, index: int) -> void:
	if state != State.RACING or h.done:
		return
	if _p2p() and index == _checkpoints.size() - 1:
		_complete_lap(h)
		return
	if index == 0:
		if not h.crossed:
			h.crossed = true
			return
		_complete_lap(h)
		return
	var t := race_time - float(h.lap_start)
	(h.splits as PackedFloat32Array).append(t)
	var slot := index - 1
	if slot < _best_splits.size():
		(h.hud as RaceHUD).show_split(t - _best_splits[slot])
	_play("checkpoint")


func _complete_lap(h: Dictionary) -> void:
	var t := race_time - float(h.lap_start)
	(h.lap_times as Array).append(t)
	var record := t < _best_lap
	if record:
		_best_lap = t
		if not _is_race:
			_best_splits = (h.splits as PackedFloat32Array).duplicate()
			_best_ghost = _recording.duplicate()
			Records.save_ghost(track_id, _best_ghost)
			Records.save_track(track_id, _best_lap, _best_total, _best_splits)
	(h.hud as RaceHUD).show_lap(h.lap, t, record)
	if int(h.lap) < _laps_needed():
		RaceDrone.show_laps(h.car as RCCar, int(h.lap), _laps_needed())   # (Nov 17: laps done)
	if int(h.lap) >= _laps_needed():
		_human_finished(h)
		return
	_play("lap")
	if ambience:
		ambience.cheer(false)
	h.lap = int(h.lap) + 1
	if h.i == 0 and h.lap == giant_snake_lap and not _snake_rose:
		_snake_rose = true
		_giant_snake_rise()
		_hop_wait = 5.0
	h.lap_start = race_time
	(h.splits as PackedFloat32Array).clear()
	if h.i == 0:
		_recording.clear()
		if not _is_race:
			ghost.start(_best_ghost)
	_sync_p1()


## A player crossed the finish line. Alone, that ends the race; split
## screen, it ends when everyone's in (or the stragglers run out of time).
func _human_finished(h: Dictionary) -> void:
	h.done = true
	(h.car as RCCar).controls_enabled = false
	(h.hud as RaceHUD).set_wrong_way(false)
	(h.hud as RaceHUD).set_off_track(-1.0)
	# A fanfare on the podium (or any time-trial finish), the falling jingle
	# further back.
	if _is_race:
		_update_positions(0.0)
		# (Nov 6) First: a win line; off the podium: a losing one (the same
		# split as the victory and defeat screens).
		if int(h.place) == 1:
			# (Nov 25, Rauel Q3) About a related driver in the field.
			var field: Array = racers.map(func(r): return r.get("car"))
			DriverVoice.say((h.car as RCCar).driver_id, "win", -1, field)
			# (Dec 8, Rauel Q9-Q13) Confetti around the winner at the line,
			# and in the replay.
			var wc := h.car as RCCar
			WinConfetti.burst(wc.get_parent(), wc.global_position)
			if _replay:
				_replay._rec(wc, "confetti", 0)
		elif int(h.place) > 3:
			DriverVoice.say((h.car as RCCar).driver_id, "lose")
	_play("finish_win" if not _is_race or int(h.place) <= 3 else "finish")
	# (Oct 23: Rauel's own fireworks recording too, one or the other; his is
	# louder, so it's played lower.)
	var rauel := randf() < 0.5 and ResourceLoader.exists("res://assets/sfx/fireworks_rauel.ogg")
	if rauel:
		_fireworks.stream = load("res://assets/sfx/fireworks_rauel.ogg")
	elif ResourceLoader.exists("res://assets/sfx/fireworks.wav"):
		_fireworks.stream = load("res://assets/sfx/fireworks.wav")
	_fireworks.volume_db = -15.0 if rauel else -6.0
	if _fireworks.stream:
		_fireworks.play(randf_range(0.0, 12.0) if rauel else 0.0)   # fireworks over the crowd for your finish
	if ambience:
		ambience.cheer(true)
	if _online():
		_update_positions(0.0)
		(h.hud as RaceHUD).show_player_done(int(h.place))
		net_check_over()
		# Watch the others race while you wait (Oct 18, Rauel).
		get_tree().create_timer(SPECTATE_AFTER).timeout.connect(_start_spectating.bind(h))
		return
	if not _multi():
		_finish()
		return
	_update_positions(0.0)
	(h.hud as RaceHUD).show_player_done(int(h.place))
	if humans.all(func(x): return x.done):
		_finish()


## Split screen: once every AI racer is in, the players still out there get
## STRAGGLER_WAIT seconds (only if someone has finished already).
func _check_stragglers(delta: float) -> void:
	if _online():
		_net_stragglers(delta)
		return
	if not _multi() or not humans.any(func(x): return x.done):
		return
	var bots_in := racers.all(func(r): return int(r.get("human", -1)) >= 0 or float(r.finish_time) >= 0.0)
	if not bots_in:
		return
	if _straggler_t < 0.0:
		_straggler_t = STRAGGLER_WAIT
		hud.show_countdown_text("%d SECONDS LEFT!" % int(STRAGGLER_WAIT))
	_straggler_t -= delta
	if _straggler_t <= 0.0:
		for h in humans:
			if not h.done:
				h.done = true
				(h.car as RCCar).controls_enabled = false
		_finish()


## Online (the host decides): once a player is over the line and every AI
## racer is in, the rest get STRAGGLER_WAIT seconds; everyone gets the
## message as it starts.
func _net_stragglers(delta: float) -> void:
	if not _N().is_host():
		return
	var people := racers.filter(func(r): return bool(r.get("net_human", false)))
	if not people.any(func(r): return float(r.finish_time) >= 0.0):
		return
	if not racers.all(func(r): return bool(r.get("net_human", false)) or float(r.finish_time) >= 0.0):
		return
	if _straggler_t < 0.0:
		_straggler_t = STRAGGLER_WAIT
		_N().send_event("stragglers", [])
		hud.show_countdown_text("%d SECONDS LEFT!" % int(STRAGGLER_WAIT))
	_straggler_t -= delta
	if _straggler_t <= 0.0:
		_N().send_event("race_over", [_N().race.final_times() if _N().race else []])
		net_race_over()


## Online: the host started the stragglers' clock.
func net_stragglers() -> void:
	hud.show_countdown_text("%d SECONDS LEFT!" % int(STRAGGLER_WAIT))


## Online: seconds after you finish before the cameras go to the others.
const SPECTATE_AFTER := 3.0
var _spectate: RaceSpectate


## Online, over the line: TV cameras on the ones still racing (RaceSpectate)
## until the race is over.
func _start_spectating(h: Dictionary) -> void:
	if not is_inside_tree() or state != State.RACING or not _online() or OS.has_environment("NO_SPECTATE"):
		return
	if _spectate == null:
		_spectate = RaceSpectate.new()
		_spectate.name = "Spectate"
		add_child(_spectate)
	_spectate.start(self, get_parent() as Node3D, (h.car as RCCar).input_prefix)
	if _spectate.active:
		(h.hud as RaceHUD).show_countdown_text("%s!" % RaceHUD.ordinal(int(h.place)).to_upper())


func _finish() -> void:
	state = State.FINISHED
	if _spectate:
		_spectate.stop()
	if not _multi() and not _online():
		# (Oct 16, Rauel) A moment on your finish, then the cars are gone:
		# the results over a slow circle above the empty track; the replay
		# after that, and back to the circle when it ends.
		if _replay:
			_replay.stop_recording_soon()
		get_tree().create_timer(END_VIEW_AFTER).timeout.connect(_end_view)
	for h in humans:
		(h.car as RCCar).controls_enabled = false
		(h.hud as RaceHUD).set_wrong_way(false)
	ghost.stop()
	if not _multi():
		hud.set_wrong_way(false)
	if _is_race:
		# (Nov 11) A story boss race or the Finale: the story goes on by itself,
		# so the results come without buttons (set before they show).
		if (StoryRacing.active and StoryRacing.boss_race) or Finale.active:
			hud.no_menus = true
		_update_positions(0.0)
		var best_place := racers.size()
		for h in humans:
			best_place = mini(best_place, int(h.place))
		var title := "" if not _multi() else "RACE OVER!"
		if _online() and not bool(humans[0].done):
			title = "RACE OVER!"
		hud.show_race_finish(_standings_lines(), place, true, title)
		if best_place == 1:
			_say("you_win")
		# The winner's victory pose: you, if you won, else whoever did.
		var winner: Dictionary = racers[0]
		var order := racers.duplicate()
		order.sort_custom(_ahead_of)
		winner = order[0]
		var wcar := winner.car as RCCar
		var caption := "%s WINS" % str(winner.name).to_upper()
		if _online():
			caption = "YOU WIN!" if winner.car == car else "%s WINS!" % str(winner.name).to_upper()
		elif winner.player:
			caption = "YOU WIN!" if not _multi() else "%s WINS!" % ("P%d" % (int(winner.human) + 1))
		hud.show_victory(wcar.driver_id, caption)
		if not _multi() and place > 3:
			hud.show_defeat(car.driver_id)
		elif not _multi() and place > 1:
			hud.show_podium(car.driver_id)
		if Finale.active:
			# (Nov 10) The Finale: first over the line wins; a moment on the
			# finish, then Ernesto's scenes (won: the True Credits after).
			hud.no_menus = true
			var won: bool = winner.player
			get_tree().create_timer(4.0).timeout.connect(func():
				Finale.after_race(won))
			return
		if _gp():
			_gp_record()
			if StoryRacing.boss_race:
				# (Nov 5, Rauel: a menu showed after beating the boss that shouldn't.
				# The story goes on by itself: no results buttons, no pause menu.)
				hud.no_menus = true
				return
		if _multi() or _online():
			return
	elif car.driver_id != "":
		hud.show_victory(car.driver_id, "FINISH!")
		return
	var total_record := race_time < _best_total
	if total_record:
		_best_total = race_time
		if not _is_race:
			_say("new_highscore")
	Records.save_track(track_id, _best_lap, _best_total, _best_splits)
	hud.show_finish(race_time, lap_times, _best_lap, _best_total, total_record)


# ------------------------------------------------------------ positions

func _update_positions(delta: float) -> void:
	for r in racers:
		var c: RCCar = r.car
		if not c.is_inside_tree() or c.net_puppet:
			continue   # (online: a remote car's progress comes from its computer)
		var rel := fposmod(_offset_of(c.global_position) - _start_offset, _route_len)
		if _p2p():
			rel = _offset_of(c.global_position) - _start_offset
		# The closest point on the main road can jump when a car is up on the
		# high road or flying; ignore sudden leaps that aren't the lap wrapping.
		var jump := rel - float(r.rel)
		var raw := rel
		if absf(jump) > 150.0 and absf(jump) < _route_len - 150.0:
			rel = float(r.rel) + c.velocity.length() * delta
			# ...unless the new reading holds steady for half a second: then
			# it's real (a shortcut, the end of a high road), so take it.
			var steady := absf(raw - float(r.get("raw_last", raw))) < maxf(c.velocity.length(), 10.0) * delta * 2.5 + 1.0
			r["jump_t"] = float(r.get("jump_t", 0.0)) + delta if steady else 0.0
			if float(r.jump_t) > 0.5 and not r.has("portal_from"):
				rel = raw
				r["jump_t"] = 0.0
		else:
			r["jump_t"] = 0.0
		r["raw_last"] = raw
		if state == State.RACING:
			_passed_beside(r, float(r.rel), rel)
		r.rel = rel
		var laps_counted: int = r.laps_done if r.crossed else -1
		var p := laps_counted * _route_len + rel
		if _p2p():
			p = rel
		if r.crossed and rel > _route_len - 60.0 and r.next == 1 % _checkpoints.size():
			p -= _route_len   # lap just counted at the line, but not quite over it yet
		r.progress = p

	var order := racers.duplicate()
	order.sort_custom(_ahead_of)
	for h in humans:
		var was := int(h.get("place", 0))
		h.place = order.find(h.racer) + 1
		(h.hud as RaceHUD).set_place(int(h.place), racers.size())
		# (Nov 6) Passing someone: the driver says so (now and then).
		if _is_race and state == State.RACING and was > 0 and int(h.place) < was and not h.get("done", false):
			# (Nov 25, Rauel Q2) About whoever dropped behind you (a related
			# one, if you passed several at once).
			var passed: Array = order.slice(int(h.place), was).map(func(r): return r.get("car"))
			DriverVoice.say((h.car as RCCar).driver_id, "overtake", -1, passed)
	place = humans[0].place

	# Ease off AI racers that run away from you (a little). Split screen:
	# from the player out in front.
	_pace_timer -= delta
	if _pace_timer <= 0.0:
		_pace_timer = 1.0
		var me := -INF
		for h in humans:
			me = maxf(me, float(h.racer.progress))
		for r in racers:
			if bool(r.get("net_human", false)):
				me = maxf(me, float(r.progress))   # (online: whoever's out in front)
		for r in racers:
			var ai := (r.car as Node).get_node_or_null("AIDriver")
			if ai:
				var gap := float(r.progress) - me
				if r.car == _rival:
					ai.pace = 1.0   # (its speed: _update_rival, every frame)
					continue
				if (r.car as Node).has_meta("fodder"):
					ai.pace = 1.0   # (Dec 7, Q18: no rubber band for fodder)
					continue
				ai.pace = 0.86 if gap > 300.0 else (0.93 if gap > 150.0 else 1.0)
				if _gp() and (r.car as Node).has_meta("gp_rival"):
					ai.pace = maxf(ai.pace, 0.96)   # Grand Prix rivals barely wait for you
				if r.car == _nemesis and is_instance_valid(_nemesis):
					# Your nemesis hunts you down and stays on you: quicker
					# when behind, never runs far away, a touch faster level.
					ai.pace = 1.0 if gap < 120.0 else 0.95
					var k := 1.07 if gap < -25.0 else (1.03 if gap < 60.0 else 1.0)
					_nemesis.max_speed = _nemesis_base.x * k
					_nemesis.boost_speed = _nemesis_base.y * k
				elif _diff >= RaceDifficulty.TUFF_E and _bot_base.has(r.car):
					# Tuff-E (and Freakin Hard's others): a pack around you.
					# Ease off when far ahead, catch up when behind.
					ai.pace = 1.0 if gap < 60.0 else (0.93 if gap < 150.0 else 0.88)
					var kt := 1.08 if gap < -80.0 else (1.04 if gap < -25.0 else 1.0)
					var bb: Vector2 = _bot_base[r.car]
					(r.car as RCCar).max_speed = bb.x * kt
					(r.car as RCCar).boost_speed = bb.y * kt
	if _rival and is_instance_valid(_rival) and state == State.RACING:
		_update_rival(delta)
	if StoryRacing.secret_race and StoryRacing.secret_impossible and state == State.RACING:
		_count_impossible(delta)

	if state == State.FINISHED:
		_finish_refresh -= delta
		if _finish_refresh <= 0.0:
			_finish_refresh = 0.5
			hud.show_race_finish(_standings_lines(), place, false, "RACE OVER!" if _multi() or (_online() and not bool(humans[0].done)) else "")


func _ahead_of(a: Dictionary, b: Dictionary) -> bool:
	var af: float = a.finish_time
	var bf: float = b.finish_time
	if af >= 0.0 and bf >= 0.0:
		return af < bf
	if af >= 0.0 or bf >= 0.0:
		return af >= 0.0
	return float(a.progress) > float(b.progress)


func _standings_lines() -> Array[String]:
	var order := racers.duplicate()
	order.sort_custom(_ahead_of)
	var lines: Array[String] = []
	for i in order.size():
		var r: Dictionary = order[i]
		var t := Records.format_time(r.finish_time) if r.finish_time >= 0.0 else "racing..."
		if bool(r.get("estimated", false)):
			t = "~" + t   # (still racing when you finished: the time they were on for)
		lines.append("%d.  %s   %s%s" % [i + 1, r.name, t, "   (RIVAL)" if r.car == _rival else ""])
	if _show_diff:
		lines.append("")
		lines.append("DIFFICULTY: %s" % RaceDifficulty.NAMES[_diff])
	return lines


func _offset_of(p: Vector3) -> float:
	return main_route.curve.get_closest_offset(main_route.to_local(p))


# ------------------------------------------------------------ helpers

func _record_ghost() -> void:
	_tick += 1
	if _tick % int(60.0 / GhostCar.RATE) != 0:
		return
	var p := car.global_position
	var q := car.global_basis.get_rotation_quaternion()
	_recording.append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w])


func _check_wrong_way(h: Dictionary, delta: float) -> void:
	if main_route == null or main_route.curve == null:
		return
	var c := h.car as RCCar
	var curve := main_route.curve
	var offset := curve.get_closest_offset(main_route.to_local(c.global_position))
	var point := main_route.to_global(curve.sample_baked(offset))
	if point.distance_to(c.global_position) > 30.0:
		h.wrong = 0.0
	else:
		var length := curve.get_baked_length()
		var a := main_route.to_global(curve.sample_baked(clampf(offset - 1.0, 0.0, length)))
		var b := main_route.to_global(curve.sample_baked(clampf(offset + 1.0, 0.0, length)))
		var along := c.velocity.dot((b - a).normalized())
		h.wrong = float(h.wrong) + delta if along < -6.0 else 0.0
	(h.hud as RaceHUD).set_wrong_way(float(h.wrong) > 1.0)


## Off the track (on the grass, on a roof, lost in the air) the rescue drone
## (scripts/rescue_drone.gd) fetches you back to your last checkpoint, so you
## never need a reset button (Oct 11, Rauel: off the track you "stop real
## quick and a checkerboard drone ... flies the car back to the map"). How
## long you get, as you are: on the ground; falling away below the road; in
## the air otherwise (a jump over a gap); and landed back on an earlier part
## of the main road (fallen off a spiral or a ramp onto the road below).
const OFF_TRACK_GROUND := 1.5   # (Nov 21, Rauel: was 0.5, "it CAN'T be this strict")
const OFF_TRACK_FALLING := 0.5   # (Nov 21: was 0.2)
const OFF_TRACK_AIR := 5.0   # (Nov 21: was 3.5)
const OFF_TRACK_FELL := 0.4
## (Nov 21) Falling this close above the kill height: fetched at once.
const KILL_WARN := 4.0
## How far past a road's edge counts as off it.
const OFF_TRACK_MARGIN := 8.0   # (Nov 21: was 4)
## This far below the nearest road and still going down: falling away.
const OFF_TRACK_BELOW := 3.0
## Landed this far back along the main road from the furthest you'd got
## since your last reset (and dropped at least FELL_DROP in that flight).
const OFF_TRACK_FELL_BACK := 45.0
const OFF_TRACK_FELL_DROP := 30.0
## How far under a jump's arc (a gap in the road) still counts as on it.
const OFF_TRACK_UNDER_GAP := 9.0
const RescueDrone := preload("res://scripts/rescue_drone.gd")
var _roads: Array[RoadPath] = []
var _road_dy := 0.0   # (from _far_from_roads: your height over the nearest road)
var _drops: Variant = null   # DropReset areas (a fountain, tar): falls there are theirs


func _check_off_track(h: Dictionary, delta: float) -> void:
	var c := h.car as RCCar
	if _roads.is_empty():
		var root := car.owner if car.owner else get_parent()
		var holder := root.get_node_or_null("Roads")
		if holder:
			for n in holder.find_children("*", "RoadPath", true, false):
				_roads.append(n as RoadPath)
		if _roads.is_empty():
			return
	if int(h.get("resp_ms", -1)) != c._last_respawn_ms:
		h["resp_ms"] = c._last_respawn_ms   # (put back: start counting afresh)
		h.off_time = 0.0
		h["prog_reset"] = true
	var on_floor := c.is_on_floor()
	if not on_floor:
		h["air_seen"] = true
	h.off_tick = int(h.off_tick) + 1
	if int(h.off_tick) % 6 == 0:
		h.off_far = _far_from_roads(c.global_position)
		h["off_dy"] = _road_dy
		if h.off_far and on_floor and _on_road_surface(c):
			h.off_far = false   # (on a road's own deck, wider than its path)
		_track_progress(h, c, on_floor)
	# Grinding, wall riding, a cannon or launcher flight, held by a hazard,
	# a hazard that deals with you itself (mud with something in it), or
	# the drone already on its way: not "off track".
	var excused := c.is_grinding or c.wall_ride_left > 0.0 or c.cannon_left > 0.0 \
			or c.held_left > 0.0 or c.offtrack_excused_until > Time.get_ticks_msec() \
			or c.in_beam() or RescueDrone.busy(c)
	if excused or not c.controls_enabled:
		h.off_time = 0.0
		h["fell_t"] = 0.0
		(h.hud as RaceHUD).set_off_track(-1.0)
		return
	var limit := 0.0   # (0: on the track)
	# (Nov 21) Falling and close to the kill height (only a few metres under
	# the road on some tracks): the drone now, before the car drops past it.
	# (Nov 21, Rauel: on Backyard Canyon the road dips to 2.4 m over the kill
	# height and this grabbed cars on the road, looping the drone) Only off
	# the road.
	if h.off_far and not on_floor and c.velocity.y < 0.0 and c.global_position.y < c.kill_height + KILL_WARN:
		if _drops == null:
			_drops = RescueDrone.drop_resets(get_parent())
		if not RescueDrone.over_drop(_drops, c.global_position):
			h.off_time = 1.0
			limit = OFF_TRACK_FALLING
	if limit == 0.0 and h.off_far:
		if on_floor:
			limit = OFF_TRACK_GROUND
		elif float(h.get("off_dy", 0.0)) < -OFF_TRACK_BELOW and c.velocity.y < 0.0:
			if _drops == null:
				_drops = RescueDrone.drop_resets(get_parent())
			limit = OFF_TRACK_AIR if RescueDrone.over_drop(_drops, c.global_position) else OFF_TRACK_FALLING
		else:
			limit = OFF_TRACK_AIR
	var t := float(h.off_time)
	t = t + delta / limit if limit > 0.0 else maxf(t - delta, 0.0)

	var fell := float(h.get("fell_t", 0.0)) + delta if bool(h.get("fell_back", false)) and on_floor else 0.0
	h["fell_t"] = fell
	if t >= 1.0 or fell >= OFF_TRACK_FELL:
		if OS.has_environment("OOB_TRACE"):
			print("OOB %s at %s: %s (floor %s, %.1f m over the road, along the main road %.0f, best %.0f)" % [c.name, c.global_position.round(),
				"fell back" if fell >= OFF_TRACK_FELL else "off the track", on_floor, float(h.get("off_dy", 0.0)), float(h.get("prog_take", -1.0)), float(h.get("prog_best", -1.0))])
		t = 0.0
		h["fell_t"] = 0.0
		h["fell_back"] = false
		if RescueDrone.rescue(c) == null and not RescueDrone.busy(c):
			c.respawn()   # (it can't be fetched: the old way)
	h.off_time = t
	# A countdown only for a long time in the air off the track.
	(h.hud as RaceHUD).set_off_track((1.0 - t) * OFF_TRACK_AIR if limit == OFF_TRACK_AIR and t > 0.3 else -1.0)


## The rescue drone is about to fetch `c` (RescueDrone): if it slipped past
## its next checkpoint before going off, it's taken there (_missed_checkpoint
## decides now, while the car is still where it went off).
func before_rescue(c: RCCar) -> void:
	var r := _racer_of(c)
	if not r.is_empty():
		_missed_checkpoint(r)
		if _loop_guard(r):
			return
		_rescue_nearer(r)
		_rescue_section(r)


## (Oct 23, Rauel: "Sometimes the retrieval drone brings the player way too
## far back.") Checkpoints can be 400-550 m apart, and the drone took you all
## the way back to the last one. Now it puts you on the main road a little
## behind the furthest you got along it (RESCUE_BACK), when the road there
## is solid ground all the way to past that point; otherwise (a jump's gap,
## a broken bridge) the checkpoint, as before. Never past the next
## checkpoint: you still drive through it.
const RESCUE_BACK := 35.0
## (Nov 26) The spots tried, metres behind the furthest you got: the usual
## one, then nearer, then further (never more than 150 m back, Q40).
const RESCUE_TRY := [35.0, 25.0, 15.0, 8.0, 50.0, 70.0, 95.0, 120.0, 150.0]


## Solid road along the main route from `from_d` to `to_d` metres (every 5 m,
## the ground right under it, not steep).
func _solid_from(c: RCCar, from_d: float, to_d: float) -> bool:
	var space := c.get_world_3d().direct_space_state
	var span := _along_gap(fposmod(to_d, _route_len), from_d)
	var k := 0.0
	while k <= span:
		var p := main_route.to_global(main_route.curve.sample_baked(fposmod(from_d + k, _route_len)))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, 1, [c.get_rid()]))
		if hit.is_empty() or absf((hit.position as Vector3).y - p.y) > 1.5 or (hit.normal as Vector3).y < 0.7:
			return false
		k += 5.0
	return true

func _rescue_nearer(r: Dictionary) -> void:
	if main_route == null or state != State.RACING or r.finish_time >= 0.0:
		return
	var c := r.car as RCCar
	var h := {}
	for hh in humans:
		if hh.car == c:
			h = hh
	if h.is_empty() or bool(h.get("prog_reset", true)) or not h.has("prog_best"):
		return
	var n: int = r.next
	if n < 0 or n >= _checkpoints.size():
		return
	var best := float(h.prog_best)
	# (Nov 26, Rauel: Falcon Field put him back near the start after a fall
	# just past its drone lift, where the road 35 m back is thin air.) When
	# RESCUE_BACK lands somewhere unsafe, try nearer spots, then further
	# ones, up to RESCUE_MAX back, before falling back on the checkpoint.
	var spot_d := -1.0
	for back in RESCUE_TRY:
		var d := fposmod(best - float(back), _route_len)
		var from_cp := _along_gap(d, _offset_of(c.respawn_point().origin))
		var to_next := _along_gap(_offset_of(_checkpoints[n].global_position), d)
		if from_cp < 20.0 or to_next < 6.0:
			if back == RESCUE_TRY[0]:
				return   # (the checkpoint's close enough, or it's the next one's turn)
			continue
		if _solid_from(c, d, best + 15.0):
			spot_d = d
			break
	if spot_d < 0.0:
		return
	var a := main_route.to_global(main_route.curve.sample_baked(spot_d))
	var b := main_route.to_global(main_route.curve.sample_baked(fposmod(spot_d + 3.0, _route_len)))
	var fwd := b - a
	fwd.y = 0.0
	if fwd.length() < 0.5:
		return
	c.set_respawn_point(Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), a + Vector3.UP * 0.6))


## (Nov 21, Rauel) A safety net: fetched LOOP_COUNT times within LOOP_TIME
## seconds, the car is put back at the checkpoint before its last one.
const LOOP_COUNT := 3
const LOOP_TIME := 20.0


func _loop_guard(r: Dictionary) -> bool:
	var c := r.car as RCCar
	var now := Time.get_ticks_msec() / 1000.0
	var times: Array = c.get_meta("rescue_times", [])
	times = times.filter(func(t): return now - float(t) < LOOP_TIME)
	times.append(now)
	c.set_meta("rescue_times", times)
	if times.size() < LOOP_COUNT or _checkpoints.is_empty():
		return false
	c.set_meta("rescue_times", [])
	var n: int = r.next
	var prev := posmod(n - 2, _checkpoints.size())
	c.set_respawn_point(_checkpoints[prev].global_transform)
	return true


## (Nov 21, Rauel) Track sections with their own put-back spot: a car that
## goes off from `from` to `to` metres along the main road is put back at
## `at` metres, facing along it (Falcon Field: falls off the climb or the
## final jump go back to the bottom of the climb, a run-up to the ramp).
## Each Vector3 is (from, to, at).
@export var rescue_sections := PackedVector3Array()


func _rescue_section(r: Dictionary) -> void:
	if rescue_sections.is_empty() or main_route == null:
		return
	var c := r.car as RCCar
	var along := -1.0
	for hh in humans:
		if hh.car == c and hh.has("prog_best") and not bool(hh.get("prog_reset", true)):
			along = float(hh.prog_best)
	if along < 0.0:
		along = main_route.curve.get_closest_offset(main_route.to_local(c.global_position))
	for sec in rescue_sections:
		if along >= sec.x and along <= sec.y:
			var a := main_route.to_global(main_route.curve.sample_baked(sec.z))
			var b := main_route.to_global(main_route.curve.sample_baked(sec.z + 3.0))
			var fwd := b - a
			fwd.y = 0.0
			if fwd.length() > 0.5:
				c.set_respawn_point(Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), a + Vector3.UP * 0.6))
			return


## How far along the main road you are (every few ticks, from _check_off_track):
## the furthest you've got on it since your last reset, and whether you've
## just landed well back from there (fell onto an earlier part of the track:
## the bottom of a spiral, a lower deck). Only counted on the main road's
## own surface, at its level (not up on a bridge or a high road over it).
func _track_progress(h: Dictionary, c: RCCar, on_floor: bool) -> void:
	if main_route == null or main_route.curve == null:
		return
	var curve := main_route.curve
	var p := c.global_position
	var off := curve.get_closest_offset(main_route.to_local(p))
	var q := main_route.to_global(curve.sample_baked(off))
	var half := float(main_route.call("width_at", off)) * 0.5 if main_route.has_method("width_at") else 6.0
	var on_main := on_floor and absf(p.y - q.y) < 2.5 and Vector2(p.x - q.x, p.z - q.z).length() < half + 1.5
	if bool(h.get("prog_reset", true)):
		if not on_main:
			return
		h["prog_reset"] = false
		h["prog_best"] = off
		h["prog_take"] = off
		h["fell_back"] = false
		h["air_seen"] = false
		return
	if not on_main:
		return
	_missed_warning(h, c, off)
	var behind := _along_gap(float(h.prog_best), off)
	if behind < 0.0:
		h.prog_best = off
		behind = 0.0
	if bool(h.get("air_seen", false)):
		# Just landed: how far back from where you took off?
		if _along_gap(float(h.prog_take), off) > OFF_TRACK_FELL_DROP and behind > OFF_TRACK_FELL_BACK:
			h["fell_back"] = true
	if behind < OFF_TRACK_FELL_BACK:
		h["fell_back"] = false
	h["air_seen"] = false
	h.prog_take = off


## (Nov 27, Rauel: "I missed a checkpoint but wasn't told.") On the main
## road well past the next checkpoint without having taken it: the HUD says
## so until it's taken (the lap won't count without it).
const MISSED_PAST := 60.0

func _missed_warning(h: Dictionary, c: RCCar, off: float) -> void:
	var r := _racer_of(c)
	var hud := h.hud as RaceHUD
	if r.is_empty() or hud == null:
		return
	var n: int = r.next
	var missed := false
	if state == State.RACING and r.finish_time < 0.0 and n > 0 and n < _cp_rel.size() and bool(r.get("crossed", true)):
		var rel := fposmod(off - _start_offset, _route_len)
		var past := rel - _cp_rel[n]
		missed = past > MISSED_PAST and past < _route_len * 0.5
	if missed != bool(h.get("missed_shown", false)):
		h["missed_shown"] = missed
		if missed and OS.has_environment("OOB_TRACE"):
			print("MISSED_CHECKPOINT %s next %d at %.0f m along" % [c.name, n, fposmod(off - _start_offset, _route_len)])
		hud.set_missed_checkpoint(missed)


## How far `b` is behind `a` along the main road (negative: ahead), across
## the start line on a lap track.
func _along_gap(a: float, b: float) -> float:
	var d := a - b
	if not _p2p():
		d = wrapf(d, -_route_len * 0.5, _route_len * 0.5)
	return d


func _far_from_roads(p: Vector3) -> bool:
	var best := INF
	_road_dy = 0.0
	for r in _roads:
		if not r.is_visible_in_tree():
			continue
		var c := r.curve
		if c == null or c.point_count < 2:
			continue
		var off := c.get_closest_offset(r.to_local(p))
		var q := r.to_global(c.sample_baked(off))
		var out := Vector2(p.x - q.x, p.z - q.z).length() - r.width_at(off) * 0.5
		if out < best:
			best = out
			_road_dy = p.y - q.y
		# (Underneath a road doesn't count as on it: a car that's dropped
		# under a deck or a bridge is off the track.)
		# Under a jump's arc there's no deck, just the ground the jump crosses
		# (Captain Kidd's breach: 4+ m under the arc's line when you drive it
		# rather than fly it), so there you're on the track much further down.
		var under := OFF_TRACK_UNDER_GAP if r.is_gap_at(off) else 4.0
		if q.distance_to(p) < r.width_at(off) * 0.5 + OFF_TRACK_MARGIN + (under - 4.0) and p.y > q.y - under:
			_road_dy = p.y - q.y
			return false
	return true


## Driving on a road's own surface (anything under Roads).
func _on_road_surface(c: RCCar) -> bool:
	var q := PhysicsRayQueryParameters3D.create(c.global_position + c.global_basis.y * 0.5, c.global_position - c.global_basis.y * 1.5)
	q.exclude = [c.get_rid()]
	var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var n := hit.collider as Node
	while n:
		if String(n.name) == "Roads":
			return true
		n = n.get_parent()
	return false


var _fireworks: AudioStreamPlayer
var _voice: AudioStreamPlayer


## The announcer: assets/sfx/voice/<male|female>/<line>.wav ("3", "2",
## "1", "go", "you_win", "new_highscore").
func _say(line: String) -> void:
	var settings := get_node_or_null("/root/Settings")
	var who: String = str(settings.get("announcer")) if settings else "male"
	if _voice == null or who == "off":
		return
	var path := "res://assets/sfx/voice/%s/%s.wav" % [who, line]
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()


func _play(sound: String) -> void:
	if _sounds.has(sound):
		_sfx.stream = _sounds[sound]
		_sfx.play()


## Grand Prix: score this race (everyone not finished yet is placed by how
## far they got) and show the standings with "next race".
func _gp_record() -> void:
	var order := racers.duplicate()
	order.sort_custom(_ahead_of)
	if StoryRacing.boss_race:
		# (Story Mode's boss race: first over the line wins; the story goes on
		# after a moment on the finish.)
		var won: bool = order[0].player
		get_tree().create_timer(4.0).timeout.connect(func():
			get_tree().paused = false
			StoryRacing.after_boss(won))
		return
	var rows: Array = []
	for r in order:
		var c := r.car as RCCar
		rows.append({"id": GrandPrix.human_id(int(r.human)) if r.player else c.driver_id, "name": str(r.name)})
	GrandPrix.record_race(rows)
	StoryRacing.save_mid_cup()   # (Nov 26) Racing Story: saved after every race
	hud.show_gp_results(GrandPrix.current_cup(), GrandPrix.race, GrandPrix.last_results, GrandPrix.standings(), GrandPrix.is_last_race(), GrandPrix.nemesis)
	if not hud.gp_next_pressed.is_connected(_gp_next):
		hud.gp_next_pressed.connect(_gp_next)


func _gp_next() -> void:
	get_tree().paused = false
	if GrandPrix.advance():
		# (Nov 24) The Racing story's pre-cup vignette after race 4, then race 5.
		if StoryRacing.play_late():
			return
		var t := TrackCatalog.find(GrandPrix.track_id())
		get_tree().change_scene_to_file(TrackCatalog.scene_path(t))
	else:
		get_tree().change_scene_to_file("res://scenes/grand_prix_results.tscn")


func restart() -> void:
	get_tree().paused = false
	if _online():
		if _N().is_host():
			_N().start_race()   # (everyone races this track again)
		return
	skip_intro_once = true
	get_tree().reload_current_scene()


## Back to the track select (it remembers which track you were on); from a
## Grand Prix, back to the cup select (the cup is abandoned).
func go_to_menu() -> void:
	get_tree().paused = false
	if _online():
		# The host takes everyone back to the lobby; a player leaves the game.
		if _N().is_host() and state == State.FINISHED:
			_N().back_to_lobby()
		else:
			_N().leave()
		return
	if _gp() and StoryRacing.active:
		StoryRacing.quit()   # (back to the Racing menu; the run carries on from this cup)
		return
	if _gp():
		GrandPrix.active = false
		get_tree().change_scene_to_file("res://scenes/grand_prix_select.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")


## The Players autoload (looked up rather than named, so the track builders,
## which run before autoloads exist, can still load this script).
func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")


## The Net autoload (online play), looked up for the same reason.
func _N() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Net")


# --- (Nov 18, Rauel's Phase 4) Freakin Hard's rival -------------------------
## Races like Ernesto in the Finale (scripts/story/ernesto_pace.gd): a few car
## lengths ahead of you or right behind you; fall back and it eases off a
## little, get close or past it and it puts its foot down. Over the last
## stretch its catch-up is capped, so the race is yours to win.
const RIVAL_AHEAD := 8.0
const RIVAL_EASE_AFTER := 30.0
const RIVAL_CATCH_RATE := 0.6
const RIVAL_CATCH_MAX := 26.0
const RIVAL_CATCH_MAX_END := 8.0
const RIVAL_END_FROM := 0.85
const RIVAL_EASE_RATE := 0.2
const RIVAL_EASE_MAX := 10.0


## Grand Prix / Story: the nemesis (a boss race's boss is its nemesis).
## Arcade: a random AI racer. Marked: a red tag over the car, a red ring
## on the minimap.
func _pick_rival() -> void:
	if _nemesis and is_instance_valid(_nemesis):
		_rival = _nemesis
	else:
		var bots: Array = []
		for r in racers:
			if int(r.get("human", -1)) < 0 and _bot_base.has(r.car) and not (r.car as Node).has_meta("fodder"):
				bots.append(r.car)   # (Dec 7, Q12: never a fodder car)
		if bots.is_empty():
			return
		_rival = bots[_bot_rng.randi() % bots.size()]
	if not _bot_base.has(_rival):
		_bot_base[_rival] = Vector2(_rival.max_speed, _rival.boost_speed)
	_rival.set_meta("race_rival", true)
	var ai := _rival.get_node_or_null("AIDriver")
	if ai:
		ai.rival = true
	var l := Label3D.new()
	l.name = "RivalTag"
	l.text = "RIVAL"
	l.font = PRUI.font("heavy")
	l.font_size = 64
	l.pixel_size = 0.012
	l.outline_size = 14
	l.modulate = RaceDifficulty.COLORS[RaceDifficulty.FREAKIN]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 1.9, 0)
	_rival.add_child(l)


## (Nov 27, Rauel) St. Germain while he can't be beaten (StoryRacing:
## BattlesVille's, Basher Park's and Wheel-Ball's stories not all done): he
## pulls away fast, and if you ever catch him he vanishes in a gold flash and
## appears in front of you. Never across the start line (his laps count there).
const COUNT_IMPOSSIBLE_K := 1.35
const COUNT_CATCH := 15.0      # within this far behind him: he jumps
const COUNT_JUMP := 40.0       # to this far ahead of you
var _count_cd := 0.0

func _count_impossible(delta: float) -> void:
	_count_cd -= delta
	var rr: Dictionary = {}
	for r in racers:
		if str((r.car as RCCar).driver_id) == StoryRacing.SECRET_BOSS and (r.car as RCCar).bot:
			rr = r
			break
	if rr.is_empty() or float(rr.finish_time) >= 0.0:
		return
	var c := rr.car as RCCar
	if _bot_base.has(c):
		var b: Vector2 = _bot_base[c]
		c.max_speed = b.x * COUNT_IMPOSSIBLE_K
		c.boost_speed = b.y * COUNT_IMPOSSIBLE_K
	var lead: Dictionary = {}
	for h in humans:
		if not bool(h.get("done", false)) and (lead.is_empty() or float(h.racer.progress) > float(lead.progress)):
			lead = h.racer
	if lead.is_empty() or _count_cd > 0.0:
		return
	if float(lead.progress) < float(rr.progress) - COUNT_CATCH:
		return
	# (Where you are right now, not last frame's reading.)
	var from_rel := fposmod(_offset_of((lead.car as Node3D).global_position) - _start_offset, _route_len)
	if _p2p():
		from_rel = _offset_of((lead.car as Node3D).global_position) - _start_offset
	if from_rel < float(rr.rel) - COUNT_CATCH:
		return
	var to_rel := maxf(from_rel, float(rr.rel)) + COUNT_JUMP
	if to_rel >= _route_len - 5.0:
		_count_cd = 0.5   # (not across the line: try again in a moment)
		return
	var L := main_route.curve.get_baked_length()
	var d := fposmod(to_rel + _start_offset, L) if not _p2p() else to_rel + _start_offset
	var p := main_route.to_global(main_route.curve.sample_baked(d))
	var q := main_route.to_global(main_route.curve.sample_baked(fposmod(d + 2.0, L)))
	_gold_flash(c.global_position)
	var old_rel := float(rr.rel)
	c.global_transform = Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 0.6)
	c.velocity = (q - p).normalized() * maxf(c.speed, c.max_speed * 0.8)
	c.reset_physics_interpolation()
	# The checkpoints he jumped past count (none is the start line).
	var guard := 0
	while guard < _checkpoints.size():
		guard += 1
		var n: int = rr.next
		if n <= 0 or n >= _cp_rel.size() or _cp_rel[n] > to_rel or _cp_rel[n] < old_rel - 1.0:
			break
		_on_checkpoint(c, n)
	rr.rel = to_rel
	_gold_flash(c.global_position)
	_count_cd = 2.0


## A burst of gold sparkles and light (St. Germain's teleport).
func _gold_flash(at: Vector3) -> void:
	var root := get_parent()
	var s := CPUParticles3D.new()
	s.one_shot = true
	s.explosiveness = 0.9
	s.amount = 60
	s.lifetime = 0.9
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 1.0
	s.direction = Vector3.UP
	s.spread = 180.0
	s.initial_velocity_min = 2.0
	s.initial_velocity_max = 6.0
	s.gravity = Vector3(0, -3.0, 0)
	s.scale_amount_min = 0.6
	s.scale_amount_max = 1.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	qm.material = m
	s.mesh = qm
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	g.set_color(1, Color(1.0, 0.65, 0.1, 0.0))
	s.color_ramp = g
	root.add_child(s)
	s.global_position = at + Vector3.UP * 0.6
	s.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.4)
	l.light_energy = 6.0
	l.omni_range = 6.0
	root.add_child(l)
	l.global_position = at + Vector3.UP
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	get_tree().create_timer(1.5).timeout.connect(s.queue_free)


func _update_rival(delta: float) -> void:
	var rr: Dictionary = {}
	for r in racers:
		if r.car == _rival:
			rr = r
			break
	if rr.is_empty() or float(rr.finish_time) >= 0.0:
		return
	var me := -INF
	for h in humans:
		if not bool(h.get("done", false)):
			me = maxf(me, float(h.racer.progress))
	if me == -INF:
		return
	var gap := float(rr.progress) - me
	var end_at := (RIVAL_END_FROM if _p2p() else float(laps - 1) + RIVAL_END_FROM) * _route_len
	var want := 0.0
	if gap < RIVAL_AHEAD:
		want = minf((RIVAL_AHEAD - gap) * RIVAL_CATCH_RATE, RIVAL_CATCH_MAX_END if me >= end_at else RIVAL_CATCH_MAX)
	elif gap > RIVAL_EASE_AFTER:
		want = -minf((gap - RIVAL_EASE_AFTER) * RIVAL_EASE_RATE, RIVAL_EASE_MAX)
	_rival_extra = lerpf(_rival_extra, want, 1.0 - exp(-1.5 * delta))
	var b: Vector2 = _bot_base[_rival]
	_rival.max_speed = b.x + _rival_extra
	_rival.boost_speed = b.y + _rival_extra
