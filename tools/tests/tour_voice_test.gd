extends SceneTree
## Connecticut Tour voices (TourVoice). Rauel's first recordings came out on
## Oct 15; his new ones went in on Oct 22 (all but Eliza's four sounds,
## PENDING). With no recordings at all, only the text-only fallback is tested.
## What it checks:
##   the files: every line of the recorded script (tour_voice_lines.tsv, next
##     to this test) and every sound (laughs, grunts...) is an imported
##     res://assets/sfx/voice/<who>/<id>.ogg with a length
##   the hooks: every id and its recorded text are in the tour's scripts
##     (but the three countermeasure lines the level hasn't got yet), and
##     every voice id the scripts name has a file
##   the queue: a speech's parts play in order, GAP apart; a bark doesn't
##     cut or queue behind a speech; a speech waits for a bark to finish;
##     a stronger bark cuts a weaker one
##   bark cooldowns: not again inside the cooldown, never the same line
##     twice running
##   transmit with a voice: the panel stays up for the recording (and half
##     a second), not just the seconds given; a missing file is just text
##   stop(): the intro skipped (ui_accept in the countdown) and the pause
##     menu both silence it
## Prints PASS / FAIL lines and TOUR VOICE TEST: ok.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/tour_voice_test.gd

const FX := ["shen_fx_laugh_small_01", "shen_fx_laugh_big_01", "shen_fx_hm_01", "shen_fx_sigh_01", "shen_fx_tsk_01",
	"shen_fx_hit_01", "shen_fx_hit_02", "shen_fx_hit_03", "shen_fx_hit_big_01", "shen_fx_wreck_01",
	"eliza_fx_laugh_01", "eliza_fx_hit_01", "eliza_fx_hit_02", "eliza_fx_wreck_01"]
## Not recorded yet (Oct 22): Eliza's sounds. Their barks fall back to
## silence until they're in.
const PENDING := ["eliza_fx_laugh_01", "eliza_fx_hit_01", "eliza_fx_hit_02", "eliza_fx_wreck_01"]
## Recorded, not played yet (Ward Heitmann's countermeasures that aren't in).
const UNHOOKED := ["shen_heitmann_watch_03", "shen_heitmann_watch_04", "shen_heitmann_watch_05"]

var fails := 0
var passes := 0
var lines := {}          # id -> text
var started: Array = []  # [id, frame]
var frame := 0
## Any recordings in the game? (None from Oct 15 to 22: then the checks that
## need real files are skipped and only the text-only fallback is tested.)
var recorded := false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run()


func _process(_d: float) -> bool:
	frame += 1
	return false


func _wait(sec: float) -> void:
	for i in int(round(sec * 60.0)):
		await process_frame


func _run() -> void:
	await process_frame
	_files()
	_hooks()
	if recorded:
		await _queue()
		await _barks()
	else:
		print("SKIP  the queue and bark checks (they need recordings; the game is text only)")
	await _transmit()
	await _skip()
	print("TOUR VOICE TEST: %s (%d passed)" % ["ok" if fails == 0 else "%d failed" % fails, passes])
	quit()


# ------------------------------------------------------------ the files
func _files() -> void:
	var f := FileAccess.open("res://tools/tests/tour_voice_lines.tsv", FileAccess.READ)
	while f and not f.eof_reached():
		var l := f.get_line()
		if l.contains("\t"):
			lines[l.get_slice("\t", 0)] = l.get_slice("\t", 1)
	check(lines.size() == 107, "the script: %d lines (107)" % lines.size())
	var ids: Array = lines.keys() + FX
	var bad: Array = []
	var total := 0.0
	for id: String in ids:
		var p := TourVoice.path_of(id)
		var s: AudioStream = load(p) as AudioStream if ResourceLoader.exists(p) and FileAccess.file_exists(p + ".import") else null
		if s == null or not (s is AudioStreamOggVorbis) or s.get_length() < 0.1:
			bad.append(id)
		else:
			total += s.get_length()
	# Every line and sound has an imported file (Rauel's recordings, Oct 22),
	# but the PENDING ones.
	recorded = bad.size() < ids.size()
	var missing := bad.filter(func(id): return not id in PENDING)
	check(missing.is_empty(), "%d of %d voice files imported (%.0f s in all)%s" % [ids.size() - bad.size(), ids.size(), total, "" if missing.is_empty() else ": missing " + ", ".join(missing.slice(0, 12))])
	var waiting := bad.filter(func(id): return id in PENDING)
	if not waiting.is_empty():
		print("NOTE  not recorded yet: " + ", ".join(waiting))


# ------------------------------------------------------------ the hooks
func _hooks() -> void:
	var src := ""
	for fn in DirAccess.get_files_at("res://scripts/battle/tour/"):
		if fn.ends_with(".gd"):
			src += FileAccess.get_file_as_string("res://scripts/battle/tour/" + fn)
	var no_id: Array = []
	var no_text: Array = []
	for id: String in lines:
		if id in UNHOOKED:
			continue
		if not src.contains("\"%s\"" % id):
			no_id.append(id)
		# (Her sip, "Ahh.", is a sound: her intro's text shows over it.)
		if id != "eliza_sip_01" and not src.contains(str(lines[id])):
			no_text.append(id)
	for id: String in FX:
		if not src.contains("\"%s\"" % id):
			no_id.append(id)
	check(no_id.is_empty(), "every line and sound is hooked (but %s)%s" % [", ".join(UNHOOKED), "" if no_id.is_empty() else ": not " + ", ".join(no_id)])
	check(no_text.is_empty(), "every on-screen text is the recorded one%s" % ("" if no_text.is_empty() else ": not " + ", ".join(no_text)))
	var re := RegEx.create_from_string("\"((?:shen|eliza)_[a-z_]+_\\d\\d)\"")
	var stray: Array = []
	for m in re.search_all(src):
		var id := m.get_string(1)
		if not lines.has(id) and not id in FX and not id in stray:
			stray.append(id)
	check(stray.is_empty(), "every voice id the scripts name is recorded%s" % ("" if stray.is_empty() else ": not " + ", ".join(stray)))


# ------------------------------------------------------------ the queue
func _on_started(id: String) -> void:
	started.append([id, frame])


func _new_voice() -> TourVoice:
	var v := TourVoice.new()
	root.add_child(v)
	v.line_started.connect(_on_started)
	started.clear()
	return v


func _queue() -> void:
	var v := _new_voice()
	var shown: Array = []
	v.show = func(title: String, text: String, sec: float): shown.append([title, text, sec])
	var ids := ["shen_ending_03", "shen_ending_04", "shen_ending_stinger_01"]
	var parts: Array = []
	for id in ids:
		parts.append([id, lines[id]])
	var total := v.speak(parts, {"title": "SHEN VIENTO"})
	var expect := 0.0
	for id in ids:
		expect += TourVoice.length_of(id)
	expect += TourVoice.GAP * 2
	check(absf(total - expect) < 0.05, "a speech's length: %.2f s (its parts and the gaps: %.2f)" % [total, expect])
	check(TourVoice.radio_for("shen_ending_03") == TourVoice.RADIO_BUS and TourVoice.radio_for("shen_boss_taunt_01") == TourVoice.BUS and TourVoice.radio_for("eliza_intro_01") == TourVoice.BUS and TourVoice.radio_for("shen_boss_system_01") == TourVoice.ROBOT_BUS,
		"Shen's transmissions over the radio, the boss fight clean, the computer filtered")
	check(AudioServer.get_bus_index("Voice") >= 0 and AudioServer.get_bus_index("VoiceRadio") >= 0 and AudioServer.get_bus_send(AudioServer.get_bus_index("VoiceRadio")) == &"Voice", "the voice buses are made (radio into Voice)")
	# A bark in the middle: not played, not queued.
	await _wait(0.3)
	check(not v.bark("hurt", ["eliza_hurt_01"], 0.0, 2), "a bark doesn't cut a speech")
	await _wait(total + 0.5)
	var order: Array = started.map(func(s): return s[0])
	check(order == ids, "the parts in order: %s" % [order])
	if started.size() == 3:
		var gap: float = (started[1][1] - started[0][1]) / 60.0
		check(absf(gap - (TourVoice.length_of(ids[0]) + TourVoice.GAP)) < 0.06, "the next part %.2f s after the first started (its length + %.2f)" % [gap, TourVoice.GAP])
	check(shown.size() == 3 and str(shown[1][1]) == str(lines[ids[1]]) and str(shown[0][0]) == "SHEN VIENTO", "each part's text shows as it plays")
	check(not v.busy(), "quiet after")
	var mi := AudioServer.get_bus_index("Music")
	var duck: AudioEffectAmplify = null
	for i in AudioServer.get_bus_effect_count(mi):
		if AudioServer.get_bus_effect(mi, i).resource_name == TourVoice.DUCK_FX:
			duck = AudioServer.get_bus_effect(mi, i) as AudioEffectAmplify
	check(duck != null, "the Music bus has its duck")
	# The music ducks while a line plays and comes back after.
	v.speak([["shen_ending_02", lines["shen_ending_02"]]])
	await _wait(1.0)
	var low := duck.volume_db if duck else 0.0
	v.stop()
	await _wait(1.2)
	check(duck != null and low <= TourVoice.DUCK_DB + 0.1 and duck.volume_db > -0.1, "music ducked %.1f dB while he talked, back to %.1f after" % [low, duck.volume_db if duck else 0.0])
	v.queue_free()


# ------------------------------------------------------------ barks
func _barks() -> void:
	var v := _new_voice()
	var hurt := ["eliza_hurt_01", "eliza_hurt_02", "eliza_hurt_03"]
	check(v.bark("hurt", hurt, 6.0), "a bark into the quiet")
	var f0 := frame
	var first := v.current()
	check(not v.bark("hurt", hurt, 6.0), "not again at once")
	check(not v.bark("taunt", ["eliza_taunt_01"], 6.0), "nor another while it plays")
	await _wait(TourVoice.length_of(first) + 0.2)
	check(not v.busy(), "the bark's done")
	check(not v.bark("taunt", ["eliza_taunt_01"], 6.0), "the next bark waits %.1f s after it" % TourVoice.CHATTER)
	await _wait(TourVoice.CHATTER)
	check(not v.bark("hurt", hurt, 60.0), "not again inside its cooldown")
	check(v.bark("taunt", ["eliza_taunt_01"], 6.0), "another kind meanwhile")
	var f1 := frame
	while (frame - f0) / 60.0 < 6.2 or (frame - f1) / 60.0 < TourVoice.length_of("eliza_taunt_01") + TourVoice.CHATTER + 0.1:
		await process_frame
	check(v.bark("hurt", hurt, 6.0), "again after its cooldown")
	check(v.current() != first, "not the same line twice running (%s, then %s)" % [first, v.current()])
	# A speech waits for the bark; a stronger bark cuts a weaker one.
	v.speak([["eliza_phase_01", lines["eliza_phase_01"]]])
	check(v.current() != "eliza_phase_01" and v.speaking(), "a speech waits for the bark to finish")
	await _wait(TourVoice.length_of(v.current()) + 0.5)
	check(v.current() == "eliza_phase_01", "then it plays")
	v.stop()
	await _wait(3.0)
	v.bark("grunt", ["eliza_fx_hit_01"], 0.0, 0)
	check(v.bark("wreck", ["eliza_wreck_you_01"], 0.0, 2) and v.current() == "eliza_wreck_you_01", "a stronger bark cuts a grunt")
	v.stop()
	check(not v.busy(), "stop(): quiet")
	# A missing file: no error, nothing played.
	check(not v.bark("x", ["eliza_nothing_01"], 0.0, 2), "a bark with no file: nothing")
	v.queue_free()


# ------------------------------------------------------------ transmit
func _transmit() -> void:
	var d := TourDirector.new()
	root.add_child(d)
	d._build_ui()
	d.voice = TourVoice.new()
	d.voice.show = d._show_line
	d.add_child(d.voice)
	var id := "shen_hartford_annex_01"
	var len := TourVoice.length_of(id)
	if not recorded:
		await _transmit_text_only(d)
		d.voice.stop()
		d.queue_free()
		return
	d.transmit("SHEN VIENTO", lines[id], 3.0, id)
	await process_frame
	check(absf(d._tx_left - (len + 0.5)) < 0.1 and d._tx.visible, "transmit with a voice: the panel's up for %.1f s (the line's %.1f s; 3 given)" % [d._tx_left, len])
	check(d._tx_text.text.contains("Hartford's records department"), "its text in the panel")
	for i in int((len - 0.2) * 60.0):
		d._tick_ui(1.0 / 60.0)
		await process_frame
	check(d._tx.visible and d.voice.current() == id, "still up %.1f s in, while it plays" % (len - 0.2))
	for i in 50:
		d._tick_ui(1.0 / 60.0)
		await process_frame
	check(not d._tx.visible, "gone after the line")
	# A line with no recording: its text, for the seconds given.
	d.transmit("SHEN VIENTO", "Nothing recorded for this one.", 2.0, "shen_nothing_01")
	await process_frame
	check(d._tx.visible and absf(d._tx_left - 2.0) < 0.1 and d._tx_text.text.contains("Nothing recorded"), "a missing file: the text for the seconds given")
	d.voice.stop()
	# Two transmissions: the second waits for the first.
	d.transmit("SHEN VIENTO", lines["shen_hartford_drone_01"], 3.0, "shen_hartford_drone_01")
	d.transmit("SHEN VIENTO", lines["shen_rooftop_roof_01"], 3.0, "shen_rooftop_roof_01")
	await process_frame
	check(d.voice.current() == "shen_hartford_drone_01" and d._tx_text.text.contains("air traffic"), "a second transmission waits for the first")
	d.voice.stop()
	d.queue_free()


## No recordings (Oct 15 on): each transmission shows its text for the
## seconds given, and a second one waits for the first.
func _transmit_text_only(d: TourDirector) -> void:
	d.transmit("SHEN VIENTO", lines["shen_hartford_annex_01"], 3.0, "shen_hartford_annex_01")
	check(d._tx_text.text.contains("Hartford's records department"), "text only: its text in the panel")
	check(d._tx.visible and absf(d._tx_left - 3.0) < 0.1, "text only: up for the 3.0 s given (%.1f)" % d._tx_left)
	d.transmit("SHEN VIENTO", lines["shen_rooftop_roof_01"], 3.0, "shen_rooftop_roof_01")
	check(d.voice.current() == "shen_hartford_annex_01", "text only: a second transmission waits for the first")
	for i in 200:
		d._tick_ui(1.0 / 60.0)
		await process_frame
	check(d.voice.current() == "shen_rooftop_roof_01" and d._tx_text.text.contains("roof is now closing"), "text only: then the second one shows")


# ------------------------------------------------------------ stop(): the skip, the pause
func _skip() -> void:
	CTTour.reset("user://ct_tour_test_voice.json")
	CTTour.begin(0)
	BattleManager.autopilot = true
	var main: Node = load(CTTour.scene_of(0)).instantiate()
	root.add_child(main)
	var mgr: BattleManager = null
	for i in 600:
		await process_frame
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		if mgr and mgr.tour and mgr.tour.voice and mgr.tour.voice.busy():
			break
	if mgr == null or mgr.tour == null:
		check(false, "the rooftop's tour level")
		return
	var v: TourVoice = mgr.tour.voice
	await _wait(1.0)
	check(v.current() == "shen_rooftop_intro_01", "the opening transmission plays (%s)" % v.current())
	await physics_frame
	Input.action_press("ui_accept")
	await physics_frame
	await physics_frame
	Input.action_release("ui_accept")
	await process_frame
	check(not v.busy() and mgr._countdown <= 3.0, "the intro skipped: he stops (countdown %.1f)" % mgr._countdown)
	mgr.tour.transmit("SHEN VIENTO", lines["shen_rooftop_roof_01"], 5.0, "shen_rooftop_roof_01")
	await process_frame
	check(v.busy(), "a line playing")
	mgr._pause_menu()
	await process_frame
	check(not v.busy(), "the pause menu: he stops")
	for n in mgr.get_children():
		if n is ModePause:
			(n as ModePause).close()
	paused = false
	await process_frame
	main.queue_free()
	await process_frame
