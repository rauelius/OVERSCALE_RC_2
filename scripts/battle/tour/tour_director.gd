class_name TourDirector
extends Node
## Runs a Connecticut Tour level (CTTour) inside a Battlesville arena; the
## BattleManager adds it when the tour is on and hands it the round:
##   the waves: the level's enemy cars come in a few at a time (CTTour
##     LEVELS total / start / max_active), a reinforcement after each one's
##     wrecked (only then: Oct 23, Rauel), from the spawn furthest from you
##   you have CTTour.LIVES lives, they have one each; every one of them out
##     (and the boss, on levels 4 and 8) wins the level, you out loses it
##   Shen Viento's transmissions and the bosses' lines (TourVoice: the
##     recordings, their text in the panel as they play), the boss
##     arriving, its health bar
##   the level's own script, if the scene has one (group "tour_level":
##     secrets, events, its checklist)
##   the results: the checklist, what it unlocked, next / retry / the map

const REINFORCE_DELAY := 2.5      # after a wreck, seconds till the next car comes in
const INTRO_TIME := 9.0
## true: the countdown waits for Shen's opening transmission to finish (it
## can still be skipped). false: the fight starts after INTRO_TIME and he
## talks on over it.
const INTRO_WAITS_FOR_VOICE := false
## How long an event's line (transmit) may wait behind another before it's
## dropped.
const EVENT_WAIT := 10.0

var mgr: BattleManager
var lvl: Dictionary
var level_script: Node
var to_spawn := 0                 # enemy cars still to come
var enemies: Array[RCCar] = []
var killed := 0
var lives_lost := 0
var boss: RCCar
var boss_state := ""              # "" / "coming" / "fighting" / "down"
var time := 0.0
var unlocked: Array[String] = []
var _reinforce_t := INF
var _drivers: Array = []
var _layer: CanvasLayer
var _ui: Control
var _tx: Panel
const TX_RECT := Rect2(372, 546, 790, 196)   # (Nov 21: 14 px up, clear of the health meter)
var _tx_title: Label
var _tx_text: Label
var _tx_face: TextureRect      # Shen's face beside his line (ShenFaces)
var _tx_face_frame: Panel
const ShenFaces := preload("res://scripts/battle/tour/shen_faces.gd")
var _tx_left := 0.0
var _boss_bar: Control
var _boss_fill: ColorRect
var _boss_name: Label
var _boss_phase: Label
var _objectives: Label
var _toast: Label
var _toast_sub: Label
var _toast_t := 0.0
var _intro_skippable := false
## The voices (Shen, Eliza): every line goes through it.
var voice: TourVoice
var _intro_len := 0.0
var _line_title := ""
var _line_text := ""
var _results_line: Label


func setup(m: BattleManager) -> void:
	mgr = m
	lvl = CTTour.info()
	to_spawn = int(lvl.total) - (mgr.cars.size() - 1)
	for c in mgr.cars:
		if c != mgr.player:
			_enemy_in(c)
	# The drivers for the cars still to come: everyone but you, round again
	# if there are more cars than drivers.
	for d in Roster.DRIVERS:
		if str(d.id) != mgr.player.driver_id:
			_drivers.append(d)
	_drivers.shuffle()
	_build_ui()
	voice = TourVoice.new()
	voice.name = "TourVoice"
	voice.show = _show_line
	add_child(voice)
	var lv := get_tree().get_nodes_in_group("tour_level")
	if not lv.is_empty():
		level_script = lv[0]
		if level_script.has_method("setup"):
			level_script.call("setup", self)
	mgr.hud.message(str(lvl.title).to_upper(), "LEVEL %d OF %d  ·  %s  ·  destroy all %d%s  ·  %d lives" % [CTTour.level + 1, CTTour.LEVELS.size(), str(lvl.name).to_upper(), int(lvl.total), " and the boss" if str(lvl.boss) != "" else "", CTTour.LIVES], PRUI.AMBER, INTRO_TIME - 1.0)
	_intro_len = speech("SHEN VIENTO  ·  OPENING TRANSMISSION", lvl.intro, INTRO_TIME + 1.5)
	_intro_skippable = true


func intro_time() -> float:
	if INTRO_WAITS_FOR_VOICE:
		return maxf(INTRO_TIME, _intro_len - 2.0)
	return INTRO_TIME


## The pause menu's opening: Shen stops talking (he doesn't pick up again).
func on_pause() -> void:
	if voice:
		voice.stop()
	_tx_left = minf(_tx_left, 0.5)


func on_start() -> void:
	_intro_skippable = false
	_reinforce_t = INF
	if level_script and level_script.has_method("on_start"):
		level_script.call("on_start")


## Where an extra car starts (more cars than the arena's corner spawns):
## the open nav point furthest from everyone, facing the middle.
func spawn_spot(_i: int) -> Transform3D:
	return _far_spot()


func enemy_skill() -> float:
	var d: Array = CTTour.DIFF[CTTour.difficulty()]
	return clampf(float(lvl.get("skill", 0.6)) + float(d[0]) + randf_range(-0.04, 0.06), 0.3, 1.0)


func enemies_left() -> int:
	var n := to_spawn
	for c in enemies:
		if is_instance_valid(c) and not (c.battle as BattleRig).out:
			n += 1
	if str(lvl.get("boss", "")) != "" and boss_state != "down":
		n += 1 if boss == null else 0
	return n


func _enemy_in(c: RCCar) -> void:
	enemies.append(c)
	var rig := c.battle as BattleRig
	rig.armor *= float((CTTour.DIFF[CTTour.difficulty()] as Array)[1])


func _active() -> int:
	var n := 0
	for c in enemies:
		if is_instance_valid(c) and not (c.battle as BattleRig).out:
			n += 1
	return n


# ------------------------------------------------------------ the round
func _physics_process(delta: float) -> void:
	if mgr == null:
		return
	_tick_ui(delta)
	if not mgr.running:
		if _intro_skippable and mgr._countdown > 3.0 and Input.is_action_just_pressed("ui_accept"):
			mgr._countdown = 3.0
			_tx_left = minf(_tx_left, 0.5)
			voice.stop()
		return
	time += delta
	if to_spawn > 0:
		_reinforce_t -= delta
		if _reinforce_t <= 0.0 and _active() < int(lvl.max_active):
			_reinforce_t = INF
			_reinforce()


func _reinforce() -> void:
	if to_spawn <= 0:
		return
	to_spawn -= 1
	# A driver who isn't out there now (any, if they all are).
	var busy := {}
	for e in enemies:
		if is_instance_valid(e) and not (e.battle as BattleRig).out:
			busy[e.driver_id] = true
	var d: Dictionary = _drivers[(killed + to_spawn) % _drivers.size()]
	for k in _drivers.size():
		var cand: Dictionary = _drivers[(killed + to_spawn + k) % _drivers.size()]
		if not busy.has(str(cand.id)):
			d = cand
			break
	var c := mgr._build_car(mgr.cars.size(), false, d, _far_spot(), 1, enemy_skill())
	_enemy_in(c)
	var rig := c.battle as BattleRig
	rig.invulnerable = false
	rig.guard_t = 2.0
	mgr.hud.feed("%s JOINS THE FIGHT" % str(c.get_meta("driver_name")).to_upper(), PRUI.AMBER)
	BattleFX.boom(c.get_parent(), c.global_position + Vector3.UP, 3.0, Color(0.6, 0.8, 1.0))
	mgr._update_left()


## A spot away from everyone: a corner spawn or a nav point, on open floor
## (not in a tour level's hidden rooms: nav points with meta "no_spawn").
func _far_spot() -> Transform3D:
	var spots: Array[Vector3] = []
	for m in get_tree().get_nodes_in_group("battle_spawn"):
		spots.append((m as Node3D).global_position)
	for m in get_tree().get_nodes_in_group("battle_nav"):
		if not (m as Node).get_meta("no_spawn", false):
			spots.append((m as Node3D).global_position + Vector3.UP * 0.6)
	var mid := Vector3.ZERO
	for p in spots:
		mid += p
	mid /= maxf(spots.size(), 1)
	var best := Vector3.ZERO
	var bs := -INF
	for p in spots:
		var near := INF
		for c in mgr.cars:
			if (c.battle as BattleRig).out:
				continue
			near = minf(near, c.global_position.distance_to(p) * (1.6 if c == mgr.player else 1.0))
		var score := near + randf() * 6.0
		if score > bs:
			bs = score
			best = p
	var f := mid - best
	f.y = 0.0
	if f.length() < 0.5:
		f = Vector3.FORWARD
	return Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), best)


func on_wrecked(c: RCCar, by: Node, source: String) -> void:
	var rig := c.battle as BattleRig
	if c == mgr.player:
		lives_lost += 1
		if rig.out:
			_voice_out_of_lives()
			mgr.end_tour(false, "OUT OF LIVES", "%s wins this one" % str(lvl.name))
		elif boss_state == "fighting" and not voice.speaking():
			_voice_wrecked_you()
		return
	if not rig.out:
		return
	if c == boss:
		boss_state = "down"
		_boss_bar.visible = false
		# His (or her) defeat: carries on into the results.
		voice.stop()
		speech(str(CTTour.BOSSES[lvl.boss].name).to_upper(), CTTour.BOSSES[lvl.boss].defeat, 4.0, {"keep": true})
		if level_script and level_script.has_method("on_boss_down"):
			level_script.call("on_boss_down")
		mgr.end_tour(true, "%s DEFEATED!" % str(CTTour.BOSSES[lvl.boss].name).to_upper(), "")
		return
	killed += 1
	if level_script and level_script.has_method("on_enemy_out"):
		level_script.call("on_enemy_out", c, by, source)
	if to_spawn > 0:
		_reinforce_t = minf(_reinforce_t, REINFORCE_DELAY)
		return
	if _active() > 0:
		return
	# Every regular car's out.
	if str(lvl.get("boss", "")) != "" and boss_state == "":
		boss_state = "coming"
		if str(lvl.boss) == "shen":
			speech("FACILITY COMPUTER", [CTTour.SYSTEM_LINE], 4.0)
		get_tree().create_timer(3.0, false).timeout.connect(_boss_arrives)
		mgr.hud.message("...", "", Color.WHITE, 2.0)
		return
	mgr.end_tour(true, "LEVEL CLEAR!", "every opponent's out")


# ------------------------------------------------------------ the bosses
func _boss_arrives() -> void:
	if mgr.over:
		return
	var b: Dictionary = CTTour.BOSSES[lvl.boss]
	# (Roster.driver: the boss drives even where their driver is still locked.)
	var d: Dictionary = Roster.driver(str(b.driver)).duplicate()
	d["first"] = str(b.name)
	d["last"] = ""
	d["boss_car"] = str(b.car)
	var c := mgr._build_car(mgr.cars.size(), false, d, _far_spot(), 1, clampf(enemy_skill() + 0.15, 0.6, 1.0))
	c.name = "Boss"
	boss = c
	boss_state = "fighting"
	var tb := TourBoss.new()
	tb.name = "TourBoss"
	tb.kind = str(lvl.boss)
	tb.director = self
	c.add_child(tb)
	(c.battle as BattleRig).invulnerable = false
	(c.battle as BattleRig).guard_t = 2.5
	_boss_bar.visible = true
	_boss_name.text = "%s  ·  %s" % [str(b.name).to_upper(), str(b.vehicle).to_upper()]
	if b.has("host_intro"):
		speech("SHEN VIENTO", b.host_intro, 3.0)
	speech(str(b.name).to_upper(), b.intro, 9.0)
	mgr.hud.message(str(b.name).to_upper(), str(b.vehicle), Color(1, 0.35, 0.25), 2.6)
	mgr._update_left()
	# (Nov 20, Rauel) The boss's own song, now they're here.
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_level("", "", str(lvl.boss))


# ------------------------------------------------------------ the voices
## Out of lives: Shen over the radio (Levels 1-7), or in person in Level 8.
func _voice_out_of_lives() -> void:
	voice.stop()
	if str(lvl.id) == "heitmann":
		speech("SHEN VIENTO", [["shen_boss_game_over_01", "And that, I'm afraid, is that. Do come again."], ["shen_fx_laugh_big_01", "And that, I'm afraid, is that. Do come again."]], 4.0, {"keep": true})
	else:
		speech("SHEN VIENTO", CTTour.RETRY[randi() % CTTour.RETRY.size()], 4.0, {"keep": true})


## You lost a life (not the last) while the boss is out there.
func _voice_wrecked_you() -> void:
	voice.stop()
	if str(lvl.boss) == "eliza":
		var t := "One down. Somebody start counting my donuts."
		speech("ELIZA VIENTO", [["eliza_wreck_you_01", t], ["eliza_fx_laugh_01", t]], 3.0)
	else:
		var lines := [["shen_boss_wreck_you_01", "Oh dear. Shall we try that again?"], ["shen_boss_wreck_you_02", "One down. How many do you have left?"]]
		var l: Array = lines[randi() % lines.size()]
		speech("SHEN VIENTO", [l, ["shen_fx_laugh_small_01", l[1]]], 3.0)


## A line from the boss in person (a phase change, ...): the panel titled
## with their name (left out if it's waited 20 s behind other lines).
func boss_speech(parts: Array, seconds := 3.0) -> void:
	if boss_state == "fighting":
		speech(str(CTTour.BOSSES[lvl.boss].name).to_upper(), parts, seconds, {"expire": EVENT_WAIT * 2.0})


## A short reaction from the boss (TourVoice.bark): no text.
func boss_bark(key: String, ids: Array, cooldown := 6.0, prio := 1) -> bool:
	if boss_state != "fighting" or mgr.over:
		return false
	return voice.bark(key, ids, cooldown, prio)


func boss_phase(text: String) -> void:
	_boss_phase.text = text
	mgr.hud.message(text, "", Color(1, 0.5, 0.2), 1.8)


# ------------------------------------------------------------ the HUD
func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_ui)
	# Shen's transmissions: a panel low in the middle (it stays here: Rauel,
	# Nov 21), nudged up just clear of the health meter's frame.
	_tx = PRUI.panel(_ui, TX_RECT, Color(0.05, 0.03, 0.06, 0.9), Color(0.75, 0.35, 1.0, 0.7), PRUI.SKEW)
	_tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (Shen's face, left, when it's him talking: ShenFaces picks it per line.)
	_tx_face_frame = Panel.new()
	_tx_face_frame.position = Vector2(30, 10)
	_tx_face_frame.size = Vector2(134, 176)
	_tx_face_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tx.add_child(_tx_face_frame)
	_tx_face = TextureRect.new()
	_tx_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tx_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tx_face.position = Vector2(3, 3)
	_tx_face.size = Vector2(128, 170)
	_tx_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tx_face_frame.add_child(_tx_face)
	_tx_face_frame.visible = false
	_tx_title = PRUI.label(_tx, "", 18, "heavy", Color(0.85, 0.6, 1.0))
	_tx_title.position = Vector2(26, 10)
	_tx_text = PRUI.label(_tx, "", 19, "medium", Color.WHITE)
	_tx_text.position = Vector2(26, 38)
	_tx_text.size = Vector2(740, 150)
	_tx_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tx.visible = false
	# The boss's health, under the opponents-left count.
	_boss_bar = Control.new()
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.offset_left = -340
	_boss_bar.offset_right = 340
	_boss_bar.offset_top = 64
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_boss_bar)
	_boss_name = PRUI.label(_boss_bar, "", 20, "display", Color(1, 0.4, 0.3))
	_boss_name.position = Vector2(4, 0)
	_boss_phase = PRUI.label(_boss_bar, "", 16, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	_boss_phase.position = Vector2(300, 4)
	_boss_phase.size = Vector2(376, 22)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.06, 0.85)
	back.position = Vector2(0, 28)
	back.size = Vector2(680, 18)
	_boss_bar.add_child(back)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color(0.9, 0.18, 0.12)
	_boss_fill.position = Vector2(2, 30)
	_boss_fill.size = Vector2(676, 14)
	_boss_bar.add_child(_boss_fill)
	_boss_bar.visible = false
	# The level's objectives (supports 1/3, batteries 2/3...), left.
	_objectives = PRUI.label(_ui, "", 18, "heavy", Color(1, 1, 1, 0.85))
	_objectives.position = Vector2(26, 300)
	_objectives.size = Vector2(420, 200)
	# Secrets and unlocks: a line under the boss bar.
	_toast = PRUI.label(_ui, "", 34, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -600
	_toast.offset_right = 600
	_toast.offset_top = 118
	_toast_sub = PRUI.label(_ui, "", 20, "heavy", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_sub.offset_left = -600
	_toast_sub.offset_right = 600
	_toast_sub.offset_top = 160


## Shen (or a boss) talking: the panel for `seconds`, or while `voice_id`'s
## recording plays (and half a second after) if that's longer. With a voice
## it waits its turn behind a line that's playing (TourVoice.speak), for
## up to EVENT_WAIT seconds (an event's line, past that, is left out).
func transmit(title: String, text: String, seconds := 7.0, voice_id := "") -> void:
	if voice_id != "" and voice:
		voice.speak([[voice_id, text, seconds]], {"title": title, "expire": EVENT_WAIT})
		return
	_show_tx(title, text, seconds)


## A speech in parts ([[voice id, text], ...]; each part's text shows as it
## plays): `seconds` is the least the last part stays up. Returns how long
## it all takes.
func speech(title: String, parts: Array, seconds := 0.0, opts := {}) -> float:
	var ps: Array = []
	for k in parts.size():
		var p: Array = (parts[k] as Array).duplicate()
		if k == parts.size() - 1 and p.size() < 3:
			p.append(seconds)
		ps.append(p)
	var o := opts.duplicate()
	o["title"] = title
	return voice.speak(ps, o)


## Where TourVoice shows a line: the panel, or the results screen's line
## once that's up.
func _show_line(title: String, text: String, seconds: float) -> void:
	_line_title = title.get_slice("  ·", 0)
	_line_text = text
	if _results_line and is_instance_valid(_results_line):
		_results_line.text = "%s: \"%s\"" % [_line_title, text]
		return
	_show_tx(title, text, seconds, str(voice._cur.get("id", "")) if voice else "")


func _show_tx(title: String, text: String, seconds: float, id := "") -> void:
	var f: Array = ShenFaces.for_line(id, title)
	var tex: Texture2D = f[0]
	_tx_face_frame.visible = tex != null
	var x := 184.0 if tex != null else 26.0
	_tx_title.position.x = x
	_tx_text.position.x = x
	_tx_text.size.x = 766.0 - x
	if tex != null:
		_tx_face.texture = tex
		var lord := bool(f[1])
		# Lord Shen: the same face, colder and violet, a violet frame.
		_tx_face.modulate = Color(0.8, 0.62, 1.0) if lord else Color.WHITE
		_tx_face_frame.add_theme_stylebox_override("panel", PRUI.box(Color(0.02, 0.01, 0.03), Color(0.7, 0.3, 1.0, 0.95) if lord else Color(1.0, 0.72, 0.35, 0.85), 3, 0.0, 4))
	_tx_title.text = title
	_tx_text.text = "\"%s\"" % text
	_tx.visible = true
	_tx.modulate.a = 1.0
	_tx_left = seconds


## A secret found, an event, an unlock: a line at the top for a few seconds.
func toast(text: String, sub := "", seconds := 3.5) -> void:
	_toast.text = text
	_toast_sub.text = sub
	_toast_t = seconds
	_toast.modulate.a = 1.0
	_toast_sub.modulate.a = 1.0
	var music := get_node_or_null("/root/Music")
	if music:
		music.call("play_sfx", "item_pickup", 0.0)


func set_objectives(lines: Array) -> void:
	_objectives.text = "\n".join(lines)


func _tick_ui(delta: float) -> void:
	if _tx_left > 0.0:
		_tx_left -= delta
		_tx.modulate.a = clampf(_tx_left / 0.5, 0.0, 1.0)
		if _tx_left <= 0.0:
			_tx.visible = false
	if _toast_t > 0.0:
		_toast_t -= delta
		var a := clampf(_toast_t / 0.5, 0.0, 1.0)
		_toast.modulate.a = a
		_toast_sub.modulate.a = a
	if boss and is_instance_valid(boss) and _boss_bar.visible:
		var r := boss.battle as BattleRig
		_boss_fill.size.x = 676.0 * clampf(r.health / 100.0, 0.0, 1.0)


# ------------------------------------------------------------ the results
## The results panel (after the win or the loss). Returns its root.
func show_results() -> Control:
	var won := mgr.result == "win"
	if won:
		var car_id := str(Garage.CARS[maxi(Garage.selected, 0)].id)
		unlocked = CTTour.won(CTTour.level, car_id, lives_lost, time)
		if level_script and level_script.has_method("on_won"):
			for line in level_script.call("on_won"):
				unlocked.append(str(line))
		# (Oct 31, Rauel's story) Beat Eliza: Eliza; beat BattlesVille (Level
		# 8): Shen. Playable in every mode, from the tour or Story Mode.
		for who in (["eliza"] if str(lvl.boss) == "eliza" else []) + (["shen"] if CTTour.level + 1 >= CTTour.LEVELS.size() else []):
			if not Roster.is_available(who) or not CTTour.data().get("beat_" + who, false):
				CTTour.data()["beat_" + who] = true
				CTTour.save()
				var newly := not Roster.is_available(who)
				Roster.unlock(who)
				if newly:
					var d := Roster.driver(who)
					unlocked.append("NEW DRIVER: %s %s (playable in every mode)" % [str(d.first).to_upper(), str(d.last).to_upper()])
		if StoryBattle.active:
			StoryBattle.won(CTTour.level)
	_tx.visible = false
	_tx_left = 0.0
	_boss_bar.visible = false
	# A boss's defeat (or the out-of-lives line) carries on; anything else stops.
	voice.stop(true)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	root.add_child(dim)
	var p := PRUI.panel(root, Rect2(300, 70, 1000, 740), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var head := PRUI.label(p, "LEVEL CLEAR" if won else "DEFEATED", 64, "display", PRUI.ORANGE if won else Color(1, 0.35, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	head.size = Vector2(1000, 80)
	head.position = Vector2(0, 14)
	var mins := int(time) / 60
	var line := "CONNECTICUT TOUR  ·  LEVEL %d  ·  %s  \"%s\"  ·  %d:%02d  ·  %s" % [CTTour.level + 1, str(lvl.name).to_upper(), str(lvl.title), mins, int(time) % 60, CTTour.difficulty().to_upper()]
	var s := PRUI.label(p, line, 19, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	s.size = Vector2(1000, 28)
	s.position = Vector2(0, 92)
	# The checklist.
	var y := 140.0
	var rows: Array = [["Destroy all %d opponents%s" % [int(lvl.total), " and %s" % str(CTTour.BOSSES[lvl.boss].name) if str(lvl.boss) != "" else ""], won]]
	if level_script and level_script.has_method("checklist"):
		rows.append_array(level_script.call("checklist"))
	rows.append(["Win without losing a life: %s paint" % str(CTTour.PAINTS[lvl.paint].name), won and lives_lost == 0])
	for r in rows:
		var ok: bool = r[1]
		var mark := PRUI.label(p, "✓" if ok else "·", 30, "display", Color(0.4, 1.0, 0.45) if ok else PRUI.DIM)
		mark.position = Vector2(70, y - 4)
		var t := PRUI.label(p, str(r[0]), 24, "heavy", Color.WHITE if ok else Color(1, 1, 1, 0.6))
		t.position = Vector2(118, y)
		y += 40.0
	y += 10.0
	var stats := PRUI.label(p, "Wrecked %d   ·   lives lost %d   ·   damage dealt %d" % [(mgr.player.battle as BattleRig).kills, lives_lost, int((mgr.player.battle as BattleRig).damage_dealt)], 20, "heavy", PRUI.DIM)
	stats.position = Vector2(70, y)
	y += 44.0
	for u in unlocked:
		var l := PRUI.label(p, u, 26, "display", PRUI.AMBER)
		l.position = Vector2(70, y)
		y += 36.0
	# Shen's words: the outro after a win (Level 8: the ending, the stinger
	# and, with all eight plates, the true ending), part by part as they
	# play; or what's being said as you lose.
	var o := PRUI.label(p, "", 18, "medium", Color(0.88, 0.75, 1.0))
	o.position = Vector2(70, maxf(y + 6.0, 520.0))
	o.size = Vector2(860, 100)
	o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results_line = o
	if voice.busy() and _line_text != "":
		o.text = "%s: \"%s\"" % [_line_title, _line_text]
	if won:
		var parts: Array = (lvl.get("outro", []) as Array).duplicate()
		if str(lvl.id) == "heitmann":
			# The ending (Oct 16, Rauel): Shen goes to hand over the keys,
			# Lord Shen takes over, the screen fades and he drives off with
			# your car; then the stinger (and the true ending).
			if StoryBattle.active:
				_keys_still(parts)
			speech("SHEN VIENTO", parts, 2.0)
			speech("LORD SHEN", CTTour.ENDING_LORD, 2.5)
			voice.line_started.connect(func(id: String):
				if id == "ending_card":
					_ending_card())
			speech("", [["ending_card", "", ENDING_CARD_TIME]], 0.0)
			parts = (CTTour.ENDING_STINGER as Array).duplicate()
			if CTTour.plates() >= 8:
				parts.append_array(CTTour.TRUE_ENDING)
		if not parts.is_empty():
			speech("SHEN VIENTO", parts, 4.0)
	var row := HBoxContainer.new()
	row.position = Vector2(80, 650)
	row.add_theme_constant_override("separation", 24)
	p.add_child(row)
	var first: Button = null
	if StoryBattle.active:
		# (Oct 31) Story Mode: on to the next level (after Level 8, the
		# driver's epilogue), the level again, or out of the story.
		if won:
			var more := CTTour.level + 1 < CTTour.LEVELS.size() and Edition.level_in_demo("battle", str(CTTour.LEVELS[mini(CTTour.level + 1, CTTour.LEVELS.size() - 1)].id))
			var go := PRUI.menu_button(row, "STORY: NEXT LEVEL  »" if more else "STORY: CONTINUE  »", 400.0)
			go.pressed.connect(func(): StoryBattle.carry_on())
			first = go
		var again_s := PRUI.menu_button(row, "Retry", 200.0)
		again_s.pressed.connect(func(): get_tree().reload_current_scene())
		if first == null:
			first = again_s
		var quit_s := PRUI.menu_button(row, "Quit the story", 300.0)
		quit_s.pressed.connect(func(): StoryBattle.quit())
		first.grab_focus()
		return root
	if won and CTTour.level + 1 < CTTour.LEVELS.size() and not Edition.level_in_demo("battle", str(CTTour.LEVELS[CTTour.level + 1].id)):
		# (Nov 9) The Demo's last level: the rest are in the full game.
		var full := PRUI.label(row, "THE OTHER LEVELS ARE IN THE FULL GAME", 22, "heavy", PRUI.AMBER)
		full.custom_minimum_size = Vector2(420, 56)
		full.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elif won and CTTour.level + 1 < CTTour.LEVELS.size():
		var nxt := PRUI.menu_button(row, "Next: " + str(CTTour.LEVELS[CTTour.level + 1].name), 400.0)
		nxt.pressed.connect(func():
			CTTour.begin(CTTour.level + 1)
			get_tree().change_scene_to_file(CTTour.scene_of(CTTour.level)))
		first = nxt
	var again := PRUI.menu_button(row, "Retry", 200.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	if first == null:
		first = again
	var out := PRUI.menu_button(row, "Tour map", 240.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/battle_tour.tscn"))
	first.grab_focus()
	return root


## (Oct 31) Story Mode's Level 8 win: the painted still of Shen holding out
## the keys (StoryBattle.KEYS_STILL) fills the screen while his voiced lines
## (`parts`, shen_ending_01..03) play, their words under it; it fades as
## Lord Shen takes over.
func _keys_still(parts: Array) -> void:
	var tex := StoryBattle.still(StoryBattle.KEYS_STILL)
	if tex == null:
		return
	var words := {}
	for pt in parts:
		words[str(pt[0])] = str(pt[1])
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate.a = 0.0
	layer.add_child(pic)
	var box := PRUI.panel(pic, Rect2(40, 700, 1520, 150), Color(0.04, 0.04, 0.05, 0.9), Color(1, 0.55, 0.15, 0.35))
	var cap := PRUI.label(box, "", 30, "medium", Color.WHITE)
	cap.position = Vector2(28, 12)
	cap.size = Vector2(1464, 126)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	PRUI.tab(pic, "SHEN VIENTO", Vector2(60, 670), 24)
	create_tween().tween_property(pic, "modulate:a", 1.0, 0.6)
	voice.line_started.connect(func(id: String):
		if not is_instance_valid(layer):
			return
		if words.has(id):
			cap.text = words[id]
		elif (id.begins_with("shen_ending_") or id == "ending_card") and not layer.is_queued_for_deletion():
			var tw := create_tween()
			tw.tween_property(pic, "modulate:a", 0.0, 0.8)
			tw.tween_callback(layer.queue_free))


## The Level 8 ending's last beat (Oct 16, Rauel: "fade out and we see Lord
## Shen running off with the winner's RC car"): the screen fades to black
## over the results, the card says what happened, then it fades back.
## Text only until Shen has a model of his own to do it on screen.
const ENDING_CARD_TIME := 6.0

func _ending_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 1)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.modulate.a = 0.0
	layer.add_child(dim)
	var title := PRUI.label(dim, str(CTTour.ENDING_CARD[0]), 54, "display", Color(0.78, 0.55, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.position = Vector2(-700, -70)
	title.size = Vector2(1400, 80)
	var sub := PRUI.label(dim, str(CTTour.ENDING_CARD[1]), 28, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.position = Vector2(-700, 20)
	sub.size = Vector2(1400, 50)
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 0.94, 0.9)
	tw.tween_interval(ENDING_CARD_TIME - 1.8)
	tw.tween_property(dim, "modulate:a", 0.0, 0.9)
	tw.tween_callback(layer.queue_free)
