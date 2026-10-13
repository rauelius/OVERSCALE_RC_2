class_name Garage
extends RefCounted
## The cars you can drive, and which one you picked. The pick is saved in
## user://settings.cfg so it's remembered next time.
##
## Since Oct 10 (Rauel) every driver had two vehicles of their own, a Car
## ("kind": "car", class light) and a Truck ("kind": "truck", class heavy),
## from his models of his own RC cars. Since Oct 13 (Rauel) each driver has
## ONE: their "<id>_car" slot (Roster lists only that), which takes their new
## driver car (assets/models/vehicles/) as each one arrives, with its own
## class. The trucks stay here, unused, so indexes and old saves still work.
## Which driver has which is in Roster.
## The old roster (Rauel's 24 painted shells) and the four classics are
## retired: "bonus": true. They stay here and on disk as future DLC / bonus
## cars, but only cars some driver lists are ever offered or raced (a
## driver can list one as a stand-in; the garage then tags it STAND-IN).
##
## To add a car: put its GLB in assets/cars/roster/ (Body mesh, Hub_FL/FR/
## RL/RR markers, a "Paint" material, length 1, front -Z) and add a line
## here, at the end of its group: other code keeps indexes into this list.
## "paint" is its default color; "paints" are its three garage colours,
## also used when two racers share a car.

const CARS := [
	{"id": "aes_suvern", "name": "Aes Suvern", "model": "res://assets/cars/roster/aes_suvern.glb", "paint": Color(0.937, 0.294, 0.031), "paints": [Color(0.937, 0.294, 0.031), Color(0.071, 0.380, 0.549), Color(0.851, 0.851, 0.835)], "class": "heavy", "bonus": true},
	{"id": "anchor_bango", "name": "Anchor Bango", "model": "res://assets/cars/roster/anchor_bango.glb", "paint": Color(0.843, 0.722, 0.196), "paints": [Color(0.843, 0.722, 0.196), Color(0.545, 0.686, 0.627), Color(0.624, 0.149, 0.208)], "class": "light", "bonus": true},
	{"id": "anterra_breah", "name": "Anterra Breah", "model": "res://assets/cars/roster/anterra_breah.glb", "paint": Color(0.145, 0.129, 0.224), "paints": [Color(0.145, 0.129, 0.224), Color(0.471, 0.137, 0.224), Color(0.639, 0.678, 0.710)], "class": "medium", "bonus": true},
	{"id": "charffer_grexler", "name": "Charffer Grexler", "model": "res://assets/cars/roster/charffer_grexler.glb", "paint": Color(0.780, 0.047, 0.094), "paints": [Color(0.780, 0.047, 0.094), Color(0.949, 0.847, 0.698), Color(0.102, 0.141, 0.231)], "class": "medium", "bonus": true},
	{"id": "dedrat_3zo", "name": "Dedrat 3ZO", "model": "res://assets/cars/roster/dedrat_3zo.glb", "paint": Color(0.969, 0.808, 0.086), "paints": [Color(0.969, 0.808, 0.086), Color(0.843, 0.098, 0.141), Color(0.090, 0.427, 0.675)], "class": "light", "bonus": true},
	{"id": "fight_607", "name": "Fight 607", "model": "res://assets/cars/roster/fight_607.glb", "paint": Color(0.843, 0.412, 0.129), "paints": [Color(0.843, 0.412, 0.129), Color(0.443, 0.533, 0.373), Color(0.420, 0.176, 0.204)], "class": "light", "bonus": true},
	{"id": "filther_freinhert", "name": "Filther Freinhert", "model": "res://assets/cars/roster/filther_freinhert.glb", "paint": Color(0.714, 0.733, 0.714), "paints": [Color(0.714, 0.733, 0.714), Color(0.639, 0.212, 0.141), Color(0.188, 0.294, 0.212)], "class": "heavy", "bonus": true},
	{"id": "frumpline_boo", "name": "Frumpline Boo", "model": "res://assets/cars/roster/frumpline_boo.glb", "paint": Color(0.251, 0.357, 0.310), "paints": [Color(0.251, 0.357, 0.310), Color(0.231, 0.380, 0.486), Color(0.561, 0.282, 0.212)], "class": "light", "bonus": true},
	{"id": "giradzu_colif", "name": "Giradzu Colif", "model": "res://assets/cars/roster/giradzu_colif.glb", "paint": Color(0.082, 0.118, 0.098), "paints": [Color(0.082, 0.118, 0.098), Color(0.710, 0.725, 0.718), Color(0.804, 0.667, 0.188)], "class": "medium", "bonus": true},
	{"id": "grande_galaria", "name": "Grande Galaria", "model": "res://assets/cars/roster/grande_galaria.glb", "paint": Color(0.482, 0.114, 0.196), "paints": [Color(0.482, 0.114, 0.196), Color(0.161, 0.294, 0.353), Color(0.729, 0.682, 0.627)], "class": "medium", "bonus": true},
	{"id": "luminal_vanta", "name": "Luminal Vanta", "model": "res://assets/cars/roster/luminal_vanta.glb", "paint": Color(0.259, 0.416, 0.333), "paints": [Color(0.259, 0.416, 0.333), Color(0.714, 0.224, 0.173), Color(0.886, 0.827, 0.682)], "class": "light", "bonus": true},
	{"id": "monstru_demoth", "name": "Monstru Demoth", "model": "res://assets/cars/roster/monstru_demoth.glb", "paint": Color(0.647, 0.137, 0.220), "paints": [Color(0.647, 0.137, 0.220), Color(0.141, 0.239, 0.341), Color(0.082, 0.094, 0.098)], "class": "medium", "bonus": true},
	{"id": "necklect_puhh", "name": "Necklect Puhh", "model": "res://assets/cars/roster/necklect_puhh.glb", "paint": Color(0.824, 0.063, 0.106), "paints": [Color(0.824, 0.063, 0.106), Color(0.859, 0.851, 0.820), Color(0.094, 0.208, 0.353)], "class": "medium", "bonus": true},
	{"id": "needle_breaker", "name": "Needle Breaker", "model": "res://assets/cars/roster/needle_breaker.glb", "paint": Color(0.678, 0.706, 0.722), "paints": [Color(0.678, 0.706, 0.722), Color(0.725, 0.114, 0.153), Color(0.212, 0.365, 0.259)], "class": "light", "bonus": true},
	{"id": "rock_creeper", "name": "Rock Creeper", "model": "res://assets/cars/roster/rock_creeper.glb", "paint": Color(0.125, 0.243, 0.184), "paints": [Color(0.125, 0.243, 0.184), Color(0.616, 0.161, 0.149), Color(0.745, 0.651, 0.482)], "class": "heavy", "bonus": true},
	{"id": "sophus_titan", "name": "Sophus Titan", "model": "res://assets/cars/roster/sophus_titan.glb", "paint": Color(0.894, 0.906, 0.894), "paints": [Color(0.894, 0.906, 0.894), Color(0.718, 0.145, 0.129), Color(0.165, 0.420, 0.710)], "class": "medium", "bonus": true},
	{"id": "speedies_satin_7", "name": "Speedies Satin 7", "model": "res://assets/cars/roster/speedies_satin_7.glb", "paint": Color(0.114, 0.298, 0.200), "paints": [Color(0.114, 0.298, 0.200), Color(0.663, 0.110, 0.137), Color(0.141, 0.329, 0.506)], "class": "light", "bonus": true},
	{"id": "struggle_bug", "name": "Struggle Bug", "model": "res://assets/cars/roster/struggle_bug.glb", "paint": Color(0.282, 0.427, 0.537), "paints": [Color(0.282, 0.427, 0.537), Color(0.706, 0.702, 0.596), Color(0.663, 0.282, 0.180)], "class": "light", "bonus": true},
	{"id": "stunter_150_van", "name": "Stunter 150-Van", "model": "res://assets/cars/roster/stunter_150_van.glb", "paint": Color(0.718, 0.502, 0.227), "paints": [Color(0.718, 0.502, 0.227), Color(0.592, 0.702, 0.671), Color(0.424, 0.537, 0.620)], "class": "heavy", "bonus": true},
	{"id": "tillsdale_472e", "name": "Tillsdale 472E", "model": "res://assets/cars/roster/tillsdale_472e.glb", "paint": Color(0.133, 0.329, 0.639), "paints": [Color(0.133, 0.329, 0.639), Color(0.765, 0.784, 0.780), Color(0.467, 0.149, 0.220)], "class": "medium", "bonus": true},
	{"id": "time_car_t88", "name": "Time-Car T88", "model": "res://assets/cars/roster/time_car_t88.glb", "paint": Color(0.729, 0.596, 0.294), "paints": [Color(0.729, 0.596, 0.294), Color(0.741, 0.765, 0.765), Color(0.361, 0.400, 0.596)], "class": "medium", "bonus": true},
	{"id": "time_van_2000", "name": "Time-Van 2000", "model": "res://assets/cars/roster/time_van_2000.glb", "paint": Color(0.894, 0.902, 0.886), "paints": [Color(0.894, 0.902, 0.886), Color(0.306, 0.443, 0.518), Color(0.773, 0.604, 0.322)], "class": "heavy", "bonus": true},
	{"id": "ultruis_extremis", "name": "Ultruis Extremis", "model": "res://assets/cars/roster/ultruis_extremis.glb", "paint": Color(0.965, 0.780, 0.075), "paints": [Color(0.965, 0.780, 0.075), Color(0.765, 0.325, 0.137), Color(0.835, 0.851, 0.859)], "class": "light", "bonus": true},
	{"id": "venoms_strike", "name": "Venoms Strike", "model": "res://assets/cars/roster/venoms_strike.glb", "paint": Color(0.329, 0.188, 0.471), "paints": [Color(0.329, 0.188, 0.471), Color(0.745, 0.188, 0.141), Color(0.137, 0.467, 0.490)], "class": "light", "bonus": true},
	# Rauel's new models from his own RC cars (Oct 10): one car and one truck per driver.
	# Amelia's car is the Bee Mobile, ChatGPT's driver car (Oct 13; assets/models/vehicles/SOURCES.md).
	{"id": "amelia_car", "name": "Bee Mobile", "model": "res://assets/models/vehicles/amelia.glb", "paint": Color(1.0, 0.812, 0.0), "paints": [Color(1.0, 0.812, 0.0), Color(0.278, 0.553, 0.851), Color(0.906, 0.902, 0.886)], "class": "light", "kind": "car"},
	{"id": "amelia_truck", "name": "Amelia's Truck", "model": "res://assets/cars/roster/amelia_truck.glb", "paint": Color(1.0, 0.812, 0.0), "paints": [Color(1.0, 0.812, 0.0), Color(0.278, 0.553, 0.851), Color(0.906, 0.902, 0.886)], "class": "heavy", "kind": "truck"},
	# Anthony's car is the Fix-n-Go, ChatGPT's driver car (Oct 13; medium, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "anthony_car", "name": "Fix-n-Go", "model": "res://assets/models/vehicles/anthony.glb", "paint": Color(0.715, 0.272, 0.000), "paints": [Color(0.715, 0.272, 0.000), Color(0.118, 0.184, 0.278), Color(0.851, 0.847, 0.820)], "class": "medium", "kind": "car"},
	{"id": "anthony_truck", "name": "Anthony's Truck", "model": "res://assets/cars/roster/anthony_truck.glb", "paint": Color(0.715, 0.272, 0.000), "paints": [Color(0.715, 0.272, 0.000), Color(0.118, 0.184, 0.278), Color(0.851, 0.847, 0.820)], "class": "heavy", "kind": "truck"},
	# Casandra's car is the Shot Caller, ChatGPT's driver car (Oct 13; medium, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "casandra_car", "name": "Shot Caller", "model": "res://assets/models/vehicles/casandra.glb", "paint": Color(0.485, 0.000, 0.190), "paints": [Color(0.485, 0.000, 0.190), Color(0.078, 0.078, 0.090), Color(0.420, 0.180, 0.522)], "class": "medium", "kind": "car"},
	{"id": "casandra_truck", "name": "Casandra's Truck", "model": "res://assets/cars/roster/casandra_truck.glb", "paint": Color(0.485, 0.000, 0.190), "paints": [Color(0.485, 0.000, 0.190), Color(0.078, 0.078, 0.090), Color(0.420, 0.180, 0.522)], "class": "heavy", "kind": "truck"},
	# Chase's car is the Silver Striker, ChatGPT's driver car (Oct 13; medium; assets/models/vehicles/SOURCES.md).
	{"id": "chase_car", "name": "Silver Striker", "model": "res://assets/models/vehicles/chase.glb", "paint": Color(0.040, 0.110, 0.330), "paints": [Color(0.040, 0.110, 0.330), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	{"id": "chase_truck", "name": "Chase's Truck", "model": "res://assets/cars/roster/chase_truck.glb", "paint": Color(0.680, 0.694, 0.722), "paints": [Color(0.680, 0.694, 0.722), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	# Noah's car is the Bungler, ChatGPT's driver car (Oct 13; heavy, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "noah_car", "name": "Bungler", "model": "res://assets/models/vehicles/noah.glb", "paint": Color(0.000, 0.506, 0.978), "paints": [Color(0.000, 0.506, 0.978), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	{"id": "noah_truck", "name": "Noah's Truck", "model": "res://assets/cars/roster/noah_truck.glb", "paint": Color(0.000, 0.506, 0.978), "paints": [Color(0.000, 0.506, 0.978), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	# Olivia's car is the Faxduntkare, ChatGPT's driver truck (Oct 13; heavy, Rauel's call; default paint dark metallic silver, his spec; assets/models/vehicles/SOURCES.md).
	{"id": "olivia_car", "name": "Faxduntkare", "model": "res://assets/models/vehicles/olivia.glb", "paint": Color(0.560, 0.580, 0.610), "paints": [Color(0.560, 0.580, 0.610), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	{"id": "olivia_truck", "name": "Olivia's Truck", "model": "res://assets/cars/roster/olivia_truck.glb", "paint": Color(0.051, 0.527, 0.931), "paints": [Color(0.051, 0.527, 0.931), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	# Samantha's car is the Velvet Assassin, ChatGPT's driver car (Oct 13; medium; assets/models/vehicles/SOURCES.md).
	{"id": "samantha_car", "name": "Velvet Assassin", "model": "res://assets/models/vehicles/samantha.glb", "paint": Color(0.610, 0.112, 0.931), "paints": [Color(0.610, 0.112, 0.931), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "medium", "kind": "car"},
	{"id": "samantha_truck", "name": "Samantha's Truck", "model": "res://assets/cars/roster/samantha_truck.glb", "paint": Color(0.610, 0.112, 0.931), "paints": [Color(0.610, 0.112, 0.931), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	# Snakes' car is the Sneak Trick, ChatGPT's driver van (Oct 13; heavy, Rauel's call; assets/models/vehicles/SOURCES.md).
	{"id": "snakes_car", "name": "Sneak Trick", "model": "res://assets/models/vehicles/snakes.glb", "paint": Color(0.584, 0.556, 0.537), "paints": [Color(0.584, 0.556, 0.537), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "car"},
	{"id": "snakes_truck", "name": "Snakes' Truck", "model": "res://assets/cars/roster/snakes_truck.glb", "paint": Color(0.584, 0.556, 0.537), "paints": [Color(0.584, 0.556, 0.537), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	{"id": "tabitha_car", "name": "Tabitha's Car", "model": "res://assets/cars/roster/tabitha_car.glb", "paint": Color(0.485, 0.496, 0.506), "paints": [Color(0.485, 0.496, 0.506), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "light", "kind": "car"},
	{"id": "tabitha_truck", "name": "Tabitha's Truck", "model": "res://assets/cars/roster/tabitha_truck.glb", "paint": Color(0.349, 0.357, 0.366), "paints": [Color(0.349, 0.357, 0.366), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	{"id": "tyrone_car", "name": "Tyrone's Car", "model": "res://assets/cars/roster/tyrone_car.glb", "paint": Color(1.000, 0.556, 0.000), "paints": [Color(1.000, 0.556, 0.000), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "light", "kind": "car"},
	{"id": "tyrone_truck", "name": "Tyrone's Truck", "model": "res://assets/cars/roster/tyrone_truck.glb", "paint": Color(0.506, 0.190, 0.701), "paints": [Color(0.506, 0.190, 0.701), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	{"id": "vincenzo_car", "name": "Vincenzo's Car", "model": "res://assets/cars/roster/vincenzo_car.glb", "paint": Color(0.767, 0.128, 0.152), "paints": [Color(0.767, 0.128, 0.152), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "light", "kind": "car"},
	{"id": "vincenzo_truck", "name": "Vincenzo's Truck", "model": "res://assets/cars/roster/vincenzo_truck.glb", "paint": Color(0.865, 0.680, 0.248), "paints": [Color(0.865, 0.680, 0.248), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	{"id": "wilson_car", "name": "Wilson's Car", "model": "res://assets/cars/roster/wilson_car.glb", "paint": Color(0.152, 0.584, 0.293), "paints": [Color(0.152, 0.584, 0.293), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "light", "kind": "car"},
	{"id": "wilson_truck", "name": "Wilson's Truck", "model": "res://assets/cars/roster/wilson_truck.glb", "paint": Color(0.128, 0.272, 0.735), "paints": [Color(0.128, 0.272, 0.735), Color(0.100, 0.100, 0.110), Color(0.850, 0.850, 0.820)], "class": "heavy", "kind": "truck"},
	# The classics (retired Oct 10 with the old roster: kept as bonus / DLC).
	{"id": "slice_runner", "name": "Slice Runner", "model": "res://assets/cars/slice_runner.glb", "paint": Color(0.95, 0.36, 0.07), "class": "medium", "classic": true, "bonus": true},
	{"id": "coda_highspirit", "name": "Coda Highspirit", "model": "res://assets/cars/coda_highspirit.glb", "paint": Color(0.12, 0.42, 1.0), "class": "medium", "classic": true, "bonus": true},
	{"id": "bolla_coveil", "name": "Bolla Coveil", "model": "res://assets/cars/bolla_coveil.glb", "paint": Color(0.9, 0.08, 0.1), "class": "medium", "classic": true, "bonus": true},
	{"id": "sirius_venom", "name": "Sirius Venom", "model": "res://assets/cars/sirius_venom.glb", "paint": Color(0.2, 0.8, 0.25), "class": "medium", "classic": true, "bonus": true},
]
const FILE := "user://settings.cfg"
## Which recorded engine each class of roster car gets (CarAudio.VOICES).
const ENGINE_BY_CLASS := {"light": "civic", "medium": "rx7", "heavy": "impala"}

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


## Every car in the game right now: the ones some driver drives (retired
## bonus cars stay out unless a driver still has one as a stand-in).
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


static func load_choice() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var i := index_of(cfg.get_value("garage", "car", CARS[0].id))
	paint = cfg.get_value("garage", "paint", Color(0, 0, 0, 0))
	# A saved car nobody drives any more (a driver's old truck, since Oct 13's
	# one car per driver): start on your driver's car instead. The save itself
	# is only rewritten when you next pick a car.
	if i < 0 or not i in in_game():
		var pool := pool_for(Roster.current())
		return pool[0] if not pool.is_empty() else 0
	return i


static func choose(index: int) -> void:
	selected = posmod(index, CARS.size())
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "car", CARS[selected].id)
	cfg.save(FILE)


static func set_paint(c: Color) -> void:
	paint = c
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "paint", c)
	cfg.save(FILE)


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
