class_name RaceHUD
extends CanvasLayer
## Race information on screen: lap counter, timers, countdown, checkpoint
## splits, wrong-way warning, the finish screen, and the pause menu.
## The layout is built in code below; tweak sizes and colors there.

signal retry_pressed
signal menu_pressed
signal reset_pressed
## Grand Prix: "Next race" (or "Final standings") on the results.
signal gp_next_pressed
signal replay_pressed

const GOOD := Color(0.35, 1.0, 0.45)
const BAD := Color(1.0, 0.35, 0.3)
const GOLD := Color(1.0, 0.8, 0.2)

var _laps := 3
var _lap_label: Label
var _time_label: Label
var _total_label: Label
var _best_label: Label
var _center: Label
var _split: Label
var _wrong: Label
var _missed: Label
var _combs_cap := RCCar.MAX_COMBS
var _offtrack: Label
var _finish: PanelContainer
var _finish_text: Label
var _victory: PixelActor   ## the winner celebrating, their cute pixel sprite (Oct 20)
var _victory_label: Label
## The player's reaction portrait, bottom-left.
var reaction: CharacterReactionHUD
var _defeat: PixelActor    ## your driver, sad (Oct 20)
var _defeat_label: Label
var _pause: PanelContainer
var _settings_menu: SettingsMenu
var _place: Label
var _item: Label
var _item_hint: Label
## (Nov 28, Rauel Q1-Q9) Three item frames, left / middle / right, the
## selected one big: (small)(BIG)(small) to start. `_slot` is the selected
## frame (its count of a circling three in its corner).
var _slot: TextureRect
var _slot_icon: TextureRect
var _slot_count: Label   # (Nov 18) how many of a circling item are left
var _frames: Array[TextureRect] = []
var _ficons: Array[TextureRect] = []
var _fitem: Array[String] = ["", "", ""]
var _fsel := 1
var _froll: Array[float] = [0.0, 0.0, 0.0]
var _froll_item: Array[String] = ["", "", ""]
var _froll_tick: Array[float] = [0.0, 0.0, 0.0]
var _froll_t: Array[float] = [0.0, 0.0, 0.0]
var _froll_n: Array[int] = [0, 0, 0]
var _items_on := false
const ITEM_ICONS := ["dart", "balloon", "shield", "gum", "top", "surge", "drone", "sus", "slam", "tornado", "combs", "dart3", "top3", "espresso", "espresso3", "cold", "coffee", "bomb", "wrench", "hammer", "bee", "robe", "spot", "spring", "gum1", "gold"]
## (Nov 17, Rauel) Honeycombs held, bottom-left above the portrait.
var _combs_box: HBoxContainer
var _combs_label: Label
var _combs_n := -1
var _center_timer := 0.0
const MESSAGE_ALPHA := 0.65
var _split_timer := 0.0
var _lap_box: Control
## (Nov 17, Rauel) The item slot sits top-left; the lap and time box just
## below it. Without items (time trials, other modes) the box moves up.
const SLOT_SIZE := 128.0
const SLOT2_SIZE := 80.0
const SLOT_GAP := 10.0
const SLOTS_W := 16.0 + SLOT2_SIZE * 2.0 + SLOT_SIZE + SLOT_GAP * 2.0   # (the three frames' right edge)
const LAP_BOX_Y := 20.0
const LAP_BOX_Y_ITEMS := 196.0
var _roll_snd: AudioStreamPlayer
## "full" (one player: everything), "shared" (split screen, full screen: the
## countdown, results and pause menu) or "player" (split screen, one view:
## that player's laps, place, item, portrait and warnings).
var role := "full"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := VBoxContainer.new()
	box.position = Vector2(24, LAP_BOX_Y)
	add_child(box)
	_lap_box = box
	_lap_label = _label(box, "LAP 1/3", 44)
	_time_label = _label(box, "0:00.00", 32)
	_total_label = _label(box, "TOTAL 0:00.00", 20)
	_best_label = _label(box, "BEST LAP --:--.--", 20)
	_best_label.modulate = GOLD
	# (Nov 18, Rauel) In races the lap is art: LAP + the digits ("2/3"), or SPRINT.
	_lap_art = HBoxContainer.new()
	_lap_art.alignment = BoxContainer.ALIGNMENT_END
	_lap_art.add_theme_constant_override("separation", 2)
	_lap_art.visible = false
	box.add_child(_lap_art)

	_place = _label(self, "", 64)
	_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_place.offset_left = -360
	_place.offset_right = -28
	_place.offset_top = 16
	_place.offset_bottom = 100
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place.visible = false
	# (Nov 18, Rauel) The place is art ("3RD"), bottom-right inside the label.
	_place_art = TextureRect.new()
	_place_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place_art.visible = false
	_place.add_child(_place_art)

	# The item slots, top left (Nov 17; it was top middle): three frames
	# (Nov 28), the items' icons in them, the selected one's name and the
	# buttons beside them.
	var frame_tex: Texture2D = load("res://assets/ui/items/slot_frame.png")
	for i in 3:
		var fr := TextureRect.new()
		fr.texture = frame_tex
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fr.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		fr.visible = false
		fr.modulate = Color(1, 1, 1, 0.45)
		add_child(fr)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fr.add_child(ic)
		_frames.append(fr)
		_ficons.append(ic)
	_slot = _frames[1]
	_slot_icon = _ficons[1]
	_slot_count = _label(_slot, "", 30)
	_slot_count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_slot_count.offset_left = -46
	_slot_count.offset_top = -44
	_slot_count.offset_right = -6
	_slot_count.offset_bottom = -4
	_slot_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slot_count.visible = false
	_layout_frames(false)
	_item = _label(self, "", 22)
	_item.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_item.offset_left = SLOTS_W + 8
	_item.offset_right = SLOTS_W + 8 + 420
	_item.offset_top = 12 + SLOT_SIZE * 0.5 - 30
	_item.offset_bottom = 12 + SLOT_SIZE * 0.5 - 2
	_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_item_hint = _label(self, "", 16)
	_item_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_item_hint.offset_left = SLOTS_W + 8
	_item_hint.offset_right = SLOTS_W + 8 + 420
	_item_hint.offset_top = 12 + SLOT_SIZE * 0.5
	_item_hint.offset_bottom = 12 + SLOT_SIZE * 0.5 + 22
	_item_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_roll_snd = AudioStreamPlayer.new()
	_roll_snd.bus = &"SFX"
	_roll_snd.max_polyphony = 3
	add_child(_roll_snd)
	_item_hint.modulate = Color(1, 1, 1, 0.75)

	_center = _label(self, "", 140)
	_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_center.offset_left = -400
	_center.offset_right = 400
	_center.offset_top = -170
	_center.offset_bottom = 10
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# (Nov 18) Art in the middle instead of text: the finish place, FINAL LAP!
	_center_art = TextureRect.new()
	_center_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_center_art.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_center_art.visible = false
	add_child(_center_art)
	# (Nov 28, Rauel Q16: "LAST LAP, BEST LAP ... eat up the view") The
	# middle messages, words and pictures, are see-through.
	_center.self_modulate.a = MESSAGE_ALPHA
	_center_art.self_modulate.a = MESSAGE_ALPHA

	_split = _label(self, "", 36)
	_split.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_split.offset_left = -300
	_split.offset_right = 300
	_split.offset_top = 190
	_split.offset_bottom = 246
	_split.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_wrong = _label(self, "WRONG WAY", 64)
	_wrong.modulate = BAD
	_wrong.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_wrong.offset_left = -400
	_wrong.offset_right = 400
	_wrong.offset_top = 40
	_wrong.offset_bottom = 120
	_wrong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wrong.visible = false

	# (Nov 27, Rauel: "I've magically found myself going from 1st place to
	# 6th place ... I missed a checkpoint but wasn't told.")
	# (Nov 27, Rauel) The warning says how to go straight back to the
	# checkpoint: Select (Backspace on a keyboard, R too), or a tap on a phone.
	_missed = _label(self, "MISSED A CHECKPOINT\n" + ("TAP HERE TO GO BACK" if OS.has_feature("mobile") else "PRESS SELECT (BACKSPACE) TO GO BACK"), 48)
	_missed.modulate = BAD
	_missed.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_missed.offset_left = -600
	_missed.offset_right = 600
	_missed.offset_top = 120
	_missed.offset_bottom = 180
	_missed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_missed.offset_bottom = 240
	_missed.visible = false
	_missed.mouse_filter = Control.MOUSE_FILTER_STOP if OS.has_feature("mobile") else Control.MOUSE_FILTER_IGNORE
	_missed.gui_input.connect(func(e: InputEvent):
		if _missed.visible and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed():
			reset_pressed.emit())

	_offtrack = _label(self, "", 44)
	_offtrack.modulate = GOLD
	_offtrack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_offtrack.offset_left = -400
	_offtrack.offset_right = 400
	_offtrack.offset_top = 120
	_offtrack.offset_bottom = 180
	_offtrack.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_finish = _panel()
	var fbox := _finish.get_child(0) as VBoxContainer
	_finish_text = _label(fbox, "", 26)
	_finish_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(fbox, "Race again", func(): retry_pressed.emit())
	_button(fbox, "Track select", func(): menu_pressed.emit())
	_button(fbox, "Watch replay", func(): replay_pressed.emit())
	_finish.visible = false
	# The winner's victory pose, left of the results.
	# (Oct 20, Rauel: the big still becomes their cute pixel sprite
	# celebrating; PixelActor.)
	_victory = PixelActor.new()
	_victory.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_victory.offset_left = 90
	_victory.offset_right = 470
	_victory.offset_top = -330
	_victory.offset_bottom = 300
	_victory.visible = false
	add_child(_victory)
	_victory_label = Label.new()
	_victory_label.add_theme_font_override("font", PRUI.font("display"))
	_victory_label.add_theme_font_size_override("font_size", 44)
	_victory_label.add_theme_color_override("font_color", PRUI.ORANGE)
	_victory_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_victory_label.add_theme_constant_override("outline_size", 8)
	_victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_victory_label.offset_left = 60
	_victory_label.offset_right = 500
	_victory_label.offset_top = 300
	_victory_label.offset_bottom = 360
	_victory_label.visible = false
	add_child(_victory_label)

	# Your driver's reaction portrait (bottom-left), and their defeat pose for
	# the results when you finish outside the top 3 (right of the results).
	reaction = CharacterReactionHUD.new()
	reaction.name = "CharacterReactionHUD"
	reaction.visible = false
	add_child(reaction)
	move_child(reaction, 0)
	_combs_box = HBoxContainer.new()
	_combs_box.add_theme_constant_override("separation", 6)
	_combs_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_combs_box.offset_left = 20
	_combs_box.offset_top = -64
	_combs_box.offset_bottom = -12
	_combs_box.visible = false
	add_child(_combs_box)
	var ci := TextureRect.new()
	ci.texture = _icon("combs")
	ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ci.custom_minimum_size = Vector2(52, 52)
	_combs_box.add_child(ci)
	_combs_label = _label(_combs_box, "0", 34)
	_combs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_defeat = PixelActor.new()
	_defeat.pixel_scale = 4
	# (Dec 8, Rauel Q14/Q15/Q18) It stands right of the results: turned to
	# face them and the winner (the sprites face right as drawn).
	_defeat.flip = true
	_defeat.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_defeat.offset_left = -470
	_defeat.offset_right = -90
	_defeat.offset_top = -260
	_defeat.offset_bottom = 120
	_defeat.visible = false
	add_child(_defeat)
	_defeat_label = Label.new()
	_defeat_label.add_theme_font_override("font", PRUI.font("display"))
	_defeat_label.add_theme_font_size_override("font_size", 34)
	_defeat_label.add_theme_color_override("font_color", Color(0.55, 0.75, 1.0))
	_defeat_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_defeat_label.add_theme_constant_override("outline_size", 8)
	_defeat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_defeat_label.offset_left = -500
	_defeat_label.offset_right = -60
	_defeat_label.offset_top = 130
	_defeat_label.offset_bottom = 180
	_defeat_label.text = "NOT THIS TIME..."
	_defeat_label.visible = false
	add_child(_defeat_label)

	_pause = _panel()
	var pbox := _pause.get_child(0) as VBoxContainer
	var ptitle := _label(pbox, "PAUSED", 48)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(pbox, "Resume", func(): _set_paused(false))
	if Tutorial.active():
		_button(pbox, "Skip tutorial", func(): Tutorial.leave(get_tree(), false))   # (Nov 25: no checkmark)
	_button(pbox, "Reset to checkpoint", func():
		_set_paused(false)
		reset_pressed.emit())
	if Tutorial.active():
		_button(pbox, "Restart this step", func(): Tutorial.restart_step(get_tree()))   # (Nov 25, Rauel Q25-Q31)
	else:
		_button(pbox, "Restart", func(): retry_pressed.emit())
	var settings_button := _button(pbox, "Settings", func(): pass)
	settings_button.pressed.connect(func():
		_pause.visible = false
		var m := SettingsMenu.open(self)
		_settings_menu = m
		m.closed.connect(func():
			_pause.visible = true
			settings_button.grab_focus()))
	_button(pbox, "Track select", func(): menu_pressed.emit())
	_pause.visible = false
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)


## Grand Prix: the cup and race number, and who your nemesis is, at the start.
func show_gp_intro(cup_name: String, race_index: int, nemesis_name: String) -> void:
	var l := PRUI.label(self, "%s  ·  RACE %d / 5" % [cup_name.to_upper(), race_index + 1], 28, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.offset_left = -400
	l.offset_right = 400
	l.offset_top = 180
	l.offset_bottom = 220
	var n := PRUI.label(self, "YOUR NEMESIS: %s" % nemesis_name.to_upper(), 22, "heavy", Color(1.0, 0.45, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	n.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	n.offset_left = -400
	n.offset_right = 400
	n.offset_top = 222
	n.offset_bottom = 254
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(n, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	tw.tween_callback(n.queue_free)


func set_role(r: String) -> void:
	role = r
	var mine := r != "shared"
	_lap_box.visible = mine
	_place.visible = _place.visible and mine
	for fr in _frames:
		fr.visible = fr.visible and mine
	_item.visible = _item.visible and mine
	_item_hint.visible = _item_hint.visible and mine
	_split.visible = mine
	_wrong.visible = false
	_offtrack.visible = mine
	if not mine:
		reaction.visible = false
		_items_on = false
	if r == "player":
		# The full-screen RaceHUD has the pause menu; no buttons in here.
		set_process_unhandled_input(false)
		_center.add_theme_font_size_override("font_size", 110)


## Split screen: this player is over the line (their place, until the end).
func show_player_done(place: int) -> void:
	_center_text("%s!" % ordinal(place).to_upper(), GOLD if place == 1 else Color.WHITE, 9999.0)
	_center_image(_place_tex(place), 200.0)
	_wrong.visible = false
	_offtrack.text = ""


## A message in the middle for a few seconds (e.g. the stragglers' clock).
func show_countdown_text(text: String) -> void:
	_center_text(text, GOLD, 2.5)


func set_track(track_name: String, laps: int, best_lap: float) -> void:
	_laps = laps
	_best_label.text = ("BEST %s" if laps == 0 else "BEST LAP %s") % Records.format_time(best_lap)
	_lap_label.text = "SPRINT" if laps == 0 else "LAP 1/%d" % laps
	_set_lap_art(1)


func show_countdown(n: int) -> void:
	_center_text(str(n), Color.WHITE, 1.2)


func show_go() -> void:
	_center_text("GO!", GOOD, 0.8)


func update_times(lap: int, lap_time: float, total: float) -> void:
	_lap_label.text = "SPRINT" if _laps == 0 else "LAP %d/%d" % [lap, _laps]
	_set_lap_art(lap)
	_time_label.text = Records.format_time(lap_time)
	_total_label.text = "TOTAL %s" % Records.format_time(total)


func show_split(delta: float) -> void:
	_split.text = ("%+.2f" % delta)
	_split.modulate = GOOD if delta <= 0.0 else BAD
	_split_timer = 2.0


func show_lap(lap: int, lap_time: float, record: bool) -> void:
	if _laps == 0:
		if record:
			_best_label.text = "BEST %s" % Records.format_time(lap_time)
		return
	if record:
		_best_label.text = "BEST LAP %s" % Records.format_time(lap_time)
		_center_text("NEW BEST LAP!", GOLD, 1.8)
	# (Nov 17) The race drone brings the laps done; FINAL LAP stays here too.
	if lap == _laps - 1:
		_center_text("FINAL LAP", GOLD, 1.5)
		_center_image(_hud_tex("final_lap"), 130.0)


## The item you're holding ("" empties the slot). A new one spins through
## the icons first, like a slot machine: (Nov 17, Rauel) until the car says
## it's ready (RCCar.ITEM_ROLL_TIME, or the fire button stops it early).
## (Nov 18) Spotlight Shy: a bright white flash over this player's view,
## fading.
var _white: ColorRect


func white_flash(strength := 0.9) -> void:
	if _white == null:
		_white = ColorRect.new()
		_white.color = Color.WHITE
		_white.set_anchors_preset(Control.PRESET_FULL_RECT)
		_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_white)
	_white.visible = true
	_white.modulate.a = strength
	var tw := _white.create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(_white, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _white.visible = false)


## (Nov 18) Black-Coffee in the face: a dark see-through coffee splotch over
## this player's view for `seconds`, fading out.
var _coffee: TextureRect
static var _coffee_tex: ImageTexture


func coffee_splotch(seconds := 3.0) -> void:
	if _coffee == null:
		_coffee = TextureRect.new()
		_coffee.texture = _splotch_texture()
		_coffee.set_anchors_preset(Control.PRESET_FULL_RECT)
		_coffee.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_coffee.stretch_mode = TextureRect.STRETCH_SCALE
		_coffee.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_coffee.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_coffee)
		move_child(_coffee, 0)
	_coffee.visible = true
	_coffee.modulate.a = 1.0
	_coffee.flip_h = randf() < 0.5
	var tw := _coffee.create_tween()
	tw.tween_interval(seconds * 0.35)
	tw.tween_property(_coffee, "modulate:a", 0.0, seconds * 0.65)
	tw.tween_callback(func(): _coffee.visible = false)


## Dark coffee blobs and drips, made in code (a stand-in until the art).
static func _splotch_texture() -> ImageTexture:
	if _coffee_tex:
		return _coffee_tex
	var w := 320
	var h := 180
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var blobs: Array = []
	for i in 11:
		blobs.append([Vector2(rng.randf_range(40, w - 40), rng.randf_range(27, h - 47)), rng.randf_range(19, 57)])
	for i in 26:
		var b: Array = blobs[rng.randi() % blobs.size()]
		var a := rng.randf() * TAU
		blobs.append([(b[0] as Vector2) + Vector2(cos(a), sin(a)) * float(b[1]) * rng.randf_range(0.7, 1.2), rng.randf_range(5, 16)])
	var drips: Array = []
	for i in 9:
		var b: Array = blobs[rng.randi() % 11]
		drips.append([(b[0] as Vector2).x + rng.randf_range(-20, 20), (b[0] as Vector2).y, rng.randf_range(27, 80), rng.randf_range(3, 6)])
	# A field: each blob adds within its own box (fast enough at load).
	var field := PackedFloat32Array()
	field.resize(w * h)
	for bb in blobs:
		var c: Vector2 = bb[0]
		var r: float = bb[1]
		for y in range(maxi(0, int(c.y - r)), mini(h, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(w, int(c.x + r) + 1)):
				var d := Vector2(x, y).distance_to(c) / r
				if d < 1.0:
					field[y * w + x] += 1.0 - d * d
	for d in drips:
		for y in range(int(d[1]), mini(h, int(float(d[1]) + float(d[2])))):
			for x in range(maxi(0, int(float(d[0]) - float(d[3]))), mini(w, int(float(d[0]) + float(d[3])))):
				field[y * w + x] += 1.0
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	for y in h:
		for x in w:
			var f := field[y * w + x]
			if f < 0.15:
				continue
			var edge := f + noise.get_noise_2d(x, y) * 0.35
			if edge > 0.5:
				var shade := 0.85 + noise.get_noise_2d(x * 3.0, y * 3.0) * 0.15
				img.set_pixel(x, y, Color(0.13 * shade, 0.07 * shade, 0.03 * shade, 0.82))
			elif edge > 0.42:
				img.set_pixel(x, y, Color(0.22, 0.12, 0.05, 0.5))
	_coffee_tex = ImageTexture.create_from_image(img)
	return _coffee_tex


## (Nov 18) How many of the circling three are left (0 hides it).
func set_item_count(n: int) -> void:
	_slot_count.text = str(n)
	_slot_count.visible = n > 0


## Empty slots (a new race). (Nov 28: the car's slots_changed drives the rest.)
func set_item(item: String) -> void:
	if item == "":
		set_slots(["", "", ""], _fsel, [0.0, 0.0, 0.0])


## (Nov 28, Rauel Q1-Q9) The car's three slots and which is selected.
func set_slots(slots: Array, sel: int, rolls: Array) -> void:
	var moved := sel != _fsel
	_fsel = sel
	for i in 3:
		var it := str(slots[i])
		if it == _fitem[i]:
			continue
		_fitem[i] = it
		if it != "" and _items_on and float(rolls[i]) > 0.0:
			_froll_item[i] = it
			_froll[i] = RCCar.ITEM_ROLL_TIME + 0.6   # (only a safety: reveal_slot ends it)
			_froll_t[i] = 0.0
			_froll_tick[i] = 0.0
			_froll_n[i] = 0
		else:
			_show_frame(i, it)
	if moved:
		_layout_frames(true)
	if _fitem[_fsel] == "":
		_slot_count.visible = false
	_update_item_text()


## A slot's roll landed (the car's slot_revealed).
func reveal_slot(i: int, item: String) -> void:
	if _froll[i] > 0.0 and item == _froll_item[i]:
		_land_frame(i)


## (Old hookups) the selected slot landed.
func reveal_item(item: String) -> void:
	reveal_slot(_fsel, item)


func _land_frame(i: int) -> void:
	if i == _fsel:
		_roll_snd.stream = _LAND
		_roll_snd.pitch_scale = 1.0
		_roll_snd.volume_db = -4.0
		_roll_snd.play()
	_show_frame(i, _froll_item[i])


## Places the frames: left to right, the selected one big, tops lined up.
func _layout_frames(animate: bool) -> void:
	var x := 16.0
	for i in 3:
		var fr := _frames[i]
		var sz := SLOT_SIZE if i == _fsel else SLOT2_SIZE
		var r := Rect2(x, 12.0, sz, sz)
		var inset := sz * 0.156
		fr.pivot_offset = Vector2(sz, sz) * 0.5
		if animate:
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(fr, "offset_left", r.position.x, 0.16)
			tw.tween_property(fr, "offset_right", r.end.x, 0.16)
			tw.tween_property(fr, "offset_bottom", r.end.y, 0.16)
		else:
			fr.offset_left = r.position.x
			fr.offset_right = r.end.x
			fr.offset_bottom = r.end.y
		fr.offset_top = r.position.y
		var ic := _ficons[i]
		ic.offset_left = inset
		ic.offset_top = inset
		ic.offset_right = -inset
		ic.offset_bottom = -inset
		x += sz + SLOT_GAP
	_slot = _frames[_fsel]
	_slot_icon = _ficons[_fsel]
	if _slot_count.get_parent() != _slot:
		_slot_count.get_parent().remove_child(_slot_count)
		_slot.add_child(_slot_count)
	_slot_count.visible = false


## The selected item's name and buttons beside the frames (not while it rolls).
func _update_item_text() -> void:
	var it := _fitem[_fsel]
	var rolling := _froll[_fsel] > 0.0
	_item.visible = it != "" and not rolling
	_item_hint.visible = _item.visible
	if not _item.visible:
		return
	_item.text = Weapons.NAMES.get(it, it.to_upper())
	_item.modulate = Weapons.COLORS.get(it, Color.WHITE)
	var pad := Input.get_connected_joypads().size() > 0
	var use: String = _S().binding_text("use_item", pad)
	# (Dec 1, Rauel Q30) With a controller in racing: "B / RB use".
	if pad and is_instance_valid(_watched) and _watched.item_alt and _S().binding_text("use_item_alt", pad) != "—":
		use += " / " + _S().binding_text("use_item_alt", pad)
	var hint := "%s use   ·   %s drop" % [use, _S().binding_text("dump_item", pad)]
	var held := 0
	for x in _fitem:
		if x != "":
			held += 1
	if held > 1:
		hint += "   ·   %s / %s pick" % [_S().binding_text("item_prev", pad), _S().binding_text("item_next", pad)]
	_item_hint.text = hint


const _LAND := preload("res://assets/sfx/ui_confirm.wav")
static var _tick_wav: AudioStreamWAV


## (Nov 17) The roll's tick, made in code (a short bright blip: the 23 ms
## menu click was lost under the engine).
static func _tick() -> AudioStreamWAV:
	if _tick_wav:
		return _tick_wav
	var rate := 44100
	var n := int(rate * 0.045)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 90.0) * minf(t * 2000.0, 1.0)
		var v := (sin(TAU * 1760.0 * t) * 0.7 + sin(TAU * 2640.0 * t) * 0.3) * env * 0.8
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	_tick_wav = AudioStreamWAV.new()
	_tick_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_tick_wav.mix_rate = rate
	_tick_wav.data = data
	return _tick_wav


func _show_frame(i: int, item: String) -> void:
	_froll[i] = 0.0
	var fr := _frames[i]
	fr.modulate = Color(1, 1, 1, 1.0 if item != "" else 0.45)
	_ficons[i].texture = _icon(item) if item != "" else null
	if item != "":
		fr.scale = Vector2(1.25, 1.25) if i == _fsel else Vector2(1.2, 1.2)
		create_tween().tween_property(fr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if i == _fsel:
		_update_item_text()


func _icon(item: String) -> Texture2D:
	var path := "res://assets/ui/items/%s.png" % item
	return load(path) if ResourceLoader.exists(path) else null


func _S() -> Node:
	return get_node("/root/Settings")


func set_place_visible(on: bool) -> void:
	on = on and role != "shared"
	_place.visible = on
	# Items are a race thing: the slot shows in races only.
	_items_on = on
	for fr in _frames:
		fr.visible = on
	_combs_box.visible = on
	_layout_race(on)


## (Rauel, Nov 18 evening) In races: the lap ("LAP 1/3") sits top-right
## (moved there Nov 18 late), the times are gone (Time Trial keeps them, top-left), and
## the place is big in the lower right, left of the minimap, its bottom
## lined up with the map's.
func _layout_race(on: bool) -> void:
	_race_layout = on
	_time_label.visible = not on
	_total_label.visible = not on
	_best_label.visible = not on
	if on:
		# (Rauel, Nov 18 late) Top-right corner, level with the item slots'
		# top; it was over the boost meter. (Split screen: above the P tag.)
		_lap_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_lap_box.alignment = BoxContainer.ALIGNMENT_BEGIN
		_lap_box.offset_right = -16.0
		_lap_box.offset_left = -16.0 - 360.0
		_lap_box.offset_top = 12.0
		_lap_box.offset_bottom = 12.0 + LAP_ART_H + 4.0
		_lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_lap_label.visible = not _lap_art_ok
		_lap_art.visible = _lap_art_ok
		_place.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_place.add_theme_font_size_override("font_size", 96)
		_place.add_theme_constant_override("outline_size", 18)
		_place.offset_right = -284.0 - 18.0
		_place.offset_left = _place.offset_right - 420.0
		_place.offset_bottom = -18.0
		_place.offset_top = -18.0 - 120.0
		_place.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	else:
		_lap_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_lap_box.position = Vector2(24, LAP_BOX_Y)
		_lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lap_label.visible = true
		_lap_art.visible = false


## Your position in a race, e.g. "3rd / 6".
func set_place(place: int, total: int) -> void:
	var tex := _place_tex(place)
	if tex == null:
		_place.text = "%s / %d" % [ordinal(place), total]
		_place.modulate = GOLD if place == 1 else Color.WHITE
		_place_art.visible = false
		_shown_place = 0
		return
	# (Nov 18, Rauel) Only the place art ("3RD", no "/ 6"), about 120 px tall.
	_place.text = ""
	_place.modulate = Color.WHITE
	if place == _shown_place:
		return
	var pop := _shown_place != 0
	_shown_place = place
	var w := PLACE_ART_H * float(tex.get_width()) / float(tex.get_height())
	_place_art.texture = tex
	_place_art.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_place_art.offset_left = -w
	_place_art.offset_right = 0.0
	_place_art.offset_top = -PLACE_ART_H
	_place_art.offset_bottom = 0.0
	_place_art.pivot_offset = Vector2(w * 0.5, PLACE_ART_H * 0.5)
	_place_art.visible = true
	if pop:   # a quick pop when the place changes
		if _place_tw:
			_place_tw.kill()
		_place_art.scale = Vector2.ONE * 1.3
		_place_tw = create_tween()
		_place_tw.tween_property(_place_art, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## (Nov 18) The HUD art: res://assets/ui/hud/<name>.png (null if missing).
const PLACE_ART_H := 120.0
const LAP_ART_H := 70.0
var _place_art: TextureRect
var _place_tw: Tween
var _shown_place := 0
var _lap_art: HBoxContainer
var _lap_art_key := ""
var _lap_art_ok := false
var _race_layout := false
var _center_art: TextureRect


static func _hud_tex(name: String) -> Texture2D:
	var path := "res://assets/ui/hud/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else null


static func _place_tex(place: int) -> Texture2D:
	if place < 1 or place > 6:
		return null
	return _hud_tex("place_" + ordinal(place).to_lower())


## The lap box art: "LAP" + digits ("2/3"), or SPRINT. Only rebuilt on change.
func _set_lap_art(lap: int) -> void:
	var key := "sprint" if _laps == 0 else "%d/%d" % [lap, _laps]
	if key == _lap_art_key:
		return
	_lap_art_key = key
	for c in _lap_art.get_children():
		c.queue_free()
	var names: Array = ["sprint"] if _laps == 0 else ["lap", ""]
	if _laps != 0:
		for ch in key:
			names.append("digits/slash" if ch == "/" else "digits/" + ch)
	var ok := true
	for n in names:
		if n == "":   # a small gap between LAP and the digits
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(10, 0)
			_lap_art.add_child(gap)
			continue
		var tex := _hud_tex(n)
		if tex == null:
			ok = false
			break
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(LAP_ART_H * float(tex.get_width()) / float(tex.get_height()), LAP_ART_H)
		_lap_art.add_child(r)
	if not ok:   # (art missing: back to the text)
		for c in _lap_art.get_children():
			c.queue_free()
			_lap_art.remove_child(c)
	_lap_art_ok = ok
	_lap_label.visible = not (_race_layout and ok)
	_lap_art.visible = _race_layout and ok


## A picture in the middle in place of the centre text (same timer).
func _center_image(tex: Texture2D, h: float) -> void:
	if tex == null:
		return
	var w := h * float(tex.get_width()) / float(tex.get_height())
	_center_art.texture = tex
	_center_art.offset_left = -w * 0.5
	_center_art.offset_right = w * 0.5
	_center_art.offset_top = -80.0 - h * 0.5
	_center_art.offset_bottom = -80.0 + h * 0.5
	_center_art.visible = true
	_center.text = ""


static func ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suffix]


## The winner's victory pose beside the results (driver_id "" = none).
func show_victory(driver_id: String, caption: String) -> void:
	if driver_id == "":
		return
	if not _victory.set_driver(driver_id):
		return
	_victory.play_then("victory", "victory_dance")
	_victory.visible = true
	_victory_label.text = caption
	_victory_label.visible = true


var _gp_panel: Control


## Grand Prix results: this race (place, +points) beside the cup standings,
## and a button on to the next race (or the final standings).
func show_gp_results(cup: Dictionary, race_index: int, results: Array, standings: Array, last: bool, nemesis_id: String) -> void:
	_finish.visible = false
	if _gp_panel:
		_gp_panel.queue_free()
	var root := PRUI.panel(self, Rect2(0, 0, 900, 640), PRUI.PANEL, Color(1, 0.5, 0.1, 0.45))
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	root.offset_left = -450
	root.offset_right = 450
	root.offset_top = -330
	root.offset_bottom = 310
	_gp_panel = root
	var title := PRUI.label(root, "%s  ·  RACE %d OF 5" % [str(cup.name).to_upper(), race_index + 1], 34, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 14)
	title.size = Vector2(900, 44)
	for side in 2:
		var x := 40.0 + side * 440.0
		var head := PRUI.label(root, "THIS RACE" if side == 0 else "STANDINGS", 22, "heavy", PRUI.AMBER)
		head.position = Vector2(x, 70)
		var rows: Array = results if side == 0 else standings
		for i in rows.size():
			var r: Dictionary = rows[i]
			var me := GrandPrix.is_human(str(r.id))
			var nem := str(r.id) == nemesis_id
			var name := str(r.name) + ("  (NEMESIS)" if nem else "")
			var left := "%2d.  %s" % [i + 1, name]
			var right := ("+%d" % int(r.points)) if side == 0 else str(int(r.points))
			var col := PRUI.ORANGE if me else (Color(1.0, 0.45, 0.45) if nem else Color(1, 1, 1, 0.9))
			var a := PRUI.label(root, left, 21, "medium", col)
			a.position = Vector2(x, 104 + i * 36)
			var b := PRUI.label(root, right, 21, "heavy", col, HORIZONTAL_ALIGNMENT_RIGHT)
			b.position = Vector2(x + 290, 104 + i * 36)
			b.size = Vector2(90, 30)
	var next := PRUI.menu_button(root, "FINAL STANDINGS" if last else "NEXT RACE", 300.0)
	next.position = Vector2(140, 560)
	next.add_theme_font_size_override("font_size", 28)
	next.pressed.connect(func(): gp_next_pressed.emit())
	var quit := PRUI.menu_button(root, "QUIT GRAND PRIX", 300.0)
	quit.position = Vector2(470, 560)
	quit.add_theme_font_size_override("font_size", 28)
	quit.pressed.connect(func(): menu_pressed.emit())
	var watch := PRUI.menu_button(root, "WATCH REPLAY", 300.0)
	watch.position = Vector2(300, 500)
	watch.add_theme_font_size_override("font_size", 24)
	watch.pressed.connect(func(): replay_pressed.emit())
	next.focus_neighbor_right = next.get_path_to(quit)
	quit.focus_neighbor_left = quit.get_path_to(next)
	next.focus_neighbor_top = next.get_path_to(watch)
	quit.focus_neighbor_top = quit.get_path_to(watch)
	watch.focus_neighbor_bottom = watch.get_path_to(next)
	next.grab_focus.call_deferred()
	# The winner celebrating left of the panel, your defeat pose right of it
	# (Oct 20: they were hidden, or half behind the panel).
	_victory.offset_left = 10
	_victory.offset_right = 340
	_victory.offset_top = -200
	_victory.offset_bottom = 230
	_victory_label.offset_left = 0
	_victory_label.offset_right = 350
	_victory_label.offset_top = 240
	_victory_label.offset_bottom = 300
	_defeat.offset_left = -340
	_defeat.offset_right = -10
	_defeat_label.offset_left = -350
	_defeat_label.offset_right = 0


## Shows your driver's reaction portrait and hooks it to the car's events.
var _watched: RCCar   # (Dec 1: for the item hint's "B / RB")

func watch_player(car: RCCar) -> void:
	_watched = car
	if not car.combs_changed.is_connected(set_combs):
		car.combs_changed.connect(set_combs)
	_combs_cap = car.max_combs
	_combs_n = -1
	set_combs(car.combs)
	if ReactionArt.index_of(car.driver_id) < 0:
		reaction.visible = false
		_place_combs_box()
		if _items_on:
			_layout_race(true)
		return
	reaction.watch(car)
	reaction.visible = true
	_place_combs_box()
	if _items_on:
		_layout_race(true)   # (the lap follows the boost meter)


## The honeycomb count sits just above the portrait (or, for a driver with
## no portrait, just above the boost meter in the corner: Nov 19, it sat on
## the meter).
func _place_combs_box() -> void:
	var above := reaction.size.y + 8.0 if reaction.visible else 6.0 + 420.0 * 230.0 / 724.0 + 8.0
	_combs_box.offset_bottom = -above
	_combs_box.offset_top = -above - 52.0


## (Nov 17) Honeycombs held: a pop when it goes up, gold at the most.
func set_combs(n: int) -> void:
	if n == _combs_n:
		return
	var up := n > _combs_n and _combs_n >= 0
	_combs_n = n
	# (Nov 27) "x12 / 25": held and the most you can hold (by difficulty).
	_combs_label.text = "MAX" if n >= _combs_cap else "x%d / %d" % [n, _combs_cap]
	_combs_label.modulate = GOLD if n >= _combs_cap else Color.WHITE
	_combs_box.pivot_offset = Vector2(26, 26)
	_combs_box.scale = Vector2(1.25, 1.25) if up else Vector2(0.85, 0.85)
	create_tween().tween_property(_combs_box, "scale", Vector2.ONE, 0.18)


## Finished outside the top 3: your driver's defeat pose next to the results.
func show_defeat(driver_id: String) -> void:
	if not _defeat.set_driver(driver_id):
		return
	_defeat.play_then("defeat", "defeat_2")
	_defeat_label.text = "NOT THIS TIME..."
	_defeat_label.add_theme_color_override("font_color", Color(0.55, 0.75, 1.0))
	_defeat.visible = true
	_defeat_label.visible = true


## 2nd or 3rd: your driver claps for the winner and gives a thumbs up, on the
## right, where the sad pose goes when you finish lower (Rauel, Oct 20).
func show_podium(driver_id: String) -> void:
	if not _defeat.set_driver(driver_id):
		return
	_defeat.playlist(["good_sport_clap", "good_sport_clap", "good_sport_clap", "good_sport_thumbs"], [0.62, 0.62, 0.62, 1.8])
	_defeat_label.text = "GOOD RACE!"
	_defeat_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_defeat.visible = true
	_defeat_label.visible = true


## The race results; called again as the AI racers cross the line.
func show_race_finish(lines: Array[String], place: int, first_time: bool, title := "") -> void:
	var text := [title if title != "" else "YOU FINISHED %s!" % ordinal(place).to_upper(), ""]
	text.append_array(lines)
	_finish_text.text = "\n".join(text)
	if first_time:
		_center.text = ""
		reaction.visible = false
		_finish.visible = true
		if no_menus:
			_no_buttons()
		else:
			_first_button(_finish).grab_focus()


## Back from the replay: the results' buttons take the focus again.
func refocus_results() -> void:
	if _gp_panel and is_instance_valid(_gp_panel) and _gp_panel.visible:
		for b in _gp_panel.find_children("*", "Button", true, false):
			(b as Button).grab_focus()
			return
	if _finish.visible and not no_menus:
		_first_button(_finish).grab_focus()


## (Nov 11, Rauel: after a boss race or the Finale a menu popped up, and a
## stray button press could restart the race) The results stay, without
## their buttons: the story goes on by itself.
func _no_buttons() -> void:
	for b in _finish.find_children("*", "Button", true, false):
		(b as Button).visible = false
		(b as Button).focus_mode = Control.FOCUS_NONE
	var fo := get_viewport().gui_get_focus_owner()
	if fo:
		fo.release_focus()


func set_wrong_way(on: bool) -> void:
	_wrong.visible = on and role != "shared"


## (Nov 27) Past the next checkpoint without taking it.
func set_missed_checkpoint(on: bool) -> void:
	if _missed:
		_missed.visible = on


## Off the track: "BACK TO THE TRACK" with the seconds left ("" hides it).
func set_off_track(seconds_left: float) -> void:
	_offtrack.text = "" if seconds_left < 0.0 else "BACK TO THE TRACK  %d" % ceili(seconds_left)


func show_finish(total: float, lap_times: Array[float], best_lap: float, best_total: float, total_record: bool) -> void:
	reaction.visible = false
	var lines := ["FINISH!", ""]
	for i in lap_times.size():
		if _laps == 0:
			break
		lines.append("Lap %d   %s" % [i + 1, Records.format_time(lap_times[i])])
	if _laps == 0:
		lines.append("Time   %s%s" % [Records.format_time(total), "   NEW RECORD!" if total_record else ""])
		lines.append("Best   %s" % Records.format_time(best_total))
		_finish_text.text = "\n".join(lines)
		return
	lines.append("")
	lines.append("Total   %s%s" % [Records.format_time(total), "   NEW RECORD!" if total_record else ""])
	lines.append("Best lap   %s" % Records.format_time(best_lap))
	lines.append("Best total   %s" % Records.format_time(best_total))
	_finish_text.text = "\n".join(lines)
	_center.text = ""
	# (A Grand Prix shows its own results: this panel stayed on behind them,
	# a double results screen; Rauel, Oct 20.)
	if _gp_panel and is_instance_valid(_gp_panel) and _gp_panel.visible:
		return
	_finish.visible = true
	if no_menus:
		_no_buttons()
	else:
		_first_button(_finish).grab_focus()


## (Nov 5) Set after a story boss race: the story goes on by itself, so the
## pause menu doesn't open in the moment before it does.
var no_menus := false


func _unhandled_input(event: InputEvent) -> void:
	if no_menus or _finish.visible or is_instance_valid(_settings_menu) or not visible:
		return
	var paused_now := _pause.visible if online else get_tree().paused
	if event.is_action_pressed("pause") or (paused_now and event.is_action_pressed("ui_cancel")):
		_set_paused(not paused_now)
		get_viewport().set_input_as_handled()


func _set_paused(on: bool) -> void:
	get_tree().paused = on and not online   # (online the race goes on: the others are still driving)
	_pause.visible = on
	if on:
		(_pause.get_child(0).get_child(1) as Button).grab_focus()


func _process(delta: float) -> void:
	for i in 3:
		if _froll[i] <= 0.0:
			continue
		_froll[i] -= delta
		_froll_tick[i] -= delta
		_froll_t[i] += delta
		if _froll[i] <= 0.0:
			_land_frame(i)
		elif _froll_tick[i] <= 0.0:
			# Fast at first, slowing toward the end, like a slot machine.
			_froll_tick[i] = lerpf(0.06, 0.14, clampf(_froll_t[i] / RCCar.ITEM_ROLL_TIME, 0.0, 1.0))
			var fr := _frames[i]
			fr.modulate = Color.WHITE
			_ficons[i].texture = _icon(ITEM_ICONS[(_froll_n[i] * (7 if i == _fsel else 5) + randi() % 3) % ITEM_ICONS.size()])
			if i == _fsel:
				fr.scale = Vector2(1.06, 1.06)
				create_tween().tween_property(fr, "scale", Vector2.ONE, 0.05)
			_froll_n[i] += 1
			# (Nov 17) A tick for each icon: the selected one's, else the others'.
			if i == _fsel or _froll[_fsel] <= 0.0:
				_roll_snd.stream = _tick()
				_roll_snd.pitch_scale = (1.0 if i == _fsel else 1.15) + 0.1 * float(_froll_n[i] % 2)
				_roll_snd.volume_db = 0.0 if i == _fsel else -3.0
				_roll_snd.play()
	if _center_timer > 0.0:
		_center_timer -= delta
		if _center_timer <= 0.0:
			_center.text = ""
			_center_art.visible = false
	if _split_timer > 0.0:
		_split_timer -= delta
		if _split_timer <= 0.0:
			_split.text = ""


func _center_text(text: String, color: Color, seconds: float) -> void:
	_center.text = text
	_center_art.visible = false
	_center.modulate = color
	_center_timer = seconds


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	parent.add_child(l)
	return l


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_meta("text_floor_menu", true)   # (Nov 24: its text grows on phones; TextFloor)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.08, 0.85)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	add_child(panel)
	return panel


## The first button showing in a panel (the results, the pause menu).
func _first_button(panel: Control) -> Button:
	for n in panel.get_child(0).get_children():
		if n is Button and (n as Button).visible:
			return n
	return panel.get_child(0).get_child(1) as Button


## After the race (Oct 16): only the results, the winner's pose and your
## defeat pose stay; the racing bits (laps and times, place, item slot,
## your portrait, warnings) go.
func set_results_mode() -> void:
	for n in [_lap_box, _place, _frames[0], _frames[1], _frames[2], _item, _item_hint, _split, _wrong, _offtrack, _center, reaction]:
		if n:
			(n as CanvasItem).visible = false


## Online (Oct 16): pausing doesn't stop the race (the others are still
## driving: it's just the menu); no Restart. The results: the host has
## "Race again" (everyone, same track) and "Back to lobby"; a player has
## "Leave game" while the host decides.
var online := false

func set_online(host: bool) -> void:
	online = true
	var fb: Array = _finish.get_child(0).get_children().filter(func(n): return n is Button)
	(fb[0] as Button).visible = host
	(fb[1] as Button).text = "Back to lobby" if host else "Leave game"
	(fb[2] as Button).visible = false
	if not host:
		var wait := _label(_finish.get_child(0), "The host picks what's next.", 20)
		wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wait.modulate = Color(1, 1, 1, 0.7)
	for b in _pause.get_child(0).get_children():
		if not b is Button:
			continue
		if (b as Button).text == "Restart":
			(b as Button).visible = false
		elif (b as Button).text == "Track select":
			(b as Button).text = "Leave game"


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
