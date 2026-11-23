extends SceneTree
## (Nov 23, Rauel Q17-Q27) The replay records each car's effects and moments
## and shows them again: the shield bubble, the gold mug, the Track-Sus
## fedora, the trick glow and its flash, a hit; and a car is plain again
## after. Headless:
##   godot --headless --path . -s res://tools/tests/replay_fx_test.gd
var bad := []


func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var car: RCCar = load("res://scenes/car.tscn").instantiate()
	car.bot = true
	world.add_child(car)
	var rp := RaceReplay.new()
	world.add_child(rp)
	await process_frame
	await process_frame
	rp.start_recording([car])
	var pps := Engine.physics_ticks_per_second
	for k in pps * 3:
		var t := float(k) / pps
		if k == int(pps * 0.5):
			car.raise_shield()
		if k == int(pps * 1.0):
			car.gold_left = 5.0
			car.start_track_sus()
		if k == int(pps * 1.5):
			car.air_trick_glow = 1.0
			car.air_trick_chain = 2
			car.air_trick_done.emit("Barrel", 2, 10.0)
		if k == int(pps * 2.0):
			car.hit_taken.emit()
		rp._physics_process(1.0 / pps)
	rp.recording = false
	car.set_physics_process(false)
	car.raise_shield()
	car._drop_shield()
	car.sus_left = 0.0
	car.gold_left = 0.0
	car.air_trick_glow = 0.0
	# Play it back by hand (the parts that show the effects).
	rp.set_process(false)
	rp.playing = true
	rp._ev_next.assign([0])
	rp._fx_was.assign([0])
	rp._apply(0.2, 0.02)
	if car._bubble != null:
		bad.append("shield too early")
	rp._apply(0.8, 0.02)
	if car._bubble == null:
		bad.append("no shield in the replay")
	rp._apply(1.2, 0.02)
	if car._gold_mug == null:
		bad.append("no gold mug")
	if car._fedora == null or not car._fedora.visible:
		bad.append("no fedora")
	rp._apply(1.6, 0.02)
	if car.air_trick_glow < 0.5:
		bad.append("no trick glow")
	var fx: CarEffects = null
	for ch in car.get_children():
		if ch is CarEffects:
			fx = ch
	if fx == null or fx._trick_flash <= 0.0:
		bad.append("no trick flash")
	var ev_before: int = rp._ev_next[0]
	rp._apply(2.1, 0.02)
	if rp._ev_next[0] <= ev_before:
		bad.append("the hit wasn't shown")
	car.replay_clear()
	if car._bubble != null or car._gold_mug != null or (car._fedora and car._fedora.visible) or car.air_trick_glow > 0.0:
		bad.append("not plain after")
	print("REPLAY FX TEST ", "PASS" if bad.is_empty() else "FAIL %s" % [bad])
	quit()
