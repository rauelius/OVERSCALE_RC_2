class_name DriverVoice
extends Node
## The drivers' own lines (Nov 6, 2026, Rauel's recordings): each driver
## speaks at seven moments, in every mode:
##   select    picked on driver select
##   start     GO (a race, a BattlesVille match, a Wheel-Ball kickoff)
##   overtake  passing someone in a race; wrecking someone or scoring (a taunt)
##   hit       getting hit
##   attack    (Nov 20, BattlesVille) your attack landing on someone
##   special   firing their BattlesVille special
##   win, lose the end of a race or a match
## Only the players' drivers speak (split screen: anyone's), never two at
## once, and at most one line every GAP seconds; select, win and lose may cut
## a smaller line short. Files: res://assets/sfx/voice/chr/
## chr_<driver id>_<moment>_<NN>.ogg (from 01); a driver with no recordings
## just stays quiet. On the "Voice" bus (the Settings slider), the music
## dipping DUCK_DB while a line plays (music stays the priority).
## Lines: project docs claude/orc-voice-lines-new-drivers.md and
## claude/orc-voice-lines-first-12-refresh.md.
##
## (Nov 25, Rauel) Relationship lines: when a line is about another driver
## the speaker has a relationship with (the `about` argument: who hit you,
## who you passed / wrecked / scored on, who was in the race you won, the
## teammate who scored), half the time (a coin flip) the line is one written
## for that pair: chr_<driver id>_<moment>_to_<other id>_<NN>.ogg (from 01).
## Which pairs and moments exist is read from the files; only the 21 drivers
## have them. Moments: hit, attack, overtake, win, and "cheer" (your
## teammate scored; it has only relationship lines). Same priorities and
## gaps as the normal lines; the same take never twice in a row per
## speaker + moment + target. Pairs: claude/story-relationships-table-nov24.md;
## lines: claude/orc-voice-lines-relationships-nov24.md.

const DIR := "res://assets/sfx/voice/chr/"
const GAP := 3.0
## (Nov 21, Rauel) An "attack" line waits ATTACK_GAP after any line (less
## chatter in a fight).
const ATTACK_GAP := 5.0
const DUCK_DB := -4.0
const PRIO := {"select": 2, "win": 2, "lose": 2, "special": 1, "start": 1, "overtake": 0, "hit": 0, "attack": 0, "cheer": 0}
## (Nov 25, Rauel Q4) How often a fitting relationship line is used.
const ABOUT_CHANCE := 0.5

static var _me: DriverVoice
static var _files := {}   # "<id>_<moment>" -> Array of paths

var _player: AudioStreamPlayer
var _prio := -1
var _next_ok := 0.0
var _said_at := -100.0
var _last := {}
var _duck: AudioEffectAmplify
var _ducking := false


## `driver_id` says a `moment` line, if they have one and the rules allow.
## (`prio` >= 0: that priority instead of the moment's; Nov 21: an
## opponent's goal line is "win" said at the lowest priority.)
## (Nov 25) `about`: the other driver(s) the line is about: a driver id, a
## car (its driver_id), or an Array of them; one with lines for this pair is
## picked at random, and used ABOUT_CHANCE of the time (`chance`).
## (Nov 25) Quiet while Amelia & Jozi's tutorial talks (Q24).
static var muted := false


static func say(driver_id: String, moment: String, prio := -1, about: Variant = null, chance := ABOUT_CHANCE) -> void:
	if driver_id == "" or muted:
		return
	var target := pick_target(driver_id, moment, about, chance)
	if target == "" and lines_of(driver_id, moment).is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _me == null or not is_instance_valid(_me):
		_me = DriverVoice.new()
		_me.name = "DriverVoice"
		tree.root.add_child.call_deferred(_me)
	_me._say.call_deferred(driver_id, moment, prio, target)


## (Nov 9) A line is playing (or about to: say() starts it next frame).
static func speaking() -> bool:
	if _me == null or not is_instance_valid(_me):
		return false
	return _me._player != null and _me._player.playing


## A driver's recordings for a moment (looked up once).
static func lines_of(driver_id: String, moment: String) -> Array:
	var key := driver_id + "_" + moment
	if not _files.has(key):
		var out := []
		for n in range(1, 13):   # (up to 12 a moment)
			var p := DIR + "chr_%s_%s_%02d.ogg" % [driver_id, moment, n]
			if not ResourceLoader.exists(p):
				break
			out.append(p)
		_files[key] = out
	return _files[key]


## (Nov 25) Who the line will be about: one of `about` with lines for this
## pair (random), `chance` of the time; "" = a normal line.
static func pick_target(driver_id: String, moment: String, about: Variant, chance := ABOUT_CHANCE) -> String:
	var options := related(driver_id, moment, about)
	if options.is_empty() or randf() >= chance:
		return ""
	return str(options.pick_random())


## (Nov 25) `driver_id`'s relationship lines about `other` for a moment.
static func lines_about(driver_id: String, moment: String, other: String) -> Array:
	var key := "%s_%s_to_%s" % [driver_id, moment, other]
	if not _files.has(key):
		var out := []
		if other != "" and other != driver_id:
			for n in range(1, 13):
				var p := DIR + "chr_%s_%02d.ogg" % [key, n]
				if not ResourceLoader.exists(p):
					break
				out.append(p)
		_files[key] = out
	return _files[key]


## (Nov 25) The driver ids in `about` (an id, a car, or an Array of them;
## freed cars and non-drivers skipped) that `driver_id` has `moment` lines for.
static func related(driver_id: String, moment: String, about: Variant) -> Array:
	var out := []
	if about == null:
		return out
	var list: Array = about if about is Array else [about]
	for x in list:
		var id := ""
		if x is String or x is StringName:
			id = str(x)
		elif typeof(x) == TYPE_OBJECT and is_instance_valid(x):
			id = str((x as Object).get("driver_id")) if (x as Object).get("driver_id") != null else ""
		if id != "" and not out.has(id) and not lines_about(driver_id, moment, id).is_empty():
			out.append(id)
	return out


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TourVoice.ensure_buses()
	_player = AudioStreamPlayer.new()
	_player.bus = TourVoice.BUS
	add_child(_player)
	var mi := AudioServer.get_bus_index("Music")
	if mi >= 0:
		for i in AudioServer.get_bus_effect_count(mi):
			if AudioServer.get_bus_effect(mi, i).resource_name == TourVoice.DUCK_FX:
				_duck = AudioServer.get_bus_effect(mi, i) as AudioEffectAmplify
		if _duck == null:
			_duck = AudioEffectAmplify.new()
			_duck.resource_name = TourVoice.DUCK_FX
			AudioServer.add_bus_effect(mi, _duck)


func _say(driver_id: String, moment: String, prio_in := -1, about := "") -> void:
	var prio := int(PRIO.get(moment, 0)) if prio_in < 0 else prio_in
	var now := Time.get_ticks_msec() / 1000.0
	if _player.playing:
		if prio < 2 or prio <= _prio:
			return
	elif now < _next_ok and prio < 2:
		return
	if moment == "attack" and now < _said_at + ATTACK_GAP:
		return
	var files := lines_about(driver_id, moment, about) if about != "" else lines_of(driver_id, moment)
	var key := driver_id + "_" + moment + ("_to_" + about if about != "" else "")
	if files.is_empty():
		return
	var pick := str(files[randi() % files.size()])
	if files.size() > 1 and pick == str(_last.get(key, "")):
		pick = str(files[(files.find(pick) + 1) % files.size()])
	_last[key] = pick
	var st := load(pick) as AudioStream
	if st == null:
		return
	_player.stream = st
	_player.play()
	_said_at = now
	_prio = prio
	_next_ok = now + maxf(GAP, st.get_length() + 1.0)


func _process(delta: float) -> void:
	# The music dips while a line plays and comes back after (only the dip
	# this node made: the Tour and the stories run their own, deeper one).
	if _player.playing:
		_ducking = true
		if _duck and _duck.volume_db > DUCK_DB:
			_duck.volume_db = move_toward(_duck.volume_db, DUCK_DB, delta * 30.0)
	elif _ducking:
		_prio = -1
		if _duck == null or _duck.volume_db < DUCK_DB - 0.01:
			_ducking = false
		else:
			_duck.volume_db = move_toward(_duck.volume_db, 0.0, delta * 30.0)
			_ducking = _duck.volume_db < 0.0
