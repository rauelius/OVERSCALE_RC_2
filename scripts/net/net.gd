extends Node
const Slots := preload("res://scripts/save_slots.gd")   # (Nov 22: the save slots)
## Online play (Oct 16, Rauel): racing against other people, each on their
## own computer with their own screen. For now over a home network (LAN):
## one computer HOSTS, the others JOIN it. Steam can replace the connection
## later (same lobby, same race code; only host()/join() change).
##
## How a race works online (scripts/net/net_race.gd has the details):
## - The host builds the field (the players plus AI racers) and sends it to
##   everyone ("the roster"); each computer loads the track and builds the
##   same grid.
## - Every computer drives its OWN car (instant controls) and sends where it
##   is ~30 times a second; the host also drives the AI racers. The other
##   cars on your screen follow those messages, a moment behind, smoothly.
## - Each computer decides what hits its own car (a dart, a slam, a bump).
## - The host runs the start (everyone ready -> countdown) and calls the end.
## All messages go through the host (clients only talk to the host).
##
## Autoload "Net". Its RPCs live here because every computer has /root/Net.

signal lobby_changed
## Searching for games: the list of games found on the network changed.
signal games_changed
## The session is over (the host left, we were refused, we left).
signal session_ended(reason: String)

const PORT := 24680
const DISCOVERY_PORT := 24681
## Finding games, the other way round (Oct 17): a joiner asks "any games?"
## on this port and the host answers it directly. Windows lets the answer
## in even when it blocks the host's beacons (a reply to something this
## computer sent), so a game shows up on more home networks.
const QUERY_PORT := 24682
## Bump when the messages change: different builds can't play together.
const PROTOCOL := 2   # (Nov 19: items, combs, tricks in the race messages)
const MAX_PLAYERS := 4
## (Nov 8, Rauel) Wheel-Ball online takes up to 6 (3v3); the other modes 4.
const WB_MAX_PLAYERS := 6
## Wheel-Ball's computer players' level (SocManager.skill), as in its menu.
const WB_SKILLS := [["ROOKIE", 0.35], ["PRO", 0.6], ["ALL-STAR", 0.9]]
## Cars on the grid, players and AI racers together.
const MAX_CARS := 8
const LOBBY_SCENE := "res://scenes/net_lobby.tscn"

enum Role { NONE, HOST, CLIENT }

var role := Role.NONE
## peer id -> {name, driver (id), car (Garage index), paint (Color), order}
var players := {}
## What the host picked: the mode ("racing" or, Nov 7, "battle"), the
## track, the AI racers, and for BattlesVille the arena and computer cars.
var settings := {"mode": "racing", "track": "backyard_canyon", "ai": 3, "arena": "rooftop", "bots": 2, "park": "airport", "wb_arena": "trinity_stadium", "wb_size": 1, "wb_skill": 1, "song": "", "level": "normal", "cpus": 1}
## The mode a game hosted from here starts on (the menu's Online in Racing
## or BattlesVille sets it).
var next_mode := "racing"
## BattlesVille online: cars in a match (the arenas have four corners).
const BATTLE_CARS := 4
## The field for the race the host started (see _make_roster).
var roster: Array = []
## True from the start of a race until back in the lobby.
var in_race := false
## The race running now (NetRace), if any.
var race: Node = null
## A message for the lobby/menu to show once (why the last session ended).
var last_message := ""

var _peer: ENetMultiplayerPeer
var _beacon: PacketPeerUDP
var _beacon_t := 0.0
var _listen: PacketPeerUDP
var _answer: PacketPeerUDP   # host: hears the joiners' questions
var _ask: PacketPeerUDP      # joiner: asks, and hears the answers
var _ask_t := 0.0
## Games found on the network: ip -> {name, track, players, max, port, seen}
var games := {}
var _order := 0
var _connecting_to := ""

# Clock: the host's clock, as seen from here (seconds).
var _offset := 0.0
var _pings: Array = []   # [[rtt, offset], ...]
var _ping_t := 0.0
var _pings_sent := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


func active() -> bool:
	return role != Role.NONE


func is_host() -> bool:
	return role == Role.HOST


## True in an online race (the race scripts check this).
func racing() -> bool:
	return active() and in_race


## (Nov 7) An online BattlesVille match is on (the battle scripts check this).
func battling() -> bool:
	return racing() and str(settings.get("mode", "racing")) == "battle"


## (Nov 8) An online Basher Park Hang-Out is on (scripts/net/net_hang.gd).
func hanging() -> bool:
	return racing() and str(settings.get("mode", "racing")) == "basher"


## (Nov 8) An online Wheel-Ball match is on (scripts/net/net_soc.gd).
func wheeling() -> bool:
	return racing() and str(settings.get("mode", "racing")) == "soccar"


## (Nov 9) An Online Music Battle is on (scripts/net/net_rhythm.gd).
func music_battling() -> bool:
	return racing() and str(settings.get("mode", "racing")) == "music"


func my_id() -> int:
	return multiplayer.get_unique_id() if active() else 0


## Seconds on the host's clock (the same moment reads the same on every computer).
func host_time() -> float:
	return _now() + (0.0 if is_host() else _offset)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


## Round trip to the host in ms (0 on the host).
func ping_ms() -> int:
	if is_host() or _pings.is_empty():
		return 0
	var best := INF
	for p in _pings:
		best = minf(best, float(p[0]))
	return int(best * 1000.0)


# ------------------------------------------------------------ hosting / joining

## The build, as far as playing together goes: the version, and Demo or not
## (the Demo has fewer tracks).
func version() -> String:
	return "%s%s" % [Edition.version(), " Demo" if Edition.is_demo() else ""]


## This computer as a player: the driver and car picked on this computer.
func my_info() -> Dictionary:
	var d := Roster.current()
	var ci := maxi(Garage.selected, 0)
	# (Nov 22, Rauel, Q31) The loaded save's name, when there is one.
	var nm := Slots.name_of(Slots.current()) if Slots.enabled() and Slots.used(Slots.current()) else ""
	if nm == "":
		nm = str(d.first) if str(d.first) != "" else str(d.last)
	return {"name": nm, "driver": str(d.id), "car": ci,
		"paint": Garage.paint, "version": version(), "protocol": PROTOCOL}


## A name for this computer's game in the list ("RAUEL'S RACE").
func _host_name() -> String:
	if Slots.enabled() and Slots.used(Slots.current()):
		return Slots.name_of(Slots.current())   # (Nov 22, Q31)
	var n := OS.get_environment("USERNAME")
	if n == "":
		n = OS.get_environment("USER")
	if n == "":
		n = str(my_info().name)
	return n


func host() -> Error:
	leave(false)
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(PORT, WB_MAX_PLAYERS - 1)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	role = Role.HOST
	players.clear()
	_order = 0
	_add_player(1, my_info())
	in_race = false
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon_t = 0.0
	_answer = PacketPeerUDP.new()
	if _answer.bind(QUERY_PORT) != OK:
		_answer = null   # (another copy here is hosting: the beacons still go out)
	lobby_changed.emit()
	return OK


## Join the game at `address` (an IP on the home network).
func join(address: String) -> Error:
	leave(false)
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	role = Role.CLIENT
	_connecting_to = address
	players.clear()
	_pings.clear()
	_pings_sent = 0
	_offset = 0.0
	in_race = false
	return OK


## Leave the session (back to the menu unless `to_menu` is false).
func leave(to_menu := true, reason := "") -> void:
	var was := active()
	in_race = false
	race = null
	if _peer:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = null
	role = Role.NONE
	players.clear()
	roster.clear()
	_beacon = null
	if _answer:
		_answer.close()
	_answer = null
	_late.clear()
	if was and reason != "":
		last_message = reason
	if was:
		session_ended.emit(reason)
	if to_menu and was:
		# (Leaving on purpose: the menu. Dropped out: the lobby, which says why.)
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred(LOBBY_SCENE if reason != "" else "res://scenes/menu.tscn")


func _add_player(id: int, info: Dictionary) -> void:
	_order += 1
	var p := info.duplicate()
	p["order"] = _order
	p.erase("version")
	p.erase("protocol")
	# (Nov 8) Wheel-Ball: the team with fewer players (Blue on a tie).
	var n := [0, 0]
	for q in players.values():
		n[int(q.get("team", 0))] += 1
	p["team"] = 0 if n[0] <= n[1] else 1
	players[id] = p
	_fit_teams()


## Most players in a game: 6 for Wheel-Ball, 4 for the rest.
func max_players() -> int:
	return WB_MAX_PLAYERS if str(settings.get("mode", "")) == "soccar" else MAX_PLAYERS


## (Nov 8) Wheel-Ball: the players on each team (Blue, Orange).
func team_counts() -> Array:
	var n := [0, 0]
	for q in players.values():
		n[int(q.get("team", 0))] += 1
	return n


## True if every Wheel-Ball team has room for its players.
func teams_fit() -> bool:
	var n := team_counts()
	var size := int(settings.get("wb_size", 1))
	return n[0] <= size and n[1] <= size


## Host: players past a team's size move to the other team, if it has room.
func _fit_teams() -> void:
	var size := int(settings.get("wb_size", 1))
	for team in 2:
		for id in player_ids():
			var n := team_counts()
			if n[team] > size and n[1 - team] < size and int(players[id].get("team", 0)) == team:
				players[id]["team"] = 1 - team


## Wheel-Ball: this computer's player wants `team` (0 Blue, 1 Orange).
func want_team(team: int) -> void:
	if not active():
		return
	if is_host():
		_set_team(1, team)
	else:
		rpc_id(1, "_want_team", team)


@rpc("any_peer", "call_remote", "reliable")
func _want_team(team: int) -> void:
	if is_host():
		_set_team(multiplayer.get_remote_sender_id(), team)


func _set_team(id: int, team: int) -> void:
	if not players.has(id) or in_race:
		return
	team = clampi(team, 0, 1)
	var n := team_counts()
	if int(players[id].get("team", 0)) == team or n[team] >= int(settings.get("wb_size", 1)):
		return
	players[id]["team"] = team
	_broadcast_lobby()


## Players in the order they joined (host first).
func player_ids() -> Array:
	var ids := players.keys()
	ids.sort_custom(func(a, b): return int(players[a].order) < int(players[b].order))
	return ids


## How long a silent computer is kept (ms): loading a track (and the first
## time its shaders compile) can freeze a slow computer for a while, and it
## mustn't be dropped from the race for that.
const TIMEOUT_MIN := 20000
const TIMEOUT_MAX := 60000


func _patient(id: int) -> void:
	if _peer:
		var p := _peer.get_peer(id)
		if p:
			p.set_timeout(64, TIMEOUT_MIN, TIMEOUT_MAX)


func _on_peer_connected(id: int) -> void:
	if is_host():
		_patient(id)   # (then the host waits for their hello)


func _on_peer_disconnected(id: int) -> void:
	if not is_host():
		return
	if players.has(id):
		players.erase(id)
		_broadcast_lobby()
		_rpc_event("left", [id])
		_on_event("left", [id], 1)


func _on_connected() -> void:
	_patient(1)
	rpc_id(1, "_hello", my_info())


func _on_connection_failed() -> void:
	leave(false, "Couldn't reach a game at %s." % _connecting_to)


func _on_server_gone() -> void:
	leave(true, "The host left the game.")


@rpc("any_peer", "call_remote", "reliable")
func _hello(info: Dictionary) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	var why := ""
	if int(info.get("protocol", 0)) != PROTOCOL or str(info.get("version", "")) != version():
		why = "That game is on a different version (%s). Everyone needs the same build." % version()
	elif in_race:
		why = "That race has already started. Try again when it's back in the lobby."
	elif players.size() >= max_players():
		why = "That game is full."
	if why != "":
		rpc_id(id, "_refused", why)
		get_tree().create_timer(0.5).timeout.connect(func():
			if _peer:
				_peer.disconnect_peer(id))
		return
	_add_player(id, info)
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable")
func _refused(why: String) -> void:
	leave(false, why)


func _broadcast_lobby() -> void:
	if is_host():
		_to_players("_lobby", [players, settings])
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _lobby(p: Dictionary, s: Dictionary) -> void:
	players = p
	settings = s
	lobby_changed.emit()


## Host: change the track / AI racers.
func set_settings(track: String, ai: int) -> void:
	set_options({"track": track, "ai": clampi(ai, 0, MAX_CARS - 1)})


## Host: change any of the settings (mode, track, ai, arena, bots).
func set_options(changes: Dictionary) -> void:
	if not is_host():
		return
	var s := settings.duplicate()
	s.merge(changes, true)
	s.ai = clampi(int(s.ai), 0, MAX_CARS - 1)
	s.bots = clampi(int(s.bots), 0, BATTLE_CARS - 1)
	s.wb_size = clampi(int(s.get("wb_size", 1)), 1, 3)
	s.wb_skill = clampi(int(s.get("wb_skill", 1)), 0, WB_SKILLS.size() - 1)
	s.cpus = clampi(int(s.get("cpus", 1)), 0, MAX_PLAYERS - 1)
	settings = s
	_fit_teams()
	_broadcast_lobby()


# ------------------------------------------------------------ finding games

## Start / stop listening for games on the network (the Join screen).
func browse(on: bool) -> void:
	if not on:
		if _listen:
			_listen.close()
		_listen = null
		if _ask:
			_ask.close()
		_ask = null
		return
	if _listen or _ask:
		return
	games.clear()
	_listen = PacketPeerUDP.new()
	if _listen.bind(DISCOVERY_PORT) != OK:
		_listen = null   # (another copy on this computer is listening: the asking still works)
	_ask = PacketPeerUDP.new()
	_ask.set_broadcast_enabled(true)
	if _ask.bind(0) != OK:
		_ask = null
	_ask_t = 0.0


## Where to send to every computer on the network: the general broadcast and
## each network this computer is on (192.168.1.255 for 192.168.1.x).
## Windows sends the general one out of one network card only (often a
## VPN's or a virtual machine's), so the per-network ones are what reach
## the other computers there.
func broadcast_targets() -> Array:
	var out: Array = ["255.255.255.255"]
	for a in my_addresses():
		var p := str(a).split(".")
		if p.size() == 4:
			var b := "%s.%s.%s.255" % [p[0], p[1], p[2]]
			if not out.has(b):
				out.append(b)
	return out


func _game_info() -> Dictionary:
	return {"game": "pocket-racing", "protocol": PROTOCOL, "version": version(),
		"name": _host_name(), "track": str(settings.arena) if str(settings.get("mode", "")) == "battle" else (str(settings.park) if str(settings.get("mode", "")) == "basher" else (str(settings.get("wb_arena", "")) if str(settings.get("mode", "")) == "soccar" else (str(settings.get("song", "")) if str(settings.get("mode", "")) == "music" else str(settings.track)))),
		"mode": str(settings.get("mode", "racing")), "players": players.size(),
		"max": max_players(), "port": PORT, "racing": in_race}


func _found(pkt: PackedByteArray, ip: String) -> bool:
	var info = JSON.parse_string(pkt.get_string_from_utf8())
	if typeof(info) != TYPE_DICTIONARY or str(info.get("game", "")) != "pocket-racing" or not info.has("port"):
		return false
	info["seen"] = _now()
	var fresh := not games.has(ip)
	games[ip] = info
	return fresh


func _process(delta: float) -> void:
	if not _late.is_empty():
		_deliver_late()
	if _beacon and is_host():
		_beacon_t -= delta
		if _beacon_t <= 0.0:
			_beacon_t = 1.0
			var data := JSON.stringify(_game_info()).to_utf8_buffer()
			for target in broadcast_targets():
				_beacon.set_dest_address(target, DISCOVERY_PORT)
				_beacon.put_packet(data)
	if _answer and is_host():
		while _answer.get_available_packet_count() > 0:
			var q := _answer.get_packet().get_string_from_utf8()
			if q.begins_with("pocket-racing?"):
				_answer.set_dest_address(_answer.get_packet_ip(), _answer.get_packet_port())
				_answer.put_packet(JSON.stringify(_game_info()).to_utf8_buffer())
	if _listen or _ask:
		var changed := false
		if _ask:
			_ask_t -= delta
			if _ask_t <= 0.0:
				_ask_t = 1.0
				var q := ("pocket-racing?%d" % PROTOCOL).to_utf8_buffer()
				for target in broadcast_targets():
					_ask.set_dest_address(target, QUERY_PORT)
					_ask.put_packet(q)
			while _ask.get_available_packet_count() > 0:
				var pkt := _ask.get_packet()
				changed = _found(pkt, _ask.get_packet_ip()) or changed
		while _listen and _listen.get_available_packet_count() > 0:
			var pkt := _listen.get_packet()
			changed = _found(pkt, _listen.get_packet_ip()) or changed
		for ip in games.keys():
			if _now() - float(games[ip].seen) > 4.0:
				games.erase(ip)
				changed = true
		if changed:
			games_changed.emit()
	if role == Role.CLIENT and _peer and multiplayer.multiplayer_peer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_ping_t -= delta
		if _ping_t <= 0.0:
			_pings_sent += 1
			_ping_t = 0.1 if _pings_sent < 10 else 1.0
			rpc_id(1, "_ping", _now())


## This computer's address(es) on the home network, to tell the others.
func my_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		out.append(s)
	return out


# ------------------------------------------------------------ clock

@rpc("any_peer", "call_remote", "unreliable")
func _ping(t: float) -> void:
	if is_host():
		rpc_id(multiplayer.get_remote_sender_id(), "_pong", t, _now())


@rpc("authority", "call_remote", "unreliable")
func _pong(t: float, host_t: float) -> void:
	var now := _now()
	var rtt := now - t
	_pings.append([rtt, host_t + rtt * 0.5 - now])
	if _pings.size() > 16:
		_pings.pop_front()
	# The sample with the shortest round trip is the most accurate.
	var best: Array = _pings[0]
	for p in _pings:
		if float(p[0]) < float(best[0]):
			best = p
	_offset = float(best[1])


# ------------------------------------------------------------ starting a race

## Host: start the race on every computer.
func start_race() -> void:
	if not is_host():
		return
	var m := str(settings.get("mode", ""))
	roster = _make_battle_roster() if m == "battle" else (_make_battle_roster(0) if m == "basher" else (_make_wb_roster() if m == "soccar" else (_make_music_roster() if m == "music" else _make_roster())))
	settings.seed = randi()   # (Nov 8: the arena hazards' dice, the same everywhere)
	in_race = true
	_to_players("_start", [roster, settings])
	_load_track()


@rpc("authority", "call_remote", "reliable")
func _start(r: Array, s: Dictionary) -> void:
	roster = r
	settings = s
	in_race = true
	_load_track()


func _load_track() -> void:
	Players.solo()
	get_tree().paused = false
	if str(settings.get("mode", "")) == "battle":
		# (Nov 7) BattlesVille: the arena; the BattleManager builds the
		# match from the roster (scripts/net/net_battle.gd).
		RaceSetup.mode = "battle_online"
		CTTour.stop()
		BattleManager.hazards_hold = true
		BattleManager.match_mode = "ffa"
		get_tree().change_scene_to_file.call_deferred(arena_scene(str(settings.arena)))
		return
	if str(settings.get("mode", "")) == "basher":
		# (Nov 8) Basher Park's Hang-Out Mode: the park; its StuntManager and
		# StuntHang play it with the others (scripts/net/net_hang.gd).
		RaceSetup.mode = "basher_hangout"
		get_tree().change_scene_to_file.call_deferred(str(park_info(str(settings.park)).get("scene", "res://scenes/basher/airport.tscn")))
		return
	if str(settings.get("mode", "")) == "soccar":
		# (Nov 8) Wheel-Ball: the arena; its SocManager plays the match with
		# the others (scripts/net/net_soc.gd).
		RaceSetup.mode = "soccar_online"
		# (Loaded, not named: the autoload compiles before the game scripts.)
		var sm: Script = load("res://scripts/soccar/soc_manager.gd")
		sm.set("practice", false)
		sm.set("lineup", {})
		sm.set("human_teams", [])
		sm.set("skill", float(WB_SKILLS[clampi(int(settings.get("wb_skill", 1)), 0, WB_SKILLS.size() - 1)][1]))
		sm.set("team_size", clampi(int(settings.get("wb_size", 1)), 1, 3))
		load("res://scripts/story/soc_story.gd").set("active", false)
		get_tree().change_scene_to_file.call_deferred(str(wb_arena_info(str(settings.get("wb_arena", ""))).get("scene", "res://scenes/soccar/trinity.tscn")))
		return
	if str(settings.get("mode", "")) == "music":
		# (Nov 9) Online Music Battle: Music Battles' scene, its seats from
		# the roster (scripts/rhythm/rhythm_battle.gd, scripts/net/net_rhythm.gd).
		RaceSetup.mode = "music_online"
		var rs: Script = load("res://scripts/rhythm/rhythm_session.gd")
		rs.call("set_playlist_mode", false)
		rs.set("battle_mode", true)
		rs.set("song_id", str(settings.get("song", "")))
		rs.set("difficulty", str(settings.get("level", "normal")))
		rs.set("lead_id", "")
		var seats: Array = []
		for e in roster:
			seats.append({"driver": str(e.driver), "cpu": int(e.peer) == 0, "difficulty": str(settings.get("level", "normal"))})
		rs.set("battle_seats", seats)
		rs.set("battle_total", seats.size())
		get_tree().change_scene_to_file.call_deferred("res://scenes/rhythm/rhythm_battle.tscn")
		return
	RaceSetup.mode = "race"
	var t := TrackCatalog.find(str(settings.track))
	get_tree().change_scene_to_file.call_deferred(TrackCatalog.scene_path(t))


## Host: everyone back to the lobby (after a race).
func back_to_lobby() -> void:
	if not is_host():
		return
	in_race = false
	_to_players("_to_lobby", [])
	_go_lobby()


@rpc("authority", "call_remote", "reliable")
func _to_lobby() -> void:
	in_race = false
	_go_lobby()


func _go_lobby() -> void:
	race = null
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(LOBBY_SCENE)


## BattlesVille's arenas that can be played online (the Demo has its two).
static func battle_arenas() -> Array:
	var out: Array = []
	for a in load("res://scripts/battle/battle_select.gd").get("ARENAS"):
		if Edition.level_allowed("battle", str(a.id)):
			out.append(a)
	return out


## (Nov 8) Basher Park's parks for an online Hang-Out (the Demo: its own).
static func basher_parks() -> Array:
	var out: Array = []
	for p in load("res://scripts/stunt/basher_select.gd").get("LEVELS"):
		if Edition.level_allowed("basher", str(p.id)):
			out.append(p)
	return out


## (Nov 8) Wheel-Ball's arenas for an online match (the Demo: its own).
## Each: {id, name, scene}.
static func wb_arenas() -> Array:
	var out: Array = []
	for a in load("res://scripts/soccar/soccar_select.gd").get("ARENAS"):
		var id := str(load("res://scripts/soccar/soc_manager.gd").call("arena_id_of", str(a[0])))
		if Edition.level_allowed("soccar", id):
			out.append({"id": id, "name": str(a[0]), "scene": str(a[1])})
	return out


static func wb_arena_info(id: String) -> Dictionary:
	for a in wb_arenas():
		if str(a.id) == id:
			return a
	return {}


static func park_info(id: String) -> Dictionary:
	for p in basher_parks():
		if str(p.id) == id:
			return p
	return {}


static func arena_scene(id: String) -> String:
	for a in battle_arenas():
		if str(a.id) == id:
			return str(a.scene)
	return "res://scenes/battle/rooftop.tscn"


static func arena_info(id: String) -> Dictionary:
	for a in battle_arenas():
		if str(a.id) == id:
			return a
	return {}


## (Nov 7) A BattlesVille match: the players (in the order they joined),
## then computer cars, up to BATTLE_CARS; each a corner (its id). Entry:
## {id, peer (0 = computer), name, driver, car, paint}.
func _make_battle_roster(bots_most := -1) -> Array:
	var out: Array = []
	var taken: Array = []
	var names := {}
	var seen := {}
	for id in player_ids():
		var p: Dictionary = players[id]
		var n := str(p.name)
		names[n] = int(names.get(n, 0)) + 1
		if int(names[n]) > 1:
			n = "%s %d" % [n, int(names[n])]
		var ci := int(p.car)
		var paint: Color = p.paint
		if paint.a <= 0.0:
			var used := int(seen.get(ci, 0))
			var paints := Garage.paints_of(Garage.CARS[ci])
			paint = paints[used % paints.size()]
		seen[ci] = int(seen.get(ci, 0)) + 1
		out.append({"peer": int(id), "name": n, "driver": str(p.driver), "car": ci, "paint": paint})
		taken.append(str(p.driver))
	var pool: Array = []
	for d in Roster.DRIVERS:
		if not str(d.id) in taken and Edition.driver_allowed(str(d.id)):
			pool.append(d)
	pool.shuffle()
	var bots_n := mini(int(settings.get("bots", 0)) if bots_most < 0 else bots_most, mini(pool.size(), BATTLE_CARS - out.size()))
	for b in bots_n:
		var who: Dictionary = pool[b]
		var cars_pool := Garage.pool_for(who)
		var ci: int = cars_pool[randi() % cars_pool.size()] if not cars_pool.is_empty() else 0
		var used := int(seen.get(ci, 0))
		var paints := Garage.paints_of(Garage.CARS[ci])
		seen[ci] = used + 1
		out.append({"peer": 0, "name": str(who.first) if str(who.first) != "" else str(who.last), "driver": str(who.id),
			"car": ci, "paint": paints[used % paints.size()] if not paints.is_empty() else Color(0, 0, 0, 0)})
	for i in out.size():
		out[i]["id"] = i
	return out


## (Nov 9) An Online Music Battle: the players, then computer players up to
## the lobby's number (4 seats at most), drivers nobody has.
func _make_music_roster() -> Array:
	return _make_battle_roster(clampi(int(settings.get("cpus", 1)), 0, MAX_PLAYERS - 1))


## (Nov 8) A Wheel-Ball match: each team's players (their lobby pick), then
## computer players for its spots left (drivers no player has), Blue's
## first. Entry: {id, peer (0 = computer), name, driver, car, paint, team}.
func _make_wb_roster() -> Array:
	var size := clampi(int(settings.get("wb_size", 1)), 1, 3)
	var people := _make_battle_roster(0)
	var taken := {}
	for e in people:
		taken[str(e.driver)] = true
		e["team"] = int(players[e.peer].get("team", 0)) if players.has(e.peer) else 0
	var pool: Array = []
	for d in Roster.DRIVERS:
		if not taken.has(str(d.id)) and Edition.driver_allowed(str(d.id)):
			pool.append(d)
	pool.shuffle()
	var out: Array = []
	var k := 0
	var seen := {}
	for team in 2:
		var mine := people.filter(func(e): return int(e.team) == team)
		out.append_array(mine)
		for j in maxi(size - mine.size(), 0):
			var who: Dictionary = pool[k % pool.size()]
			k += 1
			var cars_pool := Garage.pool_for(who)
			var ci: int = cars_pool[randi() % cars_pool.size()] if not cars_pool.is_empty() else 0
			var used := int(seen.get(ci, 0))
			seen[ci] = used + 1
			var paints := Garage.paints_of(Garage.CARS[ci])
			out.append({"peer": 0, "name": str(who.first) if str(who.first) != "" else str(who.last), "driver": str(who.id),
				"car": ci, "paint": paints[used % paints.size()] if not paints.is_empty() else Color(0, 0, 0, 0), "team": team})
	for i in out.size():
		out[i]["id"] = i
	return out


## The field: AI racers at the front, the players side by side at the back.
## Each entry: {id (grid slot), peer (0 = AI), name, driver, car, paint,
## and for AI racers plan/skill/lane}.
func _make_roster() -> Array:
	var people: Array = []
	var taken: Array = []
	var names := {}
	for id in player_ids():
		var p: Dictionary = players[id]
		var n := str(p.name)
		names[n] = int(names.get(n, 0)) + 1
		if int(names[n]) > 1:
			n = "%s %d" % [n, int(names[n])]
		people.append({"peer": int(id), "name": n, "driver": str(p.driver), "car": int(p.car), "paint": p.paint})
		taken.append(str(p.driver))
	var bots_n := mini(int(settings.ai), mini(RaceManager.BOTS.size(), MAX_CARS - people.size()))
	var pool: Array = []
	for d in Roster.DRIVERS:
		if not str(d.id) in taken:
			pool.append(d)
	pool.shuffle()
	var out: Array = []
	var car_uses := {}
	for e in people:
		car_uses[int(e.car)] = int(car_uses.get(int(e.car), 0)) + 1
	for b in bots_n:
		var info: Dictionary = RaceManager.BOTS[b]
		var e := {"peer": 0, "plan": str(info.plan), "skill": float(info.skill), "lane": float(info.lane)}
		if b < pool.size():
			var who: Dictionary = pool[b]
			e["name"] = str(who.first) if str(who.first) != "" else str(who.last)
			e["driver"] = str(who.id)
			var cars: Array = who.cars
			var ci := Garage.index_of(str(cars[randi() % cars.size()]))
			e["car"] = ci
			var used := int(car_uses.get(ci, 0))
			var paints := Garage.paints_of(Garage.CARS[ci])
			e["paint"] = paints[used % paints.size()]
			car_uses[ci] = used + 1
		else:
			e["name"] = str(info.name)
			e["driver"] = ""
			e["car"] = int(info.car)
			e["paint"] = info.paint
		out.append(e)
	# Players' paints: their own pick, or the next factory colour of a car
	# someone else already has.
	var seen := {}
	for e in people:
		var ci := int(e.car)
		var paint: Color = e.paint
		if paint.a <= 0.0:
			var used := int(seen.get(ci, 0))
			var paints := Garage.paints_of(Garage.CARS[ci])
			paint = paints[used % paints.size()]
		seen[ci] = int(seen.get(ci, 0)) + 1
		e["paint"] = paint
		out.append(e)
	for i in out.size():
		out[i]["id"] = i
	return out


# ------------------------------------------------------------ race messages

## Where the cars are: `data` holds NetRace.STRIDE floats per car.
func send_snap(t: float, data: PackedFloat32Array) -> void:
	if not active() or _peer == null:
		return
	if is_host():
		_to_players("_snap", [t, data])
	else:
		rpc_id(1, "_snap", t, data)


## Testing a bad connection on one computer: NET_LAG_MS (each way),
## NET_JITTER_MS (more, at random, for position messages) and NET_LOSS
## (0..1, position messages dropped) delay what arrives here.
var _lag := float(OS.get_environment("NET_LAG_MS")) / 1000.0 if OS.has_environment("NET_LAG_MS") else 0.0
var _jitter := float(OS.get_environment("NET_JITTER_MS")) / 1000.0 if OS.has_environment("NET_JITTER_MS") else 0.0
var _loss := float(OS.get_environment("NET_LOSS")) if OS.has_environment("NET_LOSS") else 0.0
var _late: Array = []   # [[when, callable], ...]


func _later(extra: float, c: Callable) -> void:
	var when := _now() + _lag + extra
	if not _late.is_empty() and extra == 0.0:
		when = maxf(when, float(_late[-1][0]))   # (events keep their order)
	_late.append([when, c])


func _deliver_late() -> void:
	var now := _now()
	var keep: Array = []
	for e in _late:
		if float(e[0]) <= now:
			(e[1] as Callable).call()
		else:
			keep.append(e)
	_late = keep


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _snap(t: float, data: PackedFloat32Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if _lag > 0.0 or _jitter > 0.0 or _loss > 0.0:
		if randf() < _loss:
			return
		_later(randf() * _jitter, _snap_in.bind(from, t, data))
		return
	_snap_in(from, t, data)


func _snap_in(from: int, t: float, data: PackedFloat32Array) -> void:
	if not active() or _peer == null:
		return
	if is_host():
		if race == null or not race.owns_all(from, data):
			return
		race.on_snap(t, data)
		for id in players.keys():
			if int(id) != 1 and int(id) != from:
				rpc_id(int(id), "_snap", t, data)
	elif from == 1 and race:
		race.on_snap(t, data)


## A race event (an item used, a bump, ready, the countdown, the end...).
func send_event(kind: String, args: Array) -> void:
	if not active() or _peer == null:
		return
	if is_host():
		_rpc_event(kind, args)
	else:
		rpc_id(1, "_event", kind, args)


func _rpc_event(kind: String, args: Array) -> void:
	_to_players("_event", [kind, args])


## Host: a message to every player in the game (not to anyone still being
## let in or just gone).
func _to_players(method: String, args: Array) -> void:
	for id in players.keys():
		var pp: ENetPacketPeer = _peer.get_peer(int(id)) if _peer and int(id) != 1 else null
		if pp != null and pp.is_active():
			rpc_id.callv([int(id), method] + args)


@rpc("any_peer", "call_remote", "reliable")
func _event(kind: String, args: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if _lag > 0.0:
		_later(0.0, _event_in.bind(from, kind, args))
		return
	_event_in(from, kind, args)


func _event_in(from: int, kind: String, args: Array) -> void:
	if not active() or _peer == null:
		return
	if is_host():
		# Pass it on to the other players.
		for id in players.keys():
			if int(id) != 1 and int(id) != from:
				rpc_id(int(id), "_event", kind, args)
	elif from != 1:
		return
	_on_event(kind, args, from)


func _on_event(kind: String, args: Array, from: int) -> void:
	if race and is_instance_valid(race):
		race.on_event(kind, args, from)
	if kind == "left" and not is_host():
		players.erase(int(args[0]))
		lobby_changed.emit()
