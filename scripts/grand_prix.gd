class_name GrandPrix
extends RefCounted
## Grand Prix mode (Rauel's design, Oct 7): five cups of five tracks, each
## cup harder than the last, every track used once. Inside a cup the easier
## tracks come first. Elite always ends at the GumsWorth Museum.
##
## A Grand Prix field is 10 drivers: you plus 9 of the other 11. Six of
## them are real rivals (full pace); the other three are a step slower. One rival is
## your nemesis: they stay close to you and race you hardest. Split screen,
## the field is 8 (players included) with 4 rivals. The field (who
## is a rival, the nemesis, everyone's car and colours) is picked when the
## cup starts and kept for all five races.
##
## Points after every race (Mario Kart style), most points after
## five races wins the cup. Trophies: 1st gold, 2nd silver, 3rd bronze.
## Best finish per cup is saved in user://grand_prix.cfg.

const CUPS := [
	{"id": "initiate", "name": "Initiate Cup", "tracks": ["berlin_turnpike", "backyard_canyon", "clintons_crossing", "hammonasset_beach", "meriden_square"],
		"blurb": "Three easy ones to warm up, then two with teeth."},
	{"id": "aspirant", "name": "Aspirant Cup", "tracks": ["dirt_stadium", "mystic_aquarium", "meriden_city_hall", "captain_kidd", "powder_ridge"],
		"blurb": "Two easy openers, then the hazards start to bite."},
	{"id": "contender", "name": "Contender Cup", "tracks": ["zen_leaf", "intl_silver", "jeremy_swamp_road", "jesters_courtyard", "foxwood_casino"],
		"blurb": "One breather, then four tracks that fight back."},
	{"id": "champion", "name": "Champion Cup", "tracks": ["hubbard_park", "greenwich_pantheon", "elm_city_spiral", "cheshire_cliffs", "gillette_castle"],
		"blurb": "No easy tracks left: long, high and dangerous."},
	{"id": "elite", "name": "Elite Cup", "tracks": ["dudleytown", "mw_hospital", "falcon_field", "i84_waterbury", "wadsworth_museum"],
		"blurb": "The hardest five, ending in the GumsWorth Museum's void."},
]
const POINTS := [15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
## AI racers who race flat out (the nemesis among them); the rest are
## fillers at FILLER_PACE. (6 of 9 until Oct 20; 3 of 5 now.)
const RIVALS := 3
## Racers in a Grand Prix field, you included (Oct 20, Rauel: 6, for
## performance; it was 10 since Oct 7, 12 before). The drivers left over sit
## the cup out. (Dec 7, Rauel Q1/Q2: 8, split screen too; the 2 extra are
## FODDER.)
const FIELD_SIZE := 8
## Split screen (2 to 4 players): the whole field, players included.
const MULTI_FIELD_SIZE := 8
## (Dec 7, Rauel Q4-Q18) The 2 cars past the old six: "fodder", cheap and
## slow. Random from the roster each cup (Q4), 88% pace (Q5), never a
## rival or the nemesis (Q12), places and points like anyone (Q13), no
## rubber band (Q18). RaceManager starts them just ahead of you (Q15).
const FODDER := 2
const FODDER_PACE := 0.88
## The field before the fodder was added: the cars that keep their full AI.
const CORE_FIELD := 6
const FILE := "user://grand_prix.cfg"
## The slower half of the field: how much of their normal pace they get.
const FILLER_PACE := 0.93
const FILLER_SKILL := 0.9
## The whole field gets quicker cup by cup (top speed and boost speed).
const CUP_PACE := [0.97, 0.99, 1.0, 1.02, 1.04]


## Racers in this Grand Prix, players included (split screen: fewer, since
## every extra view draws the whole track again).
static func field_size() -> int:
	return FIELD_SIZE if not _players().multi() else MULTI_FIELD_SIZE


static func rivals() -> int:
	return mini(RIVALS, field_size() - _players().count() - fodder_count())


## How many fodder cars this field has (the cars past CORE_FIELD).
static func fodder_count() -> int:
	return clampi(field_size() - CORE_FIELD, 0, FODDER)


## The points key for player i: "you" alone; "p1".."p4" split screen.
static func human_id(i: int) -> String:
	return "you" if not _players().multi() else "p%d" % (i + 1)


static func is_human(id: String) -> bool:
	return id == "you" or (id.length() == 2 and id.begins_with("p") and id[1].is_valid_int())


## The Players autoload (looked up, not named: tools that run as a script
## load this class before the autoloads exist).
static func _players() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Players")


static func pace() -> float:
	return float(CUP_PACE[clampi(cup, 0, CUP_PACE.size() - 1)])

static var active := false
static var cup := 0
static var race := 0               # 0..4: which track of the cup is next
static var points := {}            # driver id ("you" = the player) -> points
static var field: Array = []       # [{id, rival, nemesis, fodder, car, paint}] for the AI drivers
static var nemesis := ""
static var last_results: Array = []   # [{id, name, place, points}] of the race just run
static var _rng := RandomNumberGenerator.new()
## (Dec 7, Rauel Q26) This cup is raced in Mirror Mode: its result is saved
## apart from the normal one ("best_mirror" / "freakin_mirror").
static var mirror := false


## Starts a cup: picks the rivals, the nemesis and everyone's car.
static func start(cup_index: int) -> void:
	active = true
	cup = cup_index
	race = 0
	mirror = RaceSetup.mirror and MirrorView.unlocked() and not StoryRacing.active
	points = {}
	for i in _players().count():
		points[human_id(i)] = 0
	last_results = []
	if OS.has_environment("GP_SEED"):
		_rng.seed = int(OS.get_environment("GP_SEED"))
	else:
		_rng.randomize()
	var mine: Array = [str(Roster.DRIVERS[Roster.selected].id) if Roster.selected >= 0 else ""]
	if _players().multi():
		for sl in _players().slots:
			mine.append(str(Roster.DRIVERS[int(sl.driver)].id))
	var others: Array = []
	for d in Roster.DRIVERS:
		if not d.id in mine:
			others.append(d)
	_shuffle(others)
	field = []
	var car_uses := {}
	if Garage.selected >= 0:
		car_uses[Garage.selected] = 1
	if _players().multi():
		car_uses = {}
		for sl in _players().slots:
			car_uses[int(sl.car)] = int(car_uses.get(int(sl.car), 0)) + 1
	others = others.slice(0, field_size() - _players().count())
	for i in others.size():
		var d: Dictionary = others[i]
		var pool: Array = d.cars
		var ci := Garage.index_of(str(pool[_rng.randi() % pool.size()]))
		var used := int(car_uses.get(ci, 0))
		var paints := Garage.paints_of(Garage.CARS[ci])
		car_uses[ci] = used + 1
		# (Dec 7) The last FODDER of the shuffled drivers are the fodder.
		var fod := i >= others.size() - fodder_count()
		field.append({"id": d.id, "rival": i < rivals() and not fod, "nemesis": i == 0 and not fod, "fodder": fod, "car": ci, "paint": paints[used % paints.size()]})
		points[d.id] = 0
	nemesis = str(field[0].id)
	_shuffle(field)    # so the nemesis isn't always on the same grid slot


static func current_cup() -> Dictionary:
	return CUPS[cup]


static func track_id() -> String:
	return str(CUPS[cup].tracks[race])


static func is_last_race() -> bool:
	return race >= 4


## Called by the RaceManager when the race is over: `order` is every racer
## from first to last as [{id, name}] (id "you" for the player).
static func record_race(order: Array) -> void:
	last_results = []
	for i in order.size():
		var id := str(order[i].id)
		var p: int = POINTS[i] if i < POINTS.size() else 0
		points[id] = int(points.get(id, 0)) + p
		last_results.append({"id": id, "name": str(order[i].name), "place": i + 1, "points": p})


## Everyone by points, best first: [{id, name, points}].
static func standings() -> Array:
	var out: Array = []
	for id in points:
		out.append({"id": id, "name": display_name(id), "points": int(points[id])})
	out.sort_custom(func(a, b): return a.points > b.points if a.points != b.points else (is_human(a.id) and not is_human(b.id)))
	return out


## Your place in the cup (split screen: the best-placed player's).
static func player_rank() -> int:
	var s := standings()
	for i in s.size():
		if is_human(str(s[i].id)):
			return i + 1
	return s.size()


static func display_name(id: String) -> String:
	if id == "you":
		return "You"
	if is_human(id):
		return _players().label(int(id.substr(1)) - 1)
	var d := Roster.driver(id)
	return str(d.get("first", "")) if str(d.get("first", "")) != "" else str(d.get("last", id))


## On to the next track (false when the cup is over).
static func advance() -> bool:
	race += 1
	return race < 5


static func finish_cup() -> void:
	var rank := player_rank()
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var key: String = CUPS[cup].id
	var sfx := "_mirror" if mirror else ""
	var best := int(cfg.get_value("best" + sfx, key, 99))
	if rank < best:
		cfg.set_value("best" + sfx, key, rank)
	# (Nov 18) The Freakin Hard badge: the cup won on Freakin Hard (Story
	# cups count too; a boss race isn't the cup).
	if rank == 1 and RaceDifficulty.level() == RaceDifficulty.FREAKIN and not (StoryRacing.active and StoryRacing.boss_race):
		cfg.set_value("freakin" + sfx, key, true)
	cfg.save(FILE)
	active = false


## Best finish in a cup so far (0 = never finished). `in_mirror`: the
## Mirror Mode result (Dec 7, Q26), kept apart.
static func best_rank(cup_index: int, in_mirror := false) -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var v := int(cfg.get_value("best_mirror" if in_mirror else "best", CUPS[cup_index].id, 0))
	return v


## Won on Freakin Hard (the badge on the cup list).
static func freakin_badge(cup_index: int, in_mirror := false) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return bool(cfg.get_value("freakin_mirror" if in_mirror else "freakin", CUPS[cup_index].id, false))


static func trophy_name(rank: int) -> String:
	return ["", "GOLD", "SILVER", "BRONZE"][rank] if rank >= 1 and rank <= 3 else ""


static func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
