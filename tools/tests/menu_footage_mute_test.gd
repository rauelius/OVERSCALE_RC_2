extends SceneTree
## The main menu's race footage is silent (Oct 18, Rauel heard engines):
## opens the menu, waits for the first footage, then checks every car sound
## in it is on the muted bus, and that a hazard sound played later is too. Prints MENU_FOOTAGE_MUTE checked=N loud=N.
## godot --headless --path . -s res://tools/tests/menu_footage_mute_test.gd
var f := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func _process(_d: float) -> bool:
	f += 1
	var menu := current_scene
	var footage := menu.get_node_or_null("Footage") if menu else null
	if footage == null or f < 30:
		return f > 3000
	var players := footage.find_children("*", "AudioStreamPlayer3D", true, false)
	var cars := footage.find_children("FootageCar*", "", true, false)
	var cov0 = footage.get("_cov")
	if cars.is_empty() or f < 120 or (cov0 and int(cov0.get("_mute_frames")) > 0) or int(footage.get("_quiet_frames")) > 0:   # (wait for the muting to finish)
		if f > 3000:
			print("MENU_FOOTAGE_MUTE no footage loaded")
			return true
		return false
	var loud := 0
	for p in players:
		if (p as AudioStreamPlayer3D).bus != RaceReplay.BUS_HIDDEN:
			loud += 1
			print("loud: ", p.get_path(), " on ", (p as AudioStreamPlayer3D).bus)
	print("MENU_FOOTAGE_MUTE cars=%d checked=%d loud=%d" % [cars.size(), players.size(), loud])
	# A hazard's sound later on (a new player each time, Weapons.play_at):
	# it must start muted too (Oct 18: the occasional squeak).
	var world: Node = footage.get("_world")
	Weapons.play_at(world, Vector3.ZERO, "rattle", 0.0)
	var late: AudioStreamPlayer3D = world.get_child(world.get_child_count() - 1) as AudioStreamPlayer3D
	var late_ok := late != null and late.bus == RaceReplay.BUS_HIDDEN
	print("MENU_FOOTAGE_MUTE late hazard sound muted=%s" % late_ok)
	quit(1 if loud > 0 or not late_ok else 0)
	return true
