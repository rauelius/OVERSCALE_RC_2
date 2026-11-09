extends SceneTree
## (Nov 9) Music Battles in split screen still play after the online changes:
## SEATS seats (one person, the rest computer players), a few seconds of the
## first song; the computer players score, the columns split the screen, and
## a boost attack from a computer player lands. Prints MUSIC_SPLIT_RESULT.
##   godot --headless --path . -s res://tools/tests/music_battle_split_test.gd
var f := 0
var t := 0.0
var battle: Node
var failed := 0


func _initialize() -> void:
	var n := int(OS.get_environment("SEATS")) if OS.get_environment("SEATS") != "" else 3
	RhythmSession.set_playlist_mode(false)
	RhythmSession.battle_mode = true
	var songs: Array = load("res://scripts/net/net_lobby.gd").call("_music_songs")
	RhythmSession.song_id = str(songs[0])
	RhythmSession.difficulty = "normal"
	var seats: Array = [{"driver": "chase", "cpu": false, "device": -2}]
	for d in ["amelia", "samantha", "noah"].slice(0, n - 1):
		seats.append({"driver": d, "cpu": true})
	RhythmSession.battle_seats = seats
	RhythmSession.battle_total = seats.size()
	change_scene_to_file(RhythmSession.BATTLE_SCENE)


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		failed += 1


func _process(delta: float) -> bool:
	t += delta
	if battle == null:
		battle = current_scene if current_scene and current_scene.get("seats") != null else null
		return false
	var clock: RhythmClock = battle.get("clock")
	# A computer player's boost, early, so an attack lands.
	if clock and clock.time() > 4.0 and f == 0:
		f = 1
		var cpu = battle.get("seats")[1]
		cpu.judge.boost_meter = 0.5
		cpu.cpu_boost_level = 1
	if t > 22.0:
		var seats: Array = battle.get("seats")
		_ok(battle.get("net") == null, "not online")
		_ok(seats.size() == int(RhythmSession.battle_seats.size()), "%d seats" % seats.size())
		var w: float = 1600.0 / seats.size()
		_ok(absf((seats[1].highway as Control).position.x - w) < 1.0 and (seats[1].highway as Control).visible, "the columns split the screen")
		_ok(seats[1].judge.score > 0, "a computer player scores (%d)" % seats[1].judge.score)
		var attacked := false
		for s in seats:
			attacked = attacked or s.highway.is_attacked() or s.highway.attack_left > 0.0
		_ok(attacked or int(seats[1].get("aim_level")) > 0, "a computer player's boost turned into an attack")
		_ok(battle.get("_main") == seats[0], "the band follows the first seat")
		print("MUSIC_SPLIT_RESULT failed=%d" % failed)
		quit(failed)
		return true
	return false
