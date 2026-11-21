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

const DIR := "res://assets/sfx/voice/chr/"
const GAP := 3.0
## (Nov 21, Rauel) An "attack" line waits ATTACK_GAP after any line (less
## chatter in a fight).
const ATTACK_GAP := 5.0
const DUCK_DB := -4.0
const PRIO := {"select": 2, "win": 2, "lose": 2, "special": 1, "start": 1, "overtake": 0, "hit": 0, "attack": 0}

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
static func say(driver_id: String, moment: String, prio := -1) -> void:
	if driver_id == "" or lines_of(driver_id, moment).is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _me == null or not is_instance_valid(_me):
		_me = DriverVoice.new()
		_me.name = "DriverVoice"
		tree.root.add_child.call_deferred(_me)
	_me._say.call_deferred(driver_id, moment, prio)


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


func _say(driver_id: String, moment: String, prio_in := -1) -> void:
	var prio := int(PRIO.get(moment, 0)) if prio_in < 0 else prio_in
	var now := Time.get_ticks_msec() / 1000.0
	if _player.playing:
		if prio < 2 or prio <= _prio:
			return
	elif now < _next_ok and prio < 2:
		return
	if moment == "attack" and now < _said_at + ATTACK_GAP:
		return
	var files := lines_of(driver_id, moment)
	var key := driver_id + "_" + moment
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
