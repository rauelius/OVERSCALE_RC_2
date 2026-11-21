class_name ModeSelect
extends Control
## The level select shared by Basher Park, Battlesville and WheelBall (Oct 11,
## with Rauel's level logos and thumbnails), in the style of the racing
## track select: the highlighted level's thumbnail fills the screen behind,
## a grid of logo cards on the left, its logo big on the right with its
## details and "PRESS A". A mode's select script extends this, fills the
## settings in setup() and can add a mode line (extra_text) and buttons
## (extra_input).
##
## Art: assets/ui/<art>/logos/<id>.png and assets/ui/<art>/thumbs/<id>.jpg;
## a level without a thumbnail shows its logo on a dark backdrop. The mode's
## title art is assets/ui/menu/<title_art or art>.png.

const CARD := Vector2(232, 131)
const COLUMNS := 3
const VISIBLE_ROWS := 4

## Set these in setup().
var title := ""
var tagline := ""
var art := ""                  # folder under assets/ui/ (battle, basher, soccar)
var title_art := ""            # the header picture's name, if not `art` (WheelBall: "wheelball")
var music_key := "menu"
var hints: Array = []          # PRUI.hint_bar items
var back_scene := "res://scenes/driver_select.tscn"
## One per level: {id, name, sub (title line), info (detail lines), scene}.
var entries: Array = []

static var _last := {}         # the card you came back from, per mode

var _cards: Array[Button] = []
var _bg: TextureRect
var _bg_logo: TextureRect
var _logo: TextureRect
var _name: Label
var _sub: Label
var _info: Label
var _extra: Label
var _go: Label
var _count: Label
var _scroll: ScrollContainer
var _selected := 0


## Override: fill title, tagline, art, music_key, hints and entries.
func setup() -> void:
	pass


## Override: a line under the driver (match type, AI level...).
func extra_text() -> String:
	return ""


## Override: mode buttons (return true when handled).
func extra_input(_event: InputEvent) -> bool:
	return false


## Override to set things up before the level loads.
func start(index: int) -> void:
	get_tree().change_scene_to_file(str(entries[index].scene))


func is_built(index: int) -> bool:
	var sc := str(entries[index].get("scene", ""))
	return sc != "" and ResourceLoader.exists(sc) and not is_locked(index)


## In the Demo, levels from the full game are shown but locked.
func is_locked(index: int) -> bool:
	return not Edition.level_allowed(art, str(entries[index].id))


## The tag on a locked card (a mode can lock levels its own way). (Nov 9)
## The Demo's own levels not opened yet: LOCKED, with how to open them.
func lock_text(index: int) -> String:
	return "LOCKED" if Edition.level_in_demo(art, str(entries[index].id)) else "FULL GAME"


## The detail line for a locked level.
func lock_info(index: int) -> String:
	if Edition.level_in_demo(art, str(entries[index].id)):
		return Edition.demo_open_how(art)
	return "In the full game."


func logo_of(id: String) -> Texture2D:
	var p := "res://assets/ui/%s/logos/%s.png" % [art, id]
	return load(p) if ResourceLoader.exists(p) else null


func thumb_of(id: String) -> Texture2D:
	var p := "res://assets/ui/%s/thumbs/%s.jpg" % [art, id]
	return load(p) if ResourceLoader.exists(p) else null


func _ready() -> void:
	setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.035, 0.035, 0.045)
	add_child(black)
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	# No thumbnail: the logo, huge and dim, as the backdrop.
	_bg_logo = TextureRect.new()
	_bg_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bg_logo.position = Vector2(500, 40)
	_bg_logo.size = Vector2(1300, 820)
	_bg_logo.modulate = Color(1, 1, 1, 0.13)
	_bg_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_logo)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _shade()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_build_header()

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(20, 124)
	_scroll.size = Vector2(COLUMNS * (CARD.x + 12) + 24, VISIBLE_ROWS * (CARD.y + 12) + 16)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.follow_focus = true
	add_child(_scroll)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	_scroll.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	pad.add_child(grid)
	for i in entries.size():
		_cards.append(_make_card(grid, i))

	_build_detail()
	PRUI.hint_bar(self, hints)
	_selected = clampi(int(_last.get(art, 0)), 0, maxi(entries.size() - 1, 0))
	if not is_built(_selected):
		for i in entries.size():
			if is_built(i):
				_selected = i
				break
	if not _cards.is_empty():
		_cards[_selected].grab_focus()
		_show(_selected)
		_scroll_to.call_deferred(_selected)
	refresh_extra()
	var music := get_node_or_null("/root/Music")
	if music:
		music.mode_song = music_key
		music.play_track(music_key)
		music.add_menu_sounds(self)


## The header: the mode's title art (or its name), tagline, driver and car,
## the mode line. (Nov 9: shared with the Connecticut Tour's map.)
func _build_header() -> void:
	var head_p := "res://assets/ui/menu/%s.png" % (title_art if title_art != "" else art)
	if ResourceLoader.exists(head_p):
		var head := TextureRect.new()
		head.texture = load(head_p)
		head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		head.position = Vector2(26, 6)
		head.size = Vector2(250, 112)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(head)
	else:
		# (The name in the title art's place, as big as fits before the
		# tagline: WheelBall until it has a logo.)
		var fs := 62
		while fs > 30 and PRUI.font("display").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 240.0:
			fs -= 2
		PRUI.label(self, title, fs, "display", PRUI.ORANGE).position = Vector2(40, 14 + (62 - fs) * 0.5)
	var tag := PRUI.label(self, tagline, 18, "heavy", Color(1, 1, 1, 0.75))
	tag.position = Vector2(290, 52)
	tag.size = Vector2(700, 26)
	var d := Roster.current()
	var who := PRUI.label(self, "%s  ·  %s" % [Roster.full_name(d).to_upper(), str(Garage.CARS[maxi(Garage.selected, 0)].name).to_upper()], 20, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	who.position = Vector2(960, 26)
	who.size = Vector2(610, 28)
	_extra = PRUI.label(self, "", 20, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_extra.position = Vector2(860, 58)
	_extra.size = Vector2(710, 28)


func refresh_extra() -> void:
	_extra.text = extra_text()


func _make_card(parent: Node, index: int) -> Button:
	var e: Dictionary = entries[index]
	var built := is_built(index)
	var b := PRUI.card(parent, CARD)
	var th := thumb_of(str(e.id))
	if th:
		var pic := PRUI.picture(b, th, Rect2(4, 4, CARD.x - 8, CARD.y - 8))
		pic.modulate = Color(0.55, 0.55, 0.6) if built else Color(0.25, 0.25, 0.3)
	var lg := TextureRect.new()
	lg.texture = logo_of(str(e.id))
	lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lg.position = Vector2(10, 8)
	lg.size = CARD - Vector2(20, 16)
	lg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not built:
		lg.modulate = Color(0.45, 0.45, 0.5)
	b.add_child(lg)
	if lg.texture == null:
		var n := PRUI.label(b, str(e.name).to_upper(), 18, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(8, 50)
		n.size = Vector2(CARD.x - 16, 30)
	var num := PRUI.label(b, str(index + 1), 16, "display", PRUI.AMBER)
	num.position = Vector2(10, 4)
	if not built:
		PRUI.tab(b, lock_text(index) if is_locked(index) else "COMING SOON", Vector2(CARD.x - 124, CARD.y - 30), 13)
	b.pressed.connect(func(): _try_start(index))
	b.focus_entered.connect(func(): _show(index))
	return b


func _scroll_to(index: int) -> void:
	await get_tree().process_frame
	_scroll.ensure_control_visible(_cards[index])


func _build_detail() -> void:
	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.position = Vector2(900, 120)
	_logo.size = Vector2(640, 340)
	add_child(_logo)
	var p := PRUI.panel(self, Rect2(820, 480, 750, 330), Color(0.04, 0.04, 0.05, 0.84), Color(1, 1, 1, 0.1))
	_count = PRUI.label(p, "", 15, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_count.position = Vector2(500, 14)
	_count.size = Vector2(230, 20)
	_name = PRUI.label(p, "", 40, "display")
	_name.position = Vector2(24, 12)
	_name.size = Vector2(700, 50)
	_name.clip_text = true
	_sub = PRUI.label(p, "", 22, "heavy", PRUI.AMBER)
	_sub.position = Vector2(26, 64)
	_info = PRUI.label(p, "", 19, "medium", Color(1, 1, 1, 0.88))
	_info.position = Vector2(26, 102)
	_info.size = Vector2(700, 150)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var go := Panel.new()
	go.position = Vector2(300, 264)
	go.size = Vector2(430, 50)
	go.add_theme_stylebox_override("panel", PRUI.box(PRUI.ORANGE, Color(1, 0.8, 0.5, 0.6), 1, PRUI.SKEW, 3))
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(go)
	_go = PRUI.label(go, "", 28, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_go.size = Vector2(430, 50)
	_go.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _show(index: int) -> void:
	_selected = index
	var e: Dictionary = entries[index]
	var built := is_built(index)
	var th := thumb_of(str(e.id))
	_bg.texture = th
	_bg.modulate = Color.WHITE if built else Color(0.4, 0.4, 0.45)
	_bg_logo.texture = null if th else logo_of(str(e.id))
	_logo.texture = logo_of(str(e.id))
	_logo.modulate = Color.WHITE if built else Color(0.6, 0.6, 0.65)
	_name.text = str(e.name).to_upper()
	_sub.text = str(e.get("sub", ""))
	_info.text = str(e.get("info", "")) if built else (lock_info(index) if is_locked(index) else "In the works.")
	_count.text = "%d OF %d" % [index + 1, entries.size()]
	_go.text = "PRESS A TO START  »" if built else (("IN THE FULL GAME" if lock_text(index) == "FULL GAME" else lock_text(index)) if is_locked(index) else "COMING SOON")


func _try_start(index: int) -> void:
	if not is_built(index):
		Music.play_sfx("deny")
		return
	_last[art] = index
	start(index)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(back_scene)
	elif extra_input(event):
		get_viewport().set_input_as_handled()
		refresh_extra()
		_show(_selected)


func _shade() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float l = smoothstep(0.6, 0.05, UV.x) * 0.88;
	float b = smoothstep(0.45, 1.0, UV.y) * 0.55;
	float t = smoothstep(0.16, 0.0, UV.y) * 0.7;
	COLOR = vec4(0.02, 0.02, 0.03, clamp(max(max(l, b), t), 0.0, 0.95));
}
"""
	m.shader = sh
	return m
