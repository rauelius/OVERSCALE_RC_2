class_name SocTeamPick
extends Control
## (Nov 8, Rauel) Wheel-Ball local multiplayer: the team screen. After the
## arena and the match size, each player pushes their stick (or D-pad, or
## arrow keys) left for BLUE or right for ORANGE. A team can't take more
## players than its size; its empty spots are computer players. Player 1
## presses A to start (B: back to the arenas). The teams are kept for the
## next match (SocManager.human_teams).

signal done(teams: Array)
signal cancelled

const BLUE := Color(0.45, 0.7, 1.0)
const ORANGE := Color(1.0, 0.62, 0.25)

var team_size := 2
var arena := ""
## Each player's team (0 blue, 1 orange), by seat.
var teams: Array = []
var _cols: Array = [[], []]   # each team's row labels
var _counts: Array = []
var _wait := 0.2              # (ignore the A that opened this)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var n: int = _P().count()
	teams = SocManager.default_teams(n, team_size, SocManager.human_teams)
	_P().lock_menus_to(null)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.85)
	add_child(dim)
	var p := PRUI.panel(self, Rect2(200, 120, 1200, 660), Color(0.05, 0.05, 0.06, 0.97), PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, "PICK YOUR TEAMS", 64, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 18)
	t.size = Vector2(1200, 80)
	var s := PRUI.label(p, "%d V %d  ·  %s" % [team_size, team_size, arena.to_upper()], 26, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	s.position = Vector2(0, 96)
	s.size = Vector2(1200, 36)
	for side in 2:
		var x := 60.0 + side * 560.0
		var col: Color = BLUE if side == 0 else ORANGE
		var box := PRUI.panel(p, Rect2(x, 150, 520, 400), Color(col.r * 0.18, col.g * 0.18, col.b * 0.18, 0.9), col, 0.0)
		var crest := "res://assets/ui/soccar/%s.png" % ("team_blue" if side == 0 else "team_orange")
		if ResourceLoader.exists(crest):
			PRUI.picture(box, load(crest), Rect2(16, 10, 70, 70), false)
		var h := PRUI.label(box, "BLUE" if side == 0 else "ORANGE", 46, "display", col)
		h.position = Vector2(100, 16)
		var c := PRUI.label(box, "", 22, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		c.position = Vector2(260, 30)
		c.size = Vector2(240, 30)
		_counts.append(c)
		for r in 3:
			var l := PRUI.label(box, "", 34, "display", Color.WHITE)
			l.position = Vector2(30, 104 + r * 92)
			l.size = Vector2(470, 70)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			(_cols[side] as Array).append(l)
	var hint := PRUI.label(p, "◀ ▶  each player: move to a team      A (Player 1): start      B: back", 22, "heavy", Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	hint.position = Vector2(0, 590)
	hint.size = Vector2(1200, 40)
	_refresh()


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if _wait > 0.0:
		return
	for i in teams.size():
		var pre: String = _P().prefix(i)
		var to := -1
		if Input.is_action_just_pressed(pre + "steer_left"):
			to = 0
		elif Input.is_action_just_pressed(pre + "steer_right"):
			to = 1
		if to >= 0 and int(teams[i]) != to:
			move(i, to)


## Player `i` to team `to`, if it has room. True if they moved.
func move(i: int, to: int) -> bool:
	var t := teams.duplicate()
	t[i] = to
	if not SocManager.fits(t, team_size):
		Music.play_sfx("deny")
		return false
	teams = t
	Music.play_sfx("ui_move")
	_refresh()
	return true


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	if _wait > 0.0 or not event.is_pressed() or event.is_echo():
		return
	var p1: bool = _P().device_of(event) == int(_P().slots[0].device) if not _P().slots.is_empty() else true
	if event.is_action_pressed("ui_cancel") and p1:
		Music.play_sfx("ui_back")
		_P().lock_menus_to(int(_P().slots[0].device) if not _P().slots.is_empty() else null)
		cancelled.emit()
		queue_free()
	elif event.is_action_pressed("ui_accept") and p1:
		confirm()


func confirm() -> void:
	SocManager.human_teams = teams.duplicate()
	Music.play_sfx("ui_accept")
	done.emit(teams.duplicate())


func _refresh() -> void:
	for side in 2:
		var rows: Array = _cols[side]
		var mine: Array = []
		for i in teams.size():
			if int(teams[i]) == side:
				mine.append(i)
		(_counts[side] as Label).text = "%d PLAYER%s · %d CPU" % [mine.size(), "" if mine.size() == 1 else "S", team_size - mine.size()]
		for r in rows.size():
			var l := rows[r] as Label
			l.visible = r < team_size
			if r < mine.size():
				var i := int(mine[r])
				l.text = "P%d   %s" % [i + 1, _name(i).to_upper()]
				l.add_theme_color_override("font_color", _P().COLORS[i % _P().COLORS.size()])
			else:
				l.text = "COMPUTER"
				l.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))


func _name(i: int) -> String:
	if i >= _P().slots.size():
		return ""
	var di := int(_P().slots[i].get("driver", -1))
	if di < 0 or di >= Roster.DRIVERS.size():
		return ""
	var d: Dictionary = Roster.DRIVERS[di]
	return str(d.first) if str(d.get("first", "")) != "" else str(d.get("last", ""))


## The Players autoload, looked up (not named: this script also compiles in
## tools that load it before the autoloads exist, as StuntManager does).
static func _P():
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
