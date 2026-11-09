extends SceneTree
## Online Music Battle (Nov 9): copies of the game on this computer (run by
## tools/tests/net_rhythm_test.sh: a host and joiners).
## Env: NET=host|join  OUT  DRIVER  IDX (joiner number)  CPUS (computer
##   players, host)  SONG (default: the first the lobby lists)  CUT (song
##   seconds when every copy ends its song early, default 30)  MAX
## Each copy plays its own notes (about nine in ten hit). Joiner 1 sets off a
## boost and attacks the host. Every copy logs when its song started (host
## time), whether the host was attacked (on the host's own highway and on
## each joiner's copy), and the results it showed, for the shell to compare.

var net: Node
var role := ""
var out := ""
var t := 0.0
var max_t := 150.0
var cut := 30.0
var started := false
var _begun := false
var _full_t := -1.0
var battle: Node
var _next := 0
var song_zero := -1.0
var p3 := {}
var results: Array = []
var shown_at := -1.0
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	role = OS.get_environment("NET")
	out = OS.get_environment("OUT")
	if OS.get_environment("MAX") != "":
		max_t = float(OS.get_environment("MAX"))
	if OS.get_environment("CUT") != "":
		cut = float(OS.get_environment("CUT"))
	var drv := OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else ("chase" if role == "host" else "amelia")
	Roster.selected = Roster.index_of(drv)
	Garage.selected = Garage.pool_for(Roster.current())[0]
	net = root.get_node("Net")
	_rng.seed = hash(role + OS.get_environment("IDX"))


func _begin() -> void:
	if role == "host":
		print("NET host: ", error_string(net.host()))
		var songs: Array = load("res://scripts/net/net_lobby.gd").call("_music_songs")
		var song := OS.get_environment("SONG") if OS.get_environment("SONG") != "" else str(songs[0])
		print("NET song: ", song, " of ", songs.size())
		net.set_options({"mode": "music", "song": song, "level": "normal",
			"cpus": int(OS.get_environment("CPUS")) if OS.get_environment("CPUS") != "" else 1})
	else:
		print("NET join: ", error_string(net.join("127.0.0.1")))
	net.session_ended.connect(func(why): print("NET session ended: ", why))


func _process(delta: float) -> bool:
	if not _begun:
		_begun = true
		_begin()
		return false
	t += delta
	if t > max_t:
		print("NET TIMEOUT at %.0f s" % t)
		_report(false)
		return true
	if role == "host" and not started:
		var want := int(OS.get_environment("PLAYERS")) if OS.get_environment("PLAYERS") != "" else 2
		if net.players.size() >= want:
			if _full_t < 0.0:
				_full_t = t
			elif t - _full_t > 1.0:
				started = true
				net.start_race()
	if battle == null or not is_instance_valid(battle):
		var cs := current_scene
		if cs and cs.get("net") != null:
			battle = cs
			print("NET battle: %d seats" % (battle.get("seats") as Array).size())
		return false
	var clock: RhythmClock = battle.get("clock")
	if clock == null:
		return false
	var now := clock.time()
	if song_zero < 0.0 and clock.state == RhythmClock.PLAYING:
		song_zero = float(net.host_time()) - now
		print("NET song zero at host %.3f" % song_zero)
	var me = battle.get("_main")
	if clock.state == RhythmClock.PLAYING and not battle.get("_results"):
		_play(me, now)
		if role == "join" and OS.get_environment("IDX") == "1":
			_attack_host(me, now)
		if now >= cut:
			print("NET cut at %.1f" % now)
			clock.stop()
			battle.call("_finish")
	_watch()
	# SHOT=<file.png>: this screen a moment after the attack (needs a renderer).
	if OS.get_environment("SHOT") != "" and not p3.has("shot") and clock.state == RhythmClock.PLAYING and now > float(OS.get_environment("SHOT_AT") if OS.get_environment("SHOT_AT") != "" else "8.0"):
		p3["shot"] = true
		root.get_texture().get_image().save_png(OS.get_environment("SHOT"))
	if battle.get("_results") and OS.get_environment("SHOT") != "" and shown_at >= 0.0 and not p3.has("shot_results") and t - shown_at > 1.0:
		p3["shot_results"] = true
		root.get_texture().get_image().save_png(OS.get_environment("SHOT").replace(".png", "_results.png"))
	if shown_at < 0.0 and battle.get("_results") and float(battle.get("_await_t")) < 0.0:
		shown_at = t
		for s in battle.get("seats"):
			results.append([s.i, s.driver, s.judge.score, snappedf(s.acc(), 0.1), s.remote, s.cpu])
		print("NET results: ", results)
	if shown_at >= 0.0 and t - shown_at > (4.0 if role == "host" else 2.0):
		_report(true)
		return true
	return false


## Our notes, as a player would hit them (about nine in ten, a little off).
func _play(me, now: float) -> void:
	var notes: Array = me.chart.notes
	while _next < notes.size() and float(notes[_next].t) <= now:
		var k := _next
		_next += 1
		if _rng.randf() < 0.9:
			battle.call("_press", me, int(notes[k].lane), float(notes[k].t) + _rng.randf_range(-0.03, 0.03))


## Joiner 1: a boost (its meter topped up at 6 s), then the attack, on the host.
func _attack_host(me, now: float) -> void:
	var host_seat := -1
	var r: Array = net.roster
	for i in r.size():
		if int(r[i].peer) == 1:
			host_seat = i
	if now > 6.0 and not p3.has("boosted"):
		me.judge.boost_meter = 0.5
		battle.call("_boost", me)
		p3["boosted"] = me.judge.boost_active
		p3["aiming"] = me.aiming
	elif p3.has("boosted") and not p3.has("attacked") and me.aiming and me.spot == host_seat:
		battle.call("_boost", me)
		p3["attacked"] = host_seat
		p3["attacked_at"] = now


## Who's under attack, on this screen.
func _watch() -> void:
	var r: Array = net.roster
	for s in battle.get("seats"):
		if s.highway.is_attacked() and int(r[s.i].peer) == 1:
			if role == "host" and s == battle.get("_main"):
				p3["host_saw_own_attack"] = str(s.highway.attack_by)
			elif role == "join":
				p3["saw_host_attacked"] = str(s.highway.attack_by)


func _report(ok: bool) -> void:
	var res := {"role": role, "idx": OS.get_environment("IDX"), "ok": ok and shown_at >= 0.0, "time": t, "song_zero": song_zero, "results": results, "p3": p3}
	if battle and is_instance_valid(battle):
		var ns = battle.get("net")
		if ns:
			res["snaps_in"] = ns.snaps_in
			res["events_in"] = ns.events_in
		var panels := 0
		for s in battle.get("seats"):
			if s.remote or s.cpu:
				panels += 1
		res["panels"] = panels
		res["me"] = (battle.get("_main") as Object).get("i")
	print("NET RESULT ", JSON.stringify({"role": role, "ok": res.ok}))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res))
		f.close()
