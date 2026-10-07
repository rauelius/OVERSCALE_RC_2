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

enum State { COUNTDOWN, RACING, FINISHED }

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
var _next := 0
var _crossed_start := false
var _lap_start := 0.0
var _splits := PackedFloat32Array()
var _best_lap := INF
var _best_total := INF
var _best_splits := PackedFloat32Array()
var _best_ghost := PackedFloat32Array()
var _recording := PackedFloat32Array()
var _tick := 0
var _countdown := 0.0
var _wrong_way := 0.0
var _sfx: AudioStreamPlayer
var _sounds := {}
var _is_race := false
var _route_len := 1.0
var _start_offset := 0.0
var _finish_order: Array[Dictionary] = []
var _pace_timer := 0.0
var _finish_refresh := 0.0


func _ready() -> void:
	add_to_group("race_manager")
	print("Pocket Racing: %s, %s" % [track_name, RaceSetup.mode])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music_track)   # each track has its own song
	_is_race = RaceSetup.mode == "race" or _gp()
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

	_place_snake_holes()
	if auto_pads:
		_place_straight_pads.call_deferred()
	racers.append(_new_racer(car, "You", true))
	if _is_race:
		_build_grid()
		_place_item_boxes()
		car.item_changed.connect(hud.set_item)
	hud.set_item("")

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
	for n in ["countdown", "go", "checkpoint", "lap", "finish"]:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_sounds[n] = load(path)
	# The announcer (Kenney voiceover pack): its own player so it doesn't cut
	# the beeps off. Settings can turn it off (audio/announcer).
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX"
	_voice.volume_db = -3.0
	add_child(_voice)

	hud.retry_pressed.connect(restart)
	hud.reset_pressed.connect(func(): if state == State.RACING: car.respawn())
	car.respawned.connect(func(): _off_time = 0.0)
	hud.menu_pressed.connect(go_to_menu)
	hud.set_track(track_name, laps, _best_lap)
	hud.set_place_visible(_is_race)
	hud.watch_player.call_deferred(car)   # the car picks its driver in its _ready
	if _gp():
		hud.show_gp_intro(str(GrandPrix.current_cup().name), GrandPrix.race, GrandPrix.display_name(GrandPrix.nemesis))
	_start_countdown()


## A Grand Prix race (12 racers, points, next track after).
func _gp() -> bool:
	return RaceSetup.mode == "grand_prix" and GrandPrix.active


func _p2p() -> bool:
	return laps == 0


func _laps_needed() -> int:
	return maxi(laps, 1)


func _new_racer(c: RCCar, racer_name: String, is_player: bool) -> Dictionary:
	return {"car": c, "name": racer_name, "player": is_player, "next": 0, "crossed": false,
		"laps_done": 0, "progress": 0.0, "rel": 0.0, "finish_time": -1.0, "lap_start": 0.0}


# ------------------------------------------------------------ grid and bots

func _build_grid() -> void:
	# Two columns behind the start line. You start near the back.
	var count := mini(RaceSetup.opponents, BOTS.size()) + 1
	if _gp():
		count = mini(GrandPrix.field.size(), BOTS.size()) + 1
	var start := car.global_transform
	var player_slot := clampi(count - 2, 0, count - 1)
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
		var row := k / cols
		var col := float(k % cols) - (cols - 1) * 0.5
		var xf := start
		xf.origin = start.origin + start.basis.x * col * col_gap + start.basis.z * (row * row_gap + (k % cols) * row_gap * 0.33 * float(cols == 3))
		slot_xf.append(xf)
	car.warp_to(slot_xf[player_slot])
	car.freeze()

	var kicks := _kicker_spots()
	var scene: PackedScene = load("res://scenes/car.tscn")
	var drivers := _bot_drivers(count - 1)
	if _gp():
		drivers = []
		for e in GrandPrix.field:
			var d := Roster.driver(str(e.id)).duplicate()
			d["gp"] = e
			drivers.append(d)
	# Racers sharing a car get its other factory colours (player's car first).
	var car_uses := {}
	if Garage.selected >= 0:
		car_uses[Garage.selected] = 1
	var b := 0
	for k in count:
		if k == player_slot:
			continue
		var info: Dictionary = BOTS[b]
		var who: Dictionary = drivers[b] if b < drivers.size() else {}
		b += 1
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
				var gk := GrandPrix.pace() * (1.0 if bool(gp.rival) else GrandPrix.FILLER_PACE)
				bot.max_speed *= gk
				bot.boost_speed *= gk
			if not gp.is_empty() and bool(gp.rival):
				bot.set_meta("gp_rival", true)
			if not gp.is_empty() and bool(gp.nemesis):
				_nemesis = bot
				_nemesis_base = Vector2(bot.max_speed, bot.boost_speed)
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
		if who.has("gp"):
			ai.skill = 1.0 if bool(who.gp.rival) else GrandPrix.FILLER_SKILL
		ai.lane = info.lane
		ai.main_route = main_route
		ai.high_route = high_route
		ai.high_kick_d = kicks.high_d
		ai.high_kick_lateral = kicks.high_lat
		ai.rail_kick_d = kicks.rail_d
		ai.rail_kick_lateral = kicks.rail_lat
		bot.add_child(ai)
		get_parent().add_child.call_deferred(bot)
		racers.append(_new_racer(bot, shown, false))
	var all_cars := racers.map(func(r): return r.car)
	for r in racers:
		var ai := (r.car as Node).get_node_or_null("AIDriver")
		if ai:
			ai.others = all_cars
	_quiet_bots.call_deferred()


var _bot_rng := RandomNumberGenerator.new()
var _nemesis: RCCar
var _nemesis_base := Vector2.ZERO


## The AI field: the other drivers (not you), shuffled. BOT_SEED (env)
## makes a test race repeatable.
func _bot_drivers(n: int) -> Array:
	if OS.has_environment("BOT_SEED"):
		_bot_rng.seed = int(OS.get_environment("BOT_SEED"))
	else:
		_bot_rng.randomize()
	var mine: String = str(Roster.DRIVERS[Roster.selected].id) if Roster.selected >= 0 else ""
	var pool: Array = []
	for d in Roster.DRIVERS:
		if d.id != mine:
			pool.append(d)
	for i in range(pool.size() - 1, 0, -1):
		var j := _bot_rng.randi() % (i + 1)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return pool.slice(0, n)


## Bots' engines a bit quieter than yours, so you can still hear your own car.
func _quiet_bots() -> void:
	await get_tree().process_frame
	for r in racers:
		if r.player:
			continue
		for p in (r.car as Node).find_children("*", "AudioStreamPlayer3D", true, false):
			(p as AudioStreamPlayer3D).max_db = -4.0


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


## Place (1 = leading) of any car in the race.
func place_of(c: RCCar) -> int:
	var order := racers.duplicate()
	order.sort_custom(_ahead_of)
	for i in order.size():
		if order[i].car == c:
			return i + 1
	return racers.size()


# ------------------------------------------------------------ race flow

func _start_countdown() -> void:
	state = State.COUNTDOWN
	_countdown = 3.0
	for r in racers:
		(r.car as RCCar).controls_enabled = false
	car.freeze()
	hud.show_countdown(3)
	_play("countdown")
	_say("3")


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			for r in racers:
				(r.car as RCCar).freeze()
			var before := ceili(_countdown)
			_countdown -= delta
			var after := ceili(_countdown)
			if _countdown <= 0.0:
				_go()
			elif after != before:
				hud.show_countdown(after)
				_play("countdown")
				_say(str(after))
		State.RACING, State.FINISHED:
			race_time += delta
			if state == State.RACING and _snake_rose and lap == giant_snake_lap:
				_snake_hops(delta)
			if state == State.RACING:
				if not _is_race:
					_record_ghost()
				_check_wrong_way(delta)
				_check_off_track(delta)
				ghost.set_time(race_time - _lap_start)
				hud.update_times(lap, race_time - _lap_start, race_time)
			if _is_race:
				_update_positions(delta)


func _go() -> void:
	state = State.RACING
	for r in racers:
		(r.car as RCCar).controls_enabled = true
		if not (r.car as RCCar).respawning.is_connected(_missed_checkpoint):
			(r.car as RCCar).respawning.connect(_missed_checkpoint.bind(r))
	race_time = 0.0
	_lap_start = 0.0
	lap = 1
	_next = 0
	_crossed_start = false
	_splits.clear()
	_recording.clear()
	if not _is_race:
		ghost.start(_best_ghost)
	hud.show_go()
	_play("go")
	_say("go")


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
	var cp_d := _offset_of(_checkpoints[n].global_position)
	var after_d := _offset_of(_checkpoints[(n + 1) % _checkpoints.size()].global_position)
	var seg := fposmod(after_d - cp_d, _route_len)
	var past := fposmod(_offset_of(c.global_position) - cp_d, _route_len)
	var spawn_back := fposmod(cp_d - _offset_of(c.respawn_point().origin), _route_len)
	if past > 3.0 and past < seg - 3.0 and spawn_back > 3.0 and spawn_back < _route_len * 0.5:
		c.set_respawn_point(_checkpoints[n].global_transform)


func _racer_of(body: Node3D) -> Dictionary:
	for r in racers:
		if r.car == body:
			return r
	return {}


func _on_checkpoint(body: Node3D, index: int) -> void:
	if state == State.COUNTDOWN:
		return
	var r := _racer_of(body)
	if r.is_empty() or index != r.next or r.finish_time >= 0.0:
		return
	(r.car as RCCar).set_respawn_point(_checkpoints[index].global_transform)
	if _p2p() and index == _checkpoints.size() - 1:
		r.laps_done = 1
		r.finish_time = race_time
		_finish_order.append(r)
		if r.player:
			_player_checkpoint(index)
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
	if r.player:
		_player_checkpoint(index)


func _player_checkpoint(index: int) -> void:
	if state != State.RACING:
		return
	if _p2p() and index == _checkpoints.size() - 1:
		_complete_lap()
		return
	if index == 0:
		if not _crossed_start:
			_crossed_start = true
			_next = 1 % _checkpoints.size()
			return
		_complete_lap()
		return
	var t := race_time - _lap_start
	_splits.append(t)
	var slot := index - 1
	if slot < _best_splits.size():
		hud.show_split(t - _best_splits[slot])
	_play("checkpoint")
	_next = (index + 1) % _checkpoints.size()


func _complete_lap() -> void:
	var t := race_time - _lap_start
	lap_times.append(t)
	var record := t < _best_lap
	if record:
		_best_lap = t
		if not _is_race:
			_best_splits = _splits.duplicate()
			_best_ghost = _recording.duplicate()
			Records.save_ghost(track_id, _best_ghost)
			Records.save_track(track_id, _best_lap, _best_total, _best_splits)
	hud.show_lap(lap, t, record)
	if lap >= _laps_needed():
		_finish()
		return
	_play("lap")
	if ambience:
		ambience.cheer(false)
	lap += 1
	if lap == giant_snake_lap and not _snake_rose:
		_snake_rose = true
		_giant_snake_rise()
		_hop_wait = 5.0
	_lap_start = race_time
	_splits.clear()
	_recording.clear()
	_next = 1 % _checkpoints.size()
	if not _is_race:
		ghost.start(_best_ghost)


func _finish() -> void:
	state = State.FINISHED
	car.controls_enabled = false
	ghost.stop()
	hud.set_wrong_way(false)
	_play("finish")
	if _fireworks.stream:
		_fireworks.play()   # fireworks over the crowd for your finish
	if ambience:
		ambience.cheer(true)
	if _is_race:
		_update_positions(0.0)
		hud.show_race_finish(_standings_lines(), place, true)
		if place == 1:
			_say("you_win")
		# The winner's victory pose: you, if you won, else whoever did.
		var winner: Dictionary = racers[0]
		if place != 1:
			if not _finish_order.is_empty():
				winner = _finish_order[0]
			else:
				for r in racers:
					if float(r.progress) > float(winner.progress):
						winner = r
		var wcar := winner.car as RCCar
		hud.show_victory(wcar.driver_id, "YOU WIN!" if winner.player else "%s WINS" % str(winner.name).to_upper())
		if place > 3:
			hud.show_defeat(car.driver_id)
		if _gp():
			_gp_record()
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
		if not c.is_inside_tree():
			continue
		var rel := fposmod(_offset_of(c.global_position) - _start_offset, _route_len)
		if _p2p():
			rel = _offset_of(c.global_position) - _start_offset
		# The closest point on the main road can jump when a car is up on the
		# high road or flying; ignore sudden leaps that aren't the lap wrapping.
		var jump := rel - float(r.rel)
		if absf(jump) > 150.0 and absf(jump) < _route_len - 150.0:
			rel = float(r.rel) + c.velocity.length() * delta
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
	place = order.find(racers[0]) + 1
	hud.set_place(place, racers.size())

	# Ease off AI racers that run away from you (a little).
	_pace_timer -= delta
	if _pace_timer <= 0.0:
		_pace_timer = 1.0
		var me := float(racers[0].progress)
		for r in racers:
			var ai := (r.car as Node).get_node_or_null("AIDriver")
			if ai:
				var gap := float(r.progress) - me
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

	if state == State.FINISHED:
		_finish_refresh -= delta
		if _finish_refresh <= 0.0:
			_finish_refresh = 0.5
			hud.show_race_finish(_standings_lines(), place, false)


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
		lines.append("%d.  %s   %s" % [i + 1, r.name, t])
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


func _check_wrong_way(delta: float) -> void:
	if main_route == null or main_route.curve == null:
		return
	var curve := main_route.curve
	var offset := curve.get_closest_offset(main_route.to_local(car.global_position))
	var point := main_route.to_global(curve.sample_baked(offset))
	if point.distance_to(car.global_position) > 30.0:
		_wrong_way = 0.0
	else:
		var length := curve.get_baked_length()
		var a := main_route.to_global(curve.sample_baked(clampf(offset - 1.0, 0.0, length)))
		var b := main_route.to_global(curve.sample_baked(clampf(offset + 1.0, 0.0, length)))
		var along := car.velocity.dot((b - a).normalized())
		_wrong_way = _wrong_way + delta if along < -6.0 else 0.0
	hud.set_wrong_way(_wrong_way > 1.0)


## Off the track for too long (on the grass, on a roof, lost in the air)
## puts you back at the last checkpoint, so you never need a reset button.
## How long you get, on the ground and in the air:
const OFF_TRACK_GROUND := 2.5
const OFF_TRACK_AIR := 6.0
## How far past a road's edge counts as off it.
const OFF_TRACK_MARGIN := 7.0
var _roads: Array[RoadPath] = []
var _off_time := 0.0
var _off_far := false
var _off_tick := 0


func _check_off_track(delta: float) -> void:
	if _roads.is_empty():
		var root := car.owner if car.owner else get_parent()
		var holder := root.get_node_or_null("Roads")
		if holder:
			for n in holder.find_children("*", "RoadPath", true, false):
				_roads.append(n as RoadPath)
		if _roads.is_empty():
			return
	_off_tick += 1
	if _off_tick % 6 == 0:
		_off_far = _far_from_roads(car.global_position)
	# Grinding, wall riding, a cannon or launcher flight, or a hazard that
	# deals with you itself (mud with something in it): not "off track".
	var excused := car.is_grinding or car.wall_ride_left > 0.0 or car.cannon_left > 0.0 \
			or car.held_left > 0.0 or car.offtrack_excused_until > Time.get_ticks_msec()
	if _off_far and not excused and car.controls_enabled:
		_off_time += delta / (OFF_TRACK_GROUND if car.is_on_floor() else OFF_TRACK_AIR)
	else:
		_off_time = maxf(_off_time - delta * 0.5, 0.0)
	if _off_time >= 1.0:
		_off_time = 0.0
		car.respawn()
	hud.set_off_track(OFF_TRACK_GROUND * (1.0 - _off_time) if _off_time > 0.25 else -1.0)


func _far_from_roads(p: Vector3) -> bool:
	for r in _roads:
		if not r.is_visible_in_tree():
			continue
		var c := r.curve
		if c == null or c.point_count < 2:
			continue
		var off := c.get_closest_offset(r.to_local(p))
		var q := r.to_global(c.sample_baked(off))
		# (Underneath a road doesn't count as on it: a car that's dropped
		# under a deck or a bridge is off the track.)
		if q.distance_to(p) < r.width_at(off) * 0.5 + OFF_TRACK_MARGIN and p.y > q.y - 4.0:
			return false
	return true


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
	var rows: Array = []
	for r in order:
		var c := r.car as RCCar
		rows.append({"id": "you" if r.player else c.driver_id, "name": str(r.name)})
	GrandPrix.record_race(rows)
	hud.show_gp_results(GrandPrix.current_cup(), GrandPrix.race, GrandPrix.last_results, GrandPrix.standings(), GrandPrix.is_last_race(), GrandPrix.nemesis)
	if not hud.gp_next_pressed.is_connected(_gp_next):
		hud.gp_next_pressed.connect(_gp_next)


func _gp_next() -> void:
	get_tree().paused = false
	if GrandPrix.advance():
		var t := TrackCatalog.find(GrandPrix.track_id())
		get_tree().change_scene_to_file(TrackCatalog.scene_path(t))
	else:
		get_tree().change_scene_to_file("res://scenes/grand_prix_results.tscn")


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Back to the track select (it remembers which track you were on); from a
## Grand Prix, back to the cup select (the cup is abandoned).
func go_to_menu() -> void:
	get_tree().paused = false
	if _gp():
		GrandPrix.active = false
		get_tree().change_scene_to_file("res://scenes/grand_prix_select.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")
