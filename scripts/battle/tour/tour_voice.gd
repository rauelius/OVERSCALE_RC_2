class_name TourVoice
extends Node
## The Connecticut Tour's voices (Rauel's recordings, Oct 15): Shen Viento
## (the host on the radio, then in person in Level 8) and Eliza Viento (the
## Level 4 boss). The TourDirector owns one ("TourVoice") and every line
## goes through it, one at a time:
##   speak()  a speech (Shen's transmissions, a boss's intro / phase lines /
##            defeat, the outros and endings): one or more parts, played in
##            order with GAP between them; each part's text shows (through
##            `show`) as it starts. Speeches queue behind each other; they
##            never cut each other off.
##   bark()   a short in-person reaction (hurt, taunt, an attack, a grunt):
##            only into silence (never over or queued behind a speech), a
##            cooldown per kind plus a shared CHATTER gap, a random pick
##            that doesn't repeat the last one. A higher `prio` bark can cut
##            a lower one that's playing. A new speech drops nothing that's
##            playing (a bark is short) but barks are never left pending.
##   stop()   silence now and forget the queue (the intro skipped, the pause
##            menu, the level over, leaving).
## Files: res://assets/sfx/voice/<shen|eliza>/<id>.ogg. A missing file is
## never an error: its part shows as text for its `seconds` (or a reading
## time) instead, so text-only stays the fallback.
## Buses (made at runtime when the layout hasn't got them): "Voice" (to
## Master; the Settings "Voices" slider), "VoiceRadio" (Shen's transmissions:
## band-passed ~300-3400 Hz, a little drive; into Voice) and "VoiceRobot"
## (the facility computer; into Voice). The Music bus ducks DUCK_DB while a
## line plays (an Amplify effect on it, so the Settings volume is untouched).

signal line_started(id: String)

const DIR := "res://assets/sfx/voice/"
const GAP := 0.35            # between the parts of a speech (and speeches)
const CHATTER := 2.5         # after a bark, before the next one
const DUCK_DB := -6.0
const BUS := "Voice"
const RADIO_BUS := "VoiceRadio"
const ROBOT_BUS := "VoiceRobot"
const DUCK_FX := "VoiceDuck"

## Where `show` puts a part's text: func(title: String, text: String, seconds: float).
var show: Callable
## Every id started, in order (files and text-only parts alike; for tests).
var played: Array[String] = []

var _player: AudioStreamPlayer
var _queue: Array = []          # parts still to come: Dictionaries (see _part)
var _cur := {}                  # the part playing ({} = quiet)
var _cur_left := 0.0            # till the next part may start
var _time := 0.0
var _last_bark := {}            # key -> _time
var _last_any_bark := -INF
var _last_pick := {}            # key -> id
var _duck: AudioEffectAmplify
var _duck_on := false
var _speeches := 0


func _ready() -> void:
	ensure_buses()
	_player = AudioStreamPlayer.new()
	_player.name = "Line"
	_player.bus = BUS
	add_child(_player)
	var mi := AudioServer.get_bus_index("Music")
	if mi >= 0:
		for i in AudioServer.get_bus_effect_count(mi):
			var fx := AudioServer.get_bus_effect(mi, i)
			if fx.resource_name == DUCK_FX:
				_duck = fx as AudioEffectAmplify
		if _duck == null:
			_duck = AudioEffectAmplify.new()
			_duck.resource_name = DUCK_FX
			AudioServer.add_bus_effect(mi, _duck)
		_duck.volume_db = 0.0


func _exit_tree() -> void:
	if _duck:
		_duck.volume_db = 0.0
	_duck_on = false


# ------------------------------------------------------------ files
static func path_of(id: String) -> String:
	return DIR + id.get_slice("_", 0) + "/" + id + ".ogg"


static func has_line(id: String) -> bool:
	return id != "" and ResourceLoader.exists(path_of(id))


static func stream_of(id: String) -> AudioStream:
	return load(path_of(id)) as AudioStream if has_line(id) else null


## The recording's length in seconds (0 when there's no file).
static func length_of(id: String) -> float:
	var s := stream_of(id)
	return s.get_length() if s else 0.0


## How long a part with no recording stays up: a reading time.
static func read_time(text: String) -> float:
	return clampf(text.length() * 0.06, 2.0, 12.0)


## Shen's lines over the radio: everything of his but the boss fight
## (shen_boss_*, in person; the facility computer has its own filter).
static func radio_for(id: String) -> String:
	if id == "shen_boss_system_01":
		return ROBOT_BUS
	if id.begins_with("shen_") and not id.begins_with("shen_boss_") and not id.begins_with("shen_fx_"):
		return RADIO_BUS
	return BUS


static func ensure_buses() -> void:
	var made := false
	if AudioServer.get_bus_index(BUS) < 0:
		_add_bus(BUS, "Master")
		made = true
	if AudioServer.get_bus_index(RADIO_BUS) < 0:
		var i := _add_bus(RADIO_BUS, BUS)
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 300.0
		AudioServer.add_bus_effect(i, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 3400.0
		AudioServer.add_bus_effect(i, lp)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.22
		dist.post_gain = -3.0
		AudioServer.add_bus_effect(i, dist)
		var amp := AudioEffectAmplify.new()
		amp.volume_db = 2.0       # (the band-pass takes some level off)
		AudioServer.add_bus_effect(i, amp)
		made = true
	if AudioServer.get_bus_index(ROBOT_BUS) < 0:
		var i := _add_bus(ROBOT_BUS, BUS)
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 380.0
		AudioServer.add_bus_effect(i, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 4200.0
		AudioServer.add_bus_effect(i, lp)
		var ch := AudioEffectChorus.new()
		ch.voice_count = 2
		ch.set_voice_delay_ms(0, 4.0)
		ch.set_voice_delay_ms(1, 9.0)
		ch.set_voice_rate_hz(0, 0.1)
		ch.set_voice_rate_hz(1, 0.1)
		ch.set_voice_depth_ms(0, 0.2)
		ch.set_voice_depth_ms(1, 0.2)
		ch.dry = 0.7
		ch.wet = 0.6
		AudioServer.add_bus_effect(i, ch)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_LOFI
		dist.drive = 0.35
		dist.post_gain = -4.0
		AudioServer.add_bus_effect(i, dist)
		made = true
	if made:
		# (The "Voices" slider's level, now the bus is there.)
		var st := Engine.get_main_loop() as SceneTree
		var s := st.root.get_node_or_null("Settings") if st else null
		if s and s.has_method("apply_volumes"):
			s.call("apply_volumes")


static func _add_bus(n: String, send: String) -> int:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, n)
	AudioServer.set_bus_send(i, send)
	return i


# ------------------------------------------------------------ speeches and barks
## A speech: `parts` is [[id, text], ...] or [[id, text, seconds], ...]
## (`seconds`: the least time its text stays up). opts:
##   title  the panel's title ("SHEN VIENTO"), per part or for them all
##   bus    force a bus (default: radio_for(the first id that isn't fx))
##   keep   true: survives stop(true) (a boss's defeat line into the results)
##   expire seconds: if it's still waiting behind another speech this long,
##          it's dropped (a reaction to an event that's long past)
##   show   a Callable to show the text instead of `show`
## Returns how long it will take once it starts (its parts and gaps).
func speak(parts: Array, opts := {}) -> float:
	var bus := str(opts.get("bus", ""))
	if bus == "":
		bus = BUS
		for p in parts:
			if not str(p[0]).contains("_fx_") and str(p[0]) != "eliza_sip_01":
				bus = radio_for(str(p[0]))
				break
	var total := 0.0
	for k in parts.size():
		var p: Array = parts[k]
		var it := _part(str(p[0]), str(p[1]), float(p[2]) if p.size() > 2 else 0.0, false)
		it.title = str(opts.get("title", ""))
		it.bus = bus
		it.keep = bool(opts.get("keep", false))
		it.show = opts.get("show", Callable())
		it.last = k == parts.size() - 1
		it.speech = _speeches
		it.deadline = _time + float(opts.get("expire", INF))
		total += float(it.dur) + (GAP if not it.last else 0.0)
		_queue.append(it)
	_speeches += 1
	# (A bark is never left waiting behind a speech.)
	_queue = _queue.filter(func(q): return not bool(q.bark))
	if _cur.is_empty():
		_next()
	return total


## A bark: one of `ids` (a random one, not the last one picked for `key`),
## if it's quiet and `key`'s cooldown is over. prio: 0 a grunt, 1 a line,
## 2 a line that may cut a lower bark. True if it plays.
func bark(key: String, ids: Array, cooldown := 6.0, prio := 1, opts := {}) -> bool:
	if _time - float(_last_bark.get(key, -INF)) < cooldown:
		return false
	if not _queue.is_empty():
		return false
	if not _cur.is_empty():
		if not bool(_cur.bark) or int(_cur.prio) >= prio:
			return false
	elif prio < 2 and _time - _last_any_bark < CHATTER:
		return false
	var have: Array = ids.filter(func(i): return has_line(str(i)))
	if have.is_empty():
		return false
	if have.size() > 1:
		have.erase(_last_pick.get(key, ""))
	var id := str(have[randi() % have.size()])
	_last_pick[key] = id
	_last_bark[key] = _time
	_last_any_bark = _time
	var it := _part(id, str(opts.get("text", "")), 0.0, true)
	it.prio = prio
	it.title = str(opts.get("title", ""))
	it.bus = str(opts.get("bus", radio_for(id)))
	it.last = true
	if not _cur.is_empty():
		_player.stop()
	_cur = {}
	_queue.push_front(it)
	_next()
	return true


## Silence, and nothing more to come. keep_marked: a speech marked `keep`
## that's playing (or queued) carries on.
func stop(keep_marked := false) -> void:
	if keep_marked:
		_queue = _queue.filter(func(q): return bool(q.keep))
		if not _cur.is_empty() and bool(_cur.keep):
			return
	else:
		_queue.clear()
	_player.stop()
	if not _cur.is_empty() and bool(_cur.bark):
		_last_any_bark = _time
	_cur = {}
	_cur_left = 0.0
	if not _queue.is_empty():
		_next()


## Something's playing or waiting.
func busy() -> bool:
	return not _cur.is_empty() or not _queue.is_empty()


## A speech is playing or waiting (not just a bark).
func speaking() -> bool:
	return not _queue.is_empty() or (not _cur.is_empty() and not bool(_cur.bark))


## The id playing ("" when quiet).
func current() -> String:
	return "" if _cur.is_empty() else str(_cur.id)


func _part(id: String, text: String, seconds: float, is_bark: bool) -> Dictionary:
	var file := has_line(id)
	var dur := length_of(id) if file else (seconds if seconds > 0.0 else read_time(text))
	return {"id": id, "text": text, "seconds": seconds, "file": file, "dur": dur, "bark": is_bark, "prio": 0,
		"title": "", "bus": BUS, "keep": false, "show": Callable(), "last": true}


func _next() -> void:
	# (A speech that waited past its deadline: dropped, all its parts.)
	while not _queue.is_empty() and float(_queue[0].get("deadline", INF)) < _time:
		var gone := int(_queue[0].speech)
		print("VOICE %s (dropped: waited too long)" % str(_queue[0].id))
		_queue = _queue.filter(func(q): return int(q.get("speech", -1)) != gone)
	if _queue.is_empty():
		_cur = {}
		return
	_cur = _queue.pop_front()
	var id := str(_cur.id)
	var dur := float(_cur.dur)
	_cur_left = dur + (GAP if not bool(_cur.last) or not _queue.is_empty() else 0.0)
	played.append(id)
	if bool(_cur.file):
		_player.stop()
		_player.stream = stream_of(id)
		_player.bus = str(_cur.bus) if AudioServer.get_bus_index(str(_cur.bus)) >= 0 else BUS
		_player.play()
		print("VOICE %s (%.1fs, %s)" % [id, dur, _player.bus])
	else:
		print("VOICE %s (no file: text only)" % id)
	if str(_cur.text) != "":
		var c: Callable = _cur.show if (_cur.show as Callable).is_valid() else show
		if c.is_valid():
			var up := maxf(float(_cur.seconds), dur + 0.5) if bool(_cur.file) else (float(_cur.seconds) if float(_cur.seconds) > 0.0 else dur + 0.5)
			c.call(str(_cur.title), str(_cur.text), up)
	line_started.emit(id)


func _process(delta: float) -> void:
	_time += delta
	var want := not _cur.is_empty() and bool(_cur.file)
	if _duck:
		_duck.volume_db = move_toward(_duck.volume_db, DUCK_DB if want else 0.0, delta * (24.0 if want else 8.0))
	if _cur.is_empty():
		return
	_cur_left -= delta
	if _cur_left <= 0.0:
		if bool(_cur.bark):
			_last_any_bark = _time
		_cur = {}
		_next()
