extends SceneTree
## Music Mode's band (Oct 18): checks the performers' data and atlases, who's
## picked (never the player's own driver), the strum's downstroke landing on
## the beat, and every reaction (walk on, accent, miss, hype, boost, solo,
## win, fail). Prints BAND_TEST checked=N failed=N.
## godot --headless --path . -s res://tools/rhythm/band_test.gd
const MOVES := ["guitar_idle", "guitar_strum", "guitar_accent", "guitar_miss", "guitar_boost",
	"guitar_solo", "guitar_hype", "guitar_walk_on", "guitar_win", "guitar_fail"]
var checked := 0
var failed := 0


func _check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _initialize() -> void:
	var ids := RhythmBand.available()
	_check(ids.size() >= 3, "at least three performers have art (%s)" % [ids])
	for id in ids:
		var meta: Dictionary = RhythmBand.DATA.DATA[id]
		var tex: Texture2D = load("res://assets/rhythm/performers/%s.webp" % id)
		_check(tex != null, "%s atlas loads" % id)
		for m in MOVES:
			_check(meta.moves.has(m), "%s has %s" % [id, m])
		_check(tex.get_height() == int(meta.cell[1]) * MOVES.size(), "%s atlas height" % id)
		_check(not (meta.moves.guitar_strum.hits as Array).is_empty(), "%s strum has downstroke frames" % id)

	var chart := RhythmChart.new()
	chart.bpm = 120.0
	chart.first_beat = 0.5
	var notes: Array[Dictionary] = []
	for i in 40:
		notes.append({"t": 1.0 + i * 0.5, "lane": i % 5})
	chart.notes = notes
	# The player's driver plays in the middle; the other two vary.
	var seen := {}
	for id in ids:
		for k in 6:
			var b := RhythmBand.new()
			b.setup(chart, id)
			var mid: Dictionary = b.performers.filter(func(p): return p.x == float(RhythmBand.SLOTS[0][0]))[0]
			_check(mid.id == id, "%s plays in the middle when the player drives them" % id)
			_check(b.ids().size() == mini(3, ids.size()), "three on stage (%s)" % [b.ids()])
			_check(b.ids().count(id) == 1, "%s only once" % id)
			seen[str(b.ids())] = true
			b.free()
	_check(seen.size() > ids.size(), "the other two change between songs")
	var nb := RhythmBand.new()
	nb.setup(chart, "noah")
	_check(nb.ids().size() == mini(3, ids.size()), "a driver without art: three others")
	nb.free()

	var band := RhythmBand.new()
	band.setup(chart, "", ids.slice(0, 3))
	band.count_in()
	band.update(-1.0, 0.1, false)
	for p in band.performers:
		_check(p.move == "guitar_walk_on", "count-in: walking on")
	# Strumming once the notes come, the downstroke on each beat.
	for k in 30:
		band.update(0.6 + k * 0.05, 0.05, false)
	for p in band.performers:
		_check(p.move == "guitar_strum", "%s strums with notes coming (%s)" % [p.id, p.move])
		var hits: Array = p.meta.moves.guitar_strum.hits
		for beat in [4, 5, 6, 9]:
			band.update(chart.first_beat + beat * 0.5 + 0.001, 0.0, false)
			_check(hits.has(band.frame_of(p)), "%s downstroke on beat %d (frame %d, hits %s)" % [p.id, beat, band.frame_of(p), hits])
	# Every 10th note: one accent; 25: all jump.
	band.on_hit(10)
	var accents := band.performers.filter(func(p): return p.move == "guitar_accent").size()
	_check(accents == 1, "every 10th note: one accent (%d)" % accents)
	band.on_hit(25)
	_check(band.performers.all(func(p): return p.move == "guitar_hype"), "streak 25: all jump")
	for k in 40:
		band.update(4.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return p.move == "guitar_strum"), "back to strumming after a one-shot")
	# Misses.
	band.on_miss(3)
	_check(band.performers.filter(func(p): return p.move == "guitar_miss").size() == 1, "a miss: one winces")
	band.on_miss(30)
	_check(band.performers.all(func(p): return p.move == "guitar_miss"), "streak of 30 broken: all wince")
	for k in 40:
		band.update(6.0 + k * 0.05, 0.05, false)
	# Boost: guitars up, then the solo while it lasts, then back.
	band.on_boost()
	_check(band.performers.all(func(p): return p.move == "guitar_boost"), "boost: guitars up")
	for k in 40:
		band.update(8.0 + k * 0.05, 0.05, true)
	_check(band.performers.all(func(p): return p.move == "guitar_solo"), "solo while boosting")
	for k in 10:
		band.update(10.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return p.move == "guitar_strum"), "back to strumming after the boost")
	# A pause in the song: sway.
	for k in 10:
		band.update(30.0 + k * 0.05, 0.05, false)
	_check(band.performers.all(func(p): return p.move == "guitar_idle"), "no notes near: sway")
	# The end, held.
	band.finish(true)
	for k in 60:
		band.update(40.0 + k * 0.05, 0.05, false)
	for p in band.performers:
		_check(p.move == "guitar_win" and band.frame_of(p) == int(p.meta.moves.guitar_win.frames) - 1, "%s holds the win pose" % p.id)
	band.on_miss(50)
	_check(band.performers.all(func(p): return p.move == "guitar_win"), "nothing interrupts the end")
	var b2 := RhythmBand.new()
	b2.setup(chart, "", ids.slice(0, 3))
	b2.finish(false)
	_check(b2.performers.all(func(p): return p.move == "guitar_fail"), "a low score: the shrug")
	b2.free()
	band.free()
	print("BAND_TEST checked=%d failed=%d" % [checked, failed])
	quit(1 if failed else 0)
