class_name DriverVoice
extends Node
## The drivers' own lines (Oct 26, 2026; Rauel's recordings, script in
## design/voice-script-oct26/). Files: res://assets/sfx/voice/chr/
## chr_<driver id>_<moment>_<nn>.ogg; a driver with no files just stays
## quiet. Moments: select, start, overtake, hit, special, win, lose.
## Only the people playing talk (their cars are in "human_cars"), one line
## at a time, with cooldowns so hits and passes don't chatter. Settings'
## "Driver voices" turns them off; they play on the "Voice" bus (the Voices
## slider).
##   DriverVoice.say("amelia", "win", true)   # true: cut in over a bark
##   DriverVoice.watch(car)                   # hits, passes, specials

const DIR := "res://assets/sfx/voice/chr/"
## Quiet after any line before the next bark.
const GAP := 1.2
## Seconds before the same driver says the same kind of bark again.
const COOLDOWN := {"overtake": 9.0, "hit": 7.0, "start": 3.0, "select": 0.0, "special": 2.0, "win": 0.0, "lose": 0.0}
## Battlesville: damage smaller than this doesn't get a "hit" line.
const MIN_HIT := 8.0

static var _node: DriverVoice
var _player: AudioStreamPlayer
var _busy_until := 0.0
var _last := {}        # "id/moment" -> time said
var _files := {}       # "id/moment" -> Array of paths
var _last_pick := {}   # "id/moment" -> last path (no repeats back to back)


static func say(id: String, moment: String, force := false) -> void:
	if id == "" or not enabled():
		return
	var n := _inst()
	if n:
		n._say(id, moment, force)


static func enabled() -> bool:
	var st := Engine.get_main_loop() as SceneTree
	var s := st.root.get_node_or_null("Settings") if st else null
	return s == null or bool(s.get("driver_voices"))


## Connects a player's car: hits taken, hits scored (a taunt), and in
## Battlesville its damage and specials.
static func watch(car: RCCar) -> void:
	if car == null or car.has_meta("driver_voice"):
		return
	car.set_meta("driver_voice", true)
	car.hit_taken.connect(func(): say(car.driver_id, "hit"))
	car.scored_hit.connect(func(): say(car.driver_id, "overtake"))
	_watch_battle.call_deferred(car)


static func _watch_battle(car: RCCar) -> void:
	if not is_instance_valid(car):
		return
	var rig: Variant = car.get("battle")
	if rig is Node and (rig as Node).has_signal("special_fired"):
		var r := rig as Node
		r.connect("special_fired", func(_n: String): say(car.driver_id, "special", true))
		r.connect("damaged", func(amount: float, _by: Node): if amount >= MIN_HIT: say(car.driver_id, "hit"))


static func _inst() -> DriverVoice:
	if is_instance_valid(_node):
		return _node
	var st := Engine.get_main_loop() as SceneTree
	if st == null:
		return null
	_node = DriverVoice.new()
	_node.name = "DriverVoice"
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	st.root.add_child.call_deferred(_node)
	return _node


func _ready() -> void:
	TourVoice.ensure_buses()
	_player = AudioStreamPlayer.new()
	_player.bus = TourVoice.BUS
	add_child(_player)
	if _queued.size() > 0:
		var q: Array = _queued
		_queued = []
		_say(q[0], q[1], q[2])


var _queued: Array = []


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _say(id: String, moment: String, force: bool) -> void:
	if _player == null:
		_queued = [id, moment, force]   # the first line, before the node's in
		return
	var key := id + "/" + moment
	var t := _now()
	if not force:
		if t < _busy_until:
			return
		if t - float(_last.get(key, -999.0)) < float(COOLDOWN.get(moment, 5.0)):
			return
	var path := _pick(key, id, moment)
	if path == "":
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	_last[key] = t
	_player.stream = stream
	_player.play()
	_busy_until = t + stream.get_length() + GAP


func _pick(key: String, id: String, moment: String) -> String:
	if not _files.has(key):
		var list: Array = []
		for i in range(1, 6):
			var p := DIR + "chr_%s_%s_%02d.ogg" % [id, moment, i]
			if ResourceLoader.exists(p):
				list.append(p)
		_files[key] = list
	var options: Array = (_files[key] as Array).duplicate()
	if options.is_empty():
		return ""
	if options.size() > 1:
		options.erase(_last_pick.get(key, ""))
	var p: String = options.pick_random()
	_last_pick[key] = p
	return p


## True while a line is playing (tests).
func playing() -> bool:
	return _player != null and _player.playing
