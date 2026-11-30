class_name StuntManager
extends Node3D
## Basher Park: runs one five-minute stunt run in a level (Rauel's "Basher
## Park Game Design" doc, Oct 8). Puts your car in at the start with a
## StuntRig, counts down, runs the clock, banks combo points, keeps the
## letters and laptops you find, and shows the summary at the end. Built
## into each Basher Park level scene by its builder.
##
## Objectives (kept between runs, in user://basher_park.json): bank the
## target score in one run, find S C A L E, find all the park's laptops
## (counted from the park, Oct 15: no longer always three), and (levels 3
## on) the full-length signature rail.
##
## The same park runs three ways (Oct 15; basher_career.gd decides which,
## from the Career map): FREE PLAY (the above, unchanged), a CAREER run (the
## driver's career goals, saved in user://basher_career.json: letters, the
## Hidden Hard Drive, the laptops, the park's five objects, score tiers 1
## and 2, the signature rail) and a COMPETITION (two minutes, no
## collectibles, the repetition and bail penalties, judges, medals and a
## leaderboard). Career-only things (the hard drive, the five objects) are
## hidden and switched off outside a career run. Named gaps (stunt_gap.gd)
## score in every run: gap_made().

@export var level_id := "airport"
@export var level_name := "Meriden Markham Airport"
@export var target_score := 10000
@export var run_seconds := 300.0
@export var music_track := "i84"
@export var has_signature := false
@export var signature_name := ""
@export var kill_height := -30.0
@export var start_path: NodePath
## The park's edge (Oct 11, Rauel: "levels need boundaries"): land on the
## ground outside it and the rescue drone (scripts/rescue_drone.gd) flies in,
## picks the car up, the screen fades and the car is put back down where it
## last was in the park. Points (x, z) round the edge, in order. Left empty,
## it's worked out from the level: round the start, the pickups, the rails,
## lips and edges and the recovery pads, BOUNDS_MARGIN metres further out.
## (Oct 14, Rauel: "out of bounds is anything past the fence" - every level
## now gives its fence line here, and it's used EDGE_GRACE metres further
## out, so grass and verges inside the fence are in.)
@export var bounds_polygon := PackedVector2Array()

## (Nov 21) A landing worth this much gets a victory line, not a taunt.
const BIG_TRICK_LINE := 2000
## (Nov 21) The chase camera, much closer (racing's: 7 / 2.6).
const CAM_DISTANCE := 4.6
const CAM_HEIGHT := 1.9
const SAVE := "user://basher_park.json"
const RescueDrone := preload("res://scripts/rescue_drone.gd")
const BOUNDS_MARGIN := 20.0
const EDGE_GRACE := 3.0
## Outside the edge: on the ground this long (so a water drop or a hazard
## that deals with the car gets it first), falling this long (off into the
## void: caught before it drops to the kill height), or in the air this long.
const OUT_FLOOR := 0.15
const OUT_FALL := 0.5
const OUT_AIR := 5.0
## Put back at the latest spot you drove over at least this far inside
## (the line in use, EDGE_GRACE outside the fence; Nov 29, Rauel Q24: 10 m
## inside the fence itself, was 5).
const SAFE_INSET := 13.0
const WORD := "SCALE"   # (Oct 24, Rauel: was P-O-C-K-E-T)
const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const CAREER_SCENE := "res://scenes/basher_career.tscn"
const FREE_SCENE := "res://scenes/basher_select.tscn"

var car: RCCar
var rig: StuntRig
var hud: StuntHUD
var camera: Camera3D
var score := 0
var time_left := 300.0
var running := false
var letters: Array[String] = []
var laptops: Array[String] = []
var signature_done := false
var _countdown := 0.0
var _count_shown := 0
var _overlay: Control
var _record := {}
var _new_this_run: Array[String] = []
## The park's edge in use (bounds_polygon, or the worked-out one).
var bounds := PackedVector2Array()
var _crumbs: Array[Transform3D] = []   # the last few spots on the ground in the park
var _crumb_t := 0.0
var _out_floor := 0.0
var _out_air := 0.0
## (Nov 21, Rauel: "I've landed outside the play area with no way of getting
## back in") On the ground past the fence line (the EDGE_GRACE strip just
## outside it counts as in, so a car hugging the fence isn't fetched) for
## FENCE_STUCK seconds: fetched too. And BACK held RESET_HOLD seconds always
## calls the drone (a tap still just rights the car where it is).
const FENCE_STUCK := 2.5
const RESET_HOLD := 1.0
var _past_fence := 0.0
var _reset_held := 0.0
var _drops: Array = []   # DropReset areas (East Haven's water): falls there are theirs
## The run kind: "" Free Play, "career", "competition" (BasherCareer).
var mode := ""
## (Nov 25) The Basher Park Story is running in this park (BasherStoryPark).
var story := false
var help: BasherHelp
## The park's laptops (counted from the park when the car goes in).
var laptop_total := 0
## Career: the hard drive and the five objects found (ids), kept per driver.
var hard_drive := false
var objects: Array[String] = []
## Career: the park's config (BasherCareer.PARKS) and its score tiers.
var career := {}
var tiers: Array = []
## Competition: trick name -> times scored this run; each name's points in
## the combo in progress (the repetition penalty's weights); penalties.
var repeats := {}
var _combo_pts := {}
var penalties := 0
var bails := 0
var gaps: Array[String] = []
var _penalty_frame := -1
var _career_before := {}
## The end screen's extra lines (unlocks, new best).
var end_lines: Array[String] = []
## (Nov 8, Rauel) HANG-OUT MODE: 1 to 4 players in one park (split screen
## here; online later the same), five minutes, Free Play scoring, letters
## and laptops off, ghost cars, the scores side by side and the results
## ranked (scripts/stunt/stunt_hang.gd). Each player has a StuntManager of
## their own (`seat` 0 is the park's; StuntHang adds the others); nothing is
## saved and nothing unlocks.
var hang_out := false
var seat := 0
var hang: Node
## Where it starts beside the others (Hang-Out; online: its roster place).
var start_slot := -1


## (Tests) a shorter run, in seconds, when above 0.
static var test_seconds := 0.0


## Hang-Out Mode is on (Basher Park > Hang-Out).
static func hanging() -> bool:
	return RaceSetup.mode == "basher_hangout"


## The manager whose car this is (Hang-Out has one per player).
static func for_car(tree: SceneTree, c: Node) -> Node:
	var first: Node = null
	for m in tree.get_nodes_in_group("stunt_manager"):
		if first == null:
			first = m
		if m.get("car") == c:
			return m
	return first


func _ready() -> void:
	add_to_group("stunt_manager")
	Tutorial.attach(self)   # (Nov 25: Amelia & Jozi's tutorial, when it's on)
	story = BasherStory.here(level_id)   # (Nov 25: the Basher Park Story)
	# (Oct 31, Rauel: text seen backwards through the Clemens house's porch.)
	# The parks' signs read from the front only; the builders do this too now.
	for l in get_parent().find_children("*", "Label3D", true, false):
		(l as Label3D).double_sided = false
	if seat == 0:
		PlaceAmbience.add_loops(self)   # the park's background loops (skatepark, mall, school)
	hang_out = hanging()
	mode = BasherCareer.mode_for(level_id) if not hang_out else BasherCareer.FREE
	career = BasherCareer.park(level_id)
	if career.is_empty() or hang_out:
		mode = BasherCareer.FREE
	if mode == BasherCareer.COMPETITION and not BasherCareer.is_competition(level_id):
		mode = BasherCareer.CAREER
	if mode == BasherCareer.COMPETITION:
		run_seconds = BasherCareer.COMP_SECONDS
	if test_seconds > 0.0:
		run_seconds = test_seconds
	time_left = run_seconds
	if hang_out:
		_record = {}   # (Hang-Out: nothing kept from Free Play, nothing saved)
		if seat == 0:
			hang = load("res://scripts/stunt/stunt_hang.gd").new()
			hang.name = "StuntHang"
			get_parent().add_child.call_deferred(hang)
			hang.call("setup", self)
	elif mode == BasherCareer.FREE and story:
		_record = {}   # (the Story: nothing from or into Free Play's save)
	elif mode == BasherCareer.FREE:
		_record = _load_level()
	elif mode == BasherCareer.CAREER:
		_record = BasherCareer.record(level_id)
		_career_before = _record.duplicate(true)
		tiers = career.tiers
		target_score = int(tiers[0])
		hard_drive = bool(_record.get("hard_drive", false))
		for o in _record.get("objects", []):
			objects.append(str(o))
	else:
		_record = BasherCareer.record(level_id)
		target_score = int(career.medals[career.medals.size() - 1])
	if mode != BasherCareer.COMPETITION:
		for l in _record.get("letters", []):
			if str(l) in WORD:   # (Oct 24: saves from P-O-C-K-E-T keep their C and E)
				letters.append(str(l))
		for l in _record.get("laptops", []):
			laptops.append(str(l))
	_spawn_car.call_deferred()
	BasherStory.attach(self, level_id)
	# (Nov 25) The pause help and Spark Powers (not in Hang-Out or the
	# tutorial).
	if not hang_out and not Tutorial.active() and seat == 0:
		help = BasherHelp.new()
		help.name = "BasherHelp"
		help.sm = self
		add_child(help)


func _spawn_car() -> void:
	# Already found in an earlier run: they stay found (and stay away).
	# Outside a career run the hard drive isn't there; in a competition
	# nothing is.
	laptop_total = 0
	for n in get_parent().find_children("*", "StuntPickup", true, false):
		var pk := n as StuntPickup
		if pk.kind == "laptop":
			laptop_total += 1
		var have: bool = (pk.kind == "letter" and pk.value in letters) or (pk.kind == "laptop" and pk.value in laptops)
		if pk.kind == "hard_drive":
			have = mode != BasherCareer.CAREER or hard_drive
		if mode == BasherCareer.COMPETITION or hang_out or (story and pk.kind != "letter"):
			have = true
		if have:
			pk.taken = true
			pk.visible = false
			pk.set_deferred("monitoring", false)
	BasherCareer.note_laptops(level_id, laptop_total)
	for n in get_tree().get_nodes_in_group("career_object"):
		if not get_parent().is_ancestor_of(n):
			continue
		n.call("set_active", mode == BasherCareer.CAREER)
		if mode == BasherCareer.CAREER and str(n.get("object_id")) in objects:
			n.call("set_done")
	var start := get_node_or_null(start_path) as Node3D
	var xf := start.global_transform if start else Transform3D.IDENTITY
	var spot := start_slot if start_slot >= 0 else seat
	if spot > 0:
		xf.origin += xf.basis.x * 4.0 * float(spot)   # (Hang-Out: side by side at the start)
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.name = "Car%d" % (seat + 1)
	car.use_garage = false
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	var d := Roster.current()
	var P := get_node_or_null("/root/Players")
	if hang_out and P and bool(P.call("multi")) and seat < (P.get("slots") as Array).size():
		# (Hang-Out, split screen) this seat's player: their driver, car, paint, buttons.
		var slot: Dictionary = (P.get("slots") as Array)[seat]
		d = Roster.DRIVERS[int(slot.driver)]
		Garage.apply(car, int(slot.car))
		var sp: Color = slot.get("paint", Color(0, 0, 0, 0))
		if sp.a > 0.0:
			car.paint_color = sp
		car.input_prefix = str(P.call("prefix", seat))
		car.player_index = seat
	else:
		Garage.apply(car, Garage.selected)
		if Garage.paint.a > 0.0:
			car.paint_color = Garage.paint
	car.driver_id = str(d.get("id", ""))
	DriverTune.apply(car, d)
	car.kill_height = kill_height
	car.transform = xf
	car.add_to_group("human_cars")
	get_parent().add_child(car)
	car.set_respawn_point(xf)
	bounds = fence_bounds() if bounds_polygon.size() >= 3 else auto_bounds()
	_drops = RescueDrone.drop_resets(get_parent())
	rig = StuntRig.new()
	rig.name = "StuntRig"
	car.add_child(rig)
	rig.trick_done.connect(_on_trick)
	rig.combo_changed.connect(_on_combo)
	rig.combo_banked.connect(_on_banked)
	rig.combo_lost.connect(_on_lost)
	rig.signature_done.connect(_on_signature)
	# (Nov 20) The 25,000 show (design/basher-big-combo-nov20.md).
	_show = BigComboShow.new()
	_show.name = "BigComboShow"
	_show.car = car
	add_child(_show)
	rig.manual_changed.connect(func(on, b): hud.set_manual(on, b))
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.set_script(load("res://scripts/chase_camera.gd"))
	camera.set("target", car)
	# (Nov 21, Rauel: "the car looks tiny compared to the other modes") Much
	# closer than racing's 7 / 2.6 (BattlesVille: 5.6 / 2.1).
	camera.set("distance", CAM_DISTANCE)
	camera.set("height", CAM_HEIGHT)
	camera.set("ground_boost_pull", true)   # (Nov 21: racing's pull-back on ground boost)
	camera.far = 2500.0
	get_parent().add_child(camera)
	camera.make_current()
	if camera.has_method("snap_to_target"):
		camera.call_deferred("snap_to_target")
	hud = StuntHUD.new()
	hud.name = "StuntHUD"
	hud.car = car
	get_parent().add_child(hud)
	hud.set_driver(car.driver_id)
	hud.set_score(0, target_score)
	hud.set_letters(letters)
	hud.set_laptops(laptops.size(), laptop_total)
	hud.set_clock(time_left)
	if hang_out:
		hud.set_collectibles(false)
		hud.set_target_text("HANG-OUT")
	elif mode == BasherCareer.CAREER:
		hud.set_goals(_goal_lines())
	elif mode == BasherCareer.COMPETITION:
		hud.set_collectibles(false)
		hud.set_target_text(_medal_line())
		hud.set_goals(_medal_lines())
		car.bailed.connect(_on_car_bailed)
	hud.set_hint("RT gas   LT brake   A jump, again + stick: dodge, held: hover (the stick flies it), at a wall: wall jump   stick in the air: spins and flips   LB (air): tap slam-bounce, hold slam-drift   RB + stick: roll   Y: grind, again on a rail: transfer   X: boost (fly)   2 taps + B (air) / + Y (rail): specials   stick back on the ground: manual   BACK: reset the car")
	var music := get_node_or_null("/root/Music") if seat == 0 else null
	if music:
		# The level's own song (Rauel's Basher Park list) when there is one.
		# (Nov 19, Rauel) A Career competition against T-Henny or the Vice
		# Dean is a boss encounter: their boss song.
		var boss := BasherCareer.boss_of(level_id) if mode == BasherCareer.COMPETITION else ""
		music.play_level("bp_" + level_id if music.TRACKS.has("bp_" + level_id) else music_track, "bp_" + level_id, boss)
	car.controls_enabled = false
	_countdown = 3.0
	_count_shown = 4
	# (Nov 20, Rauel: design/basher-effects-launch-nov20.md) Racing's start:
	# the charged launch (each player, Q16) and Grey's drone with the count
	# (one for everyone, in front of the first player's car, Q18/Q23/Q25).
	LaunchFx.attach(car, true)
	_gas_t = INF
	_start_done = true
	_final_shown = 0
	if seat == 0:
		StuntCombs.place(get_parent())   # (Nov 20: honeycombs, once per park)
		_count_drone = RaceDrone.start_countdown(car)
		_count_drone.lift = DRONE_LIFT
		_count_drone.basher = true   # (Nov 22: farther out, in view)
	if hang_out:
		hud.message(level_name.to_upper(), "HANG-OUT  ·  %s  ·  top score wins" % _duration(run_seconds), PRUI.AMBER, 2.4)
		if hang:
			hang.call("car_ready", self)
	elif mode == BasherCareer.COMPETITION:
		hud.message(level_name.to_upper(), "COMPETITION  ·  %s  ·  gold %s" % [_duration(run_seconds), StuntHUD._commas(target_score)], PRUI.AMBER, 2.4)
	elif mode == BasherCareer.CAREER:
		hud.message(level_name.to_upper(), "CAREER  ·  %s  ·  score %s, then %s" % [_duration(run_seconds), StuntHUD._commas(int(tiers[0])), StuntHUD._commas(int(tiers[1]))], PRUI.AMBER, 2.4)
	else:
		hud.message(level_name.to_upper(), "Bank %s in %s" % [StuntHUD._commas(target_score), _duration(run_seconds)], PRUI.AMBER, 2.4)


## "five minutes", "two minutes", "90 seconds".
static func _duration(seconds: float) -> String:
	var s := int(round(seconds))
	if s % 60 == 0 and s >= 60:
		var words := ["", "one minute", "two minutes", "three minutes", "four minutes", "five minutes", "six minutes", "seven minutes", "eight minutes", "nine minutes", "ten minutes"]
		return words[s / 60] if s / 60 < words.size() else "%d minutes" % (s / 60)
	return "%d seconds" % s


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if _countdown > 0.0:
		car.freeze()
		_charge_tick(delta)
		_countdown -= delta
		var n := int(ceil(_countdown))
		if n != _count_shown and n <= 3 and n >= 1:
			_count_shown = n
			if is_instance_valid(_count_drone):
				_count_drone.show_number(n)
			_play("countdown")
		if _countdown <= 0.0:
			if is_instance_valid(_count_drone):
				_count_drone.go()
			_count_drone = null
			_play("go")
			car.controls_enabled = true
			running = true
			_launch()
			_boss_say("before")
		return
	if not running:
		return
	# BACK: unstick the car (Rauel, Oct 9): back on its wheels where it is,
	# or at the start if it's fallen out of the level.
	if Input.is_action_just_pressed(car.input_prefix + "reset") and not RescueDrone.busy(car):
		_reset_car()
	if Input.is_action_pressed(car.input_prefix + "reset") and not RescueDrone.busy(car):
		_reset_held += delta
		if _reset_held >= RESET_HOLD:
			_reset_held = 0.0
			_fetch_back()
	else:
		_reset_held = 0.0
	_watch_bounds(delta)
	_late_start()
	time_left -= delta
	hud.set_clock(time_left)
	_final_ten()
	if time_left <= 0.0:
		_end_run()


func _reset_car() -> void:
	if RescueDrone.busy(car):
		return
	rig._on_respawning()
	var p := car.global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 30.0)
	q.exclude = [car.get_rid()]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		car.respawn()
		return
	var f := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z)
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	car.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), (hit["position"] as Vector3) + Vector3.UP * 0.8)
	car.freeze()
	car.velocity = Vector3.ZERO
	hud.message("RESET", "", Color.WHITE, 0.8)


# ------------------------------------------------------------ the park's edge
## The level's fence line, EDGE_GRACE metres further out (a car up against
## the fence, or on top of it, is still in).
func fence_bounds() -> PackedVector2Array:
	var best := bounds_polygon
	for poly in Geometry2D.offset_polygon(bounds_polygon, EDGE_GRACE, Geometry2D.JOIN_MITER):
		if (poly as PackedVector2Array).size() >= 3 and Geometry2D.is_point_in_polygon(bounds_polygon[0], poly):
			best = poly
			break
	return best


## The edge worked out from the level: the start, pickups, rails / lips /
## edges and recovery pads, wrapped round (convex) and grown BOUNDS_MARGIN.
func auto_bounds() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var start := get_node_or_null(start_path) as Node3D
	if start:
		pts.append(Vector2(start.global_position.x, start.global_position.z))
	var level := get_parent()
	for n in level.find_children("*", "StuntPickup", true, false):
		var p := (n as Node3D).global_position
		pts.append(Vector2(p.x, p.z))
	for n in get_tree().get_nodes_in_group("stunt_recovery"):
		if level.is_ancestor_of(n):
			var p := (n as Node3D).global_position
			pts.append(Vector2(p.x, p.z))
	for n in get_tree().get_nodes_in_group("stunt_rails"):
		var path := n as Path3D
		if path == null or path.curve == null or not level.is_ancestor_of(path):
			continue
		var baked := path.curve.get_baked_points()
		var step := maxi(1, baked.size() / 8)
		for i in range(0, baked.size(), step):
			var p := path.to_global(baked[i])
			pts.append(Vector2(p.x, p.z))
		if baked.size() > 0:
			var e := path.to_global(baked[baked.size() - 1])
			pts.append(Vector2(e.x, e.z))
	if pts.size() < 3:
		return PackedVector2Array()
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	var grown := Geometry2D.offset_polygon(hull, BOUNDS_MARGIN)
	var best := PackedVector2Array()
	for poly in grown:
		if (poly as PackedVector2Array).size() > best.size():
			best = poly
	return best


func in_bounds(p: Vector3) -> bool:
	return bounds.size() < 3 or Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), bounds)


## How far inside the edge a spot is (negative: outside).
func inset(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var d := INF
	for i in bounds.size():
		var a := bounds[i]
		var b := bounds[(i + 1) % bounds.size()]
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return d if in_bounds(p) else -d


## Inside: leave a breadcrumb now and then (on the ground, upright, not
## just put back). Outside: once the car lands (or after a long time in the
## air), the drone fetches it.
func _watch_bounds(delta: float) -> void:
	if bounds.size() < 3 or RescueDrone.busy(car) or car.held_left > 0.0 or car.in_beam():
		_out_floor = 0.0
		_out_air = 0.0
		return
	var p := car.global_position
	var grounded := car.is_on_floor() and not car.is_grinding
	if in_bounds(p):
		_out_floor = 0.0
		_out_air = 0.0
		# Past the fence line itself, on the ground: stuck behind it?
		if grounded and inset(p) < EDGE_GRACE:
			_past_fence += delta
			if _past_fence >= FENCE_STUCK:
				_past_fence = 0.0
				_fetch_back()
				return
		else:
			_past_fence = 0.0
		_crumb_t -= delta
		if grounded and _crumb_t <= 0.0 and car.since_respawn() > 0.5 and car.global_basis.y.y > 0.85 and inset(p) >= EDGE_GRACE:
			_crumb_t = 0.25
			_drop_crumb(p)
		return
	if car.is_grinding:
		return   # (a rail out over the edge: wait till it's off it)
	if RescueDrone.over_drop(_drops, p):
		# (In the water, or falling into it, or on the bottom of a trench
		# with a reset: the splash and its reset deal with it, not the drone.)
		_out_floor = 0.0
		_out_air = 0.0
	elif grounded:
		_out_floor += delta
	else:
		_out_air += delta
	var falling := _out_air >= OUT_FALL and car.velocity.y < -4.0
	if _out_floor >= OUT_FLOOR or _out_air >= OUT_AIR or falling:
		_out_floor = 0.0
		_out_air = 0.0
		_fetch_back()


## The drone takes the car back to the latest safe spot in the park.
func _fetch_back() -> void:
	if RescueDrone.busy(car):
		return
	_out_floor = 0.0
	_out_air = 0.0
	var xf := _safe_spot()
	# (Hang-Out's split screen: no full-screen fade, it'd black out everyone.)
	if RescueDrone.rescue(car, {"fade": not (hang_out and seat_count() > 1), "to": xf}) != null:
		hud.message("OUT OF BOUNDS", "", Color(1.0, 0.85, 0.3), 1.4)


func _drop_crumb(p: Vector3) -> void:
	if not _crumbs.is_empty() and _crumbs[_crumbs.size() - 1].origin.distance_to(p) < 4.0:
		return
	var f := Vector3(car.velocity.x, 0.0, car.velocity.z)
	if f.length() < 3.0:
		f = -car.global_basis.z
		f.y = 0.0
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	_crumbs.append(Transform3D(Basis.looking_at(f, Vector3.UP), p + Vector3.UP * 0.6))
	if _crumbs.size() > 12:
		_crumbs.remove_at(0)


## Where to put the car back: the latest breadcrumb well inside the edge,
## facing back in if it was heading out (else the start).
func _safe_spot() -> Transform3D:
	for i in range(_crumbs.size() - 1, -1, -1):
		var xf := _crumbs[i]
		if inset(xf.origin) < SAFE_INSET:
			continue
		var fwd := -xf.basis.z
		if inset(xf.origin + fwd * 6.0) < inset(xf.origin):
			var c := Vector2.ZERO
			for v in bounds:
				c += v
			c /= float(bounds.size())
			var to := Vector3(c.x - xf.origin.x, 0.0, c.y - xf.origin.z)
			if to.length() > 1.0:
				xf.basis = Basis.looking_at(to.normalized(), Vector3.UP)
		return xf
	return car.respawn_point()


## Players in this Hang-Out (1 outside it).
func seat_count() -> int:
	return int(hang.call("count")) if hang else (int(get_tree().get_first_node_in_group("stunt_manager").get("hang").call("count")) if hang_out and seat > 0 else 1)


func _unhandled_input(event: InputEvent) -> void:
	if hang_out and seat > 0:
		return   # (Hang-Out: the park's own manager opens the pause menu)
	if event.is_action_pressed("pause") and car != null and _overlay == null and running:
		get_viewport().set_input_as_handled()
		_pause_menu()


# ------------------------------------------------------------ scoring
func _on_trick(label: String, points: int) -> void:
	_combo_pts[label] = int(_combo_pts.get(label, 0)) + points
	if points >= 200:
		_play("ring", -10.0)


func _on_combo(base: int, mult: int, names: Array) -> void:
	hud.set_combo(base, mult, names)
	if _show and not names.is_empty():
		_show.combo(base * mult)
	if names.is_empty():
		_combo_pts.clear()


func _on_banked(points: int, base: int, mult: int, _names: Array) -> void:
	if _show:
		_show.landed()
	if not running:
		return
	hud.face_pose()   # (Nov 21, Rauel: a trick pose in the portrait)
	# (Nov 21, Rauel: "they really should say something good when they get a
	# trick done well") A taunt, a victory line for a big one (DriverVoice:
	# one voice, a line every 3 s at most).
	if car and car.driver_id != "":
		DriverVoice.say(car.driver_id, "win" if points >= BIG_TRICK_LINE else "overtake")
	if hang_out:
		score += points
		hud.set_score(score, 0)
		hud.set_target_text("HANG-OUT")   # (StuntHang puts each player's place here)
		var big := points >= 2000
		hud.message("+%s" % StuntHUD._commas(points), "%s x%d" % [StuntHUD._commas(base), mult], PRUI.AMBER if big else Color.WHITE, 1.4)
		_trick_sound(big)
		return
	if mode == BasherCareer.COMPETITION:
		_comp_banked(points, base, mult, _names)
		return
	if mode == BasherCareer.CAREER:
		_career_banked(points, base, mult)
		return
	score += points
	hud.set_score(score, target_score)
	var big := points >= 2000
	hud.message("+%s" % StuntHUD._commas(points), "%s x%d" % [StuntHUD._commas(base), mult], PRUI.AMBER if big else Color.WHITE, 1.4)
	_trick_sound(big)
	if score >= target_score and not bool(_record.get("goals", {}).get("score", false)) and not "score" in _new_this_run:
		_new_this_run.append("score")
		hud.message("TARGET BEATEN!", "%s banked" % StuntHUD._commas(score), PRUI.ORANGE, 2.2)
		_play("finish_win", -4.0)


func _on_lost(reason: String) -> void:
	if _show:
		_show.lost()
	_combo_pts.clear()
	if not running:
		return
	hud.face_lost(reason)
	if mode == BasherCareer.COMPETITION and reason in BasherCareer.BAIL_REASONS:
		_bail_penalty(reason)
		return
	hud.message(reason if reason != "RESET" else "RESET", "combo lost", Color(1, 0.35, 0.25), 1.2)


func _on_signature(_id: String) -> void:
	if not running:
		return
	signature_done = true
	hud.message("SIGNATURE RAIL!", signature_name, PRUI.ORANGE, 2.2)
	_play("finish_win", -4.0)
	_on_signature_career()


func collect(kind: String, value: String, pos: Vector3) -> void:
	if kind == "hard_drive":
		if mode != BasherCareer.CAREER:
			return
		hard_drive = true
		hud.message("HARD DRIVE!", "the Hidden Hard Drive", Color(1.0, 0.35, 0.25), 1.8)
		Weapons.play_at(get_parent(), pos, "item_pickup", 0.0)
		_play("finish_win", -6.0)
		_save_career(false)
		hud.set_goals(_goal_lines())
		return
	if kind == "letter":
		if not value in letters:
			letters.append(value)
		hud.set_letters(letters)
		var all := true
		for ch in WORD:
			if not ch in letters:
				all = false
		hud.message(value, "S C A L E complete!" if all else "letter %d of %d" % [letters.size(), WORD.length()], PRUI.ORANGE, 1.4)
	else:
		if not value in laptops:
			laptops.append(value)
		hud.set_laptops(laptops.size(), laptop_total)
		hud.message("LAPTOP!", "%d of %d" % [laptops.size(), laptop_total], Color(0.5, 0.85, 1.0), 1.4)
	Weapons.play_at(get_parent(), pos, "item_pickup", 0.0)
	if mode == BasherCareer.CAREER:
		_save_career(false)
		hud.set_goals(_goal_lines())
		return
	_save_progress(false)


## (Nov 20, Rauel Q8-Q10, Q35) The crowd cheer: 3 dB quieter than before
## and at most every CHEER_GAP seconds; inside that, the small trick sound.
const CHEER_GAP := 4.0
var _last_cheer := -100.0


func _trick_sound(big: bool) -> void:
	if big:
		_cheer(-4.0)
	else:
		_play("pad", -4.0)


func _cheer(db: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_cheer < CHEER_GAP:
		_play("pad", -4.0)
		return
	_last_cheer = now
	_play("crowd_cheer", db - 3.0)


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


# ------------------------------------------------------------ end of the run
func _end_run() -> void:
	if is_instance_valid(_final_drone):
		_final_drone.leave()
	_final_drone = null
	running = false
	car.controls_enabled = false
	rig.enabled = false
	hud.set_combo(0, 1, [])
	hud.set_clock(0.0)
	if hang_out:
		# (Hang-Out: nothing saved; the results come up when everyone's done.)
		if seat == 0:
			_play("finish", -2.0)
		var h: Node = hang if hang else get_tree().get_first_node_in_group("stunt_manager").get("hang")
		if h:
			h.call("player_done", self)
		return
	if mode == BasherCareer.CAREER:
		_end_career()
		return
	if mode == BasherCareer.COMPETITION:
		_end_competition()
		return
	_play("finish_win" if score >= target_score else "finish", -2.0)
	var best_before := int(_record.get("best", 0))
	_save_progress(true)
	_summary(best_before)


func _goals_done() -> Dictionary:
	var g: Dictionary = _record.get("goals", {}).duplicate()
	if score >= target_score:
		g["score"] = true
	var all := true
	for ch in WORD:
		if not ch in letters:
			all = false
	if all:
		g["letters"] = true
	if laptop_total > 0 and laptops.size() >= laptop_total:
		g["laptops"] = true
	if signature_done:
		g["signature"] = true
	return g


## (Nov 6) The Demo: the target score beaten (a medal in a competition)
## earns Tyrone; the line goes on the end screen.
func _demo_earn(lines: Array) -> void:
	var got := Edition.earn("basher")
	if got != "":
		lines.append(Edition.unlocked_line(got) + "  Now playable in the Demo.")
		hud.message(Edition.unlocked_line(got), "now playable in the Demo", PRUI.ORANGE, 3.0)


func _save_progress(end_of_run: bool) -> void:
	if story:
		return
	if end_of_run and score >= target_score:
		_demo_earn(end_lines)
	var data := _load_all()
	var rec: Dictionary = data.get(level_id, {})
	rec["letters"] = letters
	rec["laptops"] = laptops
	rec["goals"] = _goals_done()
	if end_of_run:
		rec["best"] = maxi(int(rec.get("best", 0)), score)
		rec["best_combo"] = maxi(int(rec.get("best_combo", 0)), rig.best_combo)
		rec["runs"] = int(rec.get("runs", 0)) + 1
	data[level_id] = rec
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
	_record = rec


static func _load_all() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var txt := FileAccess.get_file_as_string(SAVE)
	var d = JSON.parse_string(txt)
	return d if d is Dictionary else {}


func _load_level() -> Dictionary:
	return _load_all().get(level_id, {})


## Level progress for the select screen.
static func progress(id: String) -> Dictionary:
	return _load_all().get(id, {})


func _summary(best_before: int) -> void:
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
	var p := PRUI.panel(_overlay, Rect2(450, 120, 700, 640), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, "TIME'S UP", 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(700, 80)
	t.position = Vector2(0, 18)
	var lines := [
		["SCORE", StuntHUD._commas(score) + ("   NEW BEST!" if score > best_before else "")],
		["PERSONAL BEST", StuntHUD._commas(maxi(best_before, score))],
		["BEST COMBO", StuntHUD._commas(rig.best_combo)],
		["TARGET %s" % StuntHUD._commas(target_score), "DONE" if score >= target_score else "not yet"],
		["LETTERS", " ".join(letters) if not letters.is_empty() else "none"],
		["LAPTOPS", "%d / %d" % [laptops.size(), laptop_total]],
	]
	if has_signature:
		lines.append(["SIGNATURE RAIL", "DONE" if bool(_goals_done().get("signature", false)) else "not yet"])
	var y := 120.0
	for ln in lines:
		var a := PRUI.label(p, ln[0], 30, "heavy", PRUI.DIM)
		a.position = Vector2(60, y)
		var b := PRUI.label(p, ln[1], 30, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		b.size = Vector2(320, 40)
		b.position = Vector2(320, y)
		y += 52.0
	var row := HBoxContainer.new()
	row.position = Vector2(110, 540)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	var again := PRUI.menu_button(row, "Run it again", 220.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "Basher Park", 220.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/basher_select.tscn"))
	again.grab_focus()


func _pause_menu() -> void:
	if hang and hang.has_method("pause_menu") and bool(hang.call("pause_menu")):
		return   # (Hang-Out online: its own menu)
	var extras: Array = [["Reset the car", _reset_car]]
	if help:
		extras.push_front(help.pause_extra())   # (Rauel Q17: right under Resume)
	if story:
		# (Nov 25) The Story: restart where the story is (saved after every
		# mission); the park list.
		var ms := ModePause.open(self, "Restart this mission", "Story parks", BasherStory.LIST, extras)
		_overlay = ms.get_child(0) as Control
		ms.closed.connect(func(): _overlay = null)
		if help:
			help.add_panel(ms)
		return
	var back := FREE_SCENE if mode == BasherCareer.FREE else CAREER_SCENE
	var m := ModePause.open(self, "Restart the run", "Basher Park" if mode == BasherCareer.FREE else "Career", back, extras)
	if help:
		help.add_panel(m)
	_overlay = m.get_child(0) as Control
	m.closed.connect(func(): _overlay = null)


# ------------------------------------------------------------ gaps (every run)
## A StuntGap made (stunt_gap.gd): its name scores as a trick in the combo
## in progress (banked with it, lost with it).
func gap_made(gap: Node, by: Node) -> void:
	if not running or rig == null or by != car:
		return
	var nm := str(gap.get("gap_name")).to_upper()
	var pts := int(gap.get("points"))
	var id := "gap:" + str(gap.get("gap_id"))
	if rig.has_method("_add_trick"):
		rig.call("_add_trick", id, nm, float(pts))
	else:
		# (The rig's own trick path: the same steps.)
		rig.combo_base += pts
		rig.combo_ids[id] = true
		rig.combo_names.append(nm)
		rig.trick_done.emit(nm, pts)
		rig.combo_changed.emit(int(rig.combo_base), rig.multiplier(), rig.combo_names)
	gaps.append(nm)
	hud.message(nm, "GAP  +%s" % StuntHUD._commas(pts), PRUI.ORANGE, 1.6)
	_cheer(-6.0)


# ------------------------------------------------------------ career
## A career object (career_prop.gd / career_trigger.gd) done.
func object_done(id: String, _node: Node = null) -> void:
	if story:
		var sp := get_node_or_null("BasherStoryPark")
		if sp:
			sp.call("object_done", id)   # (the Story's objects missions)
		return
	if mode != BasherCareer.CAREER or id == "" or id in objects:
		return
	objects.append(id)
	var need := int(career.get("object_count", 5))
	var label := str(career.get("objects", ""))
	hud.message(label if label != "" else "SMASHED!", "%d of %d" % [mini(objects.size(), need), need] if label != "" else "", PRUI.ORANGE, 1.6)
	_cheer(-6.0)
	_save_career(false)
	hud.set_goals(_goal_lines())


func _career_banked(points: int, base: int, mult: int) -> void:
	score += points
	var big := points >= 2000
	hud.message("+%s" % StuntHUD._commas(points), "%s x%d" % [StuntHUD._commas(base), mult], PRUI.AMBER if big else Color.WHITE, 1.4)
	_trick_sound(big)
	for k in 2:
		var gid := "score%d" % (k + 1)
		if score >= int(tiers[k]) and not gid in _new_this_run:
			_new_this_run.append(gid)
			if not bool(_career_before.get("goals", {}).get(gid, false)):
				hud.message("SCORE %s!" % StuntHUD._commas(int(tiers[k])), "goal done" if k == 0 or BasherCareer.is_competition(level_id) else "goal done - the next park opens", PRUI.ORANGE, 2.2)
				_play("finish_win", -4.0)
	target_score = int(tiers[1]) if score >= int(tiers[0]) else int(tiers[0])
	hud.set_score(score, target_score)
	hud.set_goals(_goal_lines())


func _career_goals() -> Dictionary:
	var g: Dictionary = (_record.get("goals", {}) as Dictionary).duplicate()
	var all := true
	for ch in WORD:
		if not ch in letters:
			all = false
	if all:
		g["letters"] = true
	if hard_drive:
		g["hard_drive"] = true
	if laptop_total > 0 and laptops.size() >= laptop_total:
		g["laptops"] = true
	if str(career.get("objects", "")) != "" and objects.size() >= int(career.get("object_count", 5)):
		g["objects"] = true
	if score >= int(tiers[0]):
		g["score1"] = true
	if score >= int(tiers[1]):
		g["score2"] = true
	if signature_done and bool(career.get("signature", false)):
		g["signature"] = true
	return g


## The checklist: [[text, done], ...] for the HUD and the end screen.
func _goal_lines() -> Array:
	var g := _career_goals()
	var out: Array = []
	for goal in BasherCareer.goals_for(level_id, laptop_total):
		var t := str(goal.label)
		match str(goal.id):
			"letters":
				t = "S-C-A-L-E  %d/%d" % [letters.size(), WORD.length()]
			"laptops":
				t = "LAPTOPS  %d/%d" % [laptops.size(), laptop_total]
			"objects":
				t = "%s  %d/%d" % [str(career.objects), mini(objects.size(), int(career.object_count)), int(career.object_count)]
		out.append([t, bool(g.get(str(goal.id), false))])
	return out


func _save_career(end_of_run: bool) -> void:
	var rec := BasherCareer.record(level_id)
	rec["letters"] = letters.duplicate()
	rec["laptops"] = laptops.duplicate()
	rec["hard_drive"] = hard_drive
	rec["objects"] = objects.duplicate()
	rec["laptop_total"] = laptop_total
	rec["goals"] = _career_goals()
	if end_of_run:
		rec["best"] = maxi(int(rec.get("best", 0)), score)
		rec["best_combo"] = maxi(int(rec.get("best_combo", 0)), rig.best_combo)
		rec["runs"] = int(rec.get("runs", 0)) + 1
	BasherCareer.save()
	_record = rec


func _on_signature_career() -> void:
	if mode == BasherCareer.CAREER:
		_save_career(false)
		hud.set_goals(_goal_lines())


func _end_career() -> void:
	var i := BasherCareer.index_of(level_id)
	var gate_before := BasherCareer.gate_done(i)
	var best_before := int(_record.get("best", 0))
	_play("finish_win" if score >= int(tiers[0]) else "finish", -2.0)
	_save_career(true)
	var extra: Array[String] = []
	if not gate_before and BasherCareer.gate_done(i):
		extra = BasherCareer.unlock_lines(i)
	if score >= int(tiers[0]):
		_demo_earn(extra)
	end_lines = extra
	_career_summary(best_before, extra)


func _career_summary(best_before: int, extra: Array[String]) -> void:
	var p := _end_panel("TIME'S UP", Rect2(400, 70, 800, 760))
	var lines := [
		["SCORE", StuntHUD._commas(score) + ("   NEW BEST!" if score > best_before else "")],
		["PERSONAL BEST", StuntHUD._commas(maxi(best_before, score))],
		["BEST COMBO", StuntHUD._commas(rig.best_combo)],
	]
	var y := 108.0
	for ln in lines:
		_row(p, str(ln[0]), str(ln[1]), y, 28)
		y += 42.0
	var head := PRUI.label(p, "GOALS", 24, "heavy", PRUI.AMBER)
	head.position = Vector2(60, y + 6)
	y += 42.0
	var g := _goal_lines()
	var before: Dictionary = _career_before.get("goals", {})
	var ids := BasherCareer.goals_for(level_id, laptop_total)
	for k in g.size():
		var done := bool(g[k][1])
		var fresh := done and not bool(before.get(str(ids[k].id), false))
		_row(p, str(g[k][0]), ("NEW!" if fresh else "DONE") if done else "not yet", y, 24, PRUI.ORANGE if done else Color.WHITE)
		y += 34.0
	for ln in extra:
		var l := PRUI.label(p, ln, 28, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
		l.size = Vector2(800, 36)
		l.position = Vector2(0, y + 6)
		y += 38.0
	_end_buttons(p, Vector2(160, 680))


# ------------------------------------------------------------ competition
## The medal ladder for the HUD: [[text, reached], ...].
func _medal_lines() -> Array:
	var out: Array = []
	var m: Array = career.get("medals", [])
	for k in m.size():
		out.append(["%s  %s" % [str(BasherCareer.MEDALS[k]).to_upper(), StuntHUD._commas(int(m[k]))], score >= int(m[k])])
	return out


func _medal_line() -> String:
	var m: Array = career.get("medals", [])
	for k in m.size():
		if score < int(m[k]):
			return "%s %s" % [str(BasherCareer.MEDALS[k]).to_upper(), StuntHUD._commas(int(m[k]))]
	return "GOLD!"


func _comp_banked(points: int, base: int, mult: int, names: Array) -> void:
	var after := BasherCareer.apply_repetition(points, base, names, _combo_pts, repeats)
	score += after
	var big := after >= 2000
	var sub := "%s x%d" % [StuntHUD._commas(base), mult]
	if after < points:
		sub += "   repeats -%s" % StuntHUD._commas(points - after)
	hud.message("+%s" % StuntHUD._commas(after), sub, PRUI.AMBER if big else Color.WHITE, 1.4)
	_trick_sound(big)
	var medal_before := BasherCareer.medal_for(level_id, score - after)
	var medal := BasherCareer.medal_for(level_id, score)
	if medal != medal_before:
		hud.message("%s!" % medal.to_upper(), "%s banked" % StuntHUD._commas(score), BasherCareer.MEDAL_COLORS[medal], 2.2)
		_play("finish_win", -4.0)
	hud.set_score(score, target_score)
	hud.set_target_text(_medal_line())
	if medal != medal_before:
		hud.set_goals(_medal_lines())


func _bail_penalty(reason: String) -> void:
	if _penalty_frame == Engine.get_physics_frames():
		return
	_penalty_frame = Engine.get_physics_frames()
	bails += 1
	var lose := mini(BasherCareer.BAIL_PENALTY, score)
	score -= lose
	penalties += lose
	hud.set_score(score, target_score)
	hud.set_target_text(_medal_line())
	hud.set_goals(_medal_lines())
	hud.message(reason, "combo lost   -%s" % StuntHUD._commas(BasherCareer.BAIL_PENALTY), Color(1, 0.35, 0.25), 1.4)


## A bail with no combo going still costs the points.
func _on_car_bailed() -> void:
	if running and mode == BasherCareer.COMPETITION:
		_bail_penalty("BAIL")


func _end_competition() -> void:
	var judges := BasherCareer.judges(level_id, score)
	var board := BasherCareer.leaderboard(level_id, score)
	var medal := BasherCareer.medal_for(level_id, score)
	if story:
		# (Nov 25) A Story boss's competition: nothing into Career's save;
		# Gold and above the boss wins (and unlocks them); "Continue" takes
		# you back to the park for their lines.
		var line := BasherStory.comp_done(level_id, score, medal)
		var extra: Array[String] = []
		if line != "":
			extra.append(line)
		_play("finish_win" if medal != "" else "finish", -2.0)
		_medal_screen(judges, board, medal, extra)
		return
	var lines := BasherCareer.record_competition(level_id, score, int(board.place))
	_boss_say("win" if BasherCareer.beats_boss(level_id, score, medal) else "lost")
	if medal != "":
		_demo_earn(lines)
	end_lines = lines
	_record = BasherCareer.record(level_id)
	_play("finish_win" if medal != "" else "finish", -2.0)
	_medal_screen(judges, board, medal, lines)


## (Nov 25, the story session's Grey lines) Career's Cheshire competition:
## Grey says one of three lines as the run starts, and on the results
## (beaten or not); never the same take twice running.
static var _boss_last := {}


func _boss_say(moment: String) -> void:
	if mode != BasherCareer.COMPETITION or story or BasherCareer.boss_of(level_id) != "grey":
		return
	var takes: Array = []
	for k in [1, 2, 3]:
		if k != int(_boss_last.get(moment, 0)):
			takes.append(k)
	var k: int = takes[randi() % takes.size()]
	_boss_last[moment] = k
	var id := "cheshire_grey_%s_%02d" % [moment, k]
	var path := "res://assets/sfx/voice/career/%s.ogg" % id
	if not ResourceLoader.exists(path):
		return
	TourVoice.ensure_buses()
	var p := AudioStreamPlayer.new()
	p.bus = TourVoice.BUS
	p.stream = load(path)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	var lines := BasherStory.lines("cheshire_grey_" + moment)
	var text := ""
	for l in lines:
		if str(l[3]).ends_with(id):
			text = str(l[2])
	if text != "" and hud:
		hud.message("GREY", text, Color(0.75, 0.85, 1.0), 3.5)


func _medal_screen(judges: Array[float], board: Dictionary, medal: String, extra: Array[String]) -> void:
	var p := _end_panel("RESULTS", Rect2(300, 50, 1000, 800))
	_row(p, "SCORE", StuntHUD._commas(score), 104, 30)
	if penalties > 0:
		_row(p, "BAILS", "%d   (-%s)" % [bails, StuntHUD._commas(penalties)], 144, 22, Color(1, 0.6, 0.5))
	# The three judges.
	for k in 3:
		var jp := PRUI.panel(p, Rect2(70 + k * 150, 190, 130, 110), PRUI.PANEL_HI, Color(1, 1, 1, 0.2))
		var jl := PRUI.label(jp, "JUDGE %d" % (k + 1), 18, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		jl.size = Vector2(130, 24)
		jl.position = Vector2(0, 8)
		var js := PRUI.label(jp, "%.1f" % judges[k], 52, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		js.size = Vector2(130, 64)
		js.position = Vector2(0, 34)
	# The medal.
	var mc: Color = BasherCareer.MEDAL_COLORS.get(medal, Color.WHITE)
	var mp := PRUI.panel(p, Rect2(560, 190, 370, 110), Color(mc.r * 0.25, mc.g * 0.25, mc.b * 0.25, 0.9), mc)
	var ml := PRUI.label(mp, ("%s MEDAL" % medal.to_upper()) if medal != "" else "NO MEDAL", 44, "display", mc, HORIZONTAL_ALIGNMENT_CENTER)
	ml.size = Vector2(370, 60)
	ml.position = Vector2(0, 10)
	var m: Array = career.medals
	var need := PRUI.label(mp, "B %s   S %s   G %s" % [StuntHUD._commas(int(m[0])), StuntHUD._commas(int(m[1])), StuntHUD._commas(int(m[2]))], 18, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	need.size = Vector2(370, 26)
	need.position = Vector2(0, 72)
	# The leaderboard.
	var head := PRUI.label(p, "LEADERBOARD  ·  YOU PLACED %s" % BasherCareer.ordinal(int(board.place)), 24, "heavy", PRUI.AMBER)
	head.position = Vector2(70, 320)
	var y := 360.0
	var rows: Array = board.rows
	for k in rows.size():
		var r: Dictionary = rows[k]
		var you := bool(r.get("you", false))
		var c := PRUI.ORANGE if you else Color.WHITE
		var a := PRUI.label(p, "%d.  %s%s" % [k + 1, str(r.name).to_upper(), "  (YOU)" if you else ""], 24, "heavy", c)
		a.position = Vector2(90, y)
		var b := PRUI.label(p, StuntHUD._commas(int(r.score)), 24, "heavy", c, HORIZONTAL_ALIGNMENT_RIGHT)
		b.size = Vector2(240, 30)
		b.position = Vector2(660, y)
		y += 34.0
	for ln in extra:
		var l := PRUI.label(p, ln, 28, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
		l.size = Vector2(1000, 36)
		l.position = Vector2(0, y + 8)
		y += 38.0
	_end_buttons(p, Vector2(260, 720))


# ------------------------------------------------------------ end screens (career / competition)
func _end_panel(title: String, rect: Rect2) -> Panel:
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
	var p := PRUI.panel(_overlay, rect, PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, title, 60, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(rect.size.x, 76)
	t.position = Vector2(0, 16)
	return p


func _row(p: Control, a_text: String, b_text: String, y: float, size: int, color := Color.WHITE) -> void:
	var a := PRUI.label(p, a_text, size, "heavy", PRUI.DIM if color == Color.WHITE else color)
	a.position = Vector2(60, y)
	var b := PRUI.label(p, b_text, size, "heavy", color, HORIZONTAL_ALIGNMENT_RIGHT)
	b.size = Vector2(360, size + 10)
	b.position = Vector2(p.size.x - 420, y)


func _end_buttons(p: Control, at: Vector2) -> void:
	var row := HBoxContainer.new()
	row.position = at
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	if story:
		var go := PRUI.menu_button(row, "Continue", 260.0)
		go.pressed.connect(func(): BasherStory.back_to_park())
		go.grab_focus()
		return
	var again := PRUI.menu_button(row, "Run it again", 220.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "Career", 220.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file(CAREER_SCENE))
	again.grab_focus()



# --- (Nov 20, Rauel) Racing's start and Grey's final 10 ----------------------
# design/basher-effects-launch-nov20.md: the charged launch and the perfect
# start, same rules as racing (RaceManager._charging, START_EARLY/LATE,
# Q12-Q16), with a bonus banked like a trick: LAUNCH +500 / PERFECT LAUNCH
# +1,000 (Q17/Q20/Q21/Q40). Grey's drone counts the last 10 s on his sign,
# following each player's car, a soft tick each second (Q22/Q24/Q28-Q30).

const LAUNCH_POINTS := 500
## Grey higher than in races: his tablet above the park's big messages.
const DRONE_LIFT := 2.5
const PERFECT_POINTS := 1000
var _gas_t := INF          # countdown time when the gas was first pressed
var _start_done := true
var _go_t := 0.0
var _count_drone: RaceDrone = null
var _final_drone: RaceDrone = null
var _final_shown := 0
var _show: BigComboShow = null


func _gas_held() -> bool:
	return Input.is_action_pressed(car.input_prefix + "accelerate")


## Gas pressed during "3" and still held (racing's rule).
func _charging() -> bool:
	return _gas_t > 2.0 and _gas_t <= 3.0 and _gas_held()


func _charge_tick(delta: float) -> void:
	if Input.is_action_just_pressed(car.input_prefix + "accelerate"):
		_gas_t = _countdown
	var charging := _charging()
	car.launch_charge = move_toward(car.launch_charge, 1.0, delta * 1.5) if charging else 0.0
	car.launch_rev = 1.0 if not charging and _gas_held() else 0.0


func _launch() -> void:
	var charged := _charging()
	car.launch_charge = 0.0
	car.launch_rev = 0.0
	_go_t = 0.0
	_start_done = false
	if charged:
		_start_done = true
		car.charged_start()
		_launch_bonus(false)
	elif _gas_t <= RaceManager.START_EARLY and _gas_held():
		_start_done = true
		car.start_boost()
		_launch_bonus(true)
	elif _gas_held():
		_start_done = true   # (held down too early: no boost)
	_gas_t = INF


## Gas first pressed just after GO still counts as a perfect start.
func _late_start() -> void:
	if _start_done:
		return
	_go_t += get_physics_process_delta_time()
	if _go_t > RaceManager.START_LATE:
		_start_done = true
	elif Input.is_action_just_pressed(car.input_prefix + "accelerate"):
		_start_done = true
		car.start_boost()
		_launch_bonus(true)


func _launch_bonus(perfect: bool) -> void:
	var pts := PERFECT_POINTS if perfect else LAUNCH_POINTS
	score += pts
	hud.set_score(score, target_score)
	hud.message("%s +%s" % ["PERFECT LAUNCH" if perfect else "LAUNCH", StuntHUD._commas(pts)], "", PRUI.ORANGE, 1.4)


## Grey comes back for the last 10 s, counting down on his sign.
func _final_ten() -> void:
	if time_left > 10.0 or time_left <= 0.0:
		return
	var n := int(ceil(time_left))
	if n == _final_shown:
		return
	_final_shown = n
	if not is_instance_valid(_final_drone):
		_final_drone = RaceDrone.show_final(car, n)
		_final_drone.lift = DRONE_LIFT
		_final_drone.basher = true
	else:
		_final_drone.set_final(n)
	_play("countdown", -10.0)
