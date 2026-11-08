extends Node
## Basher Park's HANG-OUT MODE (Nov 8, Rauel): up to four players in one
## park for five minutes, out-scoring each other with tricks. Local split
## screen now; online plays the same (Rauel: "Local and Online multiplayer
## should play basically the same"). His rules: any park, Free Play
## scoring, letters and laptops off, ghost cars (they drive through each
## other), one clock, everyone's score on screen, results ranked by score,
## then again or back to the parks. Nothing is saved; nothing unlocks.
##
## The park's own StuntManager (seat 0) adds this; it adds a StuntManager
## per other player (seats 1-3: their car, StuntRig, HUD, clock, the park's
## edge and rescue drone, all as in a solo run), then, once every car is
## in, the split screen (StuntSplit), the ghosts and the scoreboard.
## ONLINE (Nov 8, the same rules): one player here (our manager), the
## others' ghost cars and scores from their computers (scripts/net/
## net_hang.gd); the host's countdown and clock; the results once
## everyone's final score is in; then the host's Rematch or Lobby.

const StuntSplit := preload("res://scripts/stunt/stunt_split.gd")

## Another computer's player (online): what the scores and results need.
class Remote:
	var score := 0
	var seat := 0
	var car: RCCar
	var rig = null
	var hud = null
	var running := false
	var best_combo := 0
	var name := ""
	var final := false
	var left := false

## The players here (a StuntManager each).
var managers: Array = []
## Everyone in the Hang-Out: our managers and (online) the Remotes.
var seats: Array = []
var online := false
var net: NetHang
var _remotes := {}   # roster id -> Remote
var _ready_n := 0
var _done := {}
var _split: CanvasLayer
var _results: Control


func count() -> int:
	return managers.size()


func _players() -> int:
	var P := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")   # (not in the tree yet)
	return clampi(int(P.call("count")), 1, 4) if P and bool(P.call("multi")) else 1


## From the park's manager, in its _ready (before any car is in).
func setup(first: Node) -> void:
	managers = [first]
	seats = [first]
	online = NetHang.online()
	if online:
		var roster: Array = NetHang._net().roster
		for i in roster.size():
			if int(roster[i].peer) == int(NetHang._net().my_id()):
				first.set("start_slot", i)
		return
	var n := _players()
	for i in range(1, n):
		var m: Node = load("res://scripts/stunt/stunt_manager.gd").new()
		for prop in ["level_id", "level_name", "target_score", "run_seconds", "music_track", "has_signature",
				"signature_name", "kill_height", "start_path", "bounds_polygon"]:
			m.set(prop, first.get(prop))
		m.set("seat", i)
		m.set("hang", self)
		m.name = "StuntManager%d" % (i + 1)
		managers.append(m)
		seats.append(m)
		first.get_parent().add_child.call_deferred(m)


## A player's car is in (StuntManager._spawn_car).
func car_ready(_m: Node) -> void:
	_ready_n += 1
	if _ready_n < managers.size():
		return
	if online:
		_online_in()
		return
	# Everyone's in: ghosts (no car hits another), the views, the scores.
	for a in managers:
		for b in managers:
			if a != b:
				(a.car as PhysicsBody3D).add_collision_exception_with(b.car)
	if managers.size() > 1:
		_split = StuntSplit.new()
		_split.name = "StuntSplit"
		get_parent().add_child(_split)
		var cams: Array = []
		var huds: Array = []
		for m in managers:
			cams.append(m.camera)
			huds.append(m.hud)
		_split.call("build", cams, huds)
	_build_board()


# ------------------------------------------------------------ the scores
## (Each player's place, under their own score: "2ND · 1,200 BEHIND" the
## leader, "1ST · 300 AHEAD" of the next. A board in the middle of the
## screen covered someone's clock or meter in every layout.)
var _board_t := 0.0

func _build_board() -> void:
	_board_t = 0.0


func _process(delta: float) -> void:
	if seats.size() < 2 or _ready_n < managers.size():
		return
	_board_t -= delta
	if _board_t > 0.0:
		return
	_board_t = 0.25
	var order := _ranked()
	var top = order[0]
	for k in order.size():
		var m = order[k]
		if m.hud == null or not m.running:
			continue
		# Short, to fit under the score: "2ND · 1,200 BEHIND", "1ST · 300 AHEAD".
		var line := _ordinal(k + 1)
		if int(top.score) <= 0:
			line = "HANG-OUT"
		elif m == top:
			var gap := int(m.score) - int(order[1].score)
			line += "  ·  %s AHEAD" % StuntHUD._commas(gap) if gap > 0 else "  ·  TIED"
		else:
			var gap := int(top.score) - int(m.score)
			line += "  ·  %s BEHIND" % StuntHUD._commas(gap) if gap > 0 else "  ·  TIED"
		m.hud.set_target_text(line)


static func _ordinal(n: int) -> String:
	return ["1ST", "2ND", "3RD", "4TH"][clampi(n - 1, 0, 3)]


func _ranked() -> Array:
	var order := seats.duplicate()
	order.sort_custom(func(a, b): return int(a.score) > int(b.score) or (int(a.score) == int(b.score) and _slot(a) < _slot(b)))
	return order


## A player's slot: their seat here, or (online) their place in the roster.
func _slot(m) -> int:
	if m is Remote:
		return int(m.seat)
	return int(m.get("start_slot")) if online else int(m.seat)


func _name_of(m, with_seat := true) -> String:
	if m is Remote:
		return str(m.name).to_upper()
	if online:
		return str(NetHang._net().roster[_slot(m)].name).to_upper()
	var d := Roster.driver(str(m.car.driver_id)) if m.car else {}
	var first := str(d.get("first", ""))
	var nm := first if first != "" else str(d.get("last", "?"))
	return ("P%d " % (int(m.seat) + 1) if managers.size() > 1 and with_seat else "") + nm.to_upper()


# ------------------------------------------------------------ the end
## A player's clock ran out (every clock started together, so all at once).
func player_done(m: Node) -> void:
	_done[m] = true
	if online:
		# Our final score to everyone; the results once theirs are in.
		net.send_final(int(m.score), int(m.rig.best_combo) if m.rig else 0)
		return
	if _done.size() >= managers.size():
		_show_results.call_deferred()


func _show_results() -> void:
	if _results:
		return
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_results = Control.new()
	_results.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_results)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	_results.add_child(dim)
	var n := seats.size()
	var h := 250.0 + 64.0 * n
	var p := PRUI.panel(_results, Rect2(400, 450 - h * 0.5, 800, h), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, "TIME'S UP", 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(800, 80)
	t.position = Vector2(0, 16)
	var order := _ranked()
	var y := 110.0
	var P := get_tree().root.get_node_or_null("Players")
	for k in order.size():
		var m = order[k]
		var col: Color = P.COLORS[_slot(m) % P.COLORS.size()] if P and n > 1 else Color.WHITE
		var place := PRUI.label(p, "%d" % (k + 1), 40, "display", PRUI.ORANGE if k == 0 else PRUI.DIM)
		place.position = Vector2(50, y - 4)
		var a := PRUI.label(p, _name_of(m), 34, "heavy", col)
		a.position = Vector2(110, y)
		var b := PRUI.label(p, StuntHUD._commas(int(m.score)), 34, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		b.size = Vector2(260, 44)
		b.position = Vector2(480, y)
		var bc := int(m.rig.best_combo) if m.rig else (int(m.best_combo) if m is Remote else 0)
		var note := "best combo %s" % StuntHUD._commas(bc) if bc > 0 else ""
		if m is Remote and m.left:
			note = "left the game"
		var c := PRUI.label(p, note, 20, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		c.size = Vector2(260, 24)
		c.position = Vector2(480, y + 40)
		y += 64.0
	var row := HBoxContainer.new()
	row.position = Vector2(150, h - 90)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	if online:
		var N := NetHang._net()
		if N.is_host():
			var again := PRUI.menu_button(row, "Rematch", 230.0)
			again.pressed.connect(func(): N.start_race())
			var lobby := PRUI.menu_button(row, "Lobby", 230.0)
			lobby.pressed.connect(func(): N.back_to_lobby())
			again.grab_focus()
		else:
			var wait := PRUI.label(row, "WAITING FOR THE HOST...", 24, "heavy", PRUI.AMBER)
			wait.custom_minimum_size = Vector2(300, 60)
			var out := PRUI.menu_button(row, "Leave the game", 230.0)
			out.pressed.connect(func(): N.leave())
			out.grab_focus()
	else:
		var again := PRUI.menu_button(row, "Hang out again", 230.0)
		again.pressed.connect(func(): get_tree().reload_current_scene())
		var out := PRUI.menu_button(row, "Basher Park", 230.0)
		out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/basher_select.tscn"))
		again.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_results)


# ------------------------------------------------------------ online
## Our car is in: the others' ghosts, then ready for the host's countdown.
func _online_in() -> void:
	var m: Node = managers[0]
	var start := m.get_node_or_null(m.start_path) as Node3D
	var xf := start.global_transform if start else Transform3D.IDENTITY
	net = NetHang.new()
	net.name = "NetHang"
	add_child(net)
	net.setup(self, m.car, m.get_parent(), xf)
	var roster: Array = NetHang._net().roster
	for i in roster.size():
		if i == net.my_id:
			continue
		var r := Remote.new()
		r.seat = i
		r.name = str(roster[i].name)
		r.car = net.car_of(i)
		_remotes[i] = r
		seats.append(r)
	# Wait for everyone: the host starts the countdown.
	m._countdown = 999.0
	m.hud.set_hint("ONLINE HANG-OUT   " + m.hud._hint.text)
	net.local_ready()


func my_manager() -> Node:
	return managers[0] if not managers.is_empty() else null


## The host's GO in `secs` (our manager counts down from it).
func net_countdown(secs: float) -> void:
	var m: Node = my_manager()
	if m and not m.running:
		m._countdown = secs
		m._count_shown = 4


## Seconds since the host's GO: our clock (the same on every computer).
func net_clock(elapsed: float) -> void:
	var m: Node = my_manager()
	if m and m.running and elapsed > 0.0:
		m.time_left = minf(m.time_left, float(m.run_seconds) - elapsed)


func net_score(id: int, score: int, _combo: int) -> void:
	var r: Remote = _remotes.get(id)
	if r and not r.final:
		r.score = score


func net_final(id: int, score: int, best_combo: int) -> void:
	var r: Remote = _remotes.get(id)
	if r:
		r.score = score
		r.best_combo = best_combo
		r.final = true


func net_left(id: int) -> void:
	var r: Remote = _remotes.get(id)
	if r:
		r.left = true
		r.final = true


func all_final() -> bool:
	for r in _remotes.values():
		if not r.final:
			return false
	return true


func show_results_now() -> void:
	_show_results()


## Online, the game goes on behind the menu (the others are still playing).
func pause_menu() -> bool:
	if not online:
		return false
	var m: Node = my_manager()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ov)
	m._overlay = ov
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	ov.add_child(dim)
	var col := VBoxContainer.new()
	col.position = Vector2(600, 280)
	col.add_theme_constant_override("separation", 8)
	ov.add_child(col)
	var t := PRUI.label(col, "ONLINE", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(400, 70)
	var close := func():
		layer.queue_free()
		m._overlay = null
	var resume := PRUI.menu_button(col, "Resume", 400.0)
	resume.pressed.connect(close)
	var reset := PRUI.menu_button(col, "Reset the car", 400.0)
	reset.pressed.connect(func():
		close.call()
		m._reset_car())
	var N := NetHang._net()
	var leave := PRUI.menu_button(col, "Close the game" if N.is_host() else "Leave the game", 400.0)
	leave.pressed.connect(func(): N.leave())
	resume.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(ov)
	return true
