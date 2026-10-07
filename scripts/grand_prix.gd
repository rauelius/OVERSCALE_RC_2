class_name GrandPrix
extends RefCounted
## Grand Prix mode (Rauel's design, Oct 7): five cups of five tracks, each
## cup harder than the last, every track used once. Inside a cup the easier
## tracks come first. Elite always ends at the Wadsworth Museum.
##
## A Grand Prix field is all 12 drivers: you plus the other 11. Six of them
## are real rivals (full pace); the other five are a step slower. One rival is
## your nemesis: they stay close to you and race you hardest. The field (who
## is a rival, the nemesis, everyone's car and colours) is picked when the
## cup starts and kept for all five races.
##
## Points after every race (Mario Kart style, 12 racers), most points after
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
		"blurb": "The hardest five, ending in the Wadsworth Museum's void."},
]
const POINTS := [15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
const RIVALS := 6
const FILE := "user://grand_prix.cfg"
## The slower half of the field: how much of their normal pace they get.
const FILLER_PACE := 0.93
const FILLER_SKILL := 0.9
## The whole field gets quicker cup by cup (top speed and boost speed).
const CUP_PACE := [0.97, 0.99, 1.0, 1.02, 1.04]


static func pace() -> float:
	return float(CUP_PACE[clampi(cup, 0, CUP_PACE.size() - 1)])

static var active := false
static var cup := 0
static var race := 0               # 0..4: which track of the cup is next
static var points := {}            # driver id ("you" = the player) -> points
static var field: Array = []       # [{id, rival, nemesis, car, paint}] for the 11 AI drivers
static var nemesis := ""
static var last_results: Array = []   # [{id, name, place, points}] of the race just run
static var _rng := RandomNumberGenerator.new()


## Starts a cup: picks the rivals, the nemesis and everyone's car.
static func start(cup_index: int) -> void:
	active = true
	cup = cup_index
	race = 0
	points = {"you": 0}
	last_results = []
	if OS.has_environment("GP_SEED"):
		_rng.seed = int(OS.get_environment("GP_SEED"))
	else:
		_rng.randomize()
	var mine: String = str(Roster.DRIVERS[Roster.selected].id) if Roster.selected >= 0 else ""
	var others: Array = []
	for d in Roster.DRIVERS:
		if d.id != mine:
			others.append(d)
	_shuffle(others)
	field = []
	var car_uses := {}
	if Garage.selected >= 0:
		car_uses[Garage.selected] = 1
	for i in others.size():
		var d: Dictionary = others[i]
		var pool: Array = d.cars
		var ci := Garage.index_of(str(pool[_rng.randi() % pool.size()]))
		var used := int(car_uses.get(ci, 0))
		var paints := Garage.paints_of(Garage.CARS[ci])
		car_uses[ci] = used + 1
		field.append({"id": d.id, "rival": i < RIVALS, "nemesis": i == 0, "car": ci, "paint": paints[used % paints.size()]})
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
	out.sort_custom(func(a, b): return a.points > b.points if a.points != b.points else (a.id == "you"))
	return out


static func player_rank() -> int:
	var s := standings()
	for i in s.size():
		if s[i].id == "you":
			return i + 1
	return s.size()


static func display_name(id: String) -> String:
	if id == "you":
		return "You"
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
	var best := int(cfg.get_value("best", key, 99))
	if rank < best:
		cfg.set_value("best", key, rank)
		cfg.save(FILE)
	active = false


## Best finish in a cup so far (0 = never finished).
static func best_rank(cup_index: int) -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var v := int(cfg.get_value("best", CUPS[cup_index].id, 0))
	return v


static func trophy_name(rank: int) -> String:
	return ["", "GOLD", "SILVER", "BRONZE"][rank] if rank >= 1 and rank <= 3 else ""


static func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
