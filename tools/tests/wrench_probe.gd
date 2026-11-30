extends SceneTree
var main: Node
var rm: Node
var car: RCCar
var t := 0.0
var started := false
var last_throw := 0.0
func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
func _physics_process(delta: float) -> bool:
	t += delta
	if car == null:
		car = rm.get("car")
		return false
	if t < 6.0:
		return false
	if not started:
		started = true
		car.slots = ["dart", "", "bomb"] as Array[String]
		car.sel = 1
		car.give_item("wrench")
		car.item_roll_left = 0.0
		car._reveal_selected()
		print("start slots=", car.slots, " sel=", car.sel, " item=", car.item)
		last_throw = t
	if t - last_throw >= 0.2 and Weapons.can_use(car):
		last_throw = t
		var before := car.item
		Weapons.use(car)
		print("t=%.2f use: before=%s after=%s wrench_left=%.2f slots=%s" % [t - 6.0, before, car.item, car.wrench_left, str(car.slots)])
	return t > 16.0
