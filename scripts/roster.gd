class_name Roster
extends RefCounted
## The drivers (Rauel's launch 12) and who can drive what. From
## "Character and Car Assignments" and the Character Roster Matrix.
##
## A driver is the car's personality: their four stats (1-10) tune whatever
## car they're in (see DriverTune). Each driver has two vehicles of their
## own (Oct 10, Rauel): a Car and a Truck from his models of his RC cars.
## Drivers whose pair hasn't arrived yet keep two of their old roster cars
## as stand-ins (the old roster and the classics are retired bonus cars,
## see Garage). Light / Medium / Heavy is a car's hidden class: it changes
## the feel, but the menus never show it.
##
## Art per driver lives in assets/ui/drivers/<id>_portrait.png,
## _portrait_sel.png, _plate.png and _victory.png.

const DRIVERS := [
	{"id": "anthony", "first": "Anthony", "last": "Viento", "archetype": "Technical Tuner", "skill": "Advanced",
		"control": 10, "drift": 6, "boost": 8, "speed": 8, "bias": "Precision acceleration",
		"blurb": "A gearhead's tune: instant response, hard drive out of corners and no slop.",
		"cars": ["anthony_car", "anthony_truck"]},
	{"id": "olivia", "first": "Olivia", "last": "Studebaker", "archetype": "Precision / Engineering", "skill": "Expert",
		"control": 10, "drift": 7, "boost": 7, "speed": 9, "bias": "Ultra-precise steering",
		"blurb": "Surgically exact and very fast in skilled hands. Sloppy steering shows.",
		"cars": ["dedrat_3zo", "luminal_vanta"]},
	{"id": "samantha", "first": "Samantha", "last": "Springer", "archetype": "Balanced Athlete", "skill": "Beginner",
		"control": 8, "drift": 8, "boost": 8, "speed": 8, "bias": "All-round consistency",
		"blurb": "A natural behind the wheel. Smooth, adaptable and always racing with a smile.",
		"cars": ["anchor_bango", "fight_607"]},
	{"id": "tyrone", "first": "Tyrone", "last": "Barrens", "archetype": "Flow / Drift", "skill": "Beginner",
		"control": 7, "drift": 10, "boost": 7, "speed": 8, "bias": "Natural drift recovery",
		"blurb": "Pure flow. The car rotates on its own and drifting just feels right.",
		"cars": ["frumpline_boo", "needle_breaker"]},
	{"id": "tabitha", "first": "Tabitha", "last": "Summers", "archetype": "Defensive Grip", "skill": "Intermediate",
		"control": 10, "drift": 5, "boost": 6, "speed": 7, "bias": "Line holding",
		"blurb": "Planted and grippy. She holds her line and refuses to be moved.",
		"cars": ["grande_galaria", "aes_suvern"]},
	{"id": "casandra", "first": "Casandra", "last": "Estlewood", "archetype": "Knife-Edge Burst", "skill": "Expert",
		"control": 7, "drift": 9, "boost": 10, "speed": 8, "bias": "Short burst power",
		"blurb": "Explosive response and aggressive rotation. Little forgiveness once you commit.",
		"cars": ["casandra_car", "casandra_truck"]},
	{"id": "chase", "first": "Chase", "last": "Wright", "archetype": "Adaptable / Recovery", "skill": "Beginner",
		"control": 8, "drift": 7, "boost": 7, "speed": 7, "bias": "Comeback handling",
		"blurb": "No crippling weakness, and unusually good at recovering from mistakes.",
		"cars": ["anchor_bango", "fight_607"]},
	{"id": "amelia", "first": "Amelia", "last": "Winters", "archetype": "Lightweight / Nimble", "skill": "Beginner",
		"control": 8, "drift": 8, "boost": 6, "speed": 7, "bias": "Fast recovery",
		"blurb": "Light, friendly and easy to save when a line goes wrong.",
		"cars": ["amelia_car", "amelia_truck"]},
	{"id": "vincenzo", "first": "Vincenzo", "last": "Viento", "archetype": "Aggressive Speed", "skill": "Advanced",
		"control": 7, "drift": 7, "boost": 9, "speed": 10, "bias": "Front-running momentum",
		"blurb": "The most assertive fast tune on the grid. He expects to be in front.",
		"cars": ["luminal_vanta", "ultruis_extremis"]},
	{"id": "snakes", "first": "", "last": "Snakes", "archetype": "Trickster / Unorthodox", "skill": "Advanced",
		"control": 6, "drift": 9, "boost": 8, "speed": 7, "bias": "Item / route trickery",
		"blurb": "Strange at first. Learn its hidden strengths and it bites.",
		"cars": ["speedies_satin_7", "rock_creeper"]},
	{"id": "wilson", "first": "Wilson", "last": "Firestone", "archetype": "Strategist / Momentum", "skill": "Intermediate",
		"control": 8, "drift": 6, "boost": 8, "speed": 7, "bias": "Boost efficiency",
		"blurb": "Rewards planning: reliable pace and clever use of boost over pure reflex.",
		"cars": ["grande_galaria", "filther_freinhert"]},
	{"id": "noah", "first": "Noah", "last": "Winters", "archetype": "Heavy / Honest Power", "skill": "Beginner",
		"control": 8, "drift": 4, "boost": 8, "speed": 7, "bias": "Contact stability",
		"blurb": "Big, strong and dependable. Easy to understand, hard to push around.",
		"cars": ["monstru_demoth", "aes_suvern"]},
]

const FILE := "user://settings.cfg"

## Index into DRIVERS of the player's driver.
static var selected := -1


static func driver(id: String) -> Dictionary:
	for d in DRIVERS:
		if d.id == id:
			return d
	return DRIVERS[0]


static func index_of(id: String) -> int:
	for i in DRIVERS.size():
		if DRIVERS[i].id == id:
			return i
	return 0


## "Samantha Springer" (or just "Snakes").
static func full_name(d: Dictionary) -> String:
	return (str(d.first) + " " + str(d.last)).strip_edges()


static func load_choice() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return index_of(cfg.get_value("garage", "driver", "samantha"))


static func choose(index: int) -> void:
	selected = posmod(index, DRIVERS.size())
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "driver", DRIVERS[selected].id)
	cfg.save(FILE)


static func current() -> Dictionary:
	if selected < 0:
		selected = load_choice()
	return DRIVERS[selected]


static func art(d: Dictionary, kind: String) -> Texture2D:
	var path := "res://assets/ui/drivers/%s_%s.png" % [d.id, kind]
	return load(path) if ResourceLoader.exists(path) else null
