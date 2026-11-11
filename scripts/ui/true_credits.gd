extends Control
## The True Credits (Nov 10, Rauel): after the Finale, Rauel's song "It's a
## True Shift" plays over the art session's 31 pictures (assets/credits,
## the scenes and lyrics in project doc claude/credits-song-scenes.md), with
## the credits fading in and out over the calm bottom quarter. Everything
## runs on the song's own clock, so the pictures and the credits end when
## the song does. Hold B to leave early.
##   Rauel plays it from the editor: open scenes/true_credits.tscn, F6.

const SONG := "res://assets/music/its_a_true_shift.mp3"
const SONG_END := 350.4      # the last note (the file runs to 352.8)
## Each picture and when it comes in (seconds into the song), from the
## lyrics table in claude/credits-song-scenes.md and the song's quiet
## bridge (3:30) and its last chorus. Change a time here to move one.
const PICTURES := [
	["tc_01", 0.0], ["tc_02", 25.0], ["tc_03", 35.0], ["tc_04", 45.0], ["tc_05", 55.0],
	["tc_06", 65.0], ["tc_07", 85.0], ["tc_08", 105.0], ["tc_09", 115.0], ["tc_10", 125.0],
	["tc_11", 132.0], ["tc_12", 140.0], ["tc_13", 150.0], ["tc_14", 165.0], ["tc_15", 175.0],
	["tc_16", 185.0], ["tc_17", 210.0], ["tc_18", 224.0], ["tc_19", 238.0], ["tc_20", 252.0],
	["tc_21", 266.0], ["tc_22", 278.0], ["tc_23", 291.0], ["tc_24a", 302.0], ["tc_24b", 308.0],
	["tc_25", 314.0], ["tc_26a", 320.0], ["tc_26b", 326.0], ["tc_26c", 332.0], ["tc_26d", 337.0],
	["tc_27", 342.0],
]
const FADE := 1.6            # picture crossfade (s)
const ZOOM := 0.07           # how far each picture slowly drifts in
const CREDITS_FROM := 5.0    # the credits' first page...
const CREDITS_TO := 336.0    # ...and when the last one has gone
const TITLE_AT := 343.5      # "OVERSCALE RC" over the last picture
const PAGE_ROWS := 5         # text rows a credits page holds
const ROW_CHARS := 96        # characters in one row (for splitting pages)
const HOLD_TO_LEAVE := 1.0

var _player: AudioStreamPlayer
var _pics: Array[TextureRect] = []   # two, crossfading
var _front := 0
var _shown := -1
var _pages: Array = []               # [{"at", "len", "node"}]
var _title: Control
var _black: ColorRect
var _leave_hint: Label
var _hold := 0.0
var _done := false
var _drift := {}                     # TextureRect -> [start, length, dir]
var _fades := {}                     # TextureRect -> its fade-out Tween


func _ready() -> void:
	Cinematics.saw(Cinematics.CREDITS)   # (Nov 11: to watch again in Cinematics)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color.BLACK
	add_child(bg)
	clip_contents = true
	for k in 2:
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.size = Vector2(1600, 900)
		t.pivot_offset = t.size * 0.5
		t.modulate.a = 0.0
		add_child(t)
		_pics.append(t)
	# The bottom quarter darkens a little, so the names read on any picture.
	var band := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.62))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	band.texture = gt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.position = Vector2(0, 560)
	band.size = Vector2(1600, 340)
	add_child(band)
	_build_pages()
	_build_title()
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.color = Color.BLACK
	_black.modulate.a = 1.0
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_leave_hint = PRUI.label(self, "Hold B to leave", 18, "heavy", Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	_leave_hint.position = Vector2(1180, 20)
	_leave_hint.size = Vector2(400, 24)
	_leave_hint.modulate.a = 0.0
	# The song, on its own (not looping); the menu music stops.
	var m := get_node_or_null("/root/Music")
	if m:
		m.player.stop()
		m._old.stop()
		m.current = ""
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	var st: AudioStream = load(SONG)
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = false
	_player.stream = st
	_player.volume_db = (m.BASE_DB if m else 0.0)
	add_child(_player)
	_player.play()


## The song's clock (s), smoothed between audio mixes.
func _t() -> float:
	if _player == null or not _player.playing:
		return SONG_END + 10.0 if _done else 0.0
	return _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func _process(delta: float) -> void:
	var t := _t()
	# The picture for now; a new one crossfades in.
	var idx := 0
	for i in PICTURES.size():
		if t >= float(PICTURES[i][1]):
			idx = i
	if idx != _shown:
		_show_picture(idx)
	for p: TextureRect in _drift:
		var d: Array = _drift[p]
		var k := clampf((t - float(d[0])) / float(d[1]), 0.0, 1.0)
		p.scale = Vector2.ONE * (1.0 + ZOOM * k)
		p.position = Vector2(float(d[2]) * 18.0 * (k - 0.5), -10.0 * k)
	# The first picture comes up out of black; at the end, back to black.
	if t < 2.5:
		_black.modulate.a = 1.0 - clampf(t / 2.5, 0.0, 1.0)
	elif t > SONG_END - 0.5:
		_black.modulate.a = clampf((t - (SONG_END - 0.5)) / 2.0, 0.0, 1.0)
	else:
		_black.modulate.a = 0.0
	# Credits pages: fade in, hold, fade out.
	for pg in _pages:
		var a := 0.0
		var at := float(pg.at)
		var ln := float(pg.len)
		if t >= at and t <= at + ln:
			a = minf(minf((t - at) / 0.9, (at + ln - t) / 0.9), 1.0)
		(pg.node as Control).modulate.a = a
	var ta := clampf((t - TITLE_AT) / 2.0, 0.0, 1.0)
	_title.modulate.a = ta
	# Leaving: hold B.
	if Input.is_action_pressed("ui_cancel"):
		_hold += delta
		_leave_hint.modulate.a = 1.0
		if _hold >= HOLD_TO_LEAVE:
			_leave()
	else:
		_hold = 0.0
		_leave_hint.modulate.a = maxf(_leave_hint.modulate.a - delta * 0.5, 0.0)
	if not _done and t > SONG_END + 2.0:
		_done = true
		await get_tree().create_timer(1.0).timeout
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_action("ui_cancel"):
		_leave_hint.modulate.a = 1.0


func _show_picture(idx: int) -> void:
	_shown = idx
	var tex: Texture2D = load("res://assets/credits/%s.jpg" % str(PICTURES[idx][0]))
	_front = 1 - _front
	var p := _pics[_front]
	var q := _pics[1 - _front]
	p.texture = tex
	if _fades.has(p) and _fades[p]:
		(_fades[p] as Tween).kill()
	move_child(p, q.get_index())   # the new one under the old, which fades out
	p.modulate.a = 1.0
	var start := float(PICTURES[idx][1])
	var nxt := float(PICTURES[idx + 1][1]) if idx + 1 < PICTURES.size() else SONG_END + 2.0
	_drift[p] = [start, nxt - start + FADE, -1.0 if idx % 2 else 1.0]
	if q.texture:
		var tw := create_tween()
		tw.tween_property(q, "modulate:a", 0.0, FADE if idx > 0 else 0.01)
		_fades[q] = tw


## The credits (the same list as the Settings credits), split into pages
## that fit the bottom quarter, spread evenly over the song.
func _build_pages() -> void:
	var secs: Array = [
		["It's a True Shift", ["Written by Rauel Crespo", "Performed with Suno, to Rauel's direction"]],
	]
	for s in preload("res://scripts/ui/credits.gd").sections():
		if str(s[0]) == "Thanks for playing":
			continue
		secs.append(s)
	secs.append(["The True Credits pictures", ["Painted with ChatGPT image generation, directed by Rauel Crespo", "from the story of Overscale RC"]])
	# Pages: a heading and as many lines as fit; long sections continue.
	var raw: Array = []
	for s in secs:
		var head := str(s[0]).to_upper()
		var cur: Array = []
		var rows := 0
		for l in s[1]:
			var txt := str(l)
			if txt == "":
				continue
			var r := int(ceil(float(txt.length()) / ROW_CHARS))
			if rows + r > PAGE_ROWS and not cur.is_empty():
				raw.append([head, cur])
				cur = []
				rows = 0
			cur.append(txt)
			rows += r
		if not cur.is_empty():
			raw.append([head, cur])
	# Each page's time on screen, by how much it says.
	var weights: Array[float] = []
	var total := 0.0
	for pg in raw:
		var chars := 0
		for l in pg[1]:
			chars += str(l).length()
		var w := 4.5 + chars / 40.0
		weights.append(w)
		total += w
	var span := CREDITS_TO - CREDITS_FROM
	var at := CREDITS_FROM
	for i in raw.size():
		var dur := weights[i] / total * span
		_pages.append({"at": at, "len": dur - 0.4, "node": _page_node(raw[i][0], raw[i][1])})
		at += dur


func _page_node(head: String, lines: Array) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 4)
	box.position = Vector2(100, 640)
	box.size = Vector2(1400, 236)
	box.modulate.a = 0.0
	add_child(box)
	var h := PRUI.label(box, head, 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	h.add_theme_constant_override("outline_size", 6)
	h.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	for l in lines:
		var x := PRUI.label(box, str(l), 26, "body", Color(1, 0.97, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.custom_minimum_size = Vector2(1400, 0)
		x.add_theme_constant_override("outline_size", 6)
		x.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	return box


func _build_title() -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.position = Vector2(100, 650)
	box.size = Vector2(1400, 220)
	box.modulate.a = 0.0
	add_child(box)
	var t := PRUI.label(box, "OVERSCALE RC", 84, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	var s := PRUI.label(box, "a game by Rauel Crespo  ·  thank you for playing", 28, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	s.add_theme_constant_override("outline_size", 6)
	s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_title = box


func _leave() -> void:
	if not is_inside_tree():
		return
	set_process(false)
	if _player:
		_player.stop()
	# (Back to Cinematics when they were played from there.)
	get_tree().change_scene_to_file(Cinematics.after_credits())
