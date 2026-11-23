extends Control
## Who's playing (local split screen, 1 to 4). Player 1 is whoever got here;
## anyone else presses A on their controller (or Enter on the keyboard) to
## join, B to drop out. Player 1 presses START (or A again) to go on to the
## driver select, where everyone takes a turn picking a driver and a car.
## Player 1's B goes back to the main menu.

const CARD := Vector2(340, 420)
## (Nov 6) Opened from the Music Lounge: up to `max_players` join, then
## everyone picks who they play (the band screen), and B goes back to the
## Music Lounge's menu. In Music Battles the seats nobody takes are computer
## players.
static var music := false
static var max_players := 4

var _cards: Array[Panel] = []
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Players.lock_menus_to(null)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.035, 0.035, 0.045)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var mark := PRUI.Checker.new()
	mark.position = Vector2(30, 22)
	mark.size = Vector2(54, 72)
	mark.cell = 14
	add_child(mark)
	PRUI.label(self, "PLAYERS", 66, "display").position = Vector2(92, 12)
	var mode_name: String = {"grand_prix": "GRAND PRIX", "basher": "BASHER PARK", "battle": "BATTLESVILLE", "soccar": "WHEELBALL"}.get(RaceSetup.mode, "ARCADE MODE")
	if music:
		mode_name = ("MUSIC BATTLES  ·  %d PLAYERS" % max_players) if RhythmSession.battle_mode else "MUSIC LOUNGE"
	var mode := PRUI.label(self, mode_name, 22, "heavy", PRUI.AMBER)
	mode.position = Vector2(96, 86)
	var sub := PRUI.label(self, "Split screen on this computer. Each player needs their own controller (the keyboard counts as one)." if Players.local_multiplayer() else "One player on this device (play together over the home network: Online).", 20, "medium", Color(1, 1, 1, 0.7))
	sub.position = Vector2(96, 120)

	# Player 1: whoever opened this screen (or kept from last time).
	if Players.slots.is_empty():
		Players.slots.append({"device": Players.last_device, "driver": maxi(Roster.selected, 0), "car": maxi(Garage.selected, 0), "paint": Garage.car_paint(maxi(Garage.selected, 0))})
	for i in Players.MAX:
		var x := 80.0 + i * (CARD.x + 30.0)
		var p := PRUI.panel(self, Rect2(x, 190, CARD.x, CARD.y), Color(0.07, 0.07, 0.08, 0.95), Color(1, 1, 1, 0.12))
		_cards.append(p)
	_hint = PRUI.label(self, "", 26, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.position = Vector2(0, 650)
	_hint.size = Vector2(1600, 40)
	PRUI.hint_bar(self, [PRUI.A + ["Join"], PRUI.B + ["Leave"]])
	_refresh()
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music.mode_song)   # (Nov 21: the mode you came from)


func _refresh() -> void:
	for i in _cards.size():
		var p := _cards[i]
		for n in p.get_children():
			n.queue_free()
		var col: Color = Players.COLORS[i]
		var joined := i < Players.slots.size()
		var seat := not music or i < max_players
		# (Nov 17) Android: only player 1; Music Battles' other seats are computers.
		var local := Players.local_multiplayer() or i == 0
		p.add_theme_stylebox_override("panel", PRUI.box(Color(0.07, 0.07, 0.08, 0.95) if not joined else col.darkened(0.82), col if joined else Color(1, 1, 1, 0.12), 3 if joined else 2, 0.0, 8))
		var big := PRUI.label(p, "P%d" % (i + 1), 120, "display", col if joined else Color(1, 1, 1, 0.18 if seat else 0.05), HORIZONTAL_ALIGNMENT_CENTER)
		big.position = Vector2(0, 40)
		big.size = Vector2(CARD.x, 140)
		var line := ""
		var dev := ""
		if joined:
			line = "READY"
			var d := int(Players.slots[i].device)
			dev = "KEYBOARD" if d == Players.KEYBOARD else _pad_name(d)
		elif not seat:
			line = ""
		elif not local:
			line = "COMPUTER" if seat and music and RhythmSession.battle_mode else ""
		elif music and RhythmSession.battle_mode:
			line = "PRESS  A  TO JOIN\nOR A COMPUTER PLAYS"
		else:
			line = "PRESS  A  TO JOIN"
		var l := PRUI.label(p, line, 32 if joined else 26, "display", Color.WHITE if joined else Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
		l.position = Vector2(0, 230)
		l.size = Vector2(CARD.x, 80 if "\n" in line else 44)
		var dl := PRUI.label(p, dev, 18, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		dl.position = Vector2(10, 290)
		dl.size = Vector2(CARD.x - 20, 60)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var n := Players.slots.size()
	_hint.text = ("1 PLAYER  ·  P1 PRESS START (OR A) TO RACE ALONE" if n == 1 else "%d PLAYERS  ·  P1 PRESS START (TAB ON THE KEYBOARD) TO PICK DRIVERS" % n)
	if music:
		var cpus := max_players - n if RhythmSession.battle_mode else 0
		_hint.text = "%d PLAYER%s%s  ·  P1 PRESS START (TAB ON THE KEYBOARD) TO PICK WHO'S PLAYING" % [n, "" if n == 1 else "S", ("  +  %d COMPUTER" % cpus) if cpus > 0 else ""]


func _pad_name(d: int) -> String:
	var nm := Input.get_joy_name(d)
	return ("CONTROLLER %d" % (d + 1)) + ("\n" + nm.to_upper() if nm != "" else "")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and (not event.pressed or event.echo):
		return
	if event is InputEventJoypadButton and not event.pressed:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	var dev := Players.device_of(event)
	var slot := Players.slot_of_device(dev)
	var a := _is_a(event)
	var b := _is_b(event)
	var start := _is_start(event)
	if not (a or b or start):
		return
	get_viewport().set_input_as_handled()
	if slot < 0:
		if a and Players.local_multiplayer() and Players.slots.size() < (max_players if music else Players.MAX):
			Players.slots.append({"device": dev, "driver": -1, "car": -1, "paint": Color(0, 0, 0, 0)})
			Music.play_sfx("car_select")
			_refresh()
		return
	if slot == 0:
		if b and music:
			Players.solo()
			music = false
			RhythmSession.to_lounge_menu(get_tree())
		elif b:
			Players.solo()
			load("res://scripts/menu.gd").set("back_to_sub", true)   # (Nov 6: loaded when needed, so this script doesn't need the menu to compile: the Demo build check)   # (Oct 29: back to the mode's list)
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		elif start or (a and Players.slots.size() == 1):
			_go()
		return
	if b:
		Players.slots.remove_at(slot)
		_refresh()


func _go() -> void:
	Players.picking = 0
	if Players.slots.size() == 1:
		Players.solo()
	else:
		Players.build_actions()
	if music:
		get_tree().change_scene_to_file(RhythmSession.BAND_SELECT_SCENE)
		return
	get_tree().change_scene_to_file("res://scenes/driver_select.tscn")


static func _is_a(e: InputEvent) -> bool:
	if e is InputEventJoypadButton:
		return e.button_index == JOY_BUTTON_A
	return e is InputEventKey and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE)


static func _is_b(e: InputEvent) -> bool:
	if e is InputEventJoypadButton:
		return e.button_index == JOY_BUTTON_B
	return e is InputEventKey and (e.keycode == KEY_ESCAPE or e.keycode == KEY_BACKSPACE)


static func _is_start(e: InputEvent) -> bool:
	if e is InputEventJoypadButton:
		return e.button_index == JOY_BUTTON_START
	return e is InputEventKey and e.keycode == KEY_TAB
