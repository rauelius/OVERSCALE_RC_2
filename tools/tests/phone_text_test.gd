extends SceneTree
## (Nov 24, Rauel Q15-Q20) Phone text: with the Android text floor on (PC:
## `-- --phone-text`), every menu screen at a phone's shape (20:9 and 16:9):
## no menu text under TextFloor.FLOOR, none under TextFloor.MIN unless it was
## shrunk to fit, no text on other text, none past its own box (one-line
## labels), none off screen.
##   godot --headless --path . -s res://tools/tests/phone_text_test.gd -- --phone-text [--wide|--169] [screen ...]
## Prints every problem with its screen and text.
const SCREENS := [
	"menu", "menu:racing", "menu:basher", "menu:battle", "menu:soccar", "menu:music", "menu:garage", "menu:settings",
	"res://scenes/save_screen.tscn", "res://scenes/driver_select.tscn", "res://scenes/level_select.tscn",
	"res://scenes/grand_prix_select.tscn", "res://scenes/garage.tscn", "res://scenes/drivers.tscn",
	"res://scenes/records.tscn", "res://scenes/cinematics.tscn", "res://scenes/basher_select.tscn",
	"res://scenes/basher_career.tscn", "res://scenes/battle_select.tscn", "res://scenes/battle_tour.tscn",
	"res://scenes/soccar_select.tscn", "res://scenes/rhythm/rhythm_band_select.tscn",
	"res://scenes/rhythm/rhythm_stage_select.tscn", "res://scenes/net_lobby.tscn", "res://scenes/player_join.tscn",
	"story", "res://scenes/difficulty_select.tscn",
]
var _i := -1
var _f := 0
var problems := 0
var _list: Array = []
var _shape := "20:9"
var _held := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1920, 1080) if "--169" in a else Vector2i(2400, 1080)
	_shape = "16:9" if "--169" in a else "20:9"
	for s in a:
		if not s.begins_with("--"):
			_list.append(s)
	if _list.is_empty():
		_list = SCREENS
	print("PHONE TEXT: floor on: %s, screen %s (%s)" % [TextFloor._on or TextFloor.wanted(), root.get_visible_rect().size, _shape])
	_next()


func _next() -> void:
	_i += 1
	_f = 0
	if _i >= _list.size():
		return
	var s: String = _list[_i]
	if s.begins_with("menu"):
		change_scene_to_file("res://scenes/menu.tscn")
	elif s == "story":
		Cinematics.queue = [{"scene": "r_thenny_01"}]
		Cinematics.active = true
		change_scene_to_file("res://scenes/story.tscn")
	else:
		change_scene_to_file(s)


func _process(_d: float) -> bool:
	if _i >= _list.size():
		print("PHONE TEXT RESULT: %d problems (%s); %d fixed-spot labels held under %d to fit" % [problems, _shape, _held, TextFloor.MIN])
		return true
	_f += 1
	var s: String = _list[_i]
	if _f == 8 and s.begins_with("menu:") and current_scene:
		var which := s.substr(5)
		if which == "settings":
			if current_scene.has_method("_open_settings"):
				current_scene.call("_open_settings")
		else:
			current_scene.call("_sub", which, 0)
	if _f == 30:
		_close_pickers(root, s)
	if _f == 40:
		_check(s)
		_next()
	return false


## The difficulty step covers some screens: check it on its own, not on top.
func _close_pickers(n: Node, s: String) -> void:
	if s.ends_with("difficulty_select.tscn"):
		return
	for c in n.get_children():
		var sc: Script = c.get_script()
		if sc and "difficulty" in sc.resource_path and c != current_scene:
			c.queue_free()
		else:
			_close_pickers(c, s)


func _texts(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if (c is Label or c is Button) and (c as Control).is_visible_in_tree() and str(c.get("text")).strip_edges() != "" and (c as Control).size.x > 1.0:
			if not TextFloor.in_hud(c) and not _clipped(c):
				out.append(c)
		_texts(c, out)


## Scrolled out of its list (a clipping box above it doesn't show it whole).
func _clipped(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is Control and (p as Control).clip_contents and not (p is Button):
			if not (p as Control).get_global_rect().grow(2.0).encloses(c.get_global_rect()):
				return true
		p = p.get_parent()
	return false


func _text_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var font := c.get_theme_font(&"font")
	var fs := c.get_theme_font_size(&"font_size")
	var w := minf(font.get_string_size(str(c.get("text")), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.size.x) if not (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF) else r.size.x
	var al: int = c.get("horizontal_alignment") if c is Label else (c as Button).alignment
	match al:
		HORIZONTAL_ALIGNMENT_RIGHT:
			r.position.x = r.end.x - w
		HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += (r.size.x - w) * 0.5
	r.size.x = w
	return r


func _bad(s: String, what: String) -> void:
	problems += 1
	print("  %s  %s" % [s, what])


func _check(s: String) -> void:
	var list: Array = []
	_texts(root, list)
	var view := root.get_visible_rect()
	var shown := 0
	for c in list:
		var t := str(c.get("text")).replace("\n", " ").left(40)
		var fs: int = (c as Control).get_theme_font_size(&"font_size")
		var shrunk := (c as Control).has_meta("tf_size")
		# Fixed spots (not in a container) may stay smaller where the bigger
		# size would run into other text (Rauel, Nov 24); never below PC size.
		var fixed: bool = shrunk and not ((c as Control).get_parent() is Container) and c is Label
		if fixed:
			if fs < int((c as Control).get_meta("tf_size")):
				_bad(s, "below its PC size (%d): \"%s\"" % [fs, t])
			elif fs < TextFloor.MIN:
				_held += 1
		elif fs < TextFloor.FLOOR or (fs < TextFloor.MIN and not shrunk):
			_bad(s, "small (%d): \"%s\"" % [fs, t])
		var r := _text_rect(c)
		if not view.grow(2.0).encloses(r):
			_bad(s, "off screen %s: \"%s\"" % [r, t])
		if c is Label and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and not (c as Label).clip_text:
			var need := (c as Label).get_theme_font(&"font").get_string_size((c as Label).text.split("\n")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if need > (c as Control).size.x + 3.0:
				_bad(s, "past its box (%d > %d): \"%s\"" % [need, (c as Control).size.x, t])
		shown += 1
	# Text on other text.
	for a in list.size():
		for b in range(a + 1, list.size()):
			var ca: Control = list[a]
			var cb: Control = list[b]
			if ca.is_ancestor_of(cb) or cb.is_ancestor_of(ca) or str(ca.get("text")) == str(cb.get("text")):
				continue
			# Two labels at fixed spots in one card: only more overlap than at
			# their PC sizes counts (some touch by design), as TextFloor judges.
			if ca is Label and cb is Label and ca.get_parent() == cb.get_parent() and not (ca.get_parent() is Container) and (ca.has_meta("tf_size") or cb.has_meta("tf_size")):
				var la := ca as Label
				var lb := cb as Label
				var now := TextFloor._overlap(TextFloor._rect(la, la.get_theme_font_size(&"font_size")), TextFloor._rect(lb, lb.get_theme_font_size(&"font_size")))
				var was := TextFloor._overlap(TextFloor._rect(la, int(la.get_meta("tf_size", la.get_theme_font_size(&"font_size")))), TextFloor._rect(lb, int(lb.get_meta("tf_size", lb.get_theme_font_size(&"font_size")))))
				if now > was + 1.0:
					_bad(s, "\"%s\" on \"%s\"" % [la.text.left(30), lb.text.left(30)])
				continue
			var i := _text_rect(ca).intersection(_text_rect(cb))
			if i.size.x > 4.0 and i.size.y > 4.0:
				_bad(s, "\"%s\" on \"%s\"" % [str(ca.get("text")).left(30), str(cb.get("text")).left(30)])
	print("%s: %d texts" % [s, shown])
