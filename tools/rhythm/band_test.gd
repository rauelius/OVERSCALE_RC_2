extends SceneTree
## Music Lounge's band (Oct 18; four pixel players since Oct 20): checks the
## pixel sets have every move the band uses, who plays what (the player's
## driver on guitar, three others on bass, drums and mic, never twice), each
## loop's beat frame landing on the beat, and every reaction (walk on,
## accent, miss, hype, boost, solo, win, fail). Prints BAND_TEST checked=N failed=N.
## godot --headless --path . -s res://tools/rhythm/band_test.gd
const KINDS := ["idle", "walk_on", "accent", "miss", "boost", "hype", "win", "fail"]
var checked := 0
var failed := 0


func _check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _move(p: Dictionary, kind: String) -> bool:
	return p.move == p.role + "_" + kind


func _initialize() -> void:
	var ids := RhythmBand.players()
	_check(ids.size() >= 4, "at least four drivers have pixel sets (%s)" % [ids])
	for id in ids:
		var moves: Dictionary = RhythmBand.PIX.DATA[id]
		for role in RhythmBand.ROLES:
			for k in KINDS:
				_check(moves.has(role + "_" + k), "%s has %s_%s" % [id, role, k])
			_check(moves.has(RhythmBand.PLAY[role]) and moves.has(RhythmBand.SOLO[role]), "%s has the %s loops" % [id, role])

	var chart := RhythmChart.new()
	chart.bpm = 120.0
	chart.first_beat = 0.5
	var notes: Array[Dictionary] = []
	for i in 40:
		notes.append({"t": 1.0 + i * 0.5, "lane": i % 5})
	chart.notes = notes
	# The player's driver plays guitar; the other three vary.
	var seen := {}
	for id in ids:
		for k in 6:
			var b := RhythmBand.new()
			b.setup(chart, id)
			var line := b.lineup()
			_check(line.get("guitar", "") == id, "%s plays guitar when the player drives them (%s)" % [id, line])
			_check(line.size() == mini(4, ids.size()), "four on stage (%s)" % [line])
			var uniq := {}
			for i in b.ids():
				uniq[i] = true
			_check(uniq.size() == b.ids().size(), "nobody twice (%s)" % [b.ids()])
			seen[str(line)] = true
			b.free()
	_check(seen.size() > ids.size(), "the other three change between songs")

	var band := RhythmBand.new()
	band.setup(chart, "", ids.slice(0, 4))
	_check(band.lineup() == {"guitar": ids[0], "bass": ids[1], "drums": ids[2], "mic": ids[3]}, "picks go guitar, bass, drums, mic (%s)" % [band.lineup()])
	band.count_in()
	band.update(-2.0, 0.1, false)
	for p in band.performers:
		_check(_move(p, "idle") if p.role == "drums" else _move(p, "walk_on"), "count-in: %s %s" % [p.role, p.move])
	band.update(0.4, 0.1, false)   # (still counting, walked on: waiting)
	for p in band.performers:
		_check(_move(p, "idle"), "walked on, waiting for the song: %s %s" % [p.role, p.move])
	# Playing once the notes come, the beat frame on each beat.
	for k in 30:
		band.update(0.6 + k * 0.05, 0.05, false)
	for p in band.performers:
		_check(p.move == RhythmBand.PLAY[p.role], "%s plays with notes coming (%s)" % [p.role, p.move])
		var hits: Array = RhythmBand.HITS[p.move]
		for beat in [4, 5, 6, 9]:
			band.update(chart.first_beat + beat * 0.5 + 0.001, 0.0, false)
			_check(hits.has(band.frame_of(p)), "%s's beat frame on beat %d (frame %d, hits %s)" % [p.role, beat, band.frame_of(p), hits])
	# Every 10th note: one accent; 25: all hype.
	band.on_hit(10)
	var accents := band.performers.filter(func(p): return _move(p, "accent")).size()
	_check(accents == 1, "every 10th note: one accent (%d)" % accents)
	band.on_hit(25)
	_check(band.performers.all(func(p): return _move(p, "hype")), "streak 25: all hype")
	for k in 40:
		band.update(4.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return p.move == RhythmBand.PLAY[p.role]), "back to playing after a one-shot")
	# Misses.
	band.on_miss(3)
	_check(band.performers.filter(func(p): return _move(p, "miss")).size() == 1, "a miss: one winces")
	band.on_miss(30)
	_check(band.performers.all(func(p): return _move(p, "miss")), "streak of 30 broken: all wince")
	for k in 40:
		band.update(6.0 + k * 0.05, 0.05, false)
	# Boost: instruments up, then solos while it lasts, then back.
	band.on_boost()
	_check(band.performers.all(func(p): return _move(p, "boost")), "boost: instruments up")
	for k in 40:
		band.update(8.0 + k * 0.05, 0.05, true)
	_check(band.performers.all(func(p): return p.move == RhythmBand.SOLO[p.role]), "solos while boosting")
	for k in 10:
		band.update(10.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return p.move == RhythmBand.PLAY[p.role]), "back to playing after the boost")
	# A pause in the song: idle.
	for k in 10:
		band.update(30.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return _move(p, "idle")), "no notes near: idle")
	# The end, held.
	band.finish(true)
	for k in 60:
		band.update(40.0 + k * 0.05, 0.05, false)
	for p in band.performers:
		var won: bool = p.move == "drums_boost" if p.role == "drums" else _move(p, "win")
		_check(won and band.frame_of(p) == band.end_frame(p), "%s holds the win pose (%s %d)" % [p.role, p.move, band.frame_of(p)])
	band.on_miss(50)
	_check(band.performers.all(func(p): return _move(p, "win") or p.move == "drums_boost"), "nothing interrupts the end")
	var b2 := RhythmBand.new()
	b2.setup(chart, "", ids.slice(0, 4))
	b2.finish(false)
	_check(b2.performers.all(func(p): return _move(p, "fail")), "a low score: the fail")
	b2.free()
	band.free()
	print("BAND_TEST checked=%d failed=%d" % [checked, failed])
	quit(1 if failed else 0)
