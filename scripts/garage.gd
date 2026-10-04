class_name Garage
extends RefCounted
## The cars you can drive, and which one you picked. The pick is saved in
## user://settings.cfg so it's remembered next time.
##
## To add a car: convert it into assets/cars/ (see README) and add a line
## here. "paint" is its default color.

const CARS := [
	{"id": "slice_runner", "name": "Slice Runner", "model": "res://assets/cars/slice_runner.glb", "paint": Color(0.95, 0.36, 0.07)},
	{"id": "coda_highspirit", "name": "Coda Highspirit", "model": "res://assets/cars/coda_highspirit.glb", "paint": Color(0.12, 0.42, 1.0)},
	{"id": "bolla_coveil", "name": "Bolla Coveil", "model": "res://assets/cars/bolla_coveil.glb", "paint": Color(0.9, 0.08, 0.1)},
	{"id": "sirius_venom", "name": "Sirius Venom", "model": "res://assets/cars/sirius_venom.glb", "paint": Color(0.2, 0.8, 0.25)},
]
const FILE := "user://settings.cfg"

## Index into CARS of the player's car; -1 = whatever car.tscn is set to.
static var selected := -1


static func load_choice() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	var id: String = cfg.get_value("garage", "car", CARS[0].id)
	for i in CARS.size():
		if CARS[i].id == id:
			return i
	return 0


static func choose(index: int) -> void:
	selected = posmod(index, CARS.size())
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("garage", "car", CARS[selected].id)
	cfg.save(FILE)


## Puts car number `index` on an RCCar before it's added to the scene.
static func apply(car: Node, index: int) -> void:
	var c: Dictionary = CARS[posmod(index, CARS.size())]
	car.set("model", load(c.model))
	car.set("paint_color", c.paint)
