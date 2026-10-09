extends SceneTree
## Battlesville falls: once the fight is on, push one car off the roof and
## one into the shaft; they should be back on the roof, 10 health down,
## with all their lives.
var main: Node
var mgr: Node
var f := 0
var go := -1

func _initialize() -> void:
	BattleManager.autopilot = true
	main = load("res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)

func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	var c0 := cars[0] as RCCar
	if go < 0:
		if c0.controls_enabled:
			go = f
		return false
	var k := f - go
	if k == 120:
		for i in 2:
			var c := cars[i] as RCCar
			var r := c.battle as BattleRig
			print("before: %s hp %.0f lives %d at %s" % [c.name, r.health, r.lives, c.global_position.round()])
		# Off the edge, and into the shaft.
		(cars[0] as RCCar).global_position = Vector3(0, -30, 140)
		var lethal := get_root().get_tree().get_nodes_in_group("battle_lethal")
		if not lethal.is_empty():
			(cars[1] as RCCar).global_position = (lethal[0] as Node3D).global_position
	if k == 300:
		for i in 2:
			var c := cars[i] as RCCar
			var r := c.battle as BattleRig
			print("after:  %s hp %.0f lives %d wrecked %s at %s floor %s" % [c.name, r.health, r.lives, r.wrecked, c.global_position.round(), c.is_on_floor()])
		return true
	return false
