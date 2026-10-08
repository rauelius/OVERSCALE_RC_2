extends SceneTree
## Weapons round 3 (Oct 8 notes), on Backyard Canyon in a race:
##  1. Foam dart fired at a wall: bounces (counts them), then is gone.
##  2. Top of Doom: launched from last place, chases down the car one place
##     ahead (spins it out).
##  3. Drone: beams up the leader and holds it; the leader shakes left/right
##     and gets out early; with a shield up, the shield just vanishes.
##  4. Start boost: gas pressed just before GO gives a full meter.
## Run with INTRO=0.
var main: Node
var rm: Node
var you: RCCar
var f := 0
var lines: Array = []
var dart: FoamDart
var top: TopOfDoom
var top_target: RCCar
var top_hit := -1
var drone: DroneAttack
var lead: RCCar
var beam_start := -1
var beam_end := -1
var escaped := false


func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
	you = main.get_node("Car")


func _physics_process(_d: float) -> bool:
	f += 1
	var st := int(rm.get("state"))
	# 4. Start boost: press the gas a hair before GO.
	if st == 0 and float(rm.get("_countdown")) < 0.2 and not has_meta("gas"):
		set_meta("gas", true)
		Input.action_press("accelerate")
	if st == 1 and not has_meta("go"):
		set_meta("go", f)
		lines.append("4. start boost: meter %.0f (pressed %.2f s before GO)" % [you.boost, 0.2])
	if not has_meta("go"):
		return false
	var g := int(get_meta("go"))
	if f == g + 30:
		Input.action_release("accelerate")
		# 1. Dart straight at the barrier, at an angle.
		you.global_basis = you.global_basis.rotated(Vector3.UP, 0.9)
		you.set_item("dart")
		Weapons.use(you)
		for n in main.get_children():
			if n is FoamDart:
				dart = n
	if dart and is_instance_valid(dart):
		set_meta("bounces", dart.get("_bounced"))
	elif dart != null and not has_meta("dart_done"):
		set_meta("dart_done", true)
		lines.append("1. dart bounced %d times, then gone at f=%d" % [int(get_meta("bounces", 0)), f - g])
	if f == g + 31:
		lines.append("   dart found: %s" % (dart != null))
	if f == g + 399:
		lines.append("   dart at g+399: valid %s, bounces %s" % [is_instance_valid(dart), get_meta("bounces", -1)])
	if f == g + 400:
		# 2. Top of Doom from last place.
		var order: Array = rm.racers.duplicate()
		order.sort_custom(rm._ahead_of)
		var last: RCCar = order[order.size() - 1].car
		top_target = TopOfDoom.pick_target(last, false)
		top_target.hit_taken.connect(func(): if top_hit < 0: top_hit = f)
		last.set_item("top")
		Weapons.use(last)
		for n in last.get_parent().get_children():
			if n is TopOfDoom:
				top = n
		lines.append("2. top from %s (P%d) at %s (P%d), %.0f m away" % [last.name, rm.place_of(last), top_target.name, rm.place_of(top_target), last.global_position.distance_to(top_target.global_position)])
	if f == g + 1100:
		lines.append("   top hit its target: %s after %.1f s" % [top_hit > 0, (top_hit - g - 400) / 60.0 if top_hit > 0 else -1.0])
		# 3. Drone at the leader; the leader shakes the stick.
		var order: Array = rm.racers.duplicate()
		order.sort_custom(rm._ahead_of)
		lead = order[0].car
		var launcher: RCCar = order[order.size() - 1].car
		launcher.set_item("drone")
		launcher.boost = 100.0
		if lead.shield_left > 0.0:
			lead.call("_drop_shield")
		lead.set_item("")
		Weapons.use(launcher)
		lines.append("   drone from %s at leader %s" % [launcher.name, lead.name])
	if top and is_instance_valid(top) and f % 60 == 0:
		lines.append("   top f=%d at %s, target at %s, homing %s" % [f - g, top.global_position.round(), top_target.global_position.round(), top.get("_homing")])
	if f > g + 1100 and f % 60 == 0 and f < g + 1700:
		for n in main.get_children():
			if n is DroneAttack:
				lines.append("   drone f=%d %s state %s at %s target %s (%s)" % [f - g, n.name, n.get("_state"), (n as Node3D).global_position.round(), n.get("target").name if n.get("target") else "-", (n.get("target") as Node3D).global_position.round() if n.get("target") else Vector3.ZERO])
	if lead and beam_start < 0 and lead.in_beam():
		beam_start = f
		lead.beam_ended.connect(func(e): beam_end = f; escaped = e, CONNECT_ONE_SHOT)
	if lead and lead.in_beam() and lead.bot:
		pass   # (the AI shakes on its own)
	if f == g + 1700:
		lines.append("3. drone beam held the leader %s: %.2f s, escaped by shaking: %s" % [beam_start > 0, (beam_end - beam_start) / 60.0 if beam_end > 0 else -1.0, escaped])
		# With a shield.
		lead.raise_shield()
		var order: Array = rm.racers.duplicate()
		order.sort_custom(rm._ahead_of)
		var launcher: RCCar = order[order.size() - 1].car
		launcher.set_item("drone")
		Weapons.use(launcher)
		set_meta("shield_test", f)
	if has_meta("shield_test") and f == int(get_meta("shield_test")) + 600:
		lines.append("   with a shield: shield gone %s, held %s" % [lead.shield_left <= 0.0, lead.in_beam()])
		for l in lines:
			print(l)
		return true
	if f > 6000:
		for l in lines:
			print(l)
		print("TIMEOUT")
		return true
	return false
