class_name NetRhythm
extends Node
## Online Music Battle (Nov 9, Rauel): Music Battles with each player on their
## own computer and screen. RhythmBattle adds it when the lobby started one
## (Net.music_battling()); Net passes the messages in, as for the other modes.
##
## Every computer plays the song and judges its own notes, so your timing
## never waits on the network. Each computer owns its player's seat, and the
## host owns the computer players. What goes across:
## - "ready" (loaded) to the host, then "start" (host time of the count-in),
##   so every song starts together;
## - each owned seat's numbers ten times a second (score, combo, boost meter,
##   boost on, picking a target and whom, accuracy): the others' panels;
## - "attack" [target seat, by seat, level]: everyone shows it on their copy
##   of that seat, and the target's own computer plays it on their highway;
## - "final" [seat, score, accuracy] when a computer's song ends: the results
##   wait for everyone's (or FINAL_WAIT seconds), so all screens agree.

const SEND_EVERY := 0.1
## A seat's record: id, score, combo, boost meter, boost on, aiming, spot,
## accuracy.
const STRIDE := 8
const READY_WAIT := 30.0
## From everyone ready to the count-in starting (host time, seconds).
const START_AFTER := 1.0
## Song over: how long the results wait for the others' final scores.
const FINAL_WAIT := 6.0

static var me: NetRhythm

var battle: Node
var _ready_peers := {}
var _started := false
var _wait_t := -1.0
var _send_t := 0.0
## Host time the count-in starts (-1 until the host says).
var start_at := -1.0
## Seat -> [score, accuracy], as each computer's song ended.
var finals := {}
## Seats whose player left.
var gone := {}
## (Tests)
var snaps_in := 0
var events_in := {}


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


static func online() -> bool:
	var n := _net()
	return n != null and n.has_method("music_battling") and bool(n.call("music_battling"))


func _ready() -> void:
	me = self
	_net().race = self


func _exit_tree() -> void:
	var n := _net()
	if n and n.race == self:
		n.race = null
	if me == self:
		me = null


func is_host() -> bool:
	return bool(_net().is_host())


func host_time() -> float:
	return float(_net().host_time())


func roster() -> Array:
	return _net().roster


func my_peer() -> int:
	return int(_net().my_id())


## Seat `i` is played on this computer: ours, or a computer player on the host.
func owns(i: int) -> bool:
	var r := roster()
	if i < 0 or i >= r.size():
		return false
	var peer := int(r[i].peer)
	return peer == my_peer() or (peer == 0 and is_host())


func is_cpu(i: int) -> bool:
	var r := roster()
	return i >= 0 and i < r.size() and int(r[i].peer) == 0


## Host: every seat in `data` really is `peer`'s.
func owns_all(peer: int, data: PackedFloat32Array) -> bool:
	var r := roster()
	for k in range(0, data.size(), STRIDE):
		var id := int(data[k])
		if id < 0 or id >= r.size() or int(r[id].peer) != peer:
			return false
	return true


func send(kind: String, args: Array = []) -> void:
	_net().send_event(kind, args)


# ------------------------------------------------------------ each frame
func _process(delta: float) -> void:
	if battle == null or not is_instance_valid(battle):
		return
	if is_host():
		_host_start_check(delta)
	_send_t += delta
	if start_at >= 0.0 and _send_t >= SEND_EVERY:
		_send_t = 0.0
		var data := PackedFloat32Array()
		for i in roster().size():
			if owns(i):
				data.append_array(battle.call("net_record", i))
		if not data.is_empty():
			_net().send_snap(host_time(), data)


func on_snap(_t: float, data: PackedFloat32Array) -> void:
	snaps_in += 1
	if battle == null or not is_instance_valid(battle):
		return
	for k in range(0, data.size() - STRIDE + 1, STRIDE):
		var i := int(data[k])
		if not owns(i):
			battle.call("net_apply", data.slice(k, k + STRIDE))


func on_event(kind: String, args: Array, from: int) -> void:
	events_in[kind] = int(events_in.get(kind, 0)) + 1
	match kind:
		"ready":
			if is_host():
				_ready_peers[from] = true
		"start":
			if not is_host():
				start_at = float(args[0])
		"attack":
			if battle:
				battle.call("net_attack", int(args[0]), int(args[1]), int(args[2]))
		"final":
			finals[int(args[0])] = [int(args[1]), float(args[2])]
		"left":
			var peer := int(args[0])
			_ready_peers.erase(peer)
			var r := roster()
			for i in r.size():
				if int(r[i].peer) == peer:
					gone[i] = true
					if battle:
						battle.call("net_left", i, str(r[i].name))


## Our song is loaded and the seats are set: tell the host.
func local_ready() -> void:
	if is_host():
		_ready_peers[1] = true
	else:
		send("ready")


func _host_start_check(delta: float) -> void:
	if _started or not _ready_peers.has(1):
		return
	_wait_t = maxf(_wait_t, 0.0) + delta
	var all := true
	for id in _net().players.keys():
		if not _ready_peers.has(int(id)):
			all = false
	var most := float(OS.get_environment("NET_READY_WAIT")) if OS.has_environment("NET_READY_WAIT") else READY_WAIT
	if all or _wait_t > most:
		_started = true
		start_at = host_time() + START_AFTER
		send("start", [start_at])


## Our song ended: our seats' final scores, for everyone's results.
func send_finals(seats: Array) -> void:
	for f in seats:
		finals[int(f[0])] = [int(f[1]), float(f[2])]
		send("final", f)


## Everyone still here has sent their final scores.
func all_final() -> bool:
	for i in roster().size():
		if not is_cpu(i) and not gone.has(i) and not finals.has(i):
			return false
	# (Computer players: the host's finals.)
	for i in roster().size():
		if is_cpu(i) and not finals.has(i) and not gone.has(i):
			return false
	return true
