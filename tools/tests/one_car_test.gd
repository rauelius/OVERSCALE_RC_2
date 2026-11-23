extends SceneTree
## (Nov 23, Rauel Q27: "Verify that it's one car per character in every
## mode") Every driver has exactly one car, every car in the game has exactly
## one driver, the driver screen never stops for a car (in every mode, for
## every driver) and each car keeps its own paint (Q17), with an old save's
## single paint moving onto the car it was on (Q23).
##   godot --headless --path . -s res://tools/tests/one_car_test.gd
const MODES := ["race", "grand_prix", "basher", "basher_hangout", "basher_career",
	"battle", "battle_tour", "soccar", "online"]
var bad := []
var _modes_done := 0
var _f := 0
var _mode_i := 0
var _driver_i := 0
var _stage := 0
var _was_paint := {}
var _was_car := -1


func _initialize() -> void:
	_data()
	_paint()
	_mode_i = 0
	_driver_i = 0
	_stage = 0


## The roster and the car list.
func _data() -> void:
	var owner_of := {}
	for d in Roster.DRIVERS:
		var cars: Array = d.get("cars", [])
		if cars.size() != 1:
			bad.append("%s has %d cars: %s" % [d.id, cars.size(), cars])
		if Garage.own_car(d) < 0:
			bad.append("%s's car isn't in the car list" % d.id)
		var pool := Garage.pool_for(d)
		if pool.size() != 1:
			bad.append("%s can pick from %d cars" % [d.id, pool.size()])
		for id in cars:
			if owner_of.has(id):
				bad.append("%s is driven by %s and %s" % [id, owner_of[id], d.id])
			owner_of[id] = str(d.id)
	for i in Garage.in_game():
		if not owner_of.has(Garage.CARS[i].id):
			bad.append("%s is in the game with no driver" % Garage.CARS[i].id)


## Per-car paint: set, read back, kept apart; and the old single paint moves
## onto the car it was on. Puts everything back afterwards.
func _paint() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Garage.FILE)
	var keep: Variant = cfg.get_value("garage", "paint", null)
	var keep_car: Variant = cfg.get_value("garage", "car", null)
	var a := Garage.own_car(Roster.DRIVERS[0])
	var b := Garage.own_car(Roster.DRIVERS[1])
	_was_paint = {a: Garage.car_paint(a), b: Garage.car_paint(b)}
	Garage.set_car_paint(a, Color(1, 0, 0))
	Garage.set_car_paint(b, Color(0, 0, 1))
	if not Garage.car_paint(a).is_equal_approx(Color(1, 0, 0)):
		bad.append("paint not kept for %s" % Garage.CARS[a].id)
	if not Garage.car_paint(b).is_equal_approx(Color(0, 0, 1)):
		bad.append("paint not kept apart for %s" % Garage.CARS[b].id)
	Garage.choose(a)
	if not Garage.paint.is_equal_approx(Color(1, 0, 0)):
		bad.append("choosing a car didn't bring its paint")
	# An old save: one "paint" key on car b. (A fresh ConfigFile each time:
	# load() adds to what's already in one.)
	cfg = ConfigFile.new()
	cfg.load(Garage.FILE)
	cfg.set_value("garage", "car", Garage.CARS[b].id)
	cfg.set_value("garage", "paint", Color(0, 1, 0))
	cfg.erase_section_key("garage", "paint." + str(Garage.CARS[b].id))
	cfg.save(Garage.FILE)
	var was_driver := Roster.selected
	Roster.choose(1)
	var got := Garage.load_choice()
	if got != b:
		bad.append("an old save didn't come back on the driver's car")
	if not Garage.car_paint(b).is_equal_approx(Color(0, 1, 0)):
		bad.append("an old save's paint didn't move onto its car")
	cfg = ConfigFile.new()
	cfg.load(Garage.FILE)
	if cfg.has_section_key("garage", "paint"):
		bad.append("the old paint key wasn't cleared")
	# Put it all back.
	for i in _was_paint:
		Garage.set_car_paint(int(i), _was_paint[i])
	cfg = ConfigFile.new()
	cfg.load(Garage.FILE)
	if keep != null:
		cfg.set_value("garage", "paint", keep)
	if keep_car != null:
		cfg.set_value("garage", "car", keep_car)
	cfg.save(Garage.FILE)
	if was_driver >= 0:
		Roster.choose(was_driver)


## The driver screen, every mode, every driver: picking the driver goes
## straight on with their own car.
func _process(_d: float) -> bool:
	_f += 1
	if _mode_i >= MODES.size():
		print("ONE CAR TEST: ", "ok (%d drivers, %d modes)" % [Roster.DRIVERS.size(), MODES.size()] if bad.is_empty() else "FAIL %s" % [bad])
		return true
	match _stage:
		0:
			RaceSetup.mode = MODES[_mode_i]
			change_scene_to_file("res://scenes/driver_select.tscn")
			_stage = 1
			_f = 0
		1:
			if _f < 3 or current_scene == null:
				return false
			var ds := current_scene
			for c in ds.get("_car_cards"):
				if (c as Control).focus_mode != Control.FOCUS_NONE:
					bad.append("%s: a car card can take focus" % MODES[_mode_i])
					break
			var d: Dictionary = Roster.DRIVERS[_driver_i]
			if Edition.driver_allowed(str(d.id)):
				Garage.selected = -1
				ds.set("_current", _driver_i)
				ds.call("_to_cars", _driver_i)
				if Garage.selected != Garage.own_car(d):
					bad.append("%s / %s: car %d, not their own" % [MODES[_mode_i], d.id, Garage.selected])
			_driver_i += 1
			if _driver_i >= Roster.DRIVERS.size():
				_driver_i = 0
				_mode_i += 1
			_stage = 0
	return false
