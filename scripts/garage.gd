class_name Garage
extends RefCounted
## The cars you can drive, and which one you picked. The pick is saved in
## user://settings.cfg (by the car's id) so it's remembered next time.
##
## One car per driver (Rauel, Oct 13): each driver's "<id>_car", the new
## driver cars by ChatGPT and Claude (assets/models/vehicles/, SOURCES.md
## there). Since Oct 14 every driver has theirs; the last of the old RC
## cars (assets/cars/roster/) went then. Which driver has which is in Roster.
## Removed Oct 13 (Rauel): the 24 old roster shells, the four classics,
## every driver's truck and the old models the new cars replaced. Zipped
## for Rauel; also still in the git history. A saved car that's gone
## starts on the driver's own car (load_choice).
##
## To add a car: put its GLB in assets/models/vehicles/ (Hub_FL/FR/RL/RR
## markers, a "Paint" material, length 1, front -Z) and add a line here.
## "paint" is its default color; "paints" are its three garage colours,
## also used when two racers share a car.

const CARS := [
	# Amelia's car is the Bee Mobile, ChatGPT's driver car (Oct 13; assets/models/vehicles/SOURCES.md).
	{"id": "amelia_car", "name": "Bee Mobile", "model": "res://assets/models/vehicles/amelia.glb", "paint": Color(1.0, 0.812, 0.0), "paints": [Color(1.0, 0.812, 0.0), Color(0.278, 0.553, 0.851), Color(0.906, 0.902, 0.886)], "class": "light", "kind": "car"},
	# Anthony's car is the Fix-n-Go, ChatGPT's driver car (Oct 13; medium, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "anthony_car", "name": "Fix-N-Go", "model": "res://assets/models/vehicles/anthony.glb", "paint": Color(0.715, 0.272, 0.000), "paints": [Color(0.715, 0.272, 0.000), Color(0.118, 0.184, 0.278), Color(0.851, 0.847, 0.820)], "class": "medium", "kind": "car"},
	# Casandra's car is the Shot Caller, ChatGPT's driver car (Oct 13; medium, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "casandra_car", "name": "Shot Caller", "model": "res://assets/models/vehicles/casandra.glb", "paint": Color(0.485, 0.000, 0.190), "paints": [Color(0.485, 0.000, 0.190), Color(0.078, 0.078, 0.090), Color(0.420, 0.180, 0.522)], "class": "medium", "kind": "car"},
	# Chase's car is the Silver Striker, ChatGPT's driver car (Oct 13; medium; assets/models/vehicles/SOURCES.md).
	{"id": "chase_car", "name": "Silver Striker", "model": "res://assets/models/vehicles/chase.glb", "paint": Color(0.040, 0.110, 0.330), "paints": [Color(0.040, 0.110, 0.330), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	# Noah's car is the Bungler, ChatGPT's driver car (Oct 13; heavy, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "noah_car", "name": "Bungler", "model": "res://assets/models/vehicles/noah.glb", "paint": Color(0.000, 0.506, 0.978), "paints": [Color(0.000, 0.506, 0.978), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	# Olivia's car is the Faxduntkare, ChatGPT's driver truck (Oct 13; heavy, Rauel's call; default paint dark metallic silver, his spec; assets/models/vehicles/SOURCES.md).
	{"id": "olivia_car", "name": "FaxDuntKare", "model": "res://assets/models/vehicles/olivia.glb", "paint": Color(0.560, 0.580, 0.610), "paints": [Color(0.560, 0.580, 0.610), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	# Samantha's car is the Velvet Assassin (Oct 13; medium; remade by Claude Oct 14; assets/models/vehicles/SOURCES.md).
	{"id": "samantha_car", "name": "Velvet Assassin", "model": "res://assets/models/vehicles/samantha.glb", "paint": Color(0.610, 0.112, 0.931), "paints": [Color(0.610, 0.112, 0.931), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	# Snakes' car is the Sneak Trick, ChatGPT's driver van (Oct 13; heavy, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "snakes_car", "name": "Sneak Trick", "model": "res://assets/models/vehicles/snakes.glb", "paint": Color(0.584, 0.556, 0.537), "paints": [Color(0.584, 0.556, 0.537), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	# Tabitha's car is the Silent Knight, Claude's turbo hearse (Oct 14; medium, Rauel's call on the car sheet; assets/models/vehicles/SOURCES.md).
	{"id": "tabitha_car", "name": "Silent Knight", "model": "res://assets/models/vehicles/tabitha.glb", "paint": Color(0.485, 0.496, 0.506), "paints": [Color(0.485, 0.496, 0.506), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	# Tyrone's car is the Childish Typhoon, ChatGPT's luxury hyper-SUV (Oct 14; heavy, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "tyrone_car", "name": "Childish Typhoon", "model": "res://assets/models/vehicles/tyrone.glb", "paint": Color(1.000, 0.556, 0.000), "paints": [Color(1.000, 0.556, 0.000), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	# Vincenzo's car is the Top Dollar, Claude's electric roadster (Oct 14; light, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "vincenzo_car", "name": "Top Dollar", "model": "res://assets/models/vehicles/vincenzo.glb", "paint": Color(0.767, 0.128, 0.152), "paints": [Color(0.767, 0.128, 0.152), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "light", "kind": "car"},
	# Wilson's car is the Olfuddud, ChatGPT's brass-era pickup with a sliding steamer trunk (Oct 14; medium, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "wilson_car", "name": "Olfuddud", "model": "res://assets/models/vehicles/wilson.glb", "paint": Color(0.152, 0.584, 0.293), "paints": [Color(0.152, 0.584, 0.293), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	# (Oct 29) Rauel's new drivers' cars (Oct 27, Tripo; tools/cars/tripo_car.py;
	# assets/models/vehicles/SOURCES.md). "new_cast": their drivers aren't in the
	# game yet, so only the developer build (Edition.is_dev) shows them.
	# T-Henny's van (heavy, Rauel)
	{"id": "thenny_car", "name": "Six-Seven Xpress", "model": "res://assets/models/vehicles/thenny.glb", "paint": Color(0.1373, 0.6431, 0.8980), "paints": [Color(0.1373, 0.6431, 0.8980), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car", "new_cast": true},
	# Eliza Viento's coffee tank (Heavy+, Rauel: heavier than heavy)
	{"id": "eliza_car", "name": "Mr. Lumpy", "model": "res://assets/models/vehicles/eliza.glb", "paint": Color(0.3255, 0.3294, 0.1059), "paints": [Color(0.3255, 0.3294, 0.1059), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy_plus", "kind": "car", "new_cast": true},
	# Shen Viento's car (Medium/Light, Rauel)
	{"id": "shen_car", "name": "Blood Hornet", "model": "res://assets/models/vehicles/shen.glb", "paint": Color(0.8353, 0.0196, 0.0902), "paints": [Color(0.8353, 0.0196, 0.0902), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium_light", "kind": "car", "new_cast": true},
	# Lucius & Jozi Viento's shared car (Medium/Heavy, Rauel)
	{"id": "lucius_jozi_car", "name": "Silx Strider", "model": "res://assets/models/vehicles/lucius_jozi.glb", "paint": Color(0.6471, 0.6118, 0.6745), "paints": [Color(0.6471, 0.6118, 0.6745), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium_heavy", "kind": "car", "new_cast": true},
	# St. Germain's car ("Perfect", Rauel: best at everything; the feel comes from his driver stats, still to come)
	{"id": "saint_germain_car", "name": "The Establishment", "model": "res://assets/models/vehicles/saint_germain.glb", "paint": Color(0.4863, 0.4588, 0.5294), "paints": [Color(0.4863, 0.4588, 0.5294), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "perfect", "kind": "car", "new_cast": true},
	# Vice Dean James Starmer's car (medium, Rauel; "Sliver" on purpose)
	{"id": "vice_dean_car", "name": "Sliver & Road", "model": "res://assets/models/vehicles/vice_dean.glb", "paint": Color(0.6588, 0.8471, 0.0039), "paints": [Color(0.6588, 0.8471, 0.0039), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car", "new_cast": true},
	# (Nov 3) Winona White's coffee van, the Brew Bruiser (medium, Rauel; its
	# skirt hides the arches, so tripo_car.py took the hubs by hand).
	{"id": "winona_car", "name": "Brew Bruiser", "model": "res://assets/models/vehicles/winona.glb", "paint": Color(0.2510, 0.4784, 0.4588), "paints": [Color(0.2510, 0.4784, 0.4588), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car", "new_cast": true},
	# (Nov 5) Mr. E's Rob-E RC (heavy) and Grey's StiltPlays (light), from
	# Tripo; tripo_car.py with the hubs placed by hand (hubs=).
	{"id": "mr_e_car", "name": "Rob-E RC", "model": "res://assets/models/vehicles/mr_e.glb", "paint": Color(0.9686, 0.9725, 0.9725), "paints": [Color(0.9686, 0.9725, 0.9725), Color(0.15, 0.3, 0.7), Color(0.100, 0.100, 0.110)], "class": "heavy", "kind": "car", "new_cast": true},
	{"id": "grey_car", "name": "StiltPlays", "model": "res://assets/models/vehicles/grey.glb", "paint": Color(0.8431, 0.0235, 0.0431), "paints": [Color(0.8431, 0.0235, 0.0431), Color(0.45, 0.46, 0.48), Color(0.100, 0.100, 0.110)], "class": "light", "kind": "car", "new_cast": true},
	# The classics (retired Oct 10 with the old roster: kept as bonus / DLC).
]
const FILE := "user://settings.cfg"
## Which recorded engine each class of roster car gets (CarAudio.VOICES).
const ENGINE_BY_CLASS := {"light": "civic", "medium": "rx7", "heavy": "impala",
	"medium_light": "rx7", "medium_heavy": "rx7", "heavy_plus": "impala", "perfect": "rx7"}

## Index into CARS of the player's car; -1 = whatever car.tscn is set to.
static var selected := -1
## The player's paint, if they changed it in the garage (alpha 0 = the car's own).
static var paint := Color(0, 0, 0, 0)


static func index_of(id: String) -> int:
	for i in CARS.size():
		if CARS[i].id == id:
			return i
	return -1


static func car(id: String) -> Dictionary:
	var i := index_of(id)
	return CARS[i] if i >= 0 else CARS[0]


## The cars a driver can take: their own (their Car and Truck), then any
## classics still in the game (none since Oct 10; they're bonus cars now).
static func pool_for(driver: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id in driver.get("cars", []):
		var i := index_of(id)
		if i >= 0:
			out.append(i)
	for i in CARS.size():
		if CARS[i].get("classic", false) and not CARS[i].get("bonus", false):
			out.append(i)
	return out


static func in_game() -> Array[int]:
	var out: Array[int] = []
	for d in Roster.DRIVERS:
		for i in pool_for(d):
			if not i in out:
				out.append(i)
	out.sort()
	# The new Car / Truck pairs first, then the old cars still used as stand-ins.
	var pairs := out.filter(func(i: int) -> bool: return not CARS[i].get("bonus", false))
	return pairs + out.filter(func(i: int) -> bool: return CARS[i].get("bonus", false))


## "CAR", "TRUCK", or "STAND-IN" for an old roster car a driver still has.
static func kind_label(c: Dictionary) -> String:
	if c.get("kind", "") == "truck":
		return "TRUCK"
	if c.get("kind", "") == "car":
		return "CAR"
	return "STAND-IN" if c.get("bonus", false) else "ROSTER CAR"


## (Nov 23, Rauel Q16, Q35) One car per driver, always: the car is the
## current driver's own, whatever a save said (an old save's car that
## isn't theirs switches quietly). Its paint is the one saved for it.
static func load_choice() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var i := own_car(Roster.current())
	if i < 0:
		i = maxi(index_of(cfg.get_value("garage", "car", CARS[0].id)), 0)
	_migrate_paint(cfg, i)
	paint = car_paint(i)
	return i


## The driver's one car (-1 if none).
static func own_car(driver: Dictionary) -> int:
	for id in driver.get("cars", []):
		var i := index_of(id)
		if i >= 0:
			return i
	return -1


## (Nov 23, Rauel Q17, Q21) Each car keeps its own paint (saved with the
## save, in settings.cfg's "garage" section as "paint.<car id>"); clear =
## factory.
static func car_paint(index: int) -> Color:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return cfg.get_value("garage", "paint." + str(CARS[posmod(index, CARS.size())].id), Color(0, 0, 0, 0))


static func set_car_paint(index: int, c: Color) -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "paint." + str(CARS[posmod(index, CARS.size())].id), c)
	cfg.save(FILE)
	if index == selected:
		paint = c


## (Q23) The old single paint goes on the car it was on (the saved car).
static func _migrate_paint(cfg: ConfigFile, now: int) -> void:
	if not cfg.has_section_key("garage", "paint"):
		return
	var old: Color = cfg.get_value("garage", "paint", Color(0, 0, 0, 0))
	var was := index_of(cfg.get_value("garage", "car", CARS[now].id))
	if was < 0:
		was = now
	var key := "paint." + str(CARS[was].id)
	if old.a > 0.0 and not cfg.has_section_key("garage", key):
		cfg.set_value("garage", key, old)
	cfg.erase_section_key("garage", "paint")
	cfg.save(FILE)


static func choose(index: int) -> void:
	selected = posmod(index, CARS.size())
	# (Nov 23, Rauel Q31) One car per driver: anything choosing another
	# driver's car says so in the log (screen and driver), to be found.
	var own := own_car(Roster.current())
	if own >= 0 and own != selected:
		var tree := Engine.get_main_loop() as SceneTree
		var scene := str(tree.current_scene.scene_file_path) if tree and tree.current_scene else "?"
		print("Overscale RC: car %s chosen for %s on %s (not their car)" % [CARS[selected].id, Roster.current().get("id", "?"), scene])
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "car", CARS[selected].id)
	cfg.save(FILE)
	paint = car_paint(selected)   # (Nov 23: the car comes in its own saved paint)


## The current car's paint.
static func set_paint(c: Color) -> void:
	set_car_paint(selected, c)


## The factory colours of a car (just "paint" for the classics).
static func paints_of(c: Dictionary) -> Array:
	return c.get("paints", [c.paint])


## Puts car number `index` on an RCCar before it's added to the scene.
static func apply(rc: Node, index: int) -> void:
	var c: Dictionary = CARS[posmod(index, CARS.size())]
	rc.set("model", load(c.model))
	rc.set("paint_color", c.paint)
	rc.set("car_class", c.get("class", "medium"))
	# Engine sounds: the friends' cars by class; the classics keep the Mustang.
	rc.set("engine_voice", "" if c.get("classic", false) else str(ENGINE_BY_CLASS.get(c.get("class", "medium"), "")))


## Each car's story (the story session's Nov 23 rewrite, word for word,
## claude/story-done-bios-cars-nov23.md): shown on the garage's car card,
## scrolling when long.
const STORIES := {
	"amelia_car": "Amelia's childhood toy car, worn and much loved. Chase made it race-ready with a brushless motor. He says it runs on hope. She says vintage is fast.",
	"anthony_car": "A mini replica of the battle wagon Anthony won in the Concordance realm, built bolt for bolt in his garage. Dual 390 motors, a magnetic suspension, and it eats mud, snow and mall floors.",
	"casandra_car": "Mr. E built it in one bored afternoon out of ancient technology, and it runs on ether energy. Ask him and the car wins every race. Ask Casandra and it's the driver.",
	"chase_car": "Chase upgraded this hobby-grade rally RC car to perfection. A single 540 motor in a smallish body is a winning combination.",
	"noah_car": "Noah took a model van from a display at DIX, his cable company, and slapped the body on an old RC monster truck he found at a thrift store.",
	"olivia_car": "Olivia built this RC truck to run on Cresponium, the glowing new element she discovered. It's her field test: real data from rivals who are trying to win.",
	"samantha_car": "Samantha's high-school RC car, the one she beat Chase and Vincenzo with: four 180 motors, one per wheel, and a 240 booster in the middle. No upgrades since. Never needed any.",
	"snakes_car": "Snakes' old RC truck runs on a gas motor that fills most of the body, and on spite. Mostly spite. The heaviest truck in the race.",
	"tabitha_car": "Her dad's old cast-iron model of a boxy 1980s station wagon. Tabitha gave it fast motors from her sister Erica's professional hair dryer. Tough, heavy and fast.",
	"tyrone_car": "Tyrone bought the most expensive RC car he could find, then learned he had to build it himself. It's FAST: a special 390 motor with 50% more output and an overcharge. Some parts left over.",
	"vincenzo_car": "Vincenzo spent an untold amount of money copying Chase's car, but goofed on the motor: a tri-180 setup, to stay light. He took the top off to make it look cooler. He thinks money buys speed.",
	"wilson_car": "Wilson's old college RC car, which won races back in the day. It still works. It runs on D-cell batteries, and the remote takes fourteen watch batteries.",
	"thenny_car": "A family minivan turned RC racer, with a loud paint job and a roof wing. T-Henny says it's skibidi-fueled and running on pure sigma energy. It's a minivan.",
	"eliza_car": "A six-wheeled armored coffee tank with a giant coffee cup on top and a cannon. Eliza calls him her baby. Heavier than heavy, and always caffeinated.",
	"shen_car": "Shen's red-and-black hypercar, with jet fins and rocket pods, built for BattlesVille. Light and vicious. When Lord Shen drives it as a boss, it's twice the size.",
	"lucius_jozi_car": "Lucius and Jozi's shared car, a sleek silver wedge powered by thorium, El Viento Power's pride. Lucius drives. Jozi tells him where.",
	"saint_germain_car": "An angular, steel-plated truck that's good at everything: speed, grip and armor. St. Germain has had a very long time to perfect it.",
	"vice_dean_car": "A lime-green sedan with a scooped hood, as loud as its owner. The name is spelled S-L-I-V-E-R on purpose. Don't ask the Vice Dean why unless you have an afternoon.",
	"winona_car": "Winona's little Summers Brew shop on wheels, made with a dash of magic and a lot of love. Don't let the size fool you. He just hasn't had a chance to show what he can do.",
	"mr_e_car": "Rob-E himself: Mr. E's small, rude robot sidekick, racing for half the winnings and a solid-gold body. Loyal to Mr. E. Calls everyone else meatbag.",
	"grey_car": "A bright red pickup with white racing stripes, kept spotless. Quiet, reliable and faster than it looks, a lot like its owner.",
}
