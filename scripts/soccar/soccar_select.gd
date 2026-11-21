extends ModeSelect
## The WheelBall menu (Soc-Car until Oct 15): the arena (the twelve from Rauel's doc with his arena
## logos and thumbnails; ModeSelect; all twelve built, Oct 23), the
## match (LB/RB: 1v1, 2v2, 3v3 against the AI, or Practice) and how good
## the AI is (X: rookie, pro, all-star). You drive the driver and car
## chosen before this.

const ARENAS := [
	["VIM Stadium", "res://scenes/soccar/trinity.tscn"],
	["Butternut Hollow Park", "res://scenes/soccar/butternut_hollow_park.tscn"], ["Spartan's Field", "res://scenes/soccar/spartans_field.tscn"],
	["Middletown Industrial", "res://scenes/soccar/middletown_industrial.tscn"],
	["Cresponia Coliseum", "res://scenes/soccar/cresponia_coliseum.tscn"], ["Neo Canada", "res://scenes/soccar/neo_canada.tscn"],
	["Meriden Transfer Station", "res://scenes/soccar/meriden_transfer_station.tscn"],
	["Mythic Bay Aquarium", "res://scenes/soccar/mystic_aquarium.tscn"], ["VanDrek Observatory", "res://scenes/soccar/vandrek_observatory.tscn"],
	["Wallingford Farm", "res://scenes/soccar/wallingford_farm.tscn"], ["Secret Temple", "res://scenes/soccar/secret_temple.tscn"],
	["East Haven Beaches", "res://scenes/soccar/east_haven_beaches.tscn"],
]
const SKILLS := [["ROOKIE", 0.35], ["PRO", 0.6], ["ALL-STAR", 0.9]]
const MATCHES := [["1 V 1", 1, false], ["2 V 2", 2, false], ["3 V 3", 3, false], ["PRACTICE", 1, true]]

static var _match_i := 0
var _skill_i := 1


func setup() -> void:
	title = "WHEELBALL"
	music_key = "theme_wheelball"   # (Nov 21, Rauel: Scoring Jams)
	tagline = "RC CAR SOCCER. FIVE MINUTES. HIT THE BALL INTO THEIR GOAL; THE ONE ABOVE IT IS WORTH 3."
	art = "soccar"                 # (the arena logos and thumbnails' folder)
	title_art = "wheelball"        # (Rauel's WHEEL-BALL logo, Oct 20; soccar.png says SOC-CAR)
	hints = [PRUI.A + ["Start"], ["LB", Color(0.85, 0.85, 0.9), "Match"], PRUI.X + ["AI level"], PRUI.B + ["Back"]]
	for i in SKILLS.size():
		if is_equal_approx(float(SKILLS[i][1]), SocManager.skill):
			_skill_i = i
	SocManager.skill = float(SKILLS[_skill_i][1])
	for a: Array in ARENAS:
		var id := SocManager.arena_id_of(str(a[0]))
		var song := String(Music.CREDITS.get("sc_" + id, "")).trim_prefix("Music: ")
		entries.append({"id": id, "name": a[0], "sub": "ARENA", "scene": a[1],
			"info": "Five minutes, overtime on a tie.\n%s" % song})


## (Oct 16, Rauel: the match type was too small to notice in the corner;
## it's now a big selector under the arena cards. Its icons go in
## assets/ui/soccar/match/<1v1|2v2|3v3|practice>.png and
## assets/ui/soccar/ai/<rookie|pro|all_star>.png: each chip shows its icon
## when the file exists, the text otherwise.)
const MATCH_ICONS := ["1v1", "2v2", "3v3", "practice"]
const SKILL_ICONS := ["rookie", "pro", "all_star"]
const CHIP := Vector2(170, 74)
var _chips: Array[Panel] = []
var _skill_chips: Array[Panel] = []


func extra_text() -> String:
	return ""


func refresh_extra() -> void:
	super.refresh_extra()
	if _chips.is_empty():
		_build_selector()
	_fit_match()
	for i in _chips.size():
		_style_chip(_chips[i], i == _match_i)
		_chips[i].visible = match_ok(i)
	for i in _skill_chips.size():
		_style_chip(_skill_chips[i], i == _skill_i)


func _build_selector() -> void:
	var p := PRUI.panel(self, Rect2(20, 712, 772, 136), Color(0.04, 0.04, 0.05, 0.84), Color(1, 1, 1, 0.1))
	var h := PRUI.label(p, "MATCH", 22, "display", PRUI.AMBER)
	h.position = Vector2(16, 6)
	var lb := PRUI.label(p, "◀ LB", 20, "heavy", PRUI.DIM)
	lb.position = Vector2(110, 9)
	var rb := PRUI.label(p, "RB ▶", 20, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	rb.position = Vector2(560, 9)
	rb.size = Vector2(200, 26)
	for i in MATCHES.size():
		_chips.append(_chip(p, Rect2(16 + i * (CHIP.x + 14), 40, CHIP.x, CHIP.y), str(MATCHES[i][0]), "res://assets/ui/soccar/match/%s.png" % MATCH_ICONS[i], 34,
			func():
				if match_ok(i):
					_match_i = i))
	# The AI level: a row in the arena panel, above PRESS A TO START.
	var ai_p := Control.new()
	ai_p.position = Vector2(844, 674)
	ai_p.size = Vector2(700, 48)
	ai_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ai_p)
	var ah := PRUI.label(ai_p, "AI  (X)", 22, "display", PRUI.AMBER)
	ah.position = Vector2(0, 10)
	for i in SKILLS.size():
		_skill_chips.append(_chip(ai_p, Rect2(96 + i * 150, 2, 138, 44), str(SKILLS[i][0]), "res://assets/ui/soccar/ai/%s.png" % SKILL_ICONS[i], 22,
			func():
				_skill_i = i
				SocManager.skill = float(SKILLS[_skill_i][1])))


func _chip(parent: Node, r: Rect2, text: String, icon: String, fs: int, pick: Callable) -> Panel:
	var c := Panel.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(c)
	if ResourceLoader.exists(icon):
		PRUI.picture(c, load(icon), Rect2(6, 4, r.size.x - 12, r.size.y - 8), false)
	else:
		var l := PRUI.label(c, text, fs, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		l.size = r.size
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pick.call()
			Music.play_sfx("ui_move")
			refresh_extra())
	return c


func _style_chip(c: Panel, on: bool) -> void:
	c.add_theme_stylebox_override("panel", PRUI.box(PRUI.ORANGE if on else Color(1, 1, 1, 0.06), Color(1, 0.85, 0.55, 0.9) if on else Color(1, 1, 1, 0.18), 3 if on else 1, PRUI.SKEW, 4))
	c.modulate = Color.WHITE if on else Color(1, 1, 1, 0.7)


func extra_input(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
			_match_i = posmod(_match_i + step, MATCHES.size())
			_fit_match(step)
			return true
		if event.button_index == JOY_BUTTON_X:
			_cycle_skill()
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_match_i = (_match_i + 1) % MATCHES.size()
			_fit_match()
			return true
		if event.keycode == KEY_X:
			_cycle_skill()
			return true
	return false


func _cycle_skill() -> void:
	_skill_i = (_skill_i + 1) % SKILLS.size()
	SocManager.skill = float(SKILLS[_skill_i][1])


func start(index: int) -> void:
	_fit_match()
	var m: Array = MATCHES[_match_i]
	SocManager.team_size = int(m[1])
	SocManager.practice = bool(m[2])
	if Players.multi() and _team_pick == null:
		# (Nov 8) Local multiplayer: the team screen first.
		_team_pick = SocTeamPick.new()
		_team_pick.team_size = int(m[1])
		_team_pick.arena = str(entries[index].name)
		_team_pick.done.connect(func(_t): get_tree().change_scene_to_file(str(entries[index].scene)))
		_team_pick.cancelled.connect(func(): _team_pick = null)
		add_child(_team_pick)
		return
	get_tree().change_scene_to_file(str(entries[index].scene))


## (Nov 8, Rauel) Local multiplayer: no Practice (it's one player), and no
## match too small for everyone (3 or 4 players can't play 1v1).
var _team_pick: SocTeamPick = null


func match_ok(i: int) -> bool:
	if not Players.multi():
		return true
	return not bool(MATCHES[i][2]) and Players.count() <= 2 * int(MATCHES[i][1])


func _fit_match(step := 1) -> void:
	for k in MATCHES.size():
		if match_ok(_match_i):
			return
		_match_i = posmod(_match_i + step, MATCHES.size())
