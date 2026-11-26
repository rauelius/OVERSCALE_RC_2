extends Control
## Character select (Rauel's concept): the twelve drivers on the left; the
## highlighted one big on the right with their archetype, skill, stats and
## blurb; and along the bottom the cars they drive. A on a driver moves
## down to their cars; A on a car picks both and goes on to the track
## select. B goes back up (or to the main menu).

const CARD_12 := Vector2(172, 158)
## (Oct 29) Up to 12 drivers fit 4 across; more (Rauel's six new ones,
## unlocked or in the developer build) go 6 across in the same space.
var CARD := CARD_12
var _cols := 4
const CAR_CARD := Vector2(170, 150)

var _cards: Array[Button] = []
var _pics: Array[TextureRect] = []
var _car_cards: Array[Button] = []
var _car_strip: HBoxContainer
var _car_scroll: ScrollContainer
var _car_count: Label
var _hero: TextureRect
var _plate: TextureRect
var _arch: Label
var _skill: Label
var _bars: Array = []
var _blurb: Label
var _step_hint: Label
var _current := 0
var _car_view: GarageBackdrop
var _car_name: Label
var _roamer: PixelRoamer
## (Nov 9) Into a story: the fade to black, and the longest wait for the
## driver's pick line to end.
const STORY_FADE := 0.45
const STORY_WAIT_MAX := 4.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.material = _bg_shader()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var t1 := PRUI.label(self, "CHARACTER", 70, "display")
	t1.position = Vector2(40, 14)
	var t2 := PRUI.label(self, "SELECT", 70, "display", PRUI.ORANGE)
	t2.position = Vector2(40 + t1.get_theme_font("font").get_string_size("CHARACTER ", HORIZONTAL_ALIGNMENT_LEFT, -1, 70).x, 14)
	var sub := PRUI.label(self, "C H O O S E   Y O U R   D R I V E R", 20, "heavy", Color(1, 1, 1, 0.7))
	sub.position = Vector2(44, 94)
	if Players.multi():
		Players.picking = clampi(Players.picking, 0, Players.slots.size() - 1)
		Players.lock_menus_to(int(Players.slots[Players.picking].device))
		sub.text = "P L A Y E R   %d   ·   C H O O S E   Y O U R   D R I V E R" % (Players.picking + 1)
		sub.add_theme_color_override("font_color", Players.COLORS[Players.picking])
		var who := PRUI.label(self, "P%d" % (Players.picking + 1), 70, "display", Players.COLORS[Players.picking], HORIZONTAL_ALIGNMENT_RIGHT)
		who.position = Vector2(1180, 52)
		who.size = Vector2(380, 80)
	var mode := PRUI.label(self, {"story": "STORY MODE", "battle_story": "BATTLESVILLE STORY", "wb_story": "WHEEL-BALL STORY", "finale": "FINALE", "penultimate": "PENULTIMATE CHALLENGE", "grand_prix": "GRAND PRIX", "basher": "BASHER PARK", "battle": "BATTLESVILLE", "battle_tour": "CONNECTICUT TOUR", "basher_career": "BASHER PARK CAREER", "basher_story": "BASHER PARK STORY", "basher_hangout": "BASHER PARK HANG-OUT", "soccar": "WHEELBALL", "online": "ONLINE", "tutorial": "TUTORIAL"}.get(RaceSetup.mode, "ARCADE MODE"), 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	mode.position = Vector2(1280, 30)
	mode.size = Vector2(280, 30)

	# The grid of drivers.
	var grid := GridContainer.new()
	if Roster.DRIVERS.size() > 12:
		_cols = 6
		CARD = Vector2(floorf((CARD_12.x * 4 + 36 - 12 * (_cols - 1)) / _cols), CARD_12.y)
	grid.columns = _cols
	grid.position = Vector2(36, 136)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	for i in Roster.DRIVERS.size():
		_cards.append(_driver_card(grid, i))
	for i in _cards.size():
		_cards[i].focus_neighbor_bottom = _cards[i].get_path_to(_cards[i + _cols]) if i + _cols < _cards.size() else NodePath("")

	# The highlighted driver's little pixel self (Oct 20, Rauel), under the
	# grid: running, jumping, cheering and playing.
	_roamer = PixelRoamer.new()
	_roamer.position = Vector2(36, 646)
	_roamer.size = Vector2(712, 196)
	# (Nov 9, Rauel) With a part-filled last row, the empty space to its
	# right (they kept running over the last row's cards).
	var in_last := _cards.size() % _cols
	if in_last > 0:
		var rows := ceili(float(_cards.size()) / _cols)
		var x0 := 36.0 + in_last * (CARD.x + 12.0) + 8.0
		var right := 36.0 + _cols * (CARD.x + 12.0) - 12.0
		var top := 136.0 + (rows - 1) * (CARD.y + 12.0)
		_roamer.position = Vector2(x0, top)
		_roamer.size = Vector2(right - x0, minf(196.0, 900.0 - 40.0 - top))
	add_child(_roamer)

	# The highlighted driver.
	_hero = PRUI.picture(self, null, Rect2(770, 40, 520, 520), true)
	var hero_fade := ColorRect.new()
	hero_fade.position = Vector2(770, 400)
	hero_fade.size = Vector2(520, 160)
	hero_fade.material = _fade_down()
	hero_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_fade)
	_plate = PRUI.picture(self, null, Rect2(752, 400, 400, 172), false)

	var info := PRUI.panel(self, Rect2(1196, 196, 380, 372), PRUI.PANEL, Color(1, 0.5, 0.1, 0.45))
	PRUI.label(info, "ARCHETYPE", 16, "heavy", PRUI.DIM).position = Vector2(22, 14)
	_arch = PRUI.label(info, "", 30, "display", PRUI.ORANGE)
	_arch.position = Vector2(20, 32)
	PRUI.label(info, "SKILL LEVEL", 16, "heavy", PRUI.DIM).position = Vector2(22, 78)
	_skill = PRUI.label(info, "", 24, "heavy")
	_skill.position = Vector2(22, 96)
	var stats := VBoxContainer.new()
	stats.position = Vector2(22, 138)
	stats.add_theme_constant_override("separation", 6)
	info.add_child(stats)
	for s in ["Control", "Drift", "Boost", "Speed"]:
		_bars.append(PRUI.stat_row(stats, s, 0, 336))
	_blurb = PRUI.label(info, "", 19, "medium", Color(1, 1, 1, 0.85))
	_blurb.position = Vector2(22, 278)
	_blurb.size = Vector2(336, 86)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Their car (Oct 18, Rauel: every driver has one car now, so there's no
	# car pick any more: the panel shows that car in 3D, turning).
	var strip := PRUI.panel(self, Rect2(760, 610, 816, 214), PRUI.PANEL, Color(1, 0.5, 0.1, 0.35))
	_car_view = GarageBackdrop.new()
	strip.add_child(_car_view)
	_car_view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_car_view.position = Vector2(4, 4)
	_car_view.size = Vector2(808, 206)
	_car_view.frame("card")
	_car_view.spin_speed = 0.45
	PRUI.tab(strip, "THEIR CAR", Vector2(-8, -18), 24, true)
	_car_name = PRUI.label(strip, "", 26, "display", Color.WHITE)
	_car_name.position = Vector2(20, 168)
	_car_count = PRUI.label(strip, "", 17, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_car_count.position = Vector2(420, 10)
	_car_count.size = Vector2(380, 24)
	_car_scroll = ScrollContainer.new()
	_car_scroll.position = Vector2(12, 40)
	_car_scroll.size = Vector2(792, 172)
	_car_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_car_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_car_scroll.follow_focus = true
	strip.add_child(_car_scroll)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	_car_scroll.add_child(pad)
	_car_strip = HBoxContainer.new()
	_car_strip.add_theme_constant_override("separation", 10)
	pad.add_child(_car_strip)
	_car_scroll.visible = false   # (the old car cards: not shown since Oct 18)
	_car_count.visible = false
	_step_hint = PRUI.label(self, "", 18, "heavy", PRUI.AMBER)
	_step_hint.position = Vector2(764, 830)

	PRUI.hint_bar(self, [PRUI.A + ["Select"], PRUI.B + ["Back"]])
	var start := Roster.selected if Roster.selected >= 0 else Roster.load_choice()
	# (Nov 23, Q20) The Penultimate Challenge: St. Germain greyed out.
	if RaceSetup.mode == "penultimate":
		var sg := Roster.index_of(StoryRacing.SECRET_BOSS)
		if sg >= 0 and sg < _pics.size():
			_pics[sg].modulate = Color(0.4, 0.4, 0.45)
	if Players.multi():
		# Drivers the players before you took are greyed out.
		for k in _cards.size():
			var by := Players.taken_by(k, Players.picking)
			if by >= 0 and by < Players.picking:
				_pics[k].modulate = Color(0.4, 0.4, 0.45)
				var chip := Panel.new()
				chip.add_theme_stylebox_override("panel", PRUI.box(Color(0.02, 0.02, 0.03, 0.9), Players.COLORS[by], 2, 0.0, 4))
				chip.position = Vector2(CARD.x - 66, 6)
				chip.size = Vector2(58, 34)
				chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_cards[k].add_child(chip)
				var tag := PRUI.label(chip, "P%d" % (by + 1), 26, "display", Players.COLORS[by].lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER)
				tag.size = Vector2(58, 34)
				tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var mine := int(Players.slots[Players.picking].get("driver", -1))
		start = mine if mine >= 0 else start
		while Players.taken_by(start, Players.picking) >= 0 and Players.taken_by(start, Players.picking) < Players.picking:
			start = (start + 1) % _cards.size()
	# (The Demo: start on a driver in it.)
	for k in _cards.size():
		if Edition.driver_allowed(str(Roster.DRIVERS[start].id)):
			break
		start = (start + 1) % _cards.size()
	_cards[start].grab_focus()
	_show(start)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music.mode_song)   # (Nov 21: the mode you came from)
		music.add_menu_sounds(self)


func _driver_card(parent: Node, i: int) -> Button:
	var d: Dictionary = Roster.DRIVERS[i]
	var b := PRUI.card(parent, CARD)
	var pic := PRUI.picture(b, Roster.art(d, "portrait"), Rect2(Vector2(4, 4), CARD - Vector2(8, 8)))
	_pics.append(pic)
	var band := ColorRect.new()
	band.position = Vector2(4, CARD.y - 50)
	band.size = Vector2(CARD.x - 8, 46)
	band.material = _fade_down()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var room := CARD.x - 20.0
	if str(d.first) != "":
		var first := str(d.first).to_upper()
		PRUI.label(b, first, _fit(first, "heavy", 16, room), "heavy").position = Vector2(12, CARD.y - 50)
	var last_text := str(d.last).to_upper()
	var last := PRUI.label(b, last_text, _fit(last_text, "display", 24 if str(d.first) != "" else 28, room), "display", PRUI.ORANGE)
	last.position = Vector2(11, CARD.y - (34 if str(d.first) != "" else 38))
	b.focus_entered.connect(func(): _show(i))
	b.pressed.connect(func(): _to_cars(i))
	# Story Mode (Oct 31): how far this driver's story has got.
	if RaceSetup.mode in ["story", "battle_story", "wb_story"] and Edition.driver_allowed(str(d.id)):
		var prog := StoryRacing.progress_text(str(d.id)) if RaceSetup.mode == "story" else (StoryBattle.progress_text(str(d.id)) if RaceSetup.mode == "battle_story" else SocStory.progress_text(str(d.id)))
		if prog != "":
			PRUI.tab(b, prog, Vector2(6, 6), 13)
	# The Demo's other drivers (Oct 18): darkened, tagged, not pickable.
	if not Edition.driver_allowed(str(d.id)):
		pic.modulate = Color(0.32, 0.32, 0.36)
		# (Nov 6) The ones the Demo can earn say how.
		var how := str(Edition.DEMO_HOW.get(str(d.id), ""))
		if how != "":
			PRUI.tab(b, how, Vector2(6, 6), 11)
		else:
			PRUI.tab(b, "FULL GAME", Vector2(CARD.x - 118, 6), 13)
	return b


func _show(i: int) -> void:
	_current = i
	var d: Dictionary = Roster.DRIVERS[i]
	for k in _pics.size():
		_pics[k].texture = Roster.art(Roster.DRIVERS[k], "portrait_sel" if k == i else "portrait")
	_hero.texture = Roster.art(d, "portrait_sel")
	_plate.texture = Roster.art(d, "plate")
	_arch.text = str(d.archetype).to_upper()
	_skill.text = str(d.skill).to_upper()
	_bars[0].value = d.control
	_bars[1].value = d.drift
	_bars[2].value = d.boost
	_bars[3].value = d.speed
	_blurb.text = d.blurb
	if _roamer:
		_roamer.set_driver(str(d.id))
	_fill_cars(d)
	var own := _own_car(d)
	if _car_view and own >= 0:
		var car: Dictionary = Garage.CARS[own]
		_car_view.show_car(own, Garage.car_paint(own))   # (Nov 23, Q32: its saved paint)
		_car_name.text = str(car.name).to_upper()


func _fill_cars(d: Dictionary) -> void:
	for c in _car_cards:
		c.queue_free()
	_car_cards.clear()
	for c in _car_strip.get_children():
		c.queue_free()
	var pool := Garage.pool_for(d)
	var own := 0
	for idx in pool:
		var car: Dictionary = Garage.CARS[idx]
		if car.get("classic", false) and own >= 0:
			var sep := PRUI.label(_car_strip, "CLASSICS", 18, "heavy", PRUI.DIM)
			sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			own = -1
		elif own >= 0:
			own += 1
		var b := PRUI.card(_car_strip, CAR_CARD)
		# (Nov 23, Q24) The driver's car, just for show: not selectable.
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		PRUI.picture(b, PRUI.car_picture(car.id), Rect2(4, 6, CAR_CARD.x - 8, 104), false)
		var n := PRUI.label(b, car.name, 17, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(0, 116)
		n.size = Vector2(CAR_CARD.x, 24)
		_car_cards.append(b)
	_car_count.text = ""   # (Nov 23: no count of cars, one each)


## The car a driver drives: their own (Garage.own_car).
func _own_car(d: Dictionary) -> int:
	return Garage.own_car(d)


## Picking a driver goes straight on with their car (Oct 18, Rauel: no car
## pick any more).
func _to_cars(i: int) -> void:
	if not Edition.driver_allowed(str(Roster.DRIVERS[i].id)):
		Music.play_sfx("deny")   # (in the full game)
		return
	if RaceSetup.mode == "penultimate" and str(Roster.DRIVERS[i].id) == StoryRacing.SECRET_BOSS:
		Music.play_sfx("deny")   # (Nov 23, Q6/Q20: he can't race himself)
		return
	if Players.multi() and Players.taken_by(i, Players.picking) >= 0 and Players.taken_by(i, Players.picking) < Players.picking:
		Music.play_sfx("deny")   # someone already has them
		return
	_show(i)
	DriverVoice.say(str(Roster.DRIVERS[i].id), "select")
	# (Nov 23, Rauel Q10: "At no point should the player be even given the
	# hint that they can swap cars") The driver's one car comes with them, in
	# every mode; there's no car step.
	_pick_car(maxi(Garage.own_car(Roster.DRIVERS[i]), 0))


## (Nov 9, Rauel) Into a story: a short fade to black while the driver's
## pick line finishes, so it doesn't play over the story's voices.
func _to_story() -> void:
	set_process_unhandled_input(false)
	for c in _cards + _car_cards:
		(c as Control).focus_mode = Control.FOCUS_NONE
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	create_tween().tween_property(black, "color:a", 1.0, STORY_FADE)
	var waited := 0.0
	while waited < STORY_WAIT_MAX and (waited < STORY_FADE + 0.15 or DriverVoice.speaking()):
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(0.2).timeout   # (a breath of silence)
	var id := str(Roster.DRIVERS[Roster.selected].id)
	if RaceSetup.mode == "story":
		StoryRacing.begin(id)
	elif RaceSetup.mode == "battle_story":
		StoryBattle.begin(id)
	elif RaceSetup.mode == "finale":
		Finale.begin(get_tree())   # (Nov 10: Ernesto's challenge, then the race)
	elif RaceSetup.mode == "penultimate":
		StoryRacing.begin_challenge(id)   # (Nov 23: St. Germain's scenes, then his race)
	elif RaceSetup.mode == "basher_story":
		BasherStory.begin(id)   # (Nov 25: the Basher Park Story)
	else:
		SocStory.begin(id)


func _pick_car(index: int) -> void:
	if not Players.multi() or Players.picking == 0:
		Roster.choose(_current)
		Garage.choose(index)   # (with the paint saved for it, Nov 23)
	Music.play_sfx("car_select")
	if Players.multi():
		var slot: Dictionary = Players.slots[Players.picking]
		slot.driver = _current
		slot.car = index
		slot.paint = Garage.car_paint(index)   # (Nov 23, Q22: each car's own paint)
		if Players.picking + 1 < Players.slots.size():
			Players.picking += 1   # next player's turn
			get_tree().change_scene_to_file("res://scenes/driver_select.tscn")
			return
		Players.lock_menus_to(int(Players.slots[0].device))   # P1 picks the track
	if RaceSetup.mode == "tutorial":
		Tutorial.launch(get_tree())   # (Nov 25: Amelia & Jozi's tutorial)
	elif RaceSetup.mode in ["story", "battle_story", "wb_story", "finale", "penultimate", "basher_story"]:
		_to_story()
	elif RaceSetup.mode == "grand_prix":
		get_tree().change_scene_to_file("res://scenes/grand_prix_select.tscn")
	elif RaceSetup.mode == "basher" or RaceSetup.mode == "basher_hangout":
		get_tree().change_scene_to_file("res://scenes/basher_select.tscn")
	elif RaceSetup.mode == "basher_career":
		get_tree().change_scene_to_file("res://scenes/basher_career.tscn")
	elif RaceSetup.mode == "battle":
		get_tree().change_scene_to_file("res://scenes/battle_select.tscn")
	elif RaceSetup.mode == "battle_tour":
		get_tree().change_scene_to_file("res://scenes/battle_tour.tscn")
	elif RaceSetup.mode == "soccar":
		get_tree().change_scene_to_file("res://scenes/soccar_select.tscn")
	elif RaceSetup.mode == "online":
		get_tree().change_scene_to_file("res://scenes/net_lobby.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if Players.multi() and Players.picking > 0:
			Players.picking -= 1   # back to the previous player's pick
			get_tree().change_scene_to_file("res://scenes/driver_select.tscn")
		elif RaceSetup.mode == "online":
			get_tree().change_scene_to_file("res://scenes/net_lobby.tscn")
		elif RaceSetup.mode != "basher" and RaceSetup.mode != "basher_career" and RaceSetup.mode != "battle_tour" and RaceSetup.mode != "story" and RaceSetup.mode != "battle_story" and RaceSetup.mode != "wb_story" and RaceSetup.mode != "finale" and RaceSetup.mode != "penultimate" and RaceSetup.mode != "tutorial" and RaceSetup.mode != "basher_story" and Players.local_multiplayer() and (Players.multi() or Input.get_connected_joypads().size() > 0):
			get_tree().change_scene_to_file("res://scenes/player_join.tscn")
		else:
			if RaceSetup.mode == "penultimate":
				load("res://scripts/menu.gd").set("focus_label", "Penultimate Challenge")   # (Q31)
			if RaceSetup.mode == "tutorial":
				load("res://scripts/menu.gd").set("focus_label", Tutorial.button_text(Tutorial.mode))
				Tutorial.mode = ""
			load("res://scripts/menu.gd").set("back_to_sub", true)   # (Nov 6: loaded when needed, so this script doesn't need the menu to compile: the Demo build check)   # (Oct 29: back to the mode's list)
			get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _bg_shader() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	vec3 base = mix(vec3(0.05, 0.045, 0.05), vec3(0.16, 0.08, 0.03), smoothstep(0.35, 1.0, uv.x) * (1.0 - uv.y * 0.6));
	// faint diagonal speed stripes
	float s = step(0.92, fract((uv.x * 1.6 + uv.y) * 18.0)) * 0.035;
	// a warm glow behind the hero
	float g = exp(-pow(distance(uv, vec2(0.64, 0.33)) * 2.6, 2.0)) * 0.35;
	COLOR = vec4(base + vec3(1.0, 0.45, 0.1) * g + s, 1.0);
}
"""
	m.shader = sh
	return m


func _fade_down() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() { COLOR = vec4(0.03, 0.03, 0.035, smoothstep(0.0, 0.85, UV.y) * 0.92); }
"""
	m.shader = sh
	return m


## The biggest font size up to `size` that fits `text` in `room` pixels
## (the narrower cards when there are more than 12 drivers).
func _fit(text: String, font: String, size: int, room: float) -> int:
	var f := PRUI.font(font)
	while size > 10 and f and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	return size
