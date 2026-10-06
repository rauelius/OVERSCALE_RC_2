class_name Garage
extends RefCounted
## The cars you can drive, and which one you picked. The pick is saved in
## user://settings.cfg so it's remembered next time.
##
## The roster cars (Rauel's 24, built by tools/cars/roster/build_roster.py)
## each have a hidden class (light / medium / heavy) that changes the feel;
## which drivers can take them is in Roster. The four classic cars at the
## end are open to every driver.
##
## To add a car: convert it into assets/cars/ (see README) and add a line
## here. "paint" is its default color.

const CARS := [
	{"id": "aes_suvern", "name": "Aes Suvern", "model": "res://assets/cars/roster/aes_suvern.glb", "paint": Color(0.75, 0.12, 0.10), "class": "heavy"},
	{"id": "anchor_bango", "name": "Anchor Bango", "model": "res://assets/cars/roster/anchor_bango.glb", "paint": Color(0.10, 0.60, 0.95), "class": "light"},
	{"id": "anterra_breah", "name": "Anterra Breah", "model": "res://assets/cars/roster/anterra_breah.glb", "paint": Color(0.15, 0.35, 0.85), "class": "medium"},
	{"id": "charffer_grexler", "name": "Charffer Grexler", "model": "res://assets/cars/roster/charffer_grexler.glb", "paint": Color(0.85, 0.85, 0.88), "class": "medium"},
	{"id": "dedrat_3zo", "name": "Dedrat 3ZO", "model": "res://assets/cars/roster/dedrat_3zo.glb", "paint": Color(1.00, 0.45, 0.10), "class": "light"},
	{"id": "fight_607", "name": "Fight 607", "model": "res://assets/cars/roster/fight_607.glb", "paint": Color(0.95, 0.85, 0.20), "class": "light"},
	{"id": "filther_freinhert", "name": "Filther Freinhert", "model": "res://assets/cars/roster/filther_freinhert.glb", "paint": Color(0.20, 0.30, 0.45), "class": "heavy"},
	{"id": "frumpline_boo", "name": "Frumpline Boo", "model": "res://assets/cars/roster/frumpline_boo.glb", "paint": Color(0.55, 0.25, 0.85), "class": "light"},
	{"id": "giradzu_colif", "name": "Giradzu Colif", "model": "res://assets/cars/roster/giradzu_colif.glb", "paint": Color(0.95, 0.75, 0.10), "class": "medium"},
	{"id": "grande_galaria", "name": "Grande Galaria", "model": "res://assets/cars/roster/grande_galaria.glb", "paint": Color(0.20, 0.60, 0.35), "class": "medium"},
	{"id": "luminal_vanta", "name": "Luminal Vanta", "model": "res://assets/cars/roster/luminal_vanta.glb", "paint": Color(0.20, 0.80, 0.50), "class": "light"},
	{"id": "monstru_demoth", "name": "Monstru Demoth", "model": "res://assets/cars/roster/monstru_demoth.glb", "paint": Color(0.55, 0.10, 0.15), "class": "medium"},
	{"id": "necklect_puhh", "name": "Necklect Puhh", "model": "res://assets/cars/roster/necklect_puhh.glb", "paint": Color(0.30, 0.30, 0.32), "class": "medium"},
	{"id": "needle_breaker", "name": "Needle Breaker", "model": "res://assets/cars/roster/needle_breaker.glb", "paint": Color(0.95, 0.30, 0.55), "class": "light"},
	{"id": "rock_creeper", "name": "Rock Creeper", "model": "res://assets/cars/roster/rock_creeper.glb", "paint": Color(0.85, 0.60, 0.15), "class": "heavy"},
	{"id": "sophus_titan", "name": "Sophus Titan", "model": "res://assets/cars/roster/sophus_titan.glb", "paint": Color(0.90, 0.40, 0.10), "class": "medium"},
	{"id": "speedies_satin_7", "name": "Speedies Satin 7", "model": "res://assets/cars/roster/speedies_satin_7.glb", "paint": Color(0.90, 0.15, 0.15), "class": "light"},
	{"id": "struggle_bug", "name": "Struggle Bug", "model": "res://assets/cars/roster/struggle_bug.glb", "paint": Color(0.15, 0.15, 0.18), "class": "light"},
	{"id": "stunter_150_van", "name": "Stunter 150-Van", "model": "res://assets/cars/roster/stunter_150_van.glb", "paint": Color(0.30, 0.45, 0.25), "class": "heavy"},
	{"id": "tillsdale_472e", "name": "Tillsdale 472E", "model": "res://assets/cars/roster/tillsdale_472e.glb", "paint": Color(0.10, 0.65, 0.70), "class": "medium"},
	{"id": "time_car_t88", "name": "Time-Car T88", "model": "res://assets/cars/roster/time_car_t88.glb", "paint": Color(0.70, 0.55, 0.35), "class": "medium"},
	{"id": "time_van_2000", "name": "Time-Van 2000", "model": "res://assets/cars/roster/time_van_2000.glb", "paint": Color(0.90, 0.90, 0.88), "class": "heavy"},
	{"id": "ultruis_extremis", "name": "Ultruis Extremis", "model": "res://assets/cars/roster/ultruis_extremis.glb", "paint": Color(0.95, 0.95, 0.95), "class": "light"},
	{"id": "venoms_strike", "name": "Venoms Strike", "model": "res://assets/cars/roster/venoms_strike.glb", "paint": Color(0.35, 0.75, 0.95), "class": "light"},
	# The classics: anyone can drive these.
	{"id": "slice_runner", "name": "Slice Runner", "model": "res://assets/cars/slice_runner.glb", "paint": Color(0.95, 0.36, 0.07), "class": "medium", "classic": true},
	{"id": "coda_highspirit", "name": "Coda Highspirit", "model": "res://assets/cars/coda_highspirit.glb", "paint": Color(0.12, 0.42, 1.0), "class": "medium", "classic": true},
	{"id": "bolla_coveil", "name": "Bolla Coveil", "model": "res://assets/cars/bolla_coveil.glb", "paint": Color(0.9, 0.08, 0.1), "class": "medium", "classic": true},
	{"id": "sirius_venom", "name": "Sirius Venom", "model": "res://assets/cars/sirius_venom.glb", "paint": Color(0.2, 0.8, 0.25), "class": "medium", "classic": true},
]
const FILE := "user://settings.cfg"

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


## The cars a driver can take: their own five, then the classics.
static func pool_for(driver: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id in driver.get("cars", []):
		var i := index_of(id)
		if i >= 0:
			out.append(i)
	for i in CARS.size():
		if CARS[i].get("classic", false):
			out.append(i)
	return out


static func load_choice() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var i := index_of(cfg.get_value("garage", "car", CARS[0].id))
	paint = cfg.get_value("garage", "paint", Color(0, 0, 0, 0))
	return i if i >= 0 else 0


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


## Puts car number `index` on an RCCar before it's added to the scene.
static func apply(rc: Node, index: int) -> void:
	var c: Dictionary = CARS[posmod(index, CARS.size())]
	rc.set("model", load(c.model))
	rc.set("paint_color", c.paint)
	rc.set("car_class", c.get("class", "medium"))
