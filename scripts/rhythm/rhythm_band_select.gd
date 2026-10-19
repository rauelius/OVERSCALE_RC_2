extends Control
## Music Lounge's first screen (Oct 18, Rauel: "It should allow the player to
## pick a character. For the ones that don't have animations yet, just don't
## include them ... we can just use their 2D model here"): who leads the
## band. Only drivers with performer art (RhythmBand.available()) are shown,
## as portrait cards; the highlighted one plays guitar, big, on the left.
## A picks them (RhythmSession.lead_id) and goes on to the songs; B goes
## back to the main menu.

const CARD := Vector2(172, 210)   # (4 x 3 since the whole cast plays, Oct 18)
const PREVIEW_SCALE := 1.55

var _ids: Array = []
var _cards: Array[Button] = []
var _current := ""
var _preview: TextureRect
var _atlas: AtlasTexture
var _meta: Dictionary
var _name: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RhythmInput.ensure_actions()
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# The stage curtain behind, dimmed.
	var curtain := TextureRect.new()
	curtain.texture = load(RhythmBand.BACKDROP_TEX)
	curtain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	curtain.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.modulate = Color(0.45, 0.4, 0.5)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)

	PRUI.label(self, "MUSIC LOUNGE", 64, "display", Color.WHITE).position = Vector2(60, 28)
	PRUI.label(self, "WHO'S PLAYING?", 22, "heavy", PRUI.ORANGE).position = Vector2(64, 104)

	# The highlighted player, big, on a spotlight.
	var spot := ColorRect.new()
	spot.position = Vector2(60, 220)
	spot.size = Vector2(600, 560)
	spot.material = _spot_material()
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spot)
	_atlas = AtlasTexture.new()
	_preview = TextureRect.new()
	_preview.texture = _atlas
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_preview.position = Vector2(80, 250)
	_preview.size = Vector2(360, 300) * PREVIEW_SCALE
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)
	_name = PRUI.label(self, "", 44, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_name.position = Vector2(60, 730)
	_name.size = Vector2(600, 56)

	# The cards.
	_ids = RhythmBand.available()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(740, 150)
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	for id in _ids:
		_cards.append(_card(grid, str(id)))
	PRUI.hint_bar(self, [PRUI.A + ["Play as them"], PRUI.B + ["Main menu"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)
	if _ids.is_empty():
		return
	# Start on the last pick, else your driver, else the first.
	var start := _ids.find(RhythmSession.lead_id)
	if start < 0 or not Edition.driver_allowed(str(_ids[start])):
		start = _ids.find(str(Roster.current().get("id", "")))
	while start >= 0 and start < _ids.size() - 1 and not Edition.driver_allowed(str(_ids[start])):
		start += 1
	_cards[maxi(start, 0)].grab_focus()


func _card(parent: Node, id: String) -> Button:
	var d: Dictionary = Roster.driver(id)
	var b := PRUI.card(parent, CARD)
	var pic := PRUI.picture(b, Roster.art(d, "portrait"), Rect2(Vector2(4, 4), Vector2(CARD.x - 8, CARD.x - 8)))
	var n := PRUI.label(b, (str(d.first) if str(d.get("first", "")) != "" else str(d.last)).to_upper(), 22, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	n.position = Vector2(0, CARD.x + 2)
	n.size = Vector2(CARD.x, 36)
	b.focus_entered.connect(func(): _show(id))
	b.pressed.connect(func(): _pick(id))
	# The Demo's four drivers only (Oct 18); the rest still play in the band.
	if not Edition.driver_allowed(id):
		pic.modulate = Color(0.32, 0.32, 0.36)
		PRUI.tab(b, "FULL GAME", Vector2(CARD.x - 112, 6), 13)
	return b


func _show(id: String) -> void:
	if id == _current:
		return
	_current = id
	_meta = RhythmBand.DATA.DATA[id]
	_atlas.atlas = load("res://assets/rhythm/performers/%s.webp" % id)
	_t = 0.0
	_name.text = Roster.full_name(Roster.driver(id)).to_upper()
	_set_frame()


func _pick(id: String) -> void:
	if not Edition.driver_allowed(id):
		Music.play_sfx("deny")
		return
	RhythmSession.lead_id = id
	Music.play_sfx("car_select")
	get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)


func _process(delta: float) -> void:
	if _current == "":
		return
	_t += delta
	_set_frame()


## The strum loop, at its drawn speed.
func _set_frame() -> void:
	var m: Dictionary = _meta.moves.guitar_strum
	var cell := Vector2(float(_meta.cell[0]), float(_meta.cell[1]))
	var f := int(_t * float(m.fps)) % int(m.frames)
	_atlas.region = Rect2(Vector2(f * cell.x, int(m.row) * cell.y), cell)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(RhythmSession.MAIN_MENU)


## A soft spotlight on the floor behind the player.
func _spot_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(1.0, 1.6);
	float a = smoothstep(0.5, 0.0, length(p)) * 0.55;
	COLOR = vec4(1.0, 0.85, 0.6, a);
}
"""
	m.shader = sh
	return m
