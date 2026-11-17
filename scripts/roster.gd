class_name Roster
extends RefCounted
## The drivers (Rauel's launch 12, and since Oct 29 his six new ones) and who can drive what. From
## "Character and Car Assignments" and the Character Roster Matrix.
##
## A driver is the car's personality: their four stats (1-10) tune whatever
## car they're in (see DriverTune). Each driver has two vehicles of their
## own (Oct 10-11, Rauel): a Car and a Truck from his models of his RC
## cars. The old roster and the classics are retired bonus cars (see
## Garage); a driver can list an old car as a stand-in if ever needed. Light / Medium / Heavy is a car's hidden class: it changes
## the feel, but the menus never show it.
##
## Art per driver lives in assets/ui/drivers/<id>_portrait.png,
## _portrait_sel.png, _plate.png and _victory.png.

## Everyone, the launch 12 first. (Oct 31, Rauel's Oct 28 plan) Samantha,
## Olivia, Casandra, Wilson and Snakes are "locked" too: the Racing Story
## Mode's cup bosses, unlocked by beating them ("unlock" says how; the 7
## starters are the rest of the launch 12). (Oct 29) Rauel's six new drivers come
## after them, "locked": they show only once unlocked (Roster.unlock, saved
## in user://unlocks.cfg; the unlock events come with their story modes) or
## in the developer build (Edition.is_dev: the game run from Godot). Their
## stats, archetypes, skill levels and biases are Claude's suggestions until
## Rauel sets them; the blurbs come from his story doc (design/overall-story.md).
## "stand_in": whose Battlesville and Basher Park specials they borrow until
## Rauel designs their own (Oct 29; the HUD and menus show the borrowed one).
const ALL := [
	{"id": "anthony", "first": "Anthony", "last": "Viento", "archetype": "Technical Tuner", "skill": "Advanced",
		"control": 10, "drift": 6, "boost": 8, "speed": 8, "bias": "Precision acceleration",
		"blurb": "A gearhead's tune: instant response, hard drive out of corners and no slop.",
		"cars": ["anthony_car"]},
	{"id": "olivia", "first": "Olivia", "last": "S.", "archetype": "Precision / Engineering", "skill": "Expert",
		"control": 10, "drift": 7, "boost": 7, "speed": 9, "bias": "Ultra-precise steering",
		"blurb": "Surgically exact and very fast in skilled hands. Sloppy steering shows.",
		"cars": ["olivia_car"], "locked": true, "unlock": "Beat her in Racing Story Mode: the Aspirant Cup"},
	{"id": "samantha", "first": "Samantha", "last": "Springer", "archetype": "Balanced Athlete", "skill": "Beginner",
		"control": 8, "drift": 8, "boost": 8, "speed": 8, "bias": "All-round consistency",
		"blurb": "A natural behind the wheel. Smooth, adaptable and always racing with a smile.",
		"cars": ["samantha_car"], "locked": true, "unlock": "Beat her in Racing Story Mode: the Initiate Cup"},
	{"id": "tyrone", "first": "Tyrone", "last": "Barrens", "archetype": "Flow / Drift", "skill": "Beginner",
		"control": 7, "drift": 10, "boost": 7, "speed": 8, "bias": "Natural drift recovery",
		"blurb": "Pure flow. The car rotates on its own and drifting just feels right.",
		"cars": ["tyrone_car"]},
	{"id": "tabitha", "first": "Tabitha", "last": "Summers", "archetype": "Defensive Grip", "skill": "Intermediate",
		"control": 10, "drift": 5, "boost": 6, "speed": 7, "bias": "Line holding",
		"blurb": "Planted and grippy. She holds her line and refuses to be moved.",
		"cars": ["tabitha_car"]},
	{"id": "casandra", "first": "Casandra", "last": "Estlewood", "archetype": "Knife-Edge Burst", "skill": "Expert",
		"control": 7, "drift": 9, "boost": 10, "speed": 8, "bias": "Short burst power",
		"blurb": "Explosive response and aggressive rotation. Little forgiveness once you commit.",
		"cars": ["casandra_car"], "locked": true, "unlock": "Beat her in Racing Story Mode: the Contender Cup"},
	{"id": "chase", "first": "Chase", "last": "Wright", "archetype": "Adaptable / Recovery", "skill": "Beginner",
		"control": 8, "drift": 7, "boost": 7, "speed": 7, "bias": "Comeback handling",
		"blurb": "No crippling weakness, and unusually good at recovering from mistakes.",
		"cars": ["chase_car"]},
	{"id": "amelia", "first": "Amelia", "last": "Winters", "archetype": "Lightweight / Nimble", "skill": "Beginner",
		"control": 8, "drift": 8, "boost": 6, "speed": 7, "bias": "Fast recovery",
		"blurb": "Light, friendly and easy to save when a line goes wrong.",
		"cars": ["amelia_car"]},
	{"id": "vincenzo", "first": "Vincenzo", "last": "Viento", "archetype": "Aggressive Speed", "skill": "Advanced",
		"control": 7, "drift": 7, "boost": 9, "speed": 10, "bias": "Front-running momentum",
		"blurb": "The most assertive fast tune on the grid. He expects to be in front.",
		"cars": ["vincenzo_car"]},
	{"id": "snakes", "first": "", "last": "Snakes", "archetype": "Trickster / Unorthodox", "skill": "Advanced",
		"control": 6, "drift": 9, "boost": 8, "speed": 7, "bias": "Item / route trickery",
		"blurb": "Strange at first. Learn its hidden strengths and it bites.",
		"cars": ["snakes_car"], "locked": true, "unlock": "Beat him in Racing Story Mode: the Elite Cup"},
	{"id": "wilson", "first": "Wilson", "last": "F.", "archetype": "Strategist / Momentum", "skill": "Intermediate",
		"control": 8, "drift": 6, "boost": 8, "speed": 7, "bias": "Boost efficiency",
		"blurb": "Rewards planning: reliable pace and clever use of boost over pure reflex.",
		"cars": ["wilson_car"], "locked": true, "unlock": "Beat him in Racing Story Mode: the Champion Cup"},
	{"id": "noah", "first": "Noah", "last": "Winters", "archetype": "Heavy / Honest Power", "skill": "Beginner",
		"control": 8, "drift": 4, "boost": 8, "speed": 7, "bias": "Contact stability",
		"blurb": "Big, strong and dependable. Easy to understand, hard to push around.",
		"cars": ["noah_car"]},
	# (Oct 29) Rauel's new drivers. Stats: suggestions (see above).
	{"id": "thenny", "first": "", "last": "T-Henny", "archetype": "Showboat / Chaos", "skill": "Intermediate",
		"control": 6, "drift": 9, "boost": 8, "speed": 8, "bias": "Style over safety",
		"blurb": "Every lap is a performance. Big slides, big poses, and somehow it works.",
		"cars": ["thenny_car"], "locked": true, "stand_in": "tyrone"},
	{"id": "eliza", "first": "Eliza", "last": "Viento", "archetype": "Heavy / Bulldozer", "skill": "Advanced",
		"control": 6, "drift": 5, "boost": 8, "speed": 9, "bias": "Shoves everything aside",
		"blurb": "Head of El Viento Financial. Slow to turn, impossible to stop, and never without her iced coffee.",
		"cars": ["eliza_car"], "locked": true, "stand_in": "noah", "unlock": "Beat her in BattlesVille: Level 4 of the Connecticut Tour or Story Mode"},
	{"id": "shen", "first": "Shen", "last": "Viento", "archetype": "Showman / Trickster", "skill": "Expert",
		"control": 8, "drift": 9, "boost": 9, "speed": 8, "bias": "Quick and slippery",
		"blurb": "Head of El Viento Technics and the host of Battlesville. Charming, quick, and never quite what he seems.",
		"cars": ["shen_car"], "locked": true, "stand_in": "olivia", "unlock": "Win BattlesVille: beat Level 8 of the Connecticut Tour or Story Mode"},
	{"id": "lucius_jozi", "first": "Lucius & Jozi", "last": "Viento", "archetype": "Power Couple / Teamwork", "skill": "Advanced",
		"control": 9, "drift": 7, "boost": 8, "speed": 8, "bias": "Steady under pressure",
		"blurb": "Husband and wife, one car. Lucius runs the numbers; Jozi brought Wheel-Ball from PahVahl.",
		"cars": ["lucius_jozi_car"], "locked": true, "stand_in": "casandra"},
	{"id": "saint_germain", "first": "", "last": "St. Germain", "archetype": "Perfect", "skill": "Expert",
		"control": 10, "drift": 10, "boost": 10, "speed": 10, "bias": "Best at everything",
		"blurb": "A mysterious man, far older than he looks, fascinated by how far people have come. Beat him to earn him.",
		"cars": ["saint_germain_car"], "locked": true, "stand_in": "chase"},
	{"id": "vice_dean", "first": "Vice Dean", "last": "Starmer", "archetype": "Theatrical Tyrant", "skill": "Intermediate",
		"control": 7, "drift": 7, "boost": 8, "speed": 8, "bias": "Loud and aggressive",
		"blurb": "Vice Dean of Academic Operations & Chaos Management at Orangeside Community College. Equal parts intimidating and silly.",
		"cars": ["vice_dean_car"], "locked": true, "stand_in": "wilson"},
	# (Nov 3, Rauel) Winona White, owner of Summers Brew. Stats, archetype and
	# bias: Claude's suggestions, approved. Until her pixel sprites exist the
	# race screens use Tabitha's (her stand-in, PixelActor), as do her specials.
	{"id": "winona", "first": "Winona", "last": "White", "archetype": "Drifter / Rhythm", "skill": "Intermediate",
		"control": 7, "drift": 8, "boost": 7, "speed": 6, "bias": "Chains drifts into boosts",
		"blurb": "Owner of Summers Brew. Warm, bright and quietly in charge: the water's always hot before you arrive, and she drifts like she's keeping time.",
		"cars": ["winona_car"], "locked": true, "stand_in": "tabitha", "unlock": "Win the Wheel-Ball story, then get 5 stars on any Music Lounge song"},
	# (Nov 5, Rauel) Mr. E and Grey Elwin, secret drivers (never named
	# before they join): see SECRET_UNLOCKS. Stats, archetypes, traits, cars and
	# unlocks: Rauel's; skill and blurbs: Claude's drafts. Until their pixel
	# sprites exist the race screens (and their specials) use the stand-ins'.
	{"id": "mr_e", "first": "", "last": "Mr. E", "archetype": "Inventor / Speed", "skill": "Advanced",
		"control": 6, "drift": 6, "boost": 8, "speed": 8, "bias": "Boost pads charge more",
		"blurb": "Casandra's tech genius. He swapped most of himself for machinery, built Rob-E in an afternoon, and rates the universe two out of ten. Bing Bang Wahzoom.",
		"cars": ["mr_e_car"], "locked": true, "stand_in": "olivia", "secret": true},
	{"id": "grey", "first": "Grey", "last": "Elwin", "archetype": "Precise / Support", "skill": "Intermediate",
		"control": 8, "drift": 7, "boost": 6, "speed": 6, "bias": "Steady under hits",
		"blurb": "Vincenzo's assistant, and the closest thing he has to a conscience. Calm, observant, and says less than he knows. His review of most things: pretty good.",
		"cars": ["grey_car"], "locked": true, "stand_in": "vincenzo", "secret": true},
]

## The drivers in the game now: everyone not locked, plus the locked ones
## unlocked or in the developer build. Menus, AI fields and saves use this;
## the art sheets go by ALL (art_index), so the order never shifts.
static var DRIVERS: Array = _available()
const UNLOCKS := "user://unlocks.cfg"


static func _available() -> Array:
	var out: Array = []
	var cfg := ConfigFile.new()
	cfg.load(UNLOCKS)
	for d in ALL:
		# (The Demo leaves locked drivers' cars and art out, so an unlock saved
		# by the full game doesn't count there.)
		var saved := bool(cfg.get_value("drivers", str(d.id), false)) and (not Edition.is_demo() or str(d.id) in Edition.DEMO_UNLOCKS)
		if not bool(d.get("locked", false)) or Edition.is_dev() or saved:
			out.append(d)
	return out


## (Nov 5, Rauel) Secret drivers: win any cup (a Grand Prix, or a Racing
## story cup) with the driver on the left and the one on the right joins.
const SECRET_UNLOCKS := {"casandra": "mr_e", "vincenzo": "grey"}


## A cup won with `driver_id`: unlocks their secret driver. Returns who
## joined just now ("" if no one, or already unlocked).
static func cup_won(driver_id: String) -> String:
	var who := str(SECRET_UNLOCKS.get(driver_id, ""))
	if who == "" or Edition.is_demo():
		return ""
	var cfg := ConfigFile.new()
	cfg.load(UNLOCKS)
	if bool(cfg.get_value("drivers", who, false)):
		return ""
	unlock(who)
	return who


## (Nov 17) Builds DRIVERS again (the developer unlock switched on or off),
## keeping the player on the same driver if they're still in it.
static func refresh() -> void:
	var mine := str(DRIVERS[selected].id) if selected >= 0 and selected < DRIVERS.size() else ""
	DRIVERS = _available()
	selected = maxi(index_of(mine), 0) if mine != "" else selected


## Unlocks a locked driver for good (saved), and adds them to DRIVERS.
static func unlock(id: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(UNLOCKS)
	cfg.set_value("drivers", id, true)
	cfg.save(UNLOCKS)
	# (The list can grow in the middle: keep the player on the same driver.)
	var mine := str(DRIVERS[selected].id) if selected >= 0 and selected < DRIVERS.size() else ""
	DRIVERS = _available()
	if mine != "":
		selected = index_of(mine)


static func is_available(id: String) -> bool:
	for d in DRIVERS:
		if d.id == id:
			return true
	return false


## A driver's place in ALL (the art sheets' order).
static func art_index(id: String) -> int:
	for i in ALL.size():
		if ALL[i].id == id:
			return i
	return -1

const FILE := "user://settings.cfg"

## Index into DRIVERS of the player's driver.
static var selected := -1


static func driver(id: String) -> Dictionary:
	for d in ALL:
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
	var id := str(cfg.get_value("garage", "driver", "amelia"))
	if not Edition.driver_allowed(id) or not is_available(id):
		id = "amelia"   # (the Demo: a saved driver from the full game isn't in it)
	return index_of(id)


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


## The driver whose specials `id` uses: their own, or a stand-in's
## (Oct 29: the new drivers borrow one until theirs are designed).
static func specials_of(id: String) -> String:
	for d in ALL:
		if d.id == id:
			return str(d.get("stand_in", id))
	return id
