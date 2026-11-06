extends SceneTree
## Music Battles (Nov 6, Rauel), headless: you against two computer players.
## They play their highways, a full meter's boost picks a target and lands a
## level-4 attack, the spotlight skips anyone already under attack, and the
## Initiate Cup's songs are open in Music Battles only.
##   godot --headless --path . -s res://tools/rhythm/music_battle_test.gd
## Prints MUSIC_BATTLE_RESULT failed=<n>.

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _init() -> void:
	await process_frame
	RhythmSession.battle_mode = true
	_ok(RhythmUnlocks.unlocked("race") and RhythmUnlocks.unlocked("menu") and not RhythmUnlocks.initiate_song("boss_samantha"), "Music Battles: the Initiate Cup's songs and the menu song are open")
	RhythmSession.song_id = "race"
	RhythmSession.difficulty = "normal"
	RhythmSession.battle_seats = [{"driver": "chase", "cpu": false, "device": -2}, {"driver": "amelia", "cpu": true}, {"driver": "tyrone", "cpu": true}]
	var b := (load(RhythmSession.BATTLE_SCENE) as PackedScene).instantiate()
	root.add_child(b)
	while b.clock == null or b.clock.time() < 6.0:
		await process_frame
	_ok(b.seats.size() == 3 and b.seats[1].judge.score > 0 and b.seats[2].judge.score > 0, "the computer players play (%d, %d)" % [b.seats[1].judge.score, b.seats[2].judge.score])
	# Amelia's meter full: she boosts, picks someone and attacks at level 4.
	b.seats[1].judge.boost_meter = 1.0
	b.seats[1].cpu_boost_level = 4
	var t0: float = b.clock.time()
	var hit := -1
	while b.clock.time() < t0 + 6.0 and hit < 0:
		await process_frame
		for s in b.seats:
			if s.highway.attack_level > 0:
				hit = s.i
	_ok(hit == 0 or hit == 2, "her boost lands an attack on someone else (seat %d)" % hit)
	_ok(hit >= 0 and b.seats[hit].highway.attack_level == 4 and b.seats[hit].highway.attack_by == "amelia", "a full meter is a level-4 attack")
	# Now Tyrone boosts: the one already under attack can't be picked.
	var tyrone = b.seats[2]
	if hit == 2:
		tyrone = b.seats[0]   # (Tyrone's under attack: try it from your seat instead)
	tyrone.judge.boost_meter = 0.5
	b._boost(tyrone)
	var picks := []
	for i in 30:
		await process_frame
		if tyrone.aiming:
			picks.append(tyrone.spot)
	_ok(not picks.has(hit) and not picks.is_empty(), "the spotlight skips the player under attack (%s)" % [picks.slice(0, 6)])
	print("MUSIC_BATTLE_RESULT failed=%d" % fails)
	RhythmSession.battle_mode = false
	quit(fails)
