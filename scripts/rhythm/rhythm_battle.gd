extends Node3D
## Music Battles (Nov 6, 2026, Rauel): 2-4 players play the same song side
## by side on Winona's stage, one highway each (split screen), and the
## highest score at the end wins. Seats are people (a controller or the
## keyboard) or computer players (CPU).
##
## Boost is an attack here. Setting it off doubles your multiplier as usual,
## and a spotlight starts cycling over the other players (anyone already
## under attack is skipped); press boost again to hit whoever it's on. The
## meter's level when you set it off (a quarter each, 1-4) is the attack:
## RhythmHighway.attack (a sprite, a celebration picture, hills, black and
## white with a crowd). If the boost runs out first, the chance is gone.
##
## The seats come from RhythmSession.battle_seats ([{driver, cpu, device}]),
## set by the Music Battles song list; every seat plays the same difficulty
## (RhythmSession.difficulty).

const LEAD_IN := 2.5
## How long the spotlight rests on each player while picking a target.
const SPOT_STEP := 0.55
## A computer player's chance of hitting each note, by difficulty, and how
## far off its timing can be (seconds).
const CPU_HIT := {"easy": 0.8, "normal": 0.86, "hard": 0.91, "expert": 0.94}
const CPU_SPREAD := 0.07
## Under attack, a computer player hits this share of what it normally would.
const CPU_ATTACKED := [1.0, 0.9, 0.85, 0.78, 0.68]
const MISS_SOUND := "res://assets/sfx/rhythm_miss.wav"
const THUNDER := "res://assets/sfx/rhythm_thunder.wav"
const SFX_BUS := "MusicModeSfx"


class Seat:
	extends RefCounted
	var i := 0
	var driver := ""
	var cpu := false
	var device := Players.KEYBOARD
	var color := Color.WHITE
	var tag := ""
	var chart: RhythmChart
	var judge: RhythmJudge
	var highway: RhythmHighway
	var hud: SeatHud
	var lanes := RhythmInput.new()
	## Picking a target: the attack level, the seat under the spotlight, how
	## long it has rested there.
	var aiming := false
	var aim_level := 0
	var spot := -1
	var spot_t := 0.0
	var aim_age := 0.0
	## Computer players: the next note to play, the level they wait for
	## before boosting, when they'll confirm a target.
	var cpu_next := 0
	var cpu_err := PackedFloat32Array()
	var cpu_boost_level := 2
	var cpu_confirm := 1.0

	func display() -> String:
		var d := Roster.driver(driver)
		return str(d.get("first", "")) if str(d.get("first", "")) != "" else str(d.get("last", driver))


var seats: Array[Seat] = []
var clock: RhythmClock
var band
var _ui: CanvasLayer
var _root: Control
var _spots: Control
var _ready_label: Label
var _pause_panel: Control
var _results := false
var _counted := false
var _sfx_players := {}


func _ready() -> void:
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	_ui = CanvasLayer.new()
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_root)
	var stream := RhythmSession.load_song(RhythmSession.song_id)
	var base := RhythmChart.load_song(RhythmSession.song_id)
	var spec: Array = RhythmSession.battle_seats
	if spec.size() < 2:
		spec = [{"driver": _lead(), "cpu": false, "device": -2}, {"driver": "chase" if _lead() != "chase" else "amelia", "cpu": true}]
	if stream == null or base == null or base.notes.is_empty():
		_ready_label = PRUI.label(_root, "No chart for this song yet.", 40, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
		_ready_label.size = Vector2(1600, 900)
		return
	var n := clampi(spec.size(), 2, 4)
	var w := 1600.0 / n
	for k in n:
		var s := Seat.new()
		s.i = k
		s.driver = str(spec[k].get("driver", "chase"))
		s.cpu = bool(spec[k].get("cpu", false))
		s.device = int(spec[k].get("device", -2))
		s.color = Players.COLORS[k % Players.COLORS.size()]
		s.chart = RhythmDifficulty.make(base, str(spec[k].get("difficulty", RhythmSession.difficulty)))
		s.judge = RhythmJudge.new(s.chart.notes, -INF, s.chart.boost, s.chart.bpm)
		s.highway = RhythmHighway.new()
		s.highway.position = Vector2(k * w, 0)
		s.highway.size = Vector2(w, 900)
		s.highway.show_key_hints = not s.cpu and n <= 2
		_root.add_child(s.highway)
		s.highway.setup(s.chart, s.judge, RhythmSurface.for_song(s.chart.song))
		# (How much of the full-screen view each column keeps, and how far the
		# view lifts so the frets sit low: by the column's shape.)
		s.highway.column_lift = [0.0, 0.0, 0.7, 1.4, 1.9][n]
		s.highway.fit_column([0.0, 0.0, 0.62, 0.55, 0.5][n])
		s.hud = SeatHud.new()
		s.hud.seat = s
		s.hud.battle = self
		s.hud.position = s.highway.position
		s.hud.size = s.highway.size
		_root.add_child(s.hud)
		seats.append(s)
	var humans := seats.filter(func(x: Seat): return not x.cpu).size()
	for s in seats:
		s.tag = ("CPU" if s.cpu else ("P%d" % (s.i + 1) if humans > 1 else "YOU"))
		if s.cpu:
			_cpu_prepare(s)
	# The column lines and the spotlights, over everything.
	_spots = Control.new()
	_spots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spots.draw.connect(_draw_spots)
	_root.add_child(_spots)
	_ready_label = PRUI.label(_root, "GET READY", 72, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_ready_label.position = Vector2(400, 330)
	_ready_label.size = Vector2(800, 120)
	PRUI.hint_bar(_root, [["II", PRUI.ORANGE, "Pause (Esc / Start)"]]).offset_left = 1260
	_build_pause()
	if RhythmStage3D.is_available():
		var st := RhythmStage3D.new()
		add_child(st)
		st.setup(base, seats[0].driver, seats.map(func(x: Seat): return x.driver))
		band = st
	clock = RhythmClock.new()
	add_child(clock)
	clock.set_stream(stream)
	clock.offset = RhythmSave.offset_ms() / 1000.0
	clock.song_finished.connect(_finish)
	_start.call_deferred()


func _start() -> void:
	for k in 3:
		await get_tree().process_frame
	if is_inside_tree():
		clock.start(0.0, LEAD_IN)


func _lead() -> String:
	if RhythmSession.lead_id != "":
		return RhythmSession.lead_id
	return str(Roster.current().get("id", "chase"))


# --- Each frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	if clock == null:
		return
	var t := clock.time()
	var paused := clock.is_paused()
	_ready_label.visible = clock.state == RhythmClock.LEAD_IN or clock.state == RhythmClock.IDLE
	if _ready_label.visible:
		var left := -t
		_ready_label.text = "GET READY" if left > 1.5 else str(maxi(ceili(left), 1))
	for s in seats:
		s.highway.now = t
		if not _results and not paused:
			if s.cpu:
				_cpu_play(s, t, delta)
			else:
				for lane in RhythmChart.LANES:
					s.highway.held[lane] = 1 if s.lanes.is_held(lane) else 0
			for _m in s.judge.update(t):
				s.hud.judgement("MISS", Color(1, 0.35, 0.35))
				if not s.cpu:
					_sfx("miss", MISS_SOUND, -8.0)
				s.highway.set_meter(s.judge.base_multiplier(), s.judge.boost_active)
			if s.judge.update_boost(t):
				s.highway.set_meter(s.judge.base_multiplier(), false)
			_update_aim(s, delta, t)
		s.hud.queue_redraw()
	if band:
		if not _counted and clock.state == RhythmClock.LEAD_IN:
			_counted = true
			band.count_in()
		band.update(t, 0.0 if paused else delta, seats[0].judge.boost_active)
	_spots.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if clock == null or _results:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not clock.is_paused())
		get_viewport().set_input_as_handled()
		return
	if clock.is_paused():
		return
	var dev := Players.device_of(event)
	for s in seats:
		if s.cpu or (s.device != -2 and s.device != dev):
			continue
		if s.lanes.boost_pressed(event):
			get_viewport().set_input_as_handled()
			_boost(s)
			return
		var lane := s.lanes.pressed_lane(event)
		if lane >= 0:
			get_viewport().set_input_as_handled()
			_press(s, lane, clock.time())
			return


func _press(s: Seat, lane: int, t: float) -> void:
	s.highway.press(lane)
	var r := s.judge.press(lane, t)
	if r.is_empty():
		if not s.cpu:
			_sfx("miss", MISS_SOUND, -8.0)
		return
	if band and s.i == 0:
		band.on_hit(s.judge.combo)
	s.highway.hit(lane, r.grade, s.judge.note_phrase[r.index] >= 0)
	s.hud.judgement(str(r.grade).to_upper(), RhythmHighway.GRADE_COLORS[r.grade])
	if r.get("boost_gained", false):
		s.hud.callout("BOOST LEVEL %d" % s.judge.boost_level(), RhythmHud.BOOST_COLOR)
	s.highway.set_meter(s.judge.base_multiplier(), s.judge.boost_active)


# --- Boost, the spotlight and the attacks --------------------------------------

## Boost pressed: set it off (and start picking a target), or, while
## picking, attack whoever the spotlight is on.
func _boost(s: Seat) -> void:
	if s.aiming and RhythmSession.battle_mode:
		_attack(s)
		return
	var level := s.judge.boost_level()
	if not s.judge.activate_boost(clock.time()):
		return
	s.hud.callout("BOOST!", RhythmHud.BOOST_COLOR)
	s.highway.shake(0.7)
	s.highway.strike(3)
	if not s.cpu:
		_sfx("thunder", THUNDER, -4.0)
	if band and s.i == 0:
		band.on_boost()
	s.highway.set_meter(s.judge.base_multiplier(), true)
	# (Nov 6) Track Select and playlists with friends: boost only boosts;
	# attacks are Music Battles' alone.
	if not RhythmSession.battle_mode:
		return
	s.aim_level = level
	s.aiming = true
	s.aim_age = 0.0
	s.spot = -1
	s.spot_t = 0.0
	_next_spot(s)
	if s.spot < 0:
		s.aiming = false   # (everyone else is under attack already)
	elif s.cpu:
		s.cpu_confirm = randf_range(0.7, 2.2)


func _targets(s: Seat) -> Array[Seat]:
	var out: Array[Seat] = []
	for o in seats:
		if o != s and not o.highway.is_attacked() and not _aimed_at_by_other(o, s):
			out.append(o)
	return out


## Someone else's spotlight already sits on `o` (two can't pick the same).
func _aimed_at_by_other(o: Seat, me: Seat) -> bool:
	for x in seats:
		if x != me and x.aiming and x.spot == o.i:
			return true
	return false


func _next_spot(s: Seat) -> void:
	var ts := _targets(s)
	if ts.is_empty():
		s.spot = -1
		return
	var idx := 0
	for k in ts.size():
		if ts[k].i > s.spot:
			idx = k
			break
		idx = 0
	s.spot = ts[idx].i
	s.spot_t = 0.0


func _update_aim(s: Seat, delta: float, _t: float) -> void:
	if not s.aiming:
		if s.cpu and s.judge.can_boost() and s.judge.boost_level() >= s.cpu_boost_level:
			_boost(s)
			s.cpu_boost_level = [1, 2, 2, 3, 3, 4][randi() % 6]
		return
	if not s.judge.boost_active:
		s.aiming = false   # (the boost ran out before picking: the chance is gone)
		return
	s.aim_age += delta
	s.spot_t += delta
	var still := s.spot >= 0 and not seats[s.spot].highway.is_attacked() and not _aimed_at_by_other(seats[s.spot], s)
	if s.spot_t >= SPOT_STEP or not still:
		_next_spot(s)
		if s.spot < 0:
			s.aiming = false
			return
	if s.cpu and s.aim_age >= s.cpu_confirm and s.spot == _cpu_choice(s):
		_attack(s)
	elif s.cpu and s.aim_age >= s.cpu_confirm + 2.0:
		_attack(s)


func _attack(s: Seat) -> void:
	if s.spot < 0 or s.spot >= seats.size():
		s.aiming = false
		return
	var o := seats[s.spot]
	if o.highway.is_attacked():
		return
	s.aiming = false
	o.highway.attack(s.aim_level, s.driver)
	o.hud.callout("%s ATTACKS!  LEVEL %d" % [s.display().to_upper(), s.aim_level], s.color)
	s.hud.callout("ATTACK!  LEVEL %d" % s.aim_level, s.color)
	o.highway.shake(0.5)
	_sfx("thunder", THUNDER, -8.0)


## A computer player's favourite target: whoever's ahead.
func _cpu_choice(s: Seat) -> int:
	var best := -1
	var top := -1
	for o in _targets(s):
		if o.judge.score > top:
			top = o.judge.score
			best = o.i
	return best


# --- Computer players --------------------------------------------------------------

func _cpu_prepare(s: Seat) -> void:
	s.cpu_err.resize(s.chart.notes.size())
	for k in s.chart.notes.size():
		s.cpu_err[k] = randfn(0.0, CPU_SPREAD * 0.5)
	s.cpu_boost_level = [1, 2, 2, 3, 3, 4][randi() % 6]


func _cpu_play(s: Seat, t: float, _delta: float) -> void:
	var notes := s.chart.notes
	var hit := float(CPU_HIT.get(s.chart.difficulty, CPU_HIT.normal)) * float(CPU_ATTACKED[s.highway.attack_level])
	for lane in RhythmChart.LANES:
		s.highway.held[lane] = 0
	while s.cpu_next < notes.size():
		var k := s.cpu_next
		var at := float(notes[k].t) + clampf(s.cpu_err[k], -0.12, 0.12)
		if at > t:
			break
		s.cpu_next += 1
		if s.judge.states[k] != RhythmJudge.PENDING or randf() > hit:
			continue
		_press(s, int(notes[k].lane), at)
		s.highway.held[int(notes[k].lane)] = 1


# --- Pause, results ----------------------------------------------------------------

func _set_paused(on: bool) -> void:
	clock.set_paused(on)
	for s in seats:
		s.lanes.release_all()
	_pause_panel.visible = on
	if on:
		(_pause_panel.find_child("Resume", true, false) as Control).grab_focus()


func _build_pause() -> void:
	_pause_panel = _panel(Vector2(520, 380))
	_pause_panel.visible = false
	var col := _column(_pause_panel, "PAUSED")
	var resume := PRUI.menu_button(col, "Resume", 440)
	resume.name = "Resume"
	resume.pressed.connect(func(): _set_paused(false))
	PRUI.menu_button(col, "Restart", 440).pressed.connect(_retry)
	PRUI.menu_button(col, "Quit", 440).pressed.connect(_back)
	_menu_sounds(_pause_panel)


func _finish() -> void:
	if _results:
		return
	_results = true
	_pause_panel.visible = false
	for s in seats:
		s.judge.update(INF)
		s.aiming = false
		s.highway.clear_attack()
	var order := seats.duplicate()
	order.sort_custom(func(a: Seat, b: Seat): return a.judge.score > b.judge.score)
	var first: Seat = order[0]
	var humans := seats.filter(func(x: Seat): return not x.cpu)
	var head := ""
	if humans.size() == 1:
		head = "YOU WIN!" if first == humans[0] else "YOU LOSE"
	else:
		head = ("%s WINS!" % first.tag) if not first.cpu else ("%s WINS!" % first.display().to_upper())
	if band:
		band.finish(not first.cpu)
	var holder := _panel(Vector2(820, 140 + 78 * order.size() + 190))
	var p := holder.get_node("Panel") as Panel
	var w := p.size.x
	var top := PRUI.label(p, ("MUSIC BATTLE  ·  " if RhythmSession.battle_mode else "") + RhythmSession.title(RhythmSession.song_id).to_upper(), 22, "heavy", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	top.position = Vector2(0, 18)
	top.size = Vector2(w, 30)
	var title := PRUI.label(p, head, 56, "display", Color.WHITE if not first.cpu else Color(1, 0.55, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 50)
	title.size = Vector2(w, 70)
	for k in order.size():
		var s: Seat = order[k]
		var y := 140 + k * 78
		var row := ColorRect.new()
		row.color = Color(s.color, 0.16)
		row.position = Vector2(30, y)
		row.size = Vector2(w - 60, 66)
		p.add_child(row)
		var place := PRUI.label(p, ["1ST", "2ND", "3RD", "4TH"][k], 30, "display", s.color)
		place.position = Vector2(46, y + 12)
		var nm := PRUI.label(p, "%s  ·  %s" % [s.tag, s.display().to_upper()], 26, "heavy", Color.WHITE)
		nm.position = Vector2(150, y + 16)
		var sc := PRUI.label(p, _thousands(s.judge.score), 32, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		sc.position = Vector2(w - 330, y + 10)
		sc.size = Vector2(170, 44)
		var acc := PRUI.label(p, "%.0f%%" % s.judge.accuracy(), 22, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		acc.position = Vector2(w - 150, y + 18)
		acc.size = Vector2(100, 30)
	var buttons := VBoxContainer.new()
	buttons.position = Vector2((w - 440) * 0.5, 140 + 78 * order.size() + 30)
	buttons.size = Vector2(440, 140)
	buttons.add_theme_constant_override("separation", 8)
	p.add_child(buttons)
	var again := PRUI.menu_button(buttons, "Play again", 440)
	again.pressed.connect(_retry)
	# (Nov 6) A playlist with friends: on to its next song, or round again.
	var pl := RhythmSession.playlist
	if RhythmSession.playlist_mode and not pl.is_empty():
		var at := RhythmSession.playlist_at
		var nxt := at + 1 if at + 1 < pl.size() else 0
		again.text = ("Next song  (%d / %d)" % [at + 2, pl.size()]) if nxt > 0 else "Play the playlist again"
		again.pressed.disconnect(_retry)
		again.pressed.connect(func():
			RhythmSession.playlist_at = nxt
			RhythmSession.song_id = str(pl[nxt])
			_retry())
	PRUI.menu_button(buttons, "Back", 440).pressed.connect(_back)
	_menu_sounds(holder)
	again.grab_focus()


func _retry() -> void:
	if clock:
		clock.stop()
	get_tree().reload_current_scene()


func _back() -> void:
	if clock:
		clock.stop()
	get_tree().change_scene_to_file(RhythmSession.return_scene)


func _panel(sz: Vector2) -> Control:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(holder)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(dim)
	var p := PRUI.panel(holder, Rect2((Vector2(1600, 900) - sz) * 0.5, sz), PRUI.PANEL_HI, Color(1.0, 0.46, 0.07, 0.4))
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


func _menu_sounds(node: Node) -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(node)


## Music Mode's own sounds, on their own bus (as RhythmGame._sfx).
func _sfx(key: String, path: String, db: float) -> void:
	var p: AudioStreamPlayer = _sfx_players.get(key)
	if p == null:
		if not ResourceLoader.exists(path):
			return
		p = AudioStreamPlayer.new()
		p.stream = load(path)
		p.max_polyphony = 3
		add_child(p)
		_sfx_players[key] = p
	var bi := AudioServer.get_bus_index(SFX_BUS)
	if bi < 0:
		AudioServer.add_bus()
		bi = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, SFX_BUS)
		AudioServer.set_bus_send(bi, "Master")
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx >= 0:
		AudioServer.set_bus_volume_db(bi, AudioServer.get_bus_volume_db(sfx))
	p.bus = SFX_BUS
	p.volume_db = db
	p.play()


## The column lines, and each picking player's spotlight on its target: a
## beam of their colour from the top, and their tag.
func _draw_spots() -> void:
	var n := seats.size()
	if n == 0:
		return
	var w := 1600.0 / n
	for k in range(1, n):
		_spots.draw_rect(Rect2(k * w - 3, 0, 6, 900), Color(0.02, 0.02, 0.04, 0.95))
	var font := PRUI.font("display")
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	for s in seats:
		if not s.aiming or s.spot < 0:
			continue
		var x0 := s.spot * w
		var cx := x0 + w * 0.5
		var beam := PackedVector2Array([Vector2(cx - w * 0.08, 0), Vector2(cx + w * 0.08, 0), Vector2(x0 + w * 0.97, 900), Vector2(x0 + w * 0.03, 900)])
		_spots.draw_colored_polygon(beam, Color(s.color, 0.13 + 0.08 * pulse))
		_spots.draw_rect(Rect2(x0 + 6, 6, w - 12, 888), Color(s.color, 0.55 + 0.4 * pulse), false, 5.0)
		var txt := "%s  ▼" % s.tag
		_spots.draw_string(font, Vector2(x0, 150), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 34, s.color)
		if not s.cpu:
			# The picking player's own column says what to do.
			_spots.draw_string(font, Vector2(s.i * w, 190), "BOOST AGAIN: ATTACK!", HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(RhythmHud.BOOST_COLOR, 0.6 + 0.4 * pulse))


static func _thousands(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## One player's numbers over their column: name, score, place, multiplier,
## boost gauge (with its level), the last judgement, callouts, and an attack
## under way.
class SeatHud:
	extends Control
	var seat
	var battle
	var _judge_text := ""
	var _judge_color := Color.WHITE
	var _judge_t := 0.0
	var _call_text := ""
	var _call_color := Color.WHITE
	var _call_t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func judgement(t: String, c: Color) -> void:
		_judge_text = t
		_judge_color = c
		_judge_t = 0.6

	func callout(t: String, c: Color) -> void:
		_call_text = t
		_call_color = c
		_call_t = 1.8

	func _process(delta: float) -> void:
		_judge_t = maxf(_judge_t - delta, 0.0)
		_call_t = maxf(_call_t - delta, 0.0)

	func _draw() -> void:
		if seat == null:
			return
		var s = seat
		var j: RhythmJudge = s.judge
		var w := size.x
		var heavy := PRUI.font("heavy")
		var disp := PRUI.font("display")
		# Name bar and score.
		draw_rect(Rect2(8, 8, w - 16, 64), Color(0.03, 0.03, 0.05, 0.82))
		draw_rect(Rect2(8, 8, 8, 64), s.color)
		draw_string(heavy, Vector2(24, 34), "%s  ·  %s" % [s.tag, s.display().to_upper()], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 18, s.color)
		draw_string(disp, Vector2(24, 64), battle._thousands(j.score), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 30, Color.WHITE)
		var place := 1
		for o in battle.seats:
			if o != s and o.judge.score > j.score:
				place += 1
		draw_string(disp, Vector2(w - 90, 62), ["1ST", "2ND", "3RD", "4TH"][place - 1], HORIZONTAL_ALIGNMENT_RIGHT, 70, 28, PRUI.AMBER if place == 1 else PRUI.DIM)
		# Multiplier, bottom left.
		var m := j.multiplier()
		draw_string(disp, Vector2(18, 840), "x%d" % m, HORIZONTAL_ALIGNMENT_LEFT, 120, 40, RhythmHud.BOOST_COLOR if j.boost_active else Color.WHITE)
		# Boost gauge, bottom right: four quarters, the level beside it.
		var gh := 230.0
		var gr := Rect2(w - 34, 846 - gh, 16, gh)
		draw_rect(gr.grow(3), Color(0.03, 0.03, 0.05, 0.85))
		var fill := gh * clampf(j.boost_meter, 0.0, 1.0)
		var ready := j.can_boost()
		draw_rect(Rect2(gr.position.x, gr.end.y - fill, gr.size.x, fill), RhythmHud.BOOST_COLOR if (ready or j.boost_active) else RhythmHud.BOOST_COLOR.darkened(0.35))
		for q in [0.25, 0.5, 0.75]:
			var y: float = gr.end.y - gh * q
			draw_line(Vector2(gr.position.x, y), Vector2(gr.end.x, y), Color(0, 0, 0, 0.8), 2.0)
		if j.boost_level() > 0 and not j.boost_active:
			draw_string(disp, Vector2(w - 110, 846), "LV%d" % j.boost_level(), HORIZONTAL_ALIGNMENT_RIGHT, 66, 24, RhythmHud.BOOST_COLOR)
		# The last judgement, above the frets.
		if _judge_t > 0.0:
			draw_string(heavy, Vector2(0, 700), _judge_text, HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(_judge_color, minf(_judge_t * 3.0, 1.0)))
		# A callout (boost, attacks).
		if _call_t > 0.0:
			draw_string(disp, Vector2(0, 250), _call_text, HORIZONTAL_ALIGNMENT_CENTER, w, 30 if w > 500 else 24, Color(_call_color, minf(_call_t * 2.0, 1.0)))
		# Under attack: who, and for how long.
		var hw: RhythmHighway = s.highway
		if hw.is_attacked():
			var by := Roster.driver(hw.attack_by)
			var who := str(by.get("first", "")) if str(by.get("first", "")) != "" else str(by.get("last", hw.attack_by))
			draw_rect(Rect2(8, 80, w - 16, 34), Color(0.5, 0.05, 0.05, 0.8))
			draw_string(heavy, Vector2(8, 104), "%s'S ATTACK  ·  %d" % [who.to_upper(), ceili(hw.attack_left)], HORIZONTAL_ALIGNMENT_CENTER, w - 16, 18, Color.WHITE)
