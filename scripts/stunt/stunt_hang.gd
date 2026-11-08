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

const StuntSplit := preload("res://scripts/stunt/stunt_split.gd")

var managers: Array = []
var _ready_n := 0
var _done := {}
var _split: CanvasLayer
var _board: CanvasLayer
var _rows: Array[Label] = []
var _results: Control


func count() -> int:
	return managers.size()


func _players() -> int:
	var P := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")   # (not in the tree yet)
	return clampi(int(P.call("count")), 1, 4) if P and bool(P.call("multi")) else 1


## From the park's manager, in its _ready (before any car is in).
func setup(first: Node) -> void:
	managers = [first]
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
		first.get_parent().add_child.call_deferred(m)


## A player's car is in (StuntManager._spawn_car).
func car_ready(_m: Node) -> void:
	_ready_n += 1
	if _ready_n < managers.size():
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
func _build_board() -> void:
	if managers.size() < 2:
		return
	_board = CanvasLayer.new()
	_board.layer = 7
	add_child(_board)
	var P := get_tree().root.get_node_or_null("Players")
	# (In the middle of the screen, where the views meet: it covers no one's
	# clock or score.)
	var w := 300.0
	var h := 14.0 + 30.0 * managers.size()
	var panel := PRUI.panel(_board, Rect2(800 - w * 0.5, 450 - h * 0.5, w, h), Color(0.03, 0.03, 0.04, 0.78), PRUI.LINE)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in managers.size():
		var col: Color = P.COLORS[i % P.COLORS.size()] if P else Color.WHITE
		var l := PRUI.label(panel, "", 22, "heavy", col)
		l.position = Vector2(14, 4 + 30 * i)
		l.size = Vector2(w - 28, 30)
		_rows.append(l)


func _process(_delta: float) -> void:
	if _rows.is_empty():
		return
	var order := _ranked()
	for k in order.size():
		var m: Node = order[k]
		var nm := _name_of(m)
		_rows[k].text = "%d  %s  %s" % [k + 1, nm, StuntHUD._commas(int(m.score))]
		var P := get_tree().root.get_node_or_null("Players")
		_rows[k].add_theme_color_override("font_color", P.COLORS[int(m.seat) % P.COLORS.size()] if P else Color.WHITE)


func _ranked() -> Array:
	var order := managers.duplicate()
	order.sort_custom(func(a, b): return int(a.score) > int(b.score) or (int(a.score) == int(b.score) and int(a.seat) < int(b.seat)))
	return order


func _name_of(m: Node) -> String:
	var d := Roster.driver(str(m.car.driver_id)) if m.car else {}
	var first := str(d.get("first", ""))
	var nm := first if first != "" else str(d.get("last", "?"))
	return ("P%d " % (int(m.seat) + 1) if managers.size() > 1 else "") + nm.to_upper()


# ------------------------------------------------------------ the end
## A player's clock ran out (every clock started together, so all at once).
func player_done(m: Node) -> void:
	_done[m] = true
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
	var n := managers.size()
	var h := 250.0 + 64.0 * n
	var p := PRUI.panel(_results, Rect2(400, 450 - h * 0.5, 800, h), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, "TIME'S UP", 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(800, 80)
	t.position = Vector2(0, 16)
	var order := _ranked()
	var y := 110.0
	var P := get_tree().root.get_node_or_null("Players")
	for k in order.size():
		var m: Node = order[k]
		var col: Color = P.COLORS[int(m.seat) % P.COLORS.size()] if P and n > 1 else Color.WHITE
		var place := PRUI.label(p, "%d" % (k + 1), 40, "display", PRUI.ORANGE if k == 0 else PRUI.DIM)
		place.position = Vector2(50, y - 4)
		var a := PRUI.label(p, _name_of(m), 34, "heavy", col)
		a.position = Vector2(110, y)
		var b := PRUI.label(p, StuntHUD._commas(int(m.score)), 34, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		b.size = Vector2(260, 44)
		b.position = Vector2(480, y)
		var bc := int(m.rig.best_combo) if m.rig else 0
		var c := PRUI.label(p, "best combo %s" % StuntHUD._commas(bc) if bc > 0 else "", 20, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		c.size = Vector2(260, 24)
		c.position = Vector2(480, y + 40)
		y += 64.0
	var row := HBoxContainer.new()
	row.position = Vector2(150, h - 90)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	var again := PRUI.menu_button(row, "Hang out again", 230.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "Basher Park", 230.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/basher_select.tscn"))
	again.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_results)
