extends Control
## Grand Prix cup select: the five cups down the left, the chosen cup's five
## tracks across the right with its best trophy. A starts the cup, B goes
## back to the driver select. (Driver -> car -> cup.)

const CUP_CARD := Vector2(360, 92)
const TRACK_CARD := Vector2(196, 168)

var _cups: Array[Button] = []
var _bg: PanBackground
var _name: Label
var _blurb: Label
var _best: Label
var _go_l: Label
var _tracks: Control
var _selected := 0
static var last_selected := 0
## (Dec 7, Rauel Q25/Q26/Q38) Mirror Mode: Y flips it (once it's open); the
## cups show their Mirror results, the track pictures are flipped.
var _mirror_l: Label
var _cup_tags: Array[Label] = []
var _cup_badges: Array[Label] = []
var _hint: HBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	RaceSetup.mode = "grand_prix"
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.03, 0.03, 0.035)
	add_child(black)
	_bg = PanBackground.new()   # (Nov 24: panned, no logo)
	_bg.modulate = Color(0.7, 0.7, 0.74)   # (Nov 23, Rauel Q11: was 55%)
	add_child(_bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.02, 0.03, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var mark := PRUI.Checker.new()
	mark.position = Vector2(30, 22)
	mark.size = Vector2(54, 72)
	mark.cell = 14
	add_child(mark)
	var title := PRUI.label(self, "GRAND PRIX", 66, "display")
	title.position = Vector2(92, 12)
	var who := Roster.current()
	var car: Dictionary = Garage.CARS[maxi(Garage.selected, 0)]
	var sub := PRUI.label(self, "%s  ·  %s  ·  %d RACERS, 5 RACES, ONE NEMESIS" % [Roster.full_name(who).to_upper(), str(car.name).to_upper(), GrandPrix.field_size()], 20, "heavy", PRUI.AMBER)
	if Players.multi():
		sub.text = "%d-PLAYER SPLIT SCREEN  ·  %d RACERS, 5 RACES, ONE NEMESIS" % [Players.slots.size(), GrandPrix.field_size()]
	sub.position = Vector2(96, 86)

	var col := VBoxContainer.new()
	col.position = Vector2(36, 140)
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	for i in GrandPrix.CUPS.size():
		var c: Dictionary = GrandPrix.CUPS[i]
		var b := PRUI.card(col, CUP_CARD)
		var nm := PRUI.label(b, str(c.name).to_upper(), 36, "display")
		nm.position = Vector2(18, 10)
		var tag := PRUI.label(b, "", 17, "heavy", Color.WHITE)
		tag.position = Vector2(20, 56)
		_cup_tags.append(tag)
		# (Nov 18) Won on Freakin Hard.
		var badge := PRUI.label(b, "FREAKIN HARD", 17, "heavy", RaceDifficulty.COLORS[RaceDifficulty.FREAKIN], HORIZONTAL_ALIGNMENT_RIGHT)
		badge.position = Vector2(CUP_CARD.x - 220, 58)
		badge.size = Vector2(200, 24)
		_cup_badges.append(badge)
		if not Edition.cup_allowed(str(c.id)):
			nm.modulate = Color(0.55, 0.55, 0.6)
			tag.text = "UNLOCK ALL 8 DRIVERS" if str(c.id) in Edition.DEMO_CUPS else "IN THE FULL GAME"   # (Nov 9: the Demo's Aspirant Cup)
			tag.modulate = PRUI.AMBER
		var idx := i
		b.pressed.connect(func(): _start(idx))
		b.focus_entered.connect(func(): _show(idx))
		_cups.append(b)

	var p := PRUI.panel(self, Rect2(430, 140, 1140, 640), Color(0.04, 0.04, 0.05, 0.82), Color(1, 1, 1, 0.1))
	_name = PRUI.label(p, "", 56, "display")
	_name.position = Vector2(26, 8)
	_blurb = PRUI.label(p, "", 21, "medium", Color(1, 1, 1, 0.85))
	_blurb.position = Vector2(28, 80)
	_best = PRUI.label(p, "", 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	_best.position = Vector2(700, 26)
	_best.size = Vector2(410, 30)
	_tracks = Control.new()
	_tracks.position = Vector2(28, 130)
	p.add_child(_tracks)
	var rules := PRUI.label(p, "Points every race: 15, 12, 10, 9, 8 ... %d. Most points after five races takes the cup.\n%s rivals race flat out; one of them is your nemesis and won't let you go." % [GrandPrix.POINTS[GrandPrix.field_size() - 1], ["No", "One", "Two", "Three", "Four", "Five", "Six"][clampi(GrandPrix.rivals(), 0, 6)]], 19, "medium", Color(1, 1, 1, 0.7))
	rules.position = Vector2(28, 470)
	var go := Panel.new()
	go.position = Vector2(680, 566)
	go.size = Vector2(430, 52)
	go.add_theme_stylebox_override("panel", PRUI.box(PRUI.ORANGE, Color(1, 0.8, 0.5, 0.6), 1, PRUI.SKEW, 3))
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(go)
	_go_l = PRUI.label(go, "PRESS A TO START  »", 28, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_go_l.size = Vector2(430, 52)
	_go_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mirror_l = PRUI.label(self, "", 24, "heavy", Color(0.75, 0.9, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_mirror_l.position = Vector2(1170, 96)
	_mirror_l.size = Vector2(400, 30)
	if not MirrorView.unlocked():
		RaceSetup.mirror = false
	_refresh_cups()

	_selected = clampi(last_selected, 0, _cups.size() - 1)
	_cups[_selected].grab_focus()
	_show(_selected)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_mode("racing")   # (Nov 21)
		music.add_menu_sounds(self)
	# (Nov 18) The difficulty step first; B goes back to the driver select.
	_open_picker.call_deferred()


func _open_picker() -> void:
	DifficultyPicker.open(self, func(): _cups[_selected].grab_focus(),
		func(): get_tree().change_scene_to_file("res://scenes/driver_select.tscn"))


func _show(i: int) -> void:
	_selected = i
	var c: Dictionary = GrandPrix.CUPS[i]
	_name.text = str(c.name).to_upper()
	_blurb.text = str(c.blurb)
	if _go_l:
		_go_l.text = "PRESS A TO START  »" if Edition.cup_allowed(str(c.id)) else ("UNLOCK ALL 8 DRIVERS FIRST" if str(c.id) in Edition.DEMO_CUPS else "IN THE FULL GAME")
	var best := GrandPrix.best_rank(i, RaceSetup.mirror)
	_best.text = ("BEST: %s" % RaceHUD.ordinal(best).to_upper()) if best > 0 else ""
	_best.modulate = _trophy_color(best) if best >= 1 and best <= 3 else Color.WHITE
	for n in _tracks.get_children():
		n.queue_free()
	for k in c.tracks.size():
		var t := TrackCatalog.find(str(c.tracks[k]))
		var x: float = k * (TRACK_CARD.x + 16)
		var frame := PRUI.panel(_tracks, Rect2(x, 0, TRACK_CARD.x, TRACK_CARD.y + 150), Color(0.08, 0.08, 0.09, 0.9), Color(1, 1, 1, 0.1))
		var pic := PRUI.picture(frame, TrackCatalog.thumbnail(t), Rect2(6, 6, TRACK_CARD.x - 12, TRACK_CARD.y - 40))
		pic.flip_h = RaceSetup.mirror   # (Dec 7, Q38)
		var num := PRUI.label(frame, "RACE %d" % (k + 1), 16, "heavy", PRUI.AMBER)
		num.position = Vector2(10, TRACK_CARD.y - 30)
		var nm := PRUI.label(frame, TrackCatalog.card_name(t).to_upper(), 22, "display")
		nm.position = Vector2(10, TRACK_CARD.y - 8)
		nm.size = Vector2(TRACK_CARD.x - 16, 60)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var st := PRUI.label(frame, TrackCatalog.stars_text(t), 17, "body", PRUI.AMBER)
		st.position = Vector2(10, TRACK_CARD.y + 56)
		var place := PRUI.label(frame, str(t.get("place", "")), 15, "medium", PRUI.DIM)
		place.position = Vector2(10, TRACK_CARD.y + 84)
		place.size = Vector2(TRACK_CARD.x - 16, 50)
		place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if k == 0:
			_bg.show_picture(TrackCatalog.background(t))


func _start(i: int) -> void:
	if not Edition.cup_allowed(str(GrandPrix.CUPS[i].id)):
		Music.play_sfx("deny")
		return
	last_selected = i
	GrandPrix.start(i)
	var t := TrackCatalog.find(GrandPrix.track_id())
	get_tree().change_scene_to_file(TrackCatalog.scene_path(t))


static func _trophy_color(rank: int) -> Color:
	return [Color.WHITE, Color(1.0, 0.82, 0.25), Color(0.82, 0.86, 0.92), Color(0.85, 0.52, 0.28)][rank] if rank >= 1 and rank <= 3 else Color.WHITE


## The cups' results (normal or Mirror), the MIRROR line and the hints.
func _refresh_cups() -> void:
	var mir := RaceSetup.mirror
	for i in _cup_tags.size():
		var c: Dictionary = GrandPrix.CUPS[i]
		var best := GrandPrix.best_rank(i, mir)
		var tag := _cup_tags[i]
		tag.text = ("%s TROPHY" % GrandPrix.trophy_name(best)) if best >= 1 and best <= 3 else ("BEST: %s" % RaceHUD.ordinal(best).to_upper() if best > 0 else "NOT RACED YET")
		tag.modulate = _trophy_color(best) if best >= 1 and best <= 3 else PRUI.DIM
		_cup_badges[i].visible = GrandPrix.freakin_badge(i, mir)
		if not Edition.cup_allowed(str(c.id)):
			tag.text = "UNLOCK ALL 8 DRIVERS" if str(c.id) in Edition.DEMO_CUPS else "IN THE FULL GAME"   # (Nov 9: the Demo's Aspirant Cup)
			tag.modulate = PRUI.AMBER
	_mirror_l.text = ("MIRROR: ON" if mir else "MIRROR: OFF") if MirrorView.unlocked() else ""
	if _hint:
		_hint.queue_free()
	var items := [PRUI.A + ["Start cup"]]
	if MirrorView.unlocked():
		items.append(PRUI.Y + ["Mirror"])
	items.append(PRUI.B + ["Back"])
	_hint = PRUI.hint_bar(self, items)


func _unhandled_input(event: InputEvent) -> void:
	if LevelSelect._is_mirror_switch(event) and MirrorView.unlocked():
		get_viewport().set_input_as_handled()
		RaceSetup.mirror = not RaceSetup.mirror
		_refresh_cups()
		_show(_selected)
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")
