extends SceneTree
## Drivers' voices (Oct 26): files present, a line plays, the setting turns
## them off, cooldowns hold, a driver with no recordings stays quiet.
##   godot --headless --path . --script res://tools/tests/driver_voice_test.gd
const RECORDED := ["amelia", "anthony", "olivia", "samantha", "wilson"]
const MOMENTS := ["select_01", "select_02", "start_01", "start_02", "overtake_01", "overtake_02", "overtake_03",
	"hit_01", "hit_02", "hit_03", "special_01", "special_02", "win_01", "win_02", "win_03", "lose_01", "lose_02"]
var fails := 0
var f := 0


func ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var missing: Array = []
	for d in RECORDED:
		for m in MOMENTS:
			if not ResourceLoader.exists(DriverVoice.DIR + "chr_%s_%s.ogg" % [d, m]):
				missing.append(d + "_" + m)
	ok(missing.is_empty(), "all 85 recorded lines are there %s" % [missing])


func _process(_d: float) -> bool:
	f += 1
	var s := root.get_node_or_null("Settings")
	var n := root.get_node_or_null("DriverVoice") as DriverVoice
	match f:
		2:
			s.set("driver_voices", true)
			DriverVoice.say("amelia", "select", true)
		6:
			ok(n != null and n.playing(), "a line plays (Amelia, select)")
			ok(n != null and n._player.bus == "Voice", "on the Voice bus")
			# A bark while she talks: skipped.
			var before: AudioStream = n._player.stream
			DriverVoice.say("wilson", "hit")
			ok(n._player.stream == before, "a bark doesn't cut a line off")
			# A forced line does.
			DriverVoice.say("wilson", "win", true)
			ok(n._player.stream != before and str(n._player.stream.resource_path).contains("chr_wilson_win_"), "a win line cuts in")
			n._player.stop()
			n._busy_until = 0.0
			DriverVoice.say("olivia", "hit")
			ok(n.playing(), "a hit line")
			n._player.stop()
			n._busy_until = 0.0
			DriverVoice.say("olivia", "hit")
			ok(not n.playing(), "...not again within the cooldown")
			DriverVoice.say("tyrone", "win", true)
			ok(not n.playing(), "a driver with no recordings stays quiet")
			s.set("driver_voices", false)
			DriverVoice.say("anthony", "select", true)
			ok(not n.playing(), "Driver voices off: nothing")
			s.set("driver_voices", true)
			print("DRIVER VOICE TEST: %d failed" % fails)
			quit(fails)
	return false
