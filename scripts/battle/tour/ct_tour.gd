class_name CTTour
extends RefCounted
## Battlesville's Connecticut Tour (Rauel's "BattlesVille - CT Tour Mode",
## Oct 14; project doc design/battlesville-ct-tour-mode.md): one player
## through the eight arenas in order, against waves of AI cars, Eliza Viento
## after Groton and Shen Viento at the end. Shen, the host, talks to you
## between and during the levels: Rauel's recordings (Oct 15), played by
## TourVoice. Every line is [voice id, its text as recorded]; the text shows
## on screen as it plays (and stands in when a file's missing).
##
## What it unlocks (saved in user://ct_tour.json):
##   the next level, by beating this one
##   a paint for the car you drove, by beating a level without losing a life
##     (Champion Gold for all eight), chosen in the garage like any paint
##   the eight Connecticut license plates (one hidden in each level)
##   the hidden drivers (Gunther Northman, ...), playable in every mode once
##     they exist (claude/ct-tour-new-drivers.md)
##   achievements
## The levels' secrets and big events are built one level at a time
## (Meriden Square first: scenes/battle/tour/rooftop.tscn); a level without
## its tour version yet is fought in the arena as it is.

const SAVE := "user://ct_tour.json"
## Lives per level (Oct 14: 3 to start with; the doc doesn't say).
const LIVES := 3

## The levels, in order. total / start / max_active: enemy cars in all, at
## the start, and at once (Oct 23, Rauel: never more than 4 enemy cars on
## the field in the Tour; a new one comes in only when one's wrecked. The
## doc had 3 to 9 at the start and up to 9 at once). skill: the AI's base skill.
## intro: Shen's opening transmission, outro: his words after the win (on
## the results screen; Level 8's is the ending), in parts [[voice id, text]].
const LEVELS := [
	{"id": "rooftop", "name": "Merry Den Mall Rooftop", "title": "Condemned", "place": "Meriden",
		"difficulty": "Beginner", "total": 6, "start": 4, "max_active": 4, "skill": 0.5,
		"paint": "midnight_black", "boss": "",
		"tour_scene": "res://scenes/battle/tour/rooftop.tscn", "scene": "res://scenes/battle/rooftop.tscn",
		"intro": [["shen_rooftop_intro_01", "Welcome to Meriden, Connecticut. Where the stores are abandoned, the parking is empty, and the bargains are to die for. Multiple contestants. One rooftop. No returns, no refunds. Let the Connecticut Tour begin!"]],
		"outro": [["shen_rooftop_outro_01", "Congratulations. You've survived a shopping trip to Meriden. Next: something with a little more explosive history."]]},
	{"id": "missile_site", "name": "Meshomasic Missile Site", "title": "Riverside Slide", "place": "Portland",
		"difficulty": "Easy-Moderate", "total": 7, "start": 4, "max_active": 4, "skill": 0.56,
		"paint": "missile_red", "boss": "",
		"tour_scene": "res://scenes/battle/tour/missile_site.tscn", "scene": "res://scenes/battle/missile_site.tscn",
		"intro": [["shen_missile_site_intro_01", "Congratulations. You've survived a shopping trip to Meriden. Now, let's see how well you handle something with a little more explosive history. Welcome to Meshomasic. The military abandoned this place years ago. Unfortunately for you, they left a few things behind. Try not to push the wrong button."]],
		"outro": [["shen_missile_site_outro_01", "A little culture is next. A little history. And a towering monument to human ambition."]]},
	{"id": "washington_park", "name": "Washington Park", "title": "Monumental Disaster", "place": "Meriden",
		"difficulty": "Moderate", "total": 8, "start": 4, "max_active": 4, "skill": 0.62,
		"paint": "cherry_blossom", "boss": "",
		"tour_scene": "res://scenes/battle/tour/washington_park.tscn", "scene": "res://scenes/battle/washington_park.tscn",
		"intro": [["shen_washington_park_intro_01", "Welcome to Washington Park. A little culture, a little history, and a towering monument to human ambition. Beautiful, isn't it? They say Tokyo Tower was built to withstand earthquakes. Fortunately, nobody said anything about missiles. Enjoy the scenery while it lasts."]],
		"outro": [["shen_washington_park_outro_01", "Three locations. Three opportunities to turn back. And yet, here you are. You've destroyed a shopping center, a missile facility, and now a perfectly good gift from our sister city in Japan. You really are a piece of work."],
			["shen_washington_park_outro_02", "But the next stop is personal. Someone has been waiting very patiently to meet you. Her name is Eliza Viento. And unlike me, she doesn't enjoy playing with her food."]]},
	{"id": "trailer_park", "name": "Groton Trailer Park", "title": "Fire Walk", "place": "Groton",
		"difficulty": "Hard", "total": 9, "start": 4, "max_active": 4, "skill": 0.68,
		"paint": "pitmaster_orange", "boss": "eliza",
		"tour_scene": "res://scenes/battle/tour/trailer_park.tscn", "scene": "res://scenes/battle/trailer_park.tscn",
		"intro": [["shen_trailer_park_intro_01", "Welcome to Groton! A charming little community where the neighbors are friendly, the grills are hot, and the property values are about to plummet. I've arranged a special family barbecue for you today. And my dear sister Eliza has been dying to meet our guests. Do try to leave something for her."]],
		"outro": [["shen_trailer_park_outro_01", "Well. That was awkward. Eliza always did have a temper. I suppose I owe you congratulations... and perhaps a replacement barbecue. But don't celebrate yet. The real tournament has only just begun."],
			["shen_trailer_park_outro_02", "You've proven you can survive on the ground. But how well do you handle heights? I've arranged a little trip to Hartford. Wonderful city. Tall buildings. Very little room for error."],
			["shen_trailer_park_outro_03", "Oh, and one more thing. Try not to look down."]]},
	{"id": "hartford", "name": "Hartford", "title": "The Big Leap", "place": "Hartford",
		"difficulty": "Very Hard", "total": 10, "start": 4, "max_active": 4, "skill": 0.74,
		"paint": "hartford_gold", "boss": "",
		"tour_scene": "res://scenes/battle/tour/hartford.tscn", "scene": "res://scenes/battle/hartford.tscn",
		"intro": [["shen_hartford_intro_01", "Congratulations on surviving my sister. I trust she didn't leave too much coffee in your engine. Now, welcome to Hartford! Connecticut's proud capital, where paperwork never ends, politicians never stop talking, and apparently neither do you. I've arranged a spectacular view from the rooftops. Just remember: it's not the fall that kills you. It's the sudden stop at the bottom."]],
		"outro": [["shen_hartford_outro_01", "Well, look at you. You've survived my sister, terrorized the insurance industry, and managed to do more damage to Hartford's economy than an entire legislative session. Impressive."],
			["shen_hartford_outro_02", "But I think you've become a little too comfortable up there. Perhaps it's time to bring you back down to earth. Somewhere colder. Somewhere slippery. Somewhere where the ground beneath your tires might not stay there very long."],
			["shen_hartford_outro_03", "Welcome to Flurry Ridge. And do be careful. The ice is thinner than my patience."]]},
	{"id": "powder_ridge", "name": "Flurry Ridge", "title": "The Drop Zone", "place": "Middlefield",
		"difficulty": "Extreme", "total": 11, "start": 4, "max_active": 4, "skill": 0.8,
		"paint": "ice_blue", "boss": "",
		"tour_scene": "res://scenes/battle/tour/powder_ridge.tscn", "scene": "res://scenes/battle/powder_ridge.tscn",
		"intro": [["shen_powder_ridge_intro_01", "Welcome to Flurry Ridge! Connecticut's winter wonderland. Skiing, tubing, hot chocolate, overpriced rentals. I thought you could use a little vacation after Hartford. Unfortunately, I seem to have misplaced the solid ground. Don't worry, I'm sure the ice will hold. Probably."]],
		"outro": [["shen_powder_ridge_outro_01", "Well, congratulations. You've survived my sister, Hartford's skyline, and now a rather unfortunate incident involving several thousand gallons of freezing water. You're remarkably difficult to get rid of."],
			["shen_powder_ridge_outro_02", "I think it's time we celebrated. Flowers, music, food, perhaps a little sunshine. Doesn't that sound lovely?"],
			["shen_powder_ridge_outro_03", "Our next stop is the Daffodil Festival. Thousands of flowers, smiling faces, and nine very angry contestants packed into a space barely large enough to park a shopping cart."],
			["shen_powder_ridge_outro_04", "Do try to enjoy yourself. After all, you're almost at the end. And I'm very much looking forward to meeting you personally."]]},
	{"id": "daffodil", "name": "Meriden Daffodil Festival", "title": "Field of Screams", "place": "Meriden",
		"difficulty": "Nightmare", "total": 9, "start": 4, "max_active": 4, "skill": 0.84,
		"paint": "daffodil_yellow", "boss": "",
		"tour_scene": "res://scenes/battle/tour/daffodil.tscn", "scene": "res://scenes/battle/daffodil.tscn",
		"intro": [["shen_daffodil_intro_01", "Welcome back to Meriden! Beautiful, isn't it? The flowers are blooming, the birds are singing, and nine very unpleasant people are waiting to blow you into tiny pieces. I thought you'd enjoy a little fresh air after our trip to Flurry Ridge. Don't bother stopping to smell the flowers. You'll probably be dead before you finish."]],
		"outro": [["shen_daffodil_outro_01", "Well, well, well. Seven battlegrounds. Dozens of destroyed vehicles. My sister defeated. And now you've ruined Meriden's favorite celebration."],
			["shen_daffodil_outro_02", "I must say, you've exceeded my expectations. You have skill. You have determination. And apparently, you have absolutely no respect for public property."],
			["shen_daffodil_outro_03", "But there's one little detail I haven't mentioned."],
			["shen_daffodil_outro_04", "You see, I never intended to hand over the prize to just anyone. I wanted someone worthy of challenging me."],
			["shen_daffodil_outro_05", "And now, at long last, I believe I've found them."],
			["shen_daffodil_outro_06", "Come to the Lord Hightmein Museum. I've prepared something special for you. And this time, I'll be waiting personally."],
			["shen_daffodil_outro_07", "Oh, and bring your best vehicle. You're going to need it."]]},
	{"id": "heitmann", "name": "Lord Hightmein Museum", "title": "Hong Kong Krunch", "place": "West Haven",
		"difficulty": "Final", "total": 12, "start": 4, "max_active": 4, "skill": 0.9,
		"paint": "royal_purple", "boss": "shen",
		"tour_scene": "res://scenes/battle/tour/heitmann.tscn", "scene": "res://scenes/battle/heitmann.tscn",
		"intro": [["shen_heitmann_intro_01", "Welcome, my dear contestant, to the Lord Hightmein Museum. Quite the historic little place, isn't it? Hundreds of years of Connecticut history, and now the site of something truly extraordinary."],
			["shen_heitmann_intro_02", "You've survived my sister, destroyed dozens of vehicles, and made an absolute mess of my beautiful state."],
			["shen_heitmann_intro_03", "I promised the winner my chair. One year at the head of El Viento Technics. Every server, every satellite, every studio. The keys to the whole kingdom."],
			["shen_heitmann_intro_04", "There is, however, one final requirement."],
			["shen_heitmann_intro_05", "You'll have to take it from me."]],
		"outro": [["shen_ending_01", "Well played."],
			["shen_ending_02", "You destroyed my finest machine. You beat my sister. You survived every ridiculous deathtrap I could dream up. And against all reasonable expectations, you actually won."],
			["shen_ending_03", "A promise is a promise. One year at the head of El Viento Technics. Here. The keys are yours."]]},
]

## The bosses, in their own cars (Oct 29; until then solid-black Noah and
## Snakes cars stood in). As bosses their cars are 3x the normal size (Nov 20; 2x before)
## (TourBoss.SIZE; Rauel: normal size when a player drives them or they're
## just in the field). Shen's boss car was called the Overlord; it's his
## Blood Hornet (Rauel, Oct 29: "Overlord = Blood Hornet. The name
## changed"). car: the Garage id. hp: their health where a car has 100. The doc gives
## Eliza 2,000 HP, "about 3x a standard heavy car", and Shen 3,600: so
## here Eliza 300 and Shen 540 (the same ratios).
const BOSSES := {
	"eliza": {"name": "Eliza Viento", "vehicle": "Mr. Lumpy", "car": "eliza_car", "driver": "eliza", "hp": 300.0,
		# (A slurp of coffee and an "Ahh" first, under the same text.)
		"intro": [["eliza_sip_01", "So, you're the one who's been making all this noise. Shen promised me 400 pounds of donuts if I beat you. All I see is another obstacle to my afternoon snack. Hope you like your defeat with extra cream."],
			["eliza_intro_01", "So, you're the one who's been making all this noise. Shen promised me 400 pounds of donuts if I beat you. All I see is another obstacle to my afternoon snack. Hope you like your defeat with extra cream."]],
		"defeat": [["eliza_fx_wreck_01", "No, no, not Mr. Lumpy! This is your fault, Shen!"],
			["eliza_defeat_01", "No, no, not Mr. Lumpy! This is your fault, Shen!"]],
		"phases": [[0.65, "TURN UP THE HEAT"], [0.30, "IT'S COFFEE TIME"]], "first_phase": "THE COOKOUT"},
	# (Oct 16, Rauel: the final boss is LORD SHEN, Shen's dark side, who takes
	# over as the host steps in to play. host_intro is Shen as himself, then
	# intro is Lord Shen, under the boss's name.)
	"shen": {"name": "Lord Shen", "vehicle": "Blood Hornet", "car": "shen_car", "driver": "shen", "hp": 540.0,
		"host_intro": [["shen_boss_intro_01", "There you are. The last survivor. I must admit, you've been entertaining. My sister couldn't stop you. My competitors couldn't stop you. Even my beautiful machines have failed."],
			["shen_boss_intro_02", "But you see, there's one thing you've misunderstood about this tournament."],
			["shen_boss_intro_03", "I never said the host couldn't play."]],
		"intro": [["shen_boss_intro_04", "No more host. Lord Shen plays now. And Lord Shen does not hand over his kingdom."]],
		# (The Blood Hornet blowing up: his long falling yell under it, then the line.)
		"defeat": [["shen_fx_wreck_01", "No. No, no, no! That is absolutely NOT how this ends!"],
			["shen_boss_defeat_01", "No. No, no, no! That is absolutely NOT how this ends!"]],
		"phases": [[0.70, "PHASE 2"], [0.45, "PHASE 3"], [0.20, "CHECKMATE"]], "first_phase": "THE WELCOME COMMITTEE"},
}

## The Level 8 ending (Oct 16, Rauel): Shen goes to hand over the keys
## ("outro": shen_ending_01..03), Lord Shen takes over (ENDING_LORD), the
## screen fades and Lord Shen drives off with the winner's car
## (ENDING_CARD), then the stinger, then, with all eight license plates,
## the secret true ending.
const ENDING_LORD := [["shen_ending_04", "...No. Lord Shen has changed his mind."],
	["shen_ending_05", "Lord Shen keeps what he likes. And Lord Shen likes your car."]]
const ENDING_CARD := ["LORD SHEN DROVE OFF WITH YOUR CAR", "You won the tournament. He won the car."]
const ENDING_STINGER := [["shen_ending_stinger_01", "You didn't really think I'd stop at one tournament, did you?"]]
const TRUE_ENDING := [["shen_true_ending_01", "Well, Connecticut. It's been a pleasure."],
	["shen_true_ending_02", "We've destroyed malls, missiles, monuments, mobile homes, skyscrapers, ski resorts, and one perfectly good flower festival."],
	["shen_true_ending_03", "Seventy-four competitors entered my little experiment. Only one emerged victorious."],
	["shen_true_ending_04", "But as they say, every ending is just the beginning of something much, much worse."],
	["shen_true_ending_05", "Until next time..."],
	["shen_true_ending_06", "...keep your batteries charged."]]
## Out of lives on Levels 1 to 7 (one of these, over the radio).
const RETRY := [[["shen_retry_01", "Back to the start. Do try to be more entertaining this time."]],
	[["shen_fx_tsk_01", "Out of lives already? I had such high hopes."], ["shen_retry_02", "Out of lives already? I had such high hopes."]]]
## Level 8: the facility's computer when the 12th car's out.
const SYSTEM_LINE := ["shen_boss_system_01", "Tournament contestants remaining: One. Final authorization required."]


## The tour's paints: one per level for winning it without losing a life,
## Champion Gold for doing that in all eight. Unlocked per car.
const PAINTS := {
	"midnight_black": {"name": "Midnight Black", "color": Color(0.016, 0.016, 0.02)},
	"missile_red": {"name": "Missile Red", "color": Color(0.6, 0.02, 0.035)},
	"cherry_blossom": {"name": "Cherry Blossom", "color": Color(1.0, 0.7, 0.79)},
	"pitmaster_orange": {"name": "Pitmaster Orange", "color": Color(0.93, 0.32, 0.015)},
	"hartford_gold": {"name": "Hartford Gold", "color": Color(0.8, 0.62, 0.17)},
	"ice_blue": {"name": "Ice Blue", "color": Color(0.6, 0.85, 1.0)},
	"daffodil_yellow": {"name": "Daffodil Yellow", "color": Color(1.0, 0.87, 0.2)},
	"royal_purple": {"name": "Royal Purple", "color": Color(0.32, 0.09, 0.55)},
	"champion_gold": {"name": "Champion Gold", "color": Color(1.0, 0.76, 0.22)},
}
const PAINT_ORDER := ["midnight_black", "missile_red", "cherry_blossom", "pitmaster_orange", "hartford_gold", "ice_blue", "daffodil_yellow", "royal_purple", "champion_gold"]

## (Nov 30, Rauel Q1-Q40) THE SWITCH for every promise of content that may
## never come: the Tour's "UNLOCKED: <driver> & <car> (coming in an update)"
## lines, the "yours if you win" pop-ups and goal names for those cars, the
## Hard-mode Blood Hornet line, and Basher Park Story's "coming in the next
## update" texts. Off: none of it shows (the goals and pop-ups say what you
## collected instead), but the save still quietly records who you won, so
## turning it on in an update brings everything back as it was.
## Shen Viento and the Blood Hornet are in the game: not behind it.
const PROMISES := false

## The hidden drivers, by the level that unlocks them.
const HIDDEN := {
	"gunther": {"name": "Gunther Northman", "car": "Oh-Kei Truck", "level": "rooftop"},
	"benji": {"name": "Benji Owens", "car": "B16 Diecast", "level": "missile_site"},
	"tourist_trap": {"name": "Tourist Trap's driver", "car": "Tourist Trap", "level": "washington_park"},
	"mike": {"name": "Mike Jenkins", "car": "Child Support", "level": "trailer_park"},
	"barry": {"name": "Barry Sheffield", "car": "Paper Pusher", "level": "hartford"},
	"frostbite": {"name": "Frostbite's driver", "car": "Frostbite", "level": "powder_ridge"},
	"myra": {"name": "Myra Rackham", "car": "Bloom & Doom", "level": "daffodil"},
	"shen": {"name": "Shen Viento", "car": "Blood Hornet", "level": "heitmann"},   # (Nov 30, Q7: the Archivist is gone)
}

const DIFFICULTIES := ["easy", "normal", "hard"]
## Per difficulty: AI skill added, enemy armor (damage taken x). The doc:
## harder means better driving, more aggressive weapons and tougher cars,
## not more of them.
const DIFF := {"easy": [-0.15, 1.2], "normal": [0.0, 1.0], "hard": [0.12, 0.8]}

## Set when a tour level starts (TourSelect) and read by the BattleManager.
static var active := false
static var level := 0
## For tests: the save goes here instead.
static var save_path := SAVE

static var _data := {}
static var _loaded := false


## (Nov 16, Rauel: Android only, for the phone's frame rate) At most this many
## enemy cars at the start and on the field at once: 4 cars with yours. Each
## level's total to beat stays the same; the rest come in one by one.
const PHONE_MAX_ACTIVE := 3
## On for Android builds; tests can switch it on.
static var phone_limits := OS.has_feature("mobile")


static func info(i := -1) -> Dictionary:
	var l: Dictionary = LEVELS[clampi(level if i < 0 else i, 0, LEVELS.size() - 1)]
	if phone_limits:
		l = l.duplicate()
		l["start"] = mini(int(l.start), PHONE_MAX_ACTIVE)
		l["max_active"] = mini(int(l.max_active), PHONE_MAX_ACTIVE)
	return l


static func index_of(id: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i].id == id:
			return i
	return -1


## The scene a level is fought in: its tour version if built, else the arena.
static func scene_of(i: int) -> String:
	var l := info(i)
	var t := str(l.get("tour_scene", ""))
	return t if t != "" and ResourceLoader.exists(t) else str(l.scene)


static func begin(i: int) -> void:
	active = true
	level = i


static func stop() -> void:
	active = false


# ------------------------------------------------------------ the save
static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		_data = {}
		if FileAccess.file_exists(save_path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
			if d is Dictionary:
				_data = d
	for k in ["levels", "paints", "drivers", "achievements"]:
		if not _data.has(k):
			_data[k] = {} if k in ["levels", "paints"] else []
	if not _data.has("unlocked"):
		_data["unlocked"] = 1
	if not _data.has("difficulty"):
		_data["difficulty"] = "normal"
	return _data


static func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data(), "  "))


## For tests: start from nothing (and forget what's loaded).
static func reset(path := SAVE) -> void:
	save_path = path
	_loaded = true
	_data = {}
	data()


static func unlocked_count() -> int:
	return clampi(int(data().unlocked), 1, LEVELS.size())


static func is_unlocked(i: int) -> bool:
	return i < unlocked_count()


static func record(id: String) -> Dictionary:
	var lv: Dictionary = data().levels
	if not lv.has(id):
		lv[id] = {"done": false, "no_death": false, "plate": false, "secrets": [], "best_time": 0.0}
	return lv[id]


static func difficulty() -> String:
	var d := str(data().difficulty)
	return d if d in DIFFICULTIES else "normal"


static func set_difficulty(d: String) -> void:
	data().difficulty = d
	save()


static func plates() -> int:
	var n := 0
	for l in LEVELS:
		if bool(record(str(l.id)).get("plate", false)):
			n += 1
	return n


static func has_achievement(a: String) -> bool:
	return a in (data().achievements as Array)


## True if it's new.
static func achieve(a: String) -> bool:
	if has_achievement(a):
		return false
	(data().achievements as Array).append(a)
	save()
	return true


static func has_driver(id: String) -> bool:
	return id in (data().drivers as Array)


## True if it's new.
static func unlock_driver(id: String) -> bool:
	if has_driver(id):
		return false
	(data().drivers as Array).append(id)
	save()
	return true


## A secret found in a level ("plate", "batteries", ...). True if it's new.
static func find_secret(id: String, secret: String) -> bool:
	var r := record(id)
	if secret == "plate":
		if bool(r.plate):
			return false
		r.plate = true
		save()
		return true
	if secret in (r.secrets as Array):
		return false
	(r.secrets as Array).append(secret)
	save()
	return true


# ------------------------------------------------------------ paints
static func paints_for(car_id: String) -> Array:
	return (data().paints as Dictionary).get(car_id, [])


## True if it's new.
static func unlock_paint(car_id: String, paint: String) -> bool:
	var p: Dictionary = data().paints
	var list: Array = p.get(car_id, [])
	if paint in list:
		return false
	list.append(paint)
	p[car_id] = list
	save()
	return true


## The unlocked tour paints of a car as colours, in the tour's order.
static func paint_colors(car_id: String) -> Array:
	var out: Array = []
	var have := paints_for(car_id)
	for k in PAINT_ORDER:
		if k in have:
			out.append(PAINTS[k].color)
	return out


## The tour paint with this colour ("" if it isn't one).
static func paint_named(c: Color) -> String:
	for k in PAINTS:
		if (PAINTS[k].color as Color).is_equal_approx(c):
			return str(PAINTS[k].name)
	return ""


# ------------------------------------------------------------ a level won
## Records a win; returns what it unlocked (lines for the results screen).
static func won(i: int, car_id: String, lives_lost: int, seconds: float) -> Array[String]:
	var out: Array[String] = []
	var l := info(i)
	var r := record(str(l.id))
	var first := not bool(r.done)
	r.done = true
	if float(r.best_time) <= 0.0 or seconds < float(r.best_time):
		r.best_time = seconds
	if lives_lost == 0:
		r.no_death = true
	if i + 1 < LEVELS.size() and unlocked_count() < i + 2:
		data().unlocked = i + 2
		out.append("UNLOCKED: %s" % str(LEVELS[i + 1].name).to_upper())
	elif first and i + 1 >= LEVELS.size():
		out.append("CONNECTICUT TOUR COMPLETE")
	save()
	if lives_lost == 0 and unlock_paint(car_id, str(l.paint)):
		out.append("NEW PAINT: %s (for this car, in the garage)" % str(PAINTS[l.paint].name).to_upper())
	if lives_lost == 0:
		# All eight without losing a life (in any order of retries).
		var all := true
		for lv in LEVELS:
			if not bool(record(str(lv.id)).get("no_death", false)):
				all = false
		if all and achieve("connecticut_champion"):
			out.append("CONNECTICUT CHAMPION!")
		if all and unlock_paint(car_id, "champion_gold"):
			out.append("NEW PAINT: CHAMPION GOLD")
	save()
	return out
