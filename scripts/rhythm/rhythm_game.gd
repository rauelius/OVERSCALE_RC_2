extends Node3D
## Rhythm mode, smallest playable test (Oct 13, 2026): one song, the player's
## driver standing on a plain stage on their Idle clip, notes scrolling down
## five lanes, timing windows, score, combo and a results screen.
##
## Reads RhythmSession for the song (and an optional start time or unsaved
## chart from the charting tool). Everything is built in code; the only
## shared things it touches are read-only: the song list, the roster and the
## driver models. Notes follow the audio clock (RhythmClock), not frame time.

const LEAD_IN := 2.5
const DRIVER_PATH := "res://assets/models/characters/%s.glb"
const FACE_SCRIPT := "res://scripts/characters/face_controller.gd"

var chart: RhythmChart
var judge: RhythmJudge
var clock: RhythmClock
var lanes := RhythmInput.new()

var _highway: RhythmHighway
var _ui: CanvasLayer
var _score_label: Label
var _mult_label: Label
var _combo_label: Label
var _judge_label: Label
var _ready_label: Label
var _progress: ColorRect
var _progress_w := 380.0
var _pause_panel: Control
var _results_panel: Control
var _results := false

var _driver: Node3D
var _face: Node
var _performer: RhythmPerformer
var _smile_step := -1
var _frown_left := 0.0
var _rim: OmniLight3D
var _strips: Array[StandardMaterial3D] = []
var _judge_tween: Tween


func _ready() -> void:
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	_build_stage()
	_build_ui()
	var stream := RhythmSession.load_song(RhythmSession.song_id)
	chart = RhythmSession.test_chart if RhythmSession.test_chart else RhythmChart.load_song(RhythmSession.song_id)
	if stream == null or chart == null or chart.notes.is_empty():
		_ready_label.text = "No chart for \"%s\" yet.\nMake one in the charting tool." % RhythmSession.title(RhythmSession.song_id)
		_ready_label.add_theme_font_size_override("font_size", 34)
		_show_results_buttons_only()
		return
	var from := maxf(RhythmSession.start_time, 0.0)
	judge = RhythmJudge.new(chart.notes, from - 0.05 if from > 0.0 else -INF)
	_highway.setup(chart, judge)
	clock = RhythmClock.new()
	add_child(clock)
	clock.set_stream(stream)
	clock.offset = RhythmSave.offset_ms() / 1000.0
	clock.song_finished.connect(_finish)
	clock.start(from, LEAD_IN)
	if _driver:
		_performer = RhythmPerformer.new()
		add_child(_performer)
		_performer.setup(_driver, chart.bpm, chart.first_beat)


func _process(delta: float) -> void:
	if clock == null:
		return
	var t := clock.time()
	if not _results and not clock.is_paused():
		var streak := judge.combo
		for _i in judge.update(t):
			_on_miss(streak)
			streak = 0
	_highway.now = t
	_highway.queue_redraw()
	_ready_label.visible = clock.state == RhythmClock.LEAD_IN
	if _ready_label.visible:
		var left := RhythmSession.start_time - t
		_ready_label.text = "GET READY" if left > 1.5 else str(ceili(left))
	var song_len := clock.length()
	if song_len > 0.0:
		_progress.size.x = _progress_w * clampf(t / song_len, 0.0, 1.0)
	# Stage lights pulse on the beat.
	if chart.bpm > 0.0:
		var period := 60.0 / chart.bpm
		var ph := fposmod(t - chart.first_beat, period) / period
		var pulse := pow(1.0 - ph, 3.0)
		_rim.light_energy = 1.2 + 2.2 * pulse
		for i in _strips.size():
			_strips[i].emission_energy_multiplier = 0.6 + 2.0 * pulse * (1.0 if posmod(int((t - chart.first_beat) / period), _strips.size()) == i else 0.25)
	if _performer and not clock.is_paused():
		_performer.update(t, judge.combo, delta)
	if _frown_left > 0.0:
		_frown_left -= delta
		if _frown_left <= 0.0:
			_set_face("Frown", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if clock == null or _results:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not clock.is_paused())
		get_viewport().set_input_as_handled()
		return
	if clock.is_paused():
		return
	var lane := lanes.pressed_lane(event)
	if lane < 0:
		return
	get_viewport().set_input_as_handled()
	_highway.press(lane)
	var r := judge.press(lane, clock.time())
	if r.is_empty():
		return
	_highway.hit(lane, r.grade)
	_show_judgement(str(r.grade).to_upper(), RhythmHighway.GRADE_COLORS[r.grade], r.dt)
	_update_score()


func _on_miss(streak := 0) -> void:
	if _performer:
		_performer.miss(streak)
	_show_judgement("MISS", Color(1, 0.35, 0.35), 0.0)
	_update_score()
	_set_face("Smile", 0.0)
	_smile_step = 0
	_set_face("Frown", 0.7)
	_frown_left = 0.45


func _update_score() -> void:
	_score_label.text = _thousands(judge.score)
	_mult_label.text = "x%d" % judge.multiplier()
	_combo_label.text = "%d COMBO" % judge.combo if judge.combo >= 5 else ""
	# The driver smiles more as the streak grows (only touch the face on a change).
	var step := mini(judge.combo / 10, 4)
	if step != _smile_step:
		_smile_step = step
		_set_face("Smile", 0.2 * step)


func _show_judgement(text: String, color: Color, dt: float) -> void:
	_judge_label.text = text if absf(dt) < 0.0005 or text == "PERFECT" else "%s  %s" % [text, "EARLY" if dt < 0.0 else "LATE"]
	_judge_label.add_theme_color_override("font_color", color)
	_judge_label.modulate.a = 1.0
	_judge_label.scale = Vector2(1.25, 1.25)
	if _judge_tween:
		_judge_tween.kill()
	_judge_tween = create_tween().set_parallel()
	_judge_tween.tween_property(_judge_label, "scale", Vector2.ONE, 0.12)
	_judge_tween.tween_property(_judge_label, "modulate:a", 0.0, 0.35).set_delay(0.35)


func _set_face(control: String, amount: float) -> void:
	if _face:
		_face.call("set_control", control, amount)


func _set_paused(on: bool) -> void:
	clock.set_paused(on)
	if _performer:
		_performer.set_paused(on)
	lanes.release_all()
	_pause_panel.visible = on
	if on:
		(_pause_panel.find_child("Resume", true, false) as Control).grab_focus()


func _finish() -> void:
	if _results:
		return
	judge.update(INF)
	_results = true
	_pause_panel.visible = false
	if _performer:
		_performer.results(judge.rank(), clock.time())
	_build_results()


func _retry() -> void:
	get_tree().reload_current_scene()


func _back() -> void:
	clock_stop()
	get_tree().change_scene_to_file(RhythmSession.return_scene)


func clock_stop() -> void:
	if clock:
		clock.stop()


# --- Stage ------------------------------------------------------------------

func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.035, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.7)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	we.environment = env
	add_child(we)

	_box(Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.06, 0.05, 0.08))           # floor
	_box(Vector3(7.5, 0.3, 4.0), Vector3(0.9, 0.15, -0.6), Color(0.2, 0.13, 0.09), 0.55) # stage
	var trim := _box(Vector3(7.5, 0.06, 0.06), Vector3(0.9, 0.3, 1.4), Color(1.0, 0.46, 0.07))
	_glow(trim, Color(1.0, 0.46, 0.07), 0.5)
	_box(Vector3(14, 7, 0.2), Vector3(0.9, 3.4, -2.8), Color(0.09, 0.07, 0.12))          # back wall
	# A row of round stage lights on the back wall, one per lane colour; they
	# pulse on the beat. (Round, so they don't read as notes.)
	for i in RhythmChart.LANES:
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.17
		cyl.bottom_radius = 0.17
		cyl.height = 0.08
		var mat := StandardMaterial3D.new()
		mat.albedo_color = RhythmSession.LANE_COLORS[i]
		cyl.material = mat
		disc.mesh = cyl
		disc.rotation_degrees.x = 90.0
		disc.position = Vector3(-0.65 + i * 0.5, 2.42, -2.66)
		add_child(disc)
		mat.emission_enabled = true
		mat.emission = RhythmSession.LANE_COLORS[i]
		mat.emission_energy_multiplier = 0.6
		_strips.append(mat)

	var key := SpotLight3D.new()
	key.position = Vector3(0.2, 4.5, 4.0)
	key.light_energy = 6.0
	key.spot_range = 12.0
	key.spot_angle = 26.0
	key.shadow_enabled = true
	add_child(key)
	key.look_at(Vector3(1.0, 1.0, 0.0))
	_rim = OmniLight3D.new()
	_rim.position = Vector3(1.6, 2.6, -1.6)
	_rim.light_color = Color(1.0, 0.55, 0.25)
	_rim.omni_range = 6.0
	add_child(_rim)

	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.position = Vector3(-0.4, 1.75, 5.0)
	add_child(cam)
	cam.look_at(Vector3(-0.4, 1.2, 0.0))
	cam.current = true

	_spawn_driver()


func _spawn_driver() -> void:
	var d := Roster.current()
	var path := DRIVER_PATH % d.id
	if not ResourceLoader.exists(path):
		path = DRIVER_PATH % "samantha"
	var scene := load(path) as PackedScene
	if scene == null:
		return
	_driver = scene.instantiate()
	_driver.position = Vector3(1.0, 0.3, 0.0)
	_driver.rotation_degrees.y = -14.0   # models face +Z (the camera); turn a little toward the lanes
	add_child(_driver)
	var players := _driver.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var ap := players[0] as AnimationPlayer
		if ap.has_animation("Idle"):
			ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			ap.play("Idle")
	if ResourceLoader.exists(FACE_SCRIPT):
		_face = (load(FACE_SCRIPT) as GDScript).new()
		_face.name = "Face"
		_driver.add_child(_face)


func _box(size: Vector3, pos: Vector3, color: Color, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	m.material = mat
	mi.mesh = m
	mi.position = pos
	add_child(mi)
	return mi


func _glow(mi: MeshInstance3D, color: Color, energy: float) -> StandardMaterial3D:
	var mat := (mi.mesh as BoxMesh).material as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat


# --- UI ---------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)

	_highway = RhythmHighway.new()
	_highway.position = Vector2(150, 0)
	_highway.size = Vector2(560, 900)
	root.add_child(_highway)
	var hy := 900.0 - RhythmHighway.HIT_FROM_BOTTOM

	_combo_label = PRUI.label(root, "", 40, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_combo_label.position = Vector2(150, hy - 290)
	_combo_label.size = Vector2(560, 50)
	_judge_label = PRUI.label(root, "", 44, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_judge_label.position = Vector2(150, hy - 220)
	_judge_label.size = Vector2(560, 56)
	_judge_label.pivot_offset = Vector2(280, 28)
	_ready_label = PRUI.label(root, "GET READY", 72, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_ready_label.position = Vector2(150, 300)
	_ready_label.size = Vector2(560, 200)
	_ready_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var p := PRUI.panel(root, Rect2(1130, 28, 440, 176))
	var song := RhythmSession.song_id
	PRUI.label(p, RhythmSession.title(song).to_upper(), 30, "heavy", Color.WHITE).position = Vector2(20, 10)
	PRUI.label(p, RhythmSession.credit(song).replace("Music: ", ""), 18, "medium", PRUI.DIM).position = Vector2(20, 48)
	_score_label = PRUI.label(p, "0", 58, "display", Color.WHITE)
	_score_label.position = Vector2(20, 70)
	_mult_label = PRUI.label(p, "x1", 40, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_RIGHT)
	_mult_label.position = Vector2(300, 82)
	_mult_label.size = Vector2(120, 50)
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.1)
	track.position = Vector2(20, 152)
	track.size = Vector2(_progress_w, 6)
	p.add_child(track)
	_progress = ColorRect.new()
	_progress.color = PRUI.ORANGE
	_progress.position = track.position
	_progress.size = Vector2(0, 6)
	p.add_child(_progress)
	var dev := PRUI.label(root, "DEV TEST  ·  timing offset %+d ms  ·  output latency %d ms" % [int(RhythmSave.offset_ms()), int(AudioServer.get_output_latency() * 1000.0)], 16, "medium", Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
	dev.position = Vector2(1130, 212)
	dev.size = Vector2(440, 24)
	PRUI.hint_bar(root, [["II", PRUI.ORANGE, "Pause (Esc / Start)"]]).offset_left = 760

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


func _build_results() -> void:
	var root := _ui.get_child(0) as Control
	_results_panel = _centered_panel(root, Vector2(620, 640))
	var p := _results_panel.get_node("Panel") as Panel
	PRUI.label(p, "RESULTS", 48, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER).size = Vector2(620, 70)
	var sub := PRUI.label(p, chart.title.to_upper(), 24, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 62)
	sub.size = Vector2(620, 30)
	var rank := PRUI.label(p, judge.rank(), 120, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	rank.position = Vector2(40, 96)
	rank.size = Vector2(180, 150)
	PRUI.label(p, _thousands(judge.score), 60, "display", Color.WHITE).position = Vector2(250, 104)
	PRUI.label(p, "%.1f%%  ·  best combo %d / %d" % [judge.accuracy(), judge.max_combo, judge.total], 24, "heavy", PRUI.DIM).position = Vector2(254, 180)
	var rows := [["PERFECT", judge.counts.perfect, RhythmHighway.GRADE_COLORS.perfect], ["GREAT", judge.counts.great, RhythmHighway.GRADE_COLORS.great],
		["GOOD", judge.counts.good, RhythmHighway.GRADE_COLORS.good], ["MISS", judge.counts.miss, Color(1, 0.4, 0.4)]]
	for i in rows.size():
		var y := 262 + i * 44
		PRUI.label(p, rows[i][0], 30, "heavy", rows[i][2]).position = Vector2(150, y)
		var n := PRUI.label(p, str(rows[i][1]), 30, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		n.position = Vector2(330, y)
		n.size = Vector2(140, 40)
	var buttons := VBoxContainer.new()
	buttons.position = Vector2(90, 448)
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
