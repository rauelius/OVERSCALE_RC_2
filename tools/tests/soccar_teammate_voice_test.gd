extends SceneTree
## (Nov 11, Rauel: computer teammates were mute when they scored) A 2 v 2
## match: a goal by your computer teammate plays their voice line; a goal
## by the other team's computer player doesn't.
## Run: godot --headless --path . -s res://tools/tests/soccar_teammate_voice_test.gd -- --no-dev
var main: Node
var mgr: SocManager
var frame := 0
var failed := 0
var mate: RCCar
var rival: RCCar


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 2
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


func _voice_playing() -> bool:
	var dv := root.get_node_or_null("DriverVoice")
	return dv != null and dv.get("_player") != null and (dv.get("_player") as AudioStreamPlayer).playing


func _process(_d: float) -> bool:
	frame += 1
	match frame:
		30:
			mgr = main.get_node("SocManager")
			var me_team := int(mgr.teams.get(mgr.human, 0))
			for c in mgr.teams:
				if c != mgr.human and (c as RCCar).bot:
					if int(mgr.teams[c]) == me_team and mate == null:
						mate = c
					elif int(mgr.teams[c]) != me_team and rival == null:
						rival = c
			_ok(mate != null and mate.driver_id != "", "a computer teammate: %s" % (mate.driver_id if mate else "none"))
			mgr.ball.last_touch = rival
			mgr._goal(1 - me_team)
		45:
			_ok(_voice_playing(), "the other team's goal: their computer player says their victory line (Nov 21)")
			mgr.ball.last_touch = mate
			mgr._goal(int(mgr.teams.get(mgr.human, 0)))
		50:
			_ok(_voice_playing(), "your teammate's goal: they cheer")
			print("SOC_TEAMMATE_VOICE_RESULT failed=%d" % failed)
			quit(failed)
	return false
