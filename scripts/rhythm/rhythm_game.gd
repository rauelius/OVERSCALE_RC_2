extends Node3D
## Music Mode play screen (Oct 13, 2026; redesigned Oct 16): the note
## highway (RhythmHighway, a 3D road in the song's own track surface), the
## HUD (RhythmHud: score, multiplier dial, boost gauge) over a backdrop, plus
## pause and results. The 3D drivers and stage went (Rauel, Oct 16); since
## Oct 18 a 2D band plays on a small stage left of the highway (RhythmBand).
## Behind the highway: a recorded AI race on the song's track, filmed by
## the race replay's TV cameras (RhythmStage, RhythmFootage, RhythmCoverage);
## a plain backdrop if there's no footage.
##
## Reads RhythmSession for the song (and an optional start time or unsaved
## chart from the charting tool). Notes follow the audio clock
## (RhythmClock), not frame time. Boost: complete boost phrases to fill the
## gauge, then RT / L doubles the multiplier while it drains (RhythmJudge).

const LEAD_IN := 2.5
const STREAK_CALLOUT := 50

var chart: RhythmChart
var judge: RhythmJudge
var clock: RhythmClock
var lanes := RhythmInput.new()

var _highway: RhythmHighway
var _hud: RhythmHud
var _ui: CanvasLayer
var _ready_label: Label
var _pause_panel: Control
var _results_panel: Control
var _results := false
var _last_streak_callout := 0
var _boost_was_ready := false
var _backdrop: CanvasLayer
## The band: RhythmBand (2D, over the footage) or RhythmStage3D (the 3D
## cafe test, Nov 1); both take the same calls.
var band
var _counted := false
var _streak_before_miss := 0
var coverage: RhythmCoverage
## The track filmed behind the highway ("" for none).
var stage_track := ""


func _ready() -> void:
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	_build_backdrop()
	_build_ui()
	var stream := RhythmSession.load_song(RhythmSession.song_id)
	chart = RhythmSession.test_chart if RhythmSession.test_chart else RhythmChart.load_song(RhythmSession.song_id)
	# (The chosen difficulty, made from the chart; the charting tool's
	# play-tests use the chart as it is.)
	if RhythmSession.test_chart == null:
		chart = RhythmDifficulty.make(chart, RhythmSession.difficulty)
	if stream == null or chart == null or chart.notes.is_empty():
		_ready_label.text = "No chart for \"%s\" yet.\nMake one in the charting tool." % RhythmSession.title(RhythmSession.song_id)
		_ready_label.add_theme_font_size_override("font_size", 34)
		_show_results_buttons_only()
		return
	var from := maxf(RhythmSession.start_time, 0.0)
	judge = RhythmJudge.new(chart.notes, from - 0.05 if from > 0.0 else -INF, chart.boost, chart.bpm)
	_highway.setup(chart, judge, RhythmSurface.for_song(chart.song))
	_highway.storm_bolt.connect(func(): _sfx("rumble", "res://assets/sfx/rhythm_thunder.wav", -14.0))
	if RhythmSave.stage_3d() and RhythmStage3D.is_available():
		_build_stage_3d()
	else:
		_build_band()
		_build_footage()
	clock = RhythmClock.new()
	add_child(clock)
	clock.set_stream(stream)
	clock.offset = RhythmSave.offset_ms() / 1000.0
	clock.song_finished.connect(_finish)
	# The count-in starts after a couple of frames, so the track's first
	# render (shaders compiling, a long frame) happens before it, not in it.
	_start_after_warmup.call_deferred(from)


func _start_after_warmup(from: float) -> void:
	for i in 3:
		await get_tree().process_frame
	if is_inside_tree():
		clock.start(from, LEAD_IN)


func _process(delta: float) -> void:
	if clock == null:
		return
	var t := clock.time()
	if not _results and not clock.is_paused():
		var combo_was := judge.combo
		for _i in judge.update(t):
			_streak_before_miss = combo_was
			combo_was = 0
			_on_miss()
		if judge.update_boost(t):
			_highway.set_meter(judge.base_multiplier(), false)
	if coverage:
		coverage.update(t, 0.0 if clock.is_paused() else delta)
	if band:
		if not _counted and clock.state == RhythmClock.LEAD_IN:
			_counted = true
			band.count_in()
		band.update(t, 0.0 if clock.is_paused() else delta, judge.boost_active)
	_highway.now = t
	for lane in RhythmChart.LANES:
		_highway.held[lane] = 1 if lanes.is_held(lane) else 0
	_ready_label.visible = clock.state == RhythmClock.LEAD_IN or clock.state == RhythmClock.IDLE
	if _ready_label.visible:
		var left := RhythmSession.start_time - t
		_ready_label.text = "GET READY" if left > 1.5 else str(maxi(ceili(left), 1))
	_update_hud(t)


func _unhandled_input(event: InputEvent) -> void:
	if clock == null or _results:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not clock.is_paused())
		get_viewport().set_input_as_handled()
		return
	if clock.is_paused():
		return
	if lanes.boost_pressed(event):
		get_viewport().set_input_as_handled()
		if judge.activate_boost(clock.time()):
			_hud.callout("BOOST!", RhythmHud.BOOST_COLOR)
			# (Oct 23, Rauel: the highway shakes a little, with thunder; Oct 24:
			# lightning strikes it.)
			_highway.shake(0.7)
			_highway.strike(3)
			_sfx("thunder", "res://assets/sfx/rhythm_thunder.wav", -4.0)
			if band:
				band.on_boost()
			_highway.set_meter(judge.base_multiplier(), true)
		return
	var lane := lanes.pressed_lane(event)
	if lane < 0:
		return
	get_viewport().set_input_as_handled()
	_highway.press(lane)
	var r := judge.press(lane, clock.time())
	if r.is_empty():
		_sfx("miss", MISS_SOUND, MISS_DB)   # (a wrong note: just the sound)
		return
	if band:
		band.on_hit(judge.combo)
	_highway.hit(lane, r.grade, judge.note_phrase[r.index] >= 0)
	var text := str(r.grade).to_upper()
	if text != "PERFECT" and absf(r.dt) >= 0.0005:
		text += "  " + ("EARLY" if r.dt < 0.0 else "LATE")
	_hud.judgement(text, RhythmHighway.GRADE_COLORS[r.grade])
	if r.get("boost_gained", false):
		_hud.callout("BOOST PHRASE!", RhythmHud.BOOST_COLOR)
	if judge.combo > 0 and judge.combo % STREAK_CALLOUT == 0 and judge.combo != _last_streak_callout:
		_last_streak_callout = judge.combo
		_hud.callout("%d NOTE STREAK!" % judge.combo, PRUI.AMBER)
	_highway.set_meter(judge.base_multiplier(), judge.boost_active)


func _on_miss() -> void:
	_hud.judgement("MISS", Color(1, 0.35, 0.35))
	_sfx("miss", MISS_SOUND, MISS_DB)
	if band:
		band.on_miss(_streak_before_miss)
	_last_streak_callout = 0
	_highway.set_meter(judge.base_multiplier(), judge.boost_active)


## (Oct 23, Rauel: "Missing a note/hitting the wrong note should have an
## error sound.") A dead, muted string (tools/make_rhythm_sfx.py).
const MISS_SOUND := "res://assets/sfx/rhythm_miss.wav"
const MISS_DB := -8.0
var _players := {}

## Plays one of Music Mode's own sounds. (Oct 24, Rauel: "I heard no
## thunder sound": the game-sounds bus is muted while the racing footage
## runs behind the highway, so they go on a bus of their own, as loud as
## game sounds are set in Settings, and off only if those are off.)
const SFX_BUS := "MusicModeSfx"

func _sfx(key: String, path: String, db: float) -> void:
	var p: AudioStreamPlayer = _players.get(key)
	if p == null:
		if not ResourceLoader.exists(path):
			return
		p = AudioStreamPlayer.new()
		p.stream = load(path)
		p.max_polyphony = 3
		add_child(p)
		_players[key] = p
	var bi := AudioServer.get_bus_index(SFX_BUS)
	if bi < 0:
		AudioServer.add_bus()
		bi = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, SFX_BUS)
		AudioServer.set_bus_send(bi, "Master")
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx >= 0:
		AudioServer.set_bus_volume_db(bi, AudioServer.get_bus_volume_db(sfx))
	var st := get_node_or_null("/root/Settings")
	var vol: Dictionary = st.get("volume") if st and st.get("volume") is Dictionary else {}
	AudioServer.set_bus_mute(bi, float(vol.get("sfx", 100.0)) <= 0.001)
	p.bus = SFX_BUS
	p.volume_db = db
	p.play()


func _update_hud(t: float) -> void:
	_hud.progress = t / clock.length() if clock.length() > 0.0 else 0.0
	_hud.score = judge.score
	_hud.base_multiplier = judge.base_multiplier()
	_hud.multiplier = judge.multiplier()
	_hud.combo = judge.combo
	_hud.boost_meter = judge.boost_meter
	_hud.boost_active = judge.boost_active
	_hud.can_boost = judge.can_boost()
	if _hud.can_boost and not _boost_was_ready:
		_hud.callout("BOOST READY  ·  %s / %s" % [RhythmInput.BOOST_PAD_NAME, RhythmInput.BOOST_KEY_NAME], RhythmHud.BOOST_COLOR)
	_boost_was_ready = _hud.can_boost
	var left := _highway.fret_screen_pos(0)
	var right := _highway.fret_screen_pos(RhythmChart.LANES - 1)
	if left != Vector2.ZERO:
		_hud.left_x = left.x - 60.0
		_hud.right_x = right.x + 60.0
		_hud.hit_y = left.y


func _set_paused(on: bool) -> void:
	clock.set_paused(on)
	if coverage:
		coverage.set_paused(on)
	lanes.release_all()
	_pause_panel.visible = on
	if on:
		(_pause_panel.find_child("Resume", true, false) as Control).grab_focus()


func _finish() -> void:
	if _results:
		return
	judge.update(INF)
	if band:
		# (A clear: half the notes or better, 2 stars and up; below that the
		# band shrugs. Music Mode has no failing out of a song.)
		band.finish(judge.accuracy() >= 50.0)
	_results = true
	_pause_panel.visible = false
	_build_results()


func _retry() -> void:
	get_tree().reload_current_scene()


func _back() -> void:
	clock_stop()
	get_tree().change_scene_to_file(RhythmSession.return_scene)


func clock_stop() -> void:
	if clock:
		clock.stop()


# --- Backdrop and UI -------------------------------------------------------------

## The song's track with its recorded race, behind the highway.
func _build_footage() -> void:
	# (The racing track, WheelBall match or Battlesville battle for this
	# song: RhythmStage.place_for. The menu has usually loaded its scene
	# already: RhythmSession.preloaded.)
	var place := RhythmStage.place_for(chart.song)
	if place.is_empty():
		return
	var footage := RhythmFootage.load_file(str(place.footage))
	var world := RhythmStage.build_world(place, RhythmSession.preloaded.get(str(place.scene))) if footage else null
	if world == null:
		return
	stage_track = str(place.id) if place.kind == "track" else "%s_%s" % [place.kind, str(place.footage).get_file().get_basename().trim_prefix(str(place.kind) + "_")]
	add_child(world)
	coverage = RhythmStage.make_coverage(place)
	coverage.name = "Coverage"
	add_child(coverage)
	coverage.setup(world, footage, chart)
	if band and not band.performers.is_empty():
		coverage.frame_sides = [0.8]   # (the car beside the highway, not behind the stage)
	_backdrop.visible = false


## The band on its stage, left of the highway (Rauel, Oct 18): the
## player's driver (Roster.selected) in the middle, two others at random.
func _build_band() -> void:
	if RhythmBand.available().is_empty():
		return
	band = RhythmBand.new()
	band.name = "Band"
	var mine := ""
	if RhythmBand.DATA.DATA.has(RhythmSession.lead_id):
		mine = RhythmSession.lead_id   # (picked on the band select screen, Oct 18)
	elif Roster.selected >= 0 and Roster.selected < Roster.DRIVERS.size():
		mine = str(Roster.DRIVERS[Roster.selected].id)
	var picks: Array = []
	if OS.has_environment("RHYTHM_BAND"):
		picks = Array(OS.get_environment("RHYTHM_BAND").split(","))
	band.setup(chart, mine, picks)
	# Under the highway and HUD, over the footage.
	var root: Control = _highway.get_parent()
	root.add_child(band)
	root.move_child(band, 0)


## (Nov 1) The 3D Summers Brew stage test: the cafe and the band in 3D
## behind the highway, instead of the race footage and the 2D band.
func _build_stage_3d() -> void:
	var s := RhythmStage3D.new()
	s.name = "Stage3D"
	add_child(s)
	var mine := RhythmSession.lead_id
	if mine == "" and Roster.selected >= 0 and Roster.selected < Roster.DRIVERS.size():
		mine = str(Roster.DRIVERS[Roster.selected].id)
	var picks: Array = []
	if OS.has_environment("RHYTHM_BAND"):
		picks = Array(OS.get_environment("RHYTHM_BAND").split(","))
	s.setup(chart, mine, picks)
	band = s
	stage_track = "summers_brew"
	_backdrop.visible = false


## A plain backdrop, for songs without footage.
func _build_backdrop() -> void:
	var layer := CanvasLayer.new()
	_backdrop = layer
	layer.layer = -10
	add_child(layer)
	var g := Gradient.new()
	g.set_color(0, Color(0.13, 0.07, 0.16))
	g.set_color(1, Color(0.02, 0.02, 0.035))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.15)
	tex.fill_to = Vector2(1.1, 1.0)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(bg)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)

	_highway = RhythmHighway.new()
	_highway.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_highway)
	_hud = RhythmHud.new()
	root.add_child(_hud)
	var song := RhythmSession.song_id
	_hud.title = RhythmSession.title(song)
	_hud.credit = RhythmSession.credit(song).replace("Music: ", "")

	_ready_label = PRUI.label(root, "GET READY", 72, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_ready_label.position = Vector2(400, 300)
	_ready_label.size = Vector2(800, 200)
	_ready_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var dev := PRUI.label(root, "TEST  ·  timing offset %+d ms  ·  output latency %d ms" % [int(RhythmSave.offset_ms()), int(AudioServer.get_output_latency() * 1000.0)], 16, "medium", Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
	dev.position = Vector2(1130, 34)
	dev.size = Vector2(440, 24)
	PRUI.hint_bar(root, [["II", PRUI.ORANGE, "Pause (Esc / Start)"]]).offset_left = 1260

	_pause_panel = _centered_panel(root, Vector2(520, 380))
	_pause_panel.visible = false
	var col := _column(_pause_panel, "PAUSED")
	var resume := PRUI.menu_button(col, "Resume", 440)
	resume.name = "Resume"
	resume.pressed.connect(func(): _set_paused(false))
	PRUI.menu_button(col, "Restart", 440).pressed.connect(_retry)
	PRUI.menu_button(col, "Quit", 440).pressed.connect(_back)


func _centered_panel(parent: Control, size: Vector2) -> Control:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(holder)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(dim)
	var p := PRUI.panel(holder, Rect2((Vector2(1600, 900) - size) * 0.5, size), PRUI.PANEL_HI, Color(1.0, 0.46, 0.07, 0.4))
	p.name = "Panel"
	return holder


func _column(holder: Control, heading: String) -> VBoxContainer:
	var p := holder.get_node("Panel") as Panel
	PRUI.label(p, heading, 48, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER).size = Vector2(p.size.x, 70)
	var col := VBoxContainer.new()
	col.position = Vector2(40, 90)
	col.size = Vector2(p.size.x - 80, p.size.y - 110)
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	return col


## Results (Oct 17): stars, score (and NEW BEST), accuracy, the hits by
## grade, the best combo; saved as the song's best for this difficulty
## (not for the charting tool's play-tests or a run started mid-song).
func _build_results() -> void:
	var root := _ui.get_child(0) as Control
	_results_panel = _centered_panel(root, Vector2(700, 700))
	var p := _results_panel.get_node("Panel") as Panel
	var w := p.size.x
	var acc := judge.accuracy()
	var gold: bool = judge.total > 0 and int(judge.counts.miss) == 0
	var level := chart.difficulty if chart.difficulty in RhythmDifficulty.LEVELS else "normal"
	var counted := RhythmSession.test_chart == null and RhythmSession.start_time <= 0.0
	var old_best := int(RhythmSave.best(chart.song, level).get("score", 0)) if counted else 0
	var new_best := RhythmSave.record(chart.song, level, judge.score, acc, gold) if counted else false
	var head := PRUI.label(p, "SONG COMPLETE", 26, "heavy", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	head.position = Vector2(0, 18)
	head.size = Vector2(w, 34)
	var title := PRUI.label(p, chart.title.to_upper(), 46, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 50)
	title.size = Vector2(w, 60)
	var sub := PRUI.label(p, RhythmDifficulty.NAMES.get(level, "Normal").to_upper() + ("  ·  PRACTICE" if not counted else ""), 22, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 112)
	sub.size = Vector2(w, 30)
	var stars := RhythmStars.new()
	stars.star_size = 54.0
	stars.gap = 10.0
	stars.count = RhythmDifficulty.stars(acc)
	stars.gold = gold
	stars.position = Vector2((w - stars.custom_minimum_size.x) * 0.5, 156)
	stars.size = stars.custom_minimum_size
	p.add_child(stars)
	var score := PRUI.label(p, _thousands(judge.score), 64, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	score.position = Vector2(0, 222)
	score.size = Vector2(w, 80)
	var note := "NEW BEST!" if new_best and old_best > 0 else ("FIRST CLEAR!" if new_best else ("BEST  " + _thousands(old_best) if counted else ""))
	if gold:
		note = ("EVERY NOTE!  ·  " + note) if note != "" else "EVERY NOTE!"
	var badge := PRUI.label(p, note, 24, "heavy", PRUI.AMBER if (new_best or gold) else PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	badge.position = Vector2(0, 300)
	badge.size = Vector2(w, 32)
	var line := PRUI.label(p, "%.1f%% accuracy  ·  best combo %d / %d" % [acc, judge.max_combo, judge.total], 22, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	line.position = Vector2(0, 336)
	line.size = Vector2(w, 30)
	var rows := [["PERFECT", judge.counts.perfect, RhythmHighway.GRADE_COLORS.perfect], ["GREAT", judge.counts.great, RhythmHighway.GRADE_COLORS.great],
		["GOOD", judge.counts.good, RhythmHighway.GRADE_COLORS.good], ["MISS", judge.counts.miss, Color(1, 0.4, 0.4)]]
	for i in rows.size():
		var x := 40 + i * 155
		var n := PRUI.label(p, str(rows[i][1]), 40, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(x, 384)
		n.size = Vector2(155, 50)
		var g := PRUI.label(p, rows[i][0], 20, "heavy", rows[i][2], HORIZONTAL_ALIGNMENT_CENTER)
		g.position = Vector2(x, 434)
		g.size = Vector2(155, 28)
	var buttons := VBoxContainer.new()
	buttons.position = Vector2((w - 440) * 0.5, 500)
	buttons.size = Vector2(440, 150)
	buttons.add_theme_constant_override("separation", 8)
	p.add_child(buttons)
	var retry := PRUI.menu_button(buttons, "Play again", 440)
	retry.pressed.connect(_retry)
	PRUI.menu_button(buttons, "Back", 440).pressed.connect(_back)
	_add_menu_sounds(_results_panel)
	retry.grab_focus()


func _show_results_buttons_only() -> void:
	_results = true
	var root := _ui.get_child(0) as Control
	var col := VBoxContainer.new()
	col.position = Vector2(210, 560)
	root.add_child(col)
	var b := PRUI.menu_button(col, "Back", 440)
	b.pressed.connect(_back)
	b.grab_focus()


func _add_menu_sounds(node: Node) -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(node)


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
