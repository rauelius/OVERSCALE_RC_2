extends Control
## The online lobby (main menu > Online, after picking a driver and car;
## Oct 17, Rauel: online moved out of Racing to the main menu, so everyone
## is connected before a mode is picked). Host a game on this computer, or
## join one on the home network; the host picks the mode (only Racing works
## online so far), the track and the AI racers, and starts it. After a race
## everyone comes back here (scripts/net/net.gd).

const ROW := Vector2(560, 60)

var _col: VBoxContainer
var _panel: Panel
var _body: VBoxContainer
var _msg: Label
var _bg: TextureRect
var _state := "start"     # start | browse | connecting | lobby
var _connect_t := 0.0
var _connect_to := ""
var _address: LineEdit
var _browse_t := 0.0
## The modes the host can pick (Nov 7: BattlesVille too); the rest say so.
const MODES := [["racing", "RACING", true], ["battle", "BATTLESVILLE", true], ["soccar", "WHEELBALL", true], ["basher", "BASHER HANG-OUT", true], ["music", "MUSIC BATTLE", true]]
var _mode := 0
var _arenas: Array = []
var _parks: Array = []
var _wb: Array = []
var _tracks: Array = []
## (Nov 9) Online Music Battle: the songs the host can pick (charted, in this
## build, and open in Music Battles on this computer).
var _songs: Array = []
## (Nov 9, Rauel: "almost 100 songs... it would take forever") The songs in
## pages, as the Music Lounge's Track Select has them: each Racing cup, then
## BattlesVille, Basher Park, Wheel-Ball ([{name, ids}]). SONG LIST picks the
## page; SONG opens a box of that page's songs (_song_box).
var _song_pages: Array = []
var _song_box: Control
var _focus_key := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	RaceSetup.mode = "online"   # (Change driver comes back here)
	NetFirewall.check()
	Players.solo()
	Players.lock_menus_to(null)
	for t in TrackCatalog.TRACKS:
		if TrackCatalog.is_built(t) and Edition.track_allowed(str(t.id)):
			_tracks.append(t)
	_arenas = Net.battle_arenas()
	_parks = Net.basher_parks()
	_wb = Net.wb_arenas()
	_songs = _music_songs()
	_song_pages = load("res://scripts/rhythm/rhythm_dev.gd").call("song_pages", _songs)
	_bg = TextureRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.modulate = Color(0.55, 0.55, 0.6)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.02, 0.03, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	PRUI.logo(self, Vector2(40, 16), 1.0)
	var sub := PRUI.label(self, "ONLINE", 26, "heavy", PRUI.AMBER)
	sub.position = Vector2(44, 186)
	_col = VBoxContainer.new()
	_col.position = Vector2(30, 232)
	_col.add_theme_constant_override("separation", 4)
	add_child(_col)
	_panel = PRUI.panel(self, Rect2(660, 60, 900, 720), Color(0.04, 0.04, 0.05, 0.9), Color(1, 1, 1, 0.1))
	_body = VBoxContainer.new()
	_body.position = Vector2(36, 28)
	_body.size = Vector2(828, 664)
	_body.add_theme_constant_override("separation", 10)
	_panel.add_child(_body)
	_msg = PRUI.label(self, "", 22, "heavy", PRUI.AMBER)
	_msg.position = Vector2(44, 790)
	_msg.size = Vector2(1500, 40)
	PRUI.hint_bar(self, [PRUI.A + ["Select"], ["◂▸", Color(0.5, 0.5, 0.55), "Change"], PRUI.B + ["Back"]])
	Net.lobby_changed.connect(_refresh)
	Net.games_changed.connect(_refresh)
	Net.session_ended.connect(_on_ended)
	if Net.last_message != "":
		_msg.text = Net.last_message
		Net.last_message = ""
	_state = "lobby" if Net.active() else "start"
	Music.play_track("menu")
	Music.add_menu_sounds(self)
	_refresh()


func _exit_tree() -> void:
	Net.browse(false)


var _fw_seen := ""


func _process(delta: float) -> void:
	if NetFirewall.state != _fw_seen:
		_fw_seen = NetFirewall.state
		if _state in ["start", "lobby"]:
			_refresh()
	if _state == "browse":
		var was := _browse_t
		_browse_t += delta
		if was < 6.0 and _browse_t >= 6.0 and Net.games.is_empty():
			_refresh()   # (nothing found yet: show the firewall help)
	if _state == "connecting":
		_connect_t += delta
		if Net.active() and not Net.players.is_empty():
			_state = "lobby"
			_refresh()
		elif _connect_t > 10.0:
			Net.leave(false)
			_msg.text = "Couldn't reach a game at %s. Is it still open? If it is, the host's Windows Firewall is probably blocking it (see the help below)." % _connect_to
			_state = "browse"
			_refresh()


func _on_ended(reason: String) -> void:
	if reason != "":
		_msg.text = reason
		Net.last_message = ""
	_state = "browse" if _state == "connecting" else "start"
	_refresh.call_deferred()


# ------------------------------------------------------------ building

func _clear() -> void:
	for n in _col.get_children():
		n.queue_free()
	for n in _body.get_children():
		n.queue_free()


func _button(text: String, action: Callable, key := "", width := ROW.x) -> Button:
	var b := PRUI.menu_button(_col, text, width)
	b.add_theme_font_size_override("font_size", 32)
	b.custom_minimum_size.y = ROW.y
	b.pressed.connect(action)
	b.set_meta("key", key if key != "" else text)
	b.focus_entered.connect(func(): _focus_key = str(b.get_meta("key")))
	return b


## A button whose value changes with left/right (and A steps it on).
func _selector(label: String, value: String, step: Callable, key: String) -> Button:
	var b := _button("%s   ◂ %s ▸" % [label, value], func(): step.call(1), key)
	b.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_left"):
			step.call(-1)
			b.accept_event()
		elif e.is_action_pressed("ui_right"):
			step.call(1)
			b.accept_event())
	return b


func _text(text: String, size := 24, color := Color.WHITE, kind := "body") -> Label:
	var l := PRUI.label(_body, text, size, kind, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 820
	return l


func _refresh() -> void:
	if not is_inside_tree():
		return
	_clear()
	for k in MODES.size():
		if str(MODES[k][0]) == str(Net.settings.get("mode", "racing")):
			_mode = k
	var t := TrackCatalog.find(str(Net.settings.track))
	var tex := TrackCatalog.thumbnail(t) if not t.is_empty() else null
	if _battle():
		var tp := "res://assets/ui/battle/thumbs/%s.jpg" % str(Net.settings.arena)
		tex = load(tp) if ResourceLoader.exists(tp) else null
	elif _hang():
		var tp := "res://assets/ui/basher/thumbs/%s.jpg" % str(Net.settings.park)
		tex = load(tp) if ResourceLoader.exists(tp) else null
	elif _wheel():
		var tp := "res://assets/ui/soccar/thumbs/%s.jpg" % str(Net.settings.get("wb_arena", ""))
		tex = load(tp) if ResourceLoader.exists(tp) else null
	elif _music():
		tex = null
	_bg.texture = tex
	match _state:
		"start":
			Net.browse(false)
			_build_start()
		"browse":
			Net.browse(true)
			_build_browse()
		"connecting":
			_build_connecting()
		"lobby":
			Net.browse(false)
			if not Net.active():
				_state = "start"
				_build_start()
			else:
				_build_lobby()
	_link_focus.call_deferred()


func _link_focus() -> void:
	var buttons: Array = _col.get_children().filter(func(n): return n is Button and not n.is_queued_for_deletion())
	if buttons.is_empty():
		return
	for i in buttons.size():
		var b: Button = buttons[i]
		b.focus_neighbor_top = b.get_path_to(buttons[posmod(i - 1, buttons.size())])
		b.focus_neighbor_bottom = b.get_path_to(buttons[posmod(i + 1, buttons.size())])
	if _song_box:
		return   # (the song box keeps the focus)
	var target: Button = buttons[0]
	for b in buttons:
		if str(b.get_meta("key", "")) == _focus_key:
			target = b
	target.grab_focus()


func _you_card() -> void:
	var d := Roster.current()
	var car: Dictionary = Garage.CARS[maxi(Garage.selected, 0)]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_body.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Roster.art(d, "portrait")
	pic.custom_minimum_size = Vector2(150, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(pic)
	var v := VBoxContainer.new()
	row.add_child(v)
	PRUI.label(v, "YOU'RE RACING AS", 20, "heavy", PRUI.AMBER)
	PRUI.label(v, Roster.full_name(d).to_upper(), 48, "display")
	PRUI.label(v, str(car.name).to_upper(), 24, "heavy", PRUI.DIM)


func _build_start() -> void:
	_button("Host a game", _host)
	_button("Join a game", func():
		_state = "browse"
		_browse_t = 0.0
		_msg.text = ""
		_refresh())
	_button("Change driver", func(): get_tree().change_scene_to_file("res://scenes/driver_select.tscn"))
	_firewall_button()
	_button("Back", _back_to_menu)
	_you_card()
	_firewall_note()
	_text("")
	_text("Play the others in your house, each on your own computer and screen.", 26, Color.WHITE, "heavy")
	_text("One computer HOSTS: it picks the mode and the track. The others JOIN it from their computers. Everyone needs the same version of the game (v%s) and to be on the same home network (Wi-Fi or cable). Only Racing works online so far." % Net.version(), 22, PRUI.DIM)
	_text("The first time you host or join, Windows asks whether Overscale RC 2 can use the network: allow it, and tick BOTH Private and Public (Windows often calls home Wi-Fi \"Public\").", 22, PRUI.DIM)


## (Nov 7) Windows only: the firewall rule for hosting (scripts/net/net_firewall.gd).
func _firewall_button() -> void:
	if not NetFirewall.available():
		return
	var b := _button(NetFirewall.label(), func(): NetFirewall.allow(), "firewall")
	b.disabled = NetFirewall.state in ["allowed", "checking", "asking"]


func _firewall_note() -> void:
	if NetFirewall.available() and NetFirewall.note() != "":
		_text(NetFirewall.note(), 22, PRUI.DIM if NetFirewall.state == "allowed" else PRUI.AMBER)


func _build_browse() -> void:
	var ips := Net.games.keys()
	ips.sort()
	for ip in ips:
		var g: Dictionary = Net.games[ip]
		var t := TrackCatalog.find(str(g.get("track", "")))
		var where := str(t.get("name", "?"))
		var what := "RACE"
		if str(g.get("mode", "racing")) == "battle":
			what = "MATCH"
			where = str(Net.arena_info(str(g.get("track", ""))).get("name", "BattlesVille"))
		elif str(g.get("mode", "racing")) == "basher":
			what = "HANG-OUT"
			where = str(Net.park_info(str(g.get("track", ""))).get("name", "Basher Park"))
		elif str(g.get("mode", "racing")) == "soccar":
			what = "WHEEL-BALL"
			where = str(Net.wb_arena_info(str(g.get("track", ""))).get("name", "Wheel-Ball"))
		elif str(g.get("mode", "racing")) == "music":
			what = "MUSIC BATTLE"
			where = RhythmSession.title(str(g.get("track", ""))) if str(g.get("track", "")) != "" else "Music Lounge"
		var label := "%s'S %s  ·  %s  ·  %d/%d" % [str(g.get("name", "?")).to_upper(), what, where.to_upper(), int(g.get("players", 1)), int(g.get("max", 4))]
		var b := _button(label, _join.bind(str(ip)), "game:" + str(ip), 600.0)
		b.add_theme_font_size_override("font_size", 26)
		if bool(g.get("racing", false)) or str(g.get("version", "")) != Net.version():
			b.disabled = true
	_button("Type an address", func():
		if _address:
			_address.grab_focus(), "address")
	_button("Back", func():
		_state = "start"
		_refresh())
	PRUI.label(_body, "GAMES ON YOUR NETWORK", 34, "display", PRUI.ORANGE)
	if ips.is_empty():
		_text("Looking for games... When someone hosts a race on another computer here, it shows up on the left.", 24, Color.WHITE)
	else:
		_text("Pick a game on the left to join it. (A greyed-out game is mid-race or on a different version.)", 24, Color.WHITE)
	_text("")
	_text("Not showing up? Type the host's address. The host's lobby shows it (it looks like 192.168.1.23).", 22, PRUI.DIM)
	if ips.is_empty() and _browse_t >= 6.0:
		_text("Still nothing? The host's firewall is usually the cause. A Windows host: Online > \"Allow through Windows Firewall\" on that computer. A Linux host: open UDP ports %d to %d in its firewall. Also check both are on the same Wi-Fi (not a guest network)." % [Net.PORT, Net.QUERY_PORT], 22, PRUI.AMBER)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_address = LineEdit.new()
	_address.placeholder_text = "192.168.1.23"
	_address.custom_minimum_size = Vector2(420, 56)
	_address.add_theme_font_override("font", PRUI.font("heavy"))
	_address.add_theme_font_size_override("font_size", 30)
	_address.text_submitted.connect(func(s: String): _join(s))
	row.add_child(_address)
	var go := Button.new()
	go.text = "JOIN"
	go.custom_minimum_size = Vector2(140, 56)
	go.add_theme_font_override("font", PRUI.font("display"))
	go.add_theme_font_size_override("font_size", 30)
	go.pressed.connect(func(): _join(_address.text))
	row.add_child(go)


func _build_connecting() -> void:
	_button("Cancel", func():
		Net.leave(false)
		_state = "browse"
		_refresh())
	PRUI.label(_body, "CONNECTING...", 40, "display", PRUI.ORANGE)
	_text("Joining the game at %s." % _connect_to, 24)


func _build_lobby() -> void:
	var host := Net.is_host()
	var t := TrackCatalog.find(str(Net.settings.track))
	var battle := _battle()
	var hang := _hang()
	var arena := Net.arena_info(str(Net.settings.arena))
	var park := Net.park_info(str(Net.settings.park))
	var wheel := _wheel()
	var wb := Net.wb_arena_info(str(Net.settings.get("wb_arena", "")))
	var music := _music()
	if host and not Net.settings.has("race_diff"):
		Net.set_options.call_deferred({"race_diff": RaceDifficulty.level()})   # (Nov 19: the host's own pick to start)
	if host:
		var start := _button("Start the battle" if music else ("Start match" if battle or wheel else ("Start the hang-out" if hang else "Start race")), func(): Net.start_race(), "start")
		# (Nov 8, part 1) Wheel-Ball online is 1v1 for now: two players.
		# (Nov 8) Wheel-Ball: two players at least, every team within its
		# size; the other modes: four players at most.
		start.disabled = (wheel and (Net.players.size() < 2 or not Net.teams_fit())) or (not wheel and Net.players.size() > Net.MAX_PLAYERS)
		if music:
			# (Nov 9) Two seats at least; four at most.
			start.disabled = start.disabled or _music_seats() < 2 or _songs.is_empty() or str(Net.settings.get("song", "")) == ""
		_selector("MODE", str(MODES[_mode][1]), _step_mode, "mode")
		if music:
			var sp := _song_page()
			_selector("SONG LIST", str(_song_pages[sp].name).to_upper() if sp >= 0 else "?", _step_song_page, "song_page")
			# (Nov 11, Rauel) Says how to open the list; the song picked shows
			# on the right ("ONLINE MUSIC BATTLE").
			_button("SONG:  HIT A TO SEE LIST   ▸", _open_song_box, "song")
			_selector("DIFFICULTY", str(RhythmDifficulty.NAMES.get(str(Net.settings.get("level", "normal")), "Normal")).to_upper(), _step_level, "level")
			_selector("COMPUTER PLAYERS", str(_music_cpus()), _step_cpus, "cpus")
		elif wheel:
			_selector("ARENA", str(wb.get("name", "?")).to_upper(), _step_wb, "wb_arena")
			var size := int(Net.settings.get("wb_size", 1))
			_selector("MATCH", "%d V %d" % [size, size], _step_wb_size, "wb_size")
			_selector("COMPUTER LEVEL", str(Net.WB_SKILLS[int(Net.settings.get("wb_skill", 1))][0]), _step_wb_skill, "wb_skill")
		elif hang:
			_selector("PARK", str(park.get("name", "?")).to_upper(), _step_park, "park")
		elif battle:
			_selector("ARENA", str(arena.get("name", "?")).to_upper(), _step_arena, "arena")
			_selector("COMPUTER CARS", str(_bots_shown()), _step_bots, "bots")
		else:
			_selector("TRACK", str(t.get("name", "?")).to_upper(), _step_track, "track")
			_selector("AI RACERS", str(int(Net.settings.ai)), _step_ai, "ai")
			# (Nov 19, Rauel) The difficulty: the host picks it. (Nov 27: it
			# also sets how many honeycombs everyone can hold, so it's simply
			# DIFFICULTY now, AI racers or not.)
			_selector("DIFFICULTY", RaceDifficulty.NAMES[_race_diff()], _step_race_diff, "race_diff")
			if MirrorView.unlocked():
				# (Dec 7, Rauel Q31) Mirror Mode: the host picks it, everyone's mirrored.
				_selector("MIRROR", "ON" if bool(Net.settings.get("mirror", false)) else "OFF", _step_mirror, "mirror")
	if host:
		_firewall_button()
	if wheel:
		# (Nov 8) Everyone picks their own team (left / right).
		var mine := int(Net.players.get(Net.my_id(), {}).get("team", 0))
		_selector("YOUR TEAM", "BLUE" if mine == 0 else "ORANGE", _step_team, "team")
	_button("Leave" if not host else "Close the game", func():
		Net.leave(false)
		_state = "start"
		_refresh(), "leave")
	var head := HBoxContainer.new()
	_body.add_child(head)
	PRUI.label(head, "PLAYERS  %d/%d" % [Net.players.size(), Net.max_players()], 34, "display", PRUI.ORANGE)
	var ids := Net.player_ids()
	for i in ids.size():
		var id := int(ids[i])
		var p: Dictionary = Net.players[ids[i]]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		_body.add_child(row)
		var chip := ColorRect.new()
		chip.color = Players.COLORS[i % Players.COLORS.size()]
		if wheel:
			chip.color = Color(0.45, 0.7, 1.0) if int(p.get("team", 0)) == 0 else Color(1.0, 0.62, 0.25)
		chip.custom_minimum_size = Vector2(10, 64)
		row.add_child(chip)
		var d := Roster.driver(str(p.driver))
		var pic := TextureRect.new()
		pic.texture = Roster.art(d, "portrait")
		pic.custom_minimum_size = Vector2(64, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(pic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		row.add_child(v)
		var tags := []
		if id == 1:
			tags.append("HOST")
		if id == Net.my_id():
			tags.append("YOU")
		if wheel:
			tags.push_front("BLUE" if int(p.get("team", 0)) == 0 else "ORANGE")
		PRUI.label(v, Roster.full_name(d).to_upper() + ("    " + "  ·  ".join(tags) if not tags.is_empty() else ""), 32, "display")
		var car: Dictionary = Garage.CARS[posmod(int(p.car), Garage.CARS.size())]
		PRUI.label(v, str(car.name).to_upper(), 20, "heavy", PRUI.DIM)
	_text("")
	if wheel:
		PRUI.label(_body, "WHEEL-BALL", 34, "display", PRUI.ORANGE)
		var size := int(Net.settings.get("wb_size", 1))
		var n := Net.team_counts()
		_text("%s  ·  %d V %d  ·  five minutes, overtime on a tie" % [str(wb.get("name", "?")), size, size], 28, Color.WHITE, "heavy")
		var cb := maxi(size - n[0], 0)
		var co := maxi(size - n[1], 0)
		_text("BLUE: %d player%s + %d computer%s   ·   ORANGE: %d player%s + %d computer%s" % [n[0], "" if n[0] == 1 else "s", cb, "" if cb == 1 else "s", n[1], "" if n[1] == 1 else "s", co, "" if co == 1 else "s"], 24, PRUI.AMBER, "heavy")
		if Net.players.size() < 2:
			_text("Wheel-Ball online needs two players at least.", 22, PRUI.AMBER)
		elif not Net.teams_fit():
			_text("Too many players for %d v %d: pick a bigger match." % [size, size], 22, PRUI.AMBER)
	elif Net.players.size() > Net.MAX_PLAYERS:
		_text("This mode takes %d players at most (Wheel-Ball takes %d)." % [Net.MAX_PLAYERS, Net.WB_MAX_PLAYERS], 22, PRUI.AMBER)
	elif music:
		PRUI.label(_body, "ONLINE MUSIC BATTLE", 34, "display", PRUI.ORANGE)
		var song := str(Net.settings.get("song", ""))
		_text("%s  ·  %s  ·  %d computer player%s" % [RhythmSession.title(song) if song != "" else "?", str(RhythmDifficulty.NAMES.get(str(Net.settings.get("level", "normal")), "Normal")), _music_cpus(), "" if _music_cpus() == 1 else "s"], 28, Color.WHITE, "heavy")
		if _music_seats() < 2:
			_text("A battle needs two at least: add a computer player, or wait for someone to join.", 22, PRUI.AMBER)
	elif hang:
		PRUI.label(_body, "BASHER PARK  ·  ONLINE HANG-OUT MODE", 34, "display", PRUI.ORANGE)
		_text("%s  ·  five minutes  ·  top score wins  ·  ghost cars" % str(park.get("name", "?")), 28, Color.WHITE, "heavy")
	elif battle:
		PRUI.label(_body, "BATTLESVILLE", 34, "display", PRUI.ORANGE)
		_text("%s  ·  \"%s\"  ·  free for all  ·  %d computer car%s" % [str(arena.get("name", "?")), str(arena.get("title", "")), _bots_shown(), "" if _bots_shown() == 1 else "s"], 28, Color.WHITE, "heavy")
	else:
		PRUI.label(_body, "RACING", 34, "display", PRUI.ORANGE)
		_text("%s  ·  %s  ·  %d AI racer%s  ·  %s" % [str(t.get("name", "?")), TrackCatalog.laps_text(t) if not t.is_empty() else "", int(Net.settings.ai), "" if int(Net.settings.ai) == 1 else "s", RaceDifficulty.NAMES[_race_diff()]], 28, Color.WHITE, "heavy")
	if host:
		var addrs := Net.my_addresses()
		_text("")
		_text("The others join from Online > Join a game. If this game doesn't show up for them, they can type this computer's address:", 22, PRUI.DIM)
		_text(", ".join(addrs) if not addrs.is_empty() else "(no network found)", 40, PRUI.AMBER, "display")
		if music:
			_text("Up to %d players and computer players together. Everyone plays the same song on their own screen; boost again to attack. Nothing is saved." % Net.MAX_PLAYERS, 22, PRUI.DIM)
		elif wheel:
			_text("Up to %d players. Each picks a team (YOUR TEAM); computer players fill the spots left. The host's computer runs the ball and the computer players. Nothing is saved." % Net.WB_MAX_PLAYERS, 22, PRUI.DIM)
		elif hang:
			_text("Up to %d players. Free Play scoring, no letters or laptops; nothing is saved." % Net.MAX_PLAYERS, 22, PRUI.DIM)
		elif battle:
			_text("Up to %d players; computer cars fill the arena's corners (%d cars at most)." % [Net.MAX_PLAYERS, Net.BATTLE_CARS], 22, PRUI.DIM)
		else:
			_text("Up to %d players; AI racers fill the rest of the grid (%d cars at most)." % [Net.MAX_PLAYERS, Net.MAX_CARS], 22, PRUI.DIM)
		_firewall_note()
	else:
		_text("")
		_text("Waiting for the host to start the %s...  (ping %d ms)" % ["battle" if music else ("match" if battle or wheel else ("hang-out" if hang else "race")), Net.ping_ms()], 24, PRUI.AMBER, "heavy")


# ------------------------------------------------------------ actions

func _host() -> void:
	var err := Net.host()
	if err != OK:
		_msg.text = "Couldn't host a race on this computer (%s). Is another copy of the game hosting?" % error_string(err)
		return
	if not _tracks.is_empty() and TrackCatalog.find(str(Net.settings.track)).is_empty():
		Net.set_settings(str(_tracks[0].id), int(Net.settings.ai))
	# (Nov 7) Hosting from BattlesVille's Online: a BattlesVille match.
	var opts := {"mode": Net.next_mode}
	if Net.next_mode == "battle" and Net.arena_info(str(Net.settings.arena)).is_empty() and not _arenas.is_empty():
		opts["arena"] = str(_arenas[0].id)
	if Net.next_mode == "basher" and Net.park_info(str(Net.settings.park)).is_empty() and not _parks.is_empty():
		opts["park"] = str(_parks[0].id)
	if Net.next_mode == "soccar" and Net.wb_arena_info(str(Net.settings.get("wb_arena", ""))).is_empty() and not _wb.is_empty():
		opts["wb_arena"] = str(_wb[0].id)
	if not _songs.has(str(Net.settings.get("song", ""))) and not _songs.is_empty():
		opts["song"] = str(_songs[0])
	Net.set_options(opts)
	_msg.text = ""
	_state = "lobby"
	_focus_key = "start"
	_refresh()


func _join(address: String) -> void:
	address = address.strip_edges()
	if address == "":
		return
	var err := Net.join(address)
	if err != OK:
		_msg.text = "Couldn't join %s (%s)." % [address, error_string(err)]
		return
	_msg.text = ""
	_connect_to = address
	_connect_t = 0.0
	_state = "connecting"
	_refresh()


func _step_track(dir: int) -> void:
	if _tracks.is_empty():
		return
	var i := 0
	for k in _tracks.size():
		if str(_tracks[k].id) == str(Net.settings.track):
			i = k
	i = posmod(i + dir, _tracks.size())
	_focus_key = "track"
	Net.set_settings(str(_tracks[i].id), int(Net.settings.ai))


## The mode: Racing or BattlesVille so far; the others say so.
func _step_mode(dir: int) -> void:
	_focus_key = "mode"
	var k := posmod(_mode + dir, MODES.size())
	while not bool(MODES[k][2]):
		_msg.text = "%s online is coming later." % str(MODES[k][1]).capitalize()
		k = posmod(k + dir, MODES.size())
	if k == _mode:
		return
	_mode = k
	if str(MODES[k][0]) == "battle" and Net.arena_info(str(Net.settings.arena)).is_empty() and not _arenas.is_empty():
		Net.set_options({"mode": "battle", "arena": str(_arenas[0].id)})
	elif str(MODES[k][0]) == "basher" and Net.park_info(str(Net.settings.park)).is_empty() and not _parks.is_empty():
		Net.set_options({"mode": "basher", "park": str(_parks[0].id)})
	elif str(MODES[k][0]) == "soccar" and Net.wb_arena_info(str(Net.settings.get("wb_arena", ""))).is_empty() and not _wb.is_empty():
		Net.set_options({"mode": "soccar", "wb_arena": str(_wb[0].id)})
	elif str(MODES[k][0]) == "music" and not _songs.has(str(Net.settings.get("song", ""))) and not _songs.is_empty():
		Net.set_options({"mode": "music", "song": str(_songs[0])})
	else:
		Net.set_options({"mode": str(MODES[k][0])})


func _music() -> bool:
	return str(Net.settings.get("mode", "racing")) == "music"


## (Nov 9) Online Music Battle: the songs (as Music Battles lists them here).
static func _music_songs() -> Array:
	var was := RhythmSession.battle_mode
	RhythmSession.battle_mode = true
	var out: Array = []
	for id in RhythmSession.song_ids():
		if RhythmChart.has_chart(str(id)) and RhythmUnlocks.in_build(str(id)) and RhythmUnlocks.playable(str(id)):
			out.append(str(id))
	RhythmSession.battle_mode = was
	return out


## Computer players that fit (4 seats at most).
func _music_cpus() -> int:
	return mini(int(Net.settings.get("cpus", 1)), maxi(Net.MAX_PLAYERS - Net.players.size(), 0))


func _music_seats() -> int:
	return Net.players.size() + _music_cpus()


## The page the chosen song is on (-1: none).
func _song_page() -> int:
	var song := str(Net.settings.get("song", ""))
	for i in _song_pages.size():
		if (_song_pages[i].ids as Array).has(song):
			return i
	return 0 if not _song_pages.is_empty() else -1


## SONG LIST: the next page, and its first song.
func _step_song_page(dir: int) -> void:
	if _song_pages.is_empty():
		return
	var i := posmod(_song_page() + dir, _song_pages.size())
	_focus_key = "song_page"
	Net.set_options({"song": str(_song_pages[i].ids[0])})


## SONG: a box of this page's songs (title and where it plays); A picks
## one, B closes it.
func _open_song_box() -> void:
	var pg := _song_page()
	if pg < 0:
		return
	_close_song_box()
	_song_box = Control.new()
	_song_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_song_box)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	_song_box.add_child(dim)
	var panel := PRUI.panel(_song_box, Rect2(400, 90, 800, 720), PRUI.PANEL, PRUI.ORANGE)
	var title := PRUI.label(panel, "%s  ·  PICK A SONG" % str(_song_pages[pg].name).to_upper(), 30, "display", PRUI.ORANGE)
	title.position = Vector2(28, 18)
	var hint := PRUI.label(panel, "A  pick      B  back      SONG LIST changes the list", 18, "heavy", PRUI.DIM)
	hint.position = Vector2(30, 670)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 70)
	scroll.size = Vector2(752, 590)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var dev: Script = load("res://scripts/rhythm/rhythm_dev.gd")
	var current: Button = null
	for id in _song_pages[pg].ids:
		var sid := str(id)
		var b := PRUI.menu_button(list, "%s    ·  %s" % [RhythmSession.title(sid).to_upper(), str(dev.call("_place_name", sid))], 740.0)
		b.add_theme_font_size_override("font_size", 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			_close_song_box()
			_focus_key = "song"
			Net.set_options({"song": sid}))
		if sid == str(Net.settings.get("song", "")) or current == null:
			current = b
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_song_box)
	if current:
		current.grab_focus.call_deferred()


func _close_song_box() -> void:
	if _song_box and is_instance_valid(_song_box):
		_song_box.queue_free()
	_song_box = null


func _step_level(dir: int) -> void:
	var levels := RhythmDifficulty.LEVELS
	var i := maxi(levels.find(str(Net.settings.get("level", "normal"))), 0)
	_focus_key = "level"
	Net.set_options({"level": levels[posmod(i + dir, levels.size())]})


func _step_cpus(dir: int) -> void:
	_focus_key = "cpus"
	Net.set_options({"cpus": posmod(_music_cpus() + dir, Net.MAX_PLAYERS)})


func _battle() -> bool:
	return str(Net.settings.get("mode", "racing")) == "battle"


func _hang() -> bool:
	return str(Net.settings.get("mode", "racing")) == "basher"


func _wheel() -> bool:
	return str(Net.settings.get("mode", "racing")) == "soccar"


func _step_team(_dir: int) -> void:
	_focus_key = "team"
	Net.want_team(1 - int(Net.players.get(Net.my_id(), {}).get("team", 0)))


func _step_wb_size(dir: int) -> void:
	_focus_key = "wb_size"
	Net.set_options({"wb_size": posmod(int(Net.settings.get("wb_size", 1)) - 1 + dir, 3) + 1})


func _step_wb_skill(dir: int) -> void:
	_focus_key = "wb_skill"
	Net.set_options({"wb_skill": posmod(int(Net.settings.get("wb_skill", 1)) + dir, Net.WB_SKILLS.size())})


func _step_wb(dir: int) -> void:
	if _wb.is_empty():
		return
	var i := 0
	for k in _wb.size():
		if str(_wb[k].id) == str(Net.settings.get("wb_arena", "")):
			i = k
	i = posmod(i + dir, _wb.size())
	_focus_key = "wb_arena"
	Net.set_options({"wb_arena": str(_wb[i].id)})


func _step_park(dir: int) -> void:
	if _parks.is_empty():
		return
	var i := 0
	for k in _parks.size():
		if str(_parks[k].id) == str(Net.settings.park):
			i = k
	i = posmod(i + dir, _parks.size())
	_focus_key = "park"
	Net.set_options({"park": str(_parks[i].id)})


## Computer cars there'll be (the arena's corners not taken by players).
func _bots_shown() -> int:
	return mini(int(Net.settings.get("bots", 0)), maxi(Net.BATTLE_CARS - Net.players.size(), 0))


func _step_arena(dir: int) -> void:
	if _arenas.is_empty():
		return
	var i := 0
	for k in _arenas.size():
		if str(_arenas[k].id) == str(Net.settings.arena):
			i = k
	i = posmod(i + dir, _arenas.size())
	_focus_key = "arena"
	Net.set_options({"arena": str(_arenas[i].id)})


func _step_bots(dir: int) -> void:
	var most := maxi(Net.BATTLE_CARS - Net.players.size(), 0)
	_focus_key = "bots"
	Net.set_options({"bots": posmod(_bots_shown() + dir, most + 1)})


## (Nov 19) The AI racers' difficulty online (0 EZPZ .. 2 FREAKIN HARD);
## the host's own pick to start with.
func _race_diff() -> int:
	return clampi(int(Net.settings.get("race_diff", RaceDifficulty.level())), 0, 2)


func _step_race_diff(dir: int) -> void:
	_focus_key = "race_diff"
	Net.set_options({"race_diff": posmod(_race_diff() + dir, 3)})


func _step_mirror(_dir: int) -> void:
	_focus_key = "mirror"
	Net.set_options({"mirror": not bool(Net.settings.get("mirror", false))})


func _step_ai(dir: int) -> void:
	var most := Net.MAX_CARS - Net.players.size()
	_focus_key = "ai"
	Net.set_settings(str(Net.settings.track), posmod(int(Net.settings.ai) + dir, most + 1))


func _back_to_menu() -> void:
	Net.leave(false)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


## (Nov 10, Rauel: "the analog stick is insanely over sensitive") One step
## per push of the stick (StickGate).
func _input(event: InputEvent) -> void:
	if StickGate.repeat(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _song_box:
		# (Nov 9) Back out of the song box, onto SONG.
		_close_song_box()
		_focus_key = "song"
		_refresh()
		return
	if _address and _address.has_focus():
		_link_focus()
		return
	match _state:
		"start":
			_back_to_menu()
		"browse":
			_state = "start"
			_refresh()
		"connecting", "lobby":
			Net.leave(false)
			_state = "start"
			_refresh()
