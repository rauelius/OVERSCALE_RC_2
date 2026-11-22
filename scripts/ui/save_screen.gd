class_name SaveScreen
extends Node3D
## (Nov 22, Rauel: design/nov22-save-slots.md) The save screen, built in 3D
## in the game (Q13). Our own design, in the spirit of Rauel's sketch:
## - a baby-blue bar with the game's title scrolling in dark-blue pixel
##   letters (Q16);
## - the info box for the selected save: name, total % and play time
##   (Q17/Q21);
## - two glass eggs with cubes floating inside (decoration, Q14);
## - nine orbs, one per save: used ones glow with their number, empty ones
##   are dim glass, the loaded one has a ring (Q15);
## - the Cresponia Story Works logo, lower right.
## A on an orb: LOAD / COPY / DELETE / RENAME / CANCEL (Q20), or a new save
## on an empty one (Q18). Copy goes to empty orbs only (Q23). Delete asks
## once, NO first (Q25). Names: our own keyboard, A-Z, 0-9 and space, 9 at
## most (Q27/Q28). B goes back to the menu when a save is loaded (Q11).
## Music: "saves" (Rauel's song, Q37). The menu's sounds (Q36).

const SCENE := "res://scenes/save_screen.tscn"
const Slots := preload("res://scripts/save_slots.gd")   # (Nov 22: the save slots)
const MENU := "res://scenes/menu.tscn"
const PIXEL := preload("res://assets/fonts/pixel/PressStart2P-Regular.ttf")
const LOGO := "res://assets/ui/logos/cresponia_story_works.png"
const BABY_BLUE := Color(0.62, 0.86, 1.0)
const DARK_BLUE := Color(0.05, 0.12, 0.42)
const ORB_ON := Color(0.25, 0.95, 0.75)
const ORB_LOADED := Color(1.0, 0.72, 0.2)
const INFO_YELLOW := Color(1.0, 0.86, 0.25)
const SPACING := 1.0
const KEYS := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
	"N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
	"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "SPACE", "DEL", "OK"]

var sel := 0
var mode := "orbs"         # orbs, actions, copy, confirm, keyboard
var _copy_from := 0
var _kb_slot := 0
var _kb_rename := false
var _kb_forced := false     # (Save 1 from the old progress must be named, Q3)
var _kb_text := ""
var _t := 0.0

var _orbs: Array[MeshInstance3D] = []
var _orb_mats: Array[StandardMaterial3D] = []
var _orb_nums: Array[Label3D] = []
var _ring: MeshInstance3D
var _cubes: Array[Node3D] = []
var _title: Label
var _title_vp: SubViewport
var _info_vp: SubViewport
var _quads: Array[MeshInstance3D] = []
var _info_name: Label
var _info_line: Label
var _info_small: Label
var _ui: Control
var _hints: HBoxContainer
var _popup: Control
var _kb: Control
var _kb_label: Label


## Where startup goes after the logo and graphics prep (Q5): this screen when
## no save is loaded (or Save 1 needs its name), else the main menu.
static func after_boot() -> String:
	return SCENE if Slots.needs_screen() else MENU


func _ready() -> void:
	get_viewport().physics_object_picking = true
	_build_world()
	_build_ui()
	Music.play_track("saves")
	var cur := Slots.current()
	sel = cur - 1 if Slots.used(cur) else 0
	_refresh()
	if must_name():
		_open_keyboard(cur, true, true)


## (Q3) Save 1, made from the progress already on the computer, still needs
## its name: the keyboard opens at once and can't be cancelled.
static func must_name() -> bool:
	var cur := Slots.current()
	return Slots.used(cur) and bool(Slots.meta(cur).get("needs_name", false))


# ------------------------------------------------------------ the 3D scene
func _mat(col: Color, metal := 0.0, rough := 0.5, emit := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.62)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 0.5, 5)
	fill.omni_range = 14.0
	fill.light_energy = 0.8
	fill.light_color = Color(0.75, 0.85, 1.0)
	add_child(fill)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 10)
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	_build_stars()
	var chrome := _mat(Color(0.78, 0.8, 0.84), 0.9, 0.22)
	var dark_chrome := _mat(Color(0.32, 0.34, 0.4), 0.85, 0.3)
	# The housing: a chrome plate behind everything and a dish under the orbs.
	var plate := BoxMesh.new()
	plate.size = Vector3(11.6, 6.6, 0.25)
	_mesh(plate, dark_chrome, Vector3(0, -0.05, -0.9))
	var dish := CylinderMesh.new()
	dish.top_radius = 2.05
	dish.bottom_radius = 2.2
	dish.height = 0.22
	var d := _mesh(dish, chrome, Vector3(0, -1.25, -0.55))
	d.rotation_degrees.x = 90
	# The title bar: a baby-blue capsule lying on its side (Q16).
	var bar := CapsuleMesh.new()
	bar.radius = 0.42
	bar.height = 8.2
	var b := _mesh(bar, _mat(BABY_BLUE, 0.1, 0.25, BABY_BLUE, 0.35), Vector3(0, 2.92, -0.3))
	b.rotation_degrees.z = 90
	var rim := CapsuleMesh.new()
	rim.radius = 0.5
	rim.height = 8.4
	var r := _mesh(rim, chrome, Vector3(0, 2.92, -0.48))
	r.rotation_degrees.z = 90
	_title_vp = SubViewport.new()
	_title_vp.size = Vector2i(1500, 80)
	_title_vp.transparent_bg = true
	add_child(_title_vp)
	_title = Label.new()
	_title.add_theme_font_override("font", PIXEL)
	_title.add_theme_font_size_override("font_size", 44)
	_title.add_theme_color_override("font_color", DARK_BLUE)
	_title.text = "OVERSCALE RC - %s" % _platform()
	_title.position = Vector2(1500, 16)
	_title_vp.add_child(_title)
	_screen_quad(_title_vp, Vector2(7.5, 0.4), Vector3(0, 2.92, 0.14))
	# The info box (Q17): a dark grid screen in a chrome frame.
	var frame := BoxMesh.new()
	frame.size = Vector3(6.7, 1.95, 0.2)
	_mesh(frame, chrome, Vector3(0, 1.45, -0.45))
	var screen := QuadMesh.new()
	screen.size = Vector2(6.3, 1.6)
	var grid := ShaderMaterial.new()
	grid.shader = _grid_shader()
	_mesh(screen, grid, Vector3(0, 1.45, -0.33))
	var info_vp := SubViewport.new()
	info_vp.size = Vector2i(1260, 320)
	info_vp.transparent_bg = true
	add_child(info_vp)
	_info_vp = info_vp
	_info_name = _px(info_vp, 52, INFO_YELLOW, Vector2(0, 38))
	_info_line = _px(info_vp, 34, Color(0.6, 1.0, 0.75), Vector2(0, 140))
	_info_small = _px(info_vp, 22, Color(0.6, 0.85, 1.0), Vector2(0, 222))
	_screen_quad(info_vp, Vector2(6.3, 1.6), Vector3(0, 1.45, -0.31))
	# The eggs (Q14): glass shells with cubes floating inside.
	for side in [-1.0, 1.0]:
		var rim2 := TorusMesh.new()
		rim2.inner_radius = 1.25
		rim2.outer_radius = 1.5
		var tr := _mesh(rim2, chrome, Vector3(4.15 * side, -1.15, -0.6))
		tr.rotation_degrees.x = 90
		var egg := SphereMesh.new()
		egg.radius = 1.0
		egg.height = 2.0
		var glass := _mat(Color(0.86, 0.92, 0.72, 0.38), 0.2, 0.08)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.rim_enabled = true
		glass.rim = 0.7
		var e := _mesh(egg, glass, Vector3(4.15 * side, -1.1, -0.2))
		e.scale = Vector3(1.0, 1.28, 1.0)
		for k in 2:
			var cube := BoxMesh.new()
			cube.size = Vector3.ONE * (0.55 if k == 0 else 0.34)
			var c := _mesh(cube, _mat(Color(0.86, 0.8, 0.62), 0.0, 0.55), Vector3(4.15 * side + (0.18 if k else -0.1), -1.1 + (0.45 if k else -0.15), -0.2))
			c.set_meta("base", c.position)
			c.set_meta("seed", float(k) * 1.7 + side)
			_cubes.append(c)
	# The nine orbs (Q15), three by three on the dish.
	for i in Slots.SLOTS:
		var orb := SphereMesh.new()
		orb.radius = 0.36
		orb.height = 0.72
		var m := _mat(Color(0.3, 0.36, 0.42, 0.55), 0.3, 0.12)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.rim_enabled = true
		m.rim = 0.5
		var pos := Vector3((i % 3 - 1) * SPACING, -0.25 - int(i / 3) * SPACING, -0.15)
		var o := _mesh(orb, m, pos)
		_orbs.append(o)
		_orb_mats.append(m)
		var num := Label3D.new()
		num.font = PIXEL
		num.font_size = 64
		num.pixel_size = 0.004
		num.text = str(i + 1)
		num.position = pos + Vector3(0, 0, 0.38)
		num.outline_size = 10
		num.outline_modulate = Color(0, 0, 0, 0.6)
		add_child(num)
		_orb_nums.append(num)
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.4
		cs.shape = sph
		area.add_child(cs)
		area.position = pos
		area.input_ray_pickable = true
		add_child(area)
		var idx := i
		area.mouse_entered.connect(func(): if mode == "orbs" or mode == "copy": _select(idx))
		area.input_event.connect(func(_c, ev, _p, _n, _s):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and (mode == "orbs" or mode == "copy"):
				_select(idx)
				_accept())
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.49
	_ring = _mesh(ring, _mat(ORB_LOADED, 0.6, 0.3, ORB_LOADED, 1.6), Vector3.ZERO)
	_ring.rotation_degrees.x = 90
	# The Cresponia Story Works logo, lower right.
	if ResourceLoader.exists(LOGO):
		var s := Sprite3D.new()
		s.texture = load(LOGO)
		s.pixel_size = 1.1 / maxf(1.0, float(s.texture.get_width()))
		s.position = Vector3(5.15, -2.75, 0.1)
		add_child(s)


func _platform() -> String:
	return "LINUX" if OS.get_name() == "Linux" else ("ANDROID" if OS.has_feature("android") else "WINDOWS")


func _px(parent: Node, size: int, col: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", PIXEL)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1260, size + 20)
	l.position = pos
	parent.add_child(l)
	return l


func _screen_quad(vp: SubViewport, size: Vector2, pos: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = vp.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_quads.append(_mesh(q, m, pos))


func _grid_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 g = fract(UV * vec2(36.0, 9.0));
	float line = step(g.x, 0.04) + step(g.y, 0.08);
	vec3 base = vec3(0.01, 0.04, 0.08);
	ALBEDO = mix(base, vec3(0.05, 0.42, 0.28), clamp(line, 0.0, 1.0) * 0.55);
}
"""
	return s


func _build_stars() -> void:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * 140.0);
	vec2 f = fract(UV * 140.0) - 0.5;
	float h = hash(cell);
	float star = step(0.985, h) * smoothstep(0.18, 0.0, length(f));
	float tw = 0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 40.0);
	ALBEDO = vec3(0.0, 0.0, 0.02) + vec3(star * tw);
}
"""
	var m := ShaderMaterial.new()
	m.shader = s
	var q := QuadMesh.new()
	q.size = Vector2(60, 34)
	_mesh(q, m, Vector3(0, 0, -14))


# ------------------------------------------------------------ the 2D parts
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_hints = PRUI.hint_bar(_ui, [PRUI.A + ["Select"], PRUI.B + ["Back"]])


func _set_hints(items: Array) -> void:
	if _hints:
		_hints.queue_free()
	_hints = PRUI.hint_bar(_ui, items)


func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


## A small panel of menu buttons; `items` = [[text, callable], ...].
func _button_panel(title: String, items: Array, focus := 0, pos := Vector2(1060, 300), width := 320.0) -> void:
	_close_popup()
	_popup = PRUI.panel(_ui, Rect2(pos, Vector2(width, 70 + items.size() * 64)))
	var t := PRUI.label(_popup, title, 22, "heavy", PRUI.AMBER)
	t.position = Vector2(18, 12)
	var v := VBoxContainer.new()
	v.position = Vector2(10, 52)
	_popup.add_child(v)
	var first: Button = null
	for i in items.size():
		var b := PRUI.menu_button(v, str(items[i][0]), 300.0)
		b.custom_minimum_size = Vector2(300, 58)
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(items[i][1])
		if i == focus:
			first = b
	Music.add_menu_sounds(_popup)
	if first:
		first.grab_focus.call_deferred()


# ------------------------------------------------------------ showing
func _refresh() -> void:
	var cur := Slots.current()
	for i in Slots.SLOTS:
		var n := i + 1
		var m := _orb_mats[i]
		if Slots.used(n):
			var col := ORB_LOADED if n == cur else ORB_ON
			m.albedo_color = Color(col.r, col.g, col.b, 0.92)
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 1.4
			_orb_nums[i].modulate = Color(1, 1, 1, 1)
		else:
			m.albedo_color = Color(0.3, 0.36, 0.42, 0.45)
			m.emission_enabled = false
			_orb_nums[i].modulate = Color(1, 1, 1, 0.3)
	_ring.visible = Slots.used(cur)
	if _ring.visible:
		_ring.position = _orbs[cur - 1].position + Vector3(0, 0, 0.02)
	_show_info()


func _show_info() -> void:
	var n := sel + 1
	if mode == "copy":
		_info_name.text = "COPY %s" % Slots.name_of(_copy_from)
		_info_line.text = "PICK AN EMPTY ORB"
		_info_small.text = "B: CANCEL"
	elif Slots.used(n):
		var m := Slots.meta(n)
		var nm := str(m.get("name", ""))
		_info_name.text = nm if nm != "" else "SAVE %d" % n
		_info_line.text = "%d%% COMPLETE" % int(roundf(float(Slots.percent_now() if n == Slots.current() else m.get("percent", 0.0))))
		_info_small.text = "PLAY TIME %s%s" % [Slots.clock(Slots.play_time(n)), "  -  LOADED" if n == Slots.current() else ""]
	else:
		_info_name.text = "EMPTY SLOT"
		_info_line.text = "A: NEW SAVE"
		_info_small.text = "SLOT %d" % n


func _select(i: int) -> void:
	if i == sel:
		return
	sel = i
	Music._click(Music._ui_move)
	_show_info()


# ------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if mode == "leaving":
		return
	if mode == "keyboard" or mode == "actions" or mode == "confirm":
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_back()
		return
	var c := sel % 3
	var r := sel / 3
	if event.is_action_pressed("ui_left"):
		_select(r * 3 + posmod(c - 1, 3))
	elif event.is_action_pressed("ui_right"):
		_select(r * 3 + posmod(c + 1, 3))
	elif event.is_action_pressed("ui_up"):
		_select(posmod(r - 1, 3) * 3 + c)
	elif event.is_action_pressed("ui_down"):
		_select(posmod(r + 1, 3) * 3 + c)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_accept()
		return
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	else:
		return
	get_viewport().set_input_as_handled()


func _accept() -> void:
	var n := sel + 1
	if mode == "copy":
		if Slots.used(n):
			return   # (empty orbs only, Q23)
		Music._click(Music._ui_confirm)
		Slots.copy(_copy_from, n)
		mode = "orbs"
		_set_hints([PRUI.A + ["Select"], PRUI.B + ["Back"]])
		_refresh()
		return
	Music._click(Music._ui_confirm)
	if not Slots.used(n):
		_open_keyboard(n, false, false)
		return
	mode = "actions"
	var y := 250.0 + float(sel / 3) * 70.0
	_button_panel("SAVE %d: %s" % [n, Slots.name_of(n)], [
		["Load", func(): _load(n)],
		["Copy", func(): _start_copy(n)],
		["Delete", func(): _ask_delete(n)],
		["Rename", func(): _open_keyboard(n, true, false)],
		["Cancel", func(): _back()],
	], 0, Vector2(1080, y))


func _back() -> void:
	match mode:
		"actions", "confirm":
			_close_popup()
			mode = "orbs"
			_show_info()
		"copy":
			mode = "orbs"
			_set_hints([PRUI.A + ["Select"], PRUI.B + ["Back"]])
			_show_info()
		"keyboard":
			if _kb_text != "" or _kb_forced:
				_kb_key("DEL")
			else:
				_close_keyboard()
		_:
			var cur := Slots.current()
			if Slots.used(cur) and not bool(Slots.meta(cur).get("needs_name", false)):
				_go(MENU)   # (Q11)


func _load(n: int) -> void:
	_close_popup()
	if Slots.load_slot(n):
		_leave(n)


func _leave(n: int) -> void:
	Slots.just_loaded = Slots.name_of(n)   # (Q12: the menu flashes it)
	_go(MENU)


## (Nov 22 fix: Rauel's game crashed on Linux backing out of this screen)
## Leaves calmly: no more input, the two screens' live pictures (title and
## info, drawn by SubViewports) taken off their quads and stopped, mouse
## picking off, then the next scene a frame later.
func _go(path: String) -> void:
	if mode == "leaving":
		return
	mode = "leaving"
	_close_popup()
	for q in _quads:
		(q.material_override as StandardMaterial3D).albedo_texture = null
	for vp in [_title_vp, _info_vp]:
		if vp:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_viewport().physics_object_picking = false
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(path)


func _start_copy(n: int) -> void:
	_close_popup()
	_copy_from = n
	mode = "copy"
	_set_hints([PRUI.A + ["Copy here"], PRUI.B + ["Cancel"]])
	_show_info()


func _ask_delete(n: int) -> void:
	mode = "confirm"
	_button_panel("DELETE %s? THIS CAN'T BE UNDONE." % Slots.name_of(n), [
		["No", func(): _back()],
		["Yes", func():
			_close_popup()
			mode = "orbs"
			Slots.delete(n)
			_refresh()],
	], 0, Vector2(520, 360), 560.0)   # (Q25: NO is selected)


# ------------------------------------------------------------ the keyboard
func _open_keyboard(n: int, rename: bool, forced: bool) -> void:
	_close_popup()
	mode = "keyboard"
	_kb_slot = n
	_kb_rename = rename
	_kb_forced = forced
	_kb_text = Slots.name_of(n) if rename and not forced else ""
	_kb = PRUI.panel(_ui, Rect2(380, 190, 840, 560), Color(0.03, 0.05, 0.1, 0.96), Color(0.6, 0.85, 1.0, 0.5))
	var t := PRUI.label(_kb, "NAME YOUR SAVE" if not rename or forced else "RENAME SAVE %d" % n, 30, "heavy", PRUI.AMBER)
	t.position = Vector2(28, 18)
	_kb_label = Label.new()
	_kb_label.add_theme_font_override("font", PIXEL)
	_kb_label.add_theme_font_size_override("font_size", 40)
	_kb_label.add_theme_color_override("font_color", INFO_YELLOW)
	_kb_label.position = Vector2(28, 80)
	_kb.add_child(_kb_label)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(28, 160)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_kb.add_child(grid)
	var first: Button = null
	for k in KEYS:
		var b := Button.new()
		b.text = k if k.length() == 1 else k
		b.custom_minimum_size = Vector2(92 if k.length() == 1 else 92, 64)
		b.add_theme_font_override("font", PIXEL)
		b.add_theme_font_size_override("font_size", 22 if k.length() == 1 else 14)
		b.add_theme_stylebox_override("normal", PRUI.box(Color(0.1, 0.14, 0.22), Color(1, 1, 1, 0.12), 2))
		b.add_theme_stylebox_override("focus", PRUI.box(PRUI.ORANGE, Color(1, 0.85, 0.5), 2))
		b.add_theme_stylebox_override("hover", PRUI.box(PRUI.ORANGE, Color(1, 0.85, 0.5), 2))
		b.add_theme_stylebox_override("pressed", PRUI.box(PRUI.AMBER, Color(1, 0.85, 0.5), 2))
		var key: String = k
		b.pressed.connect(func(): _kb_key(key))
		b.mouse_entered.connect(func(): b.grab_focus())
		grid.add_child(b)
		if first == null:
			first = b
	Music.add_menu_sounds(_kb)
	_kb_show()
	_set_hints([PRUI.A + ["Type"], PRUI.B + ["Delete" if _kb_forced else "Delete / Cancel"]])
	first.grab_focus.call_deferred()


func _kb_show() -> void:
	var shown := _kb_text
	while shown.length() < Slots.NAME_MAX:
		shown += "_"
	_kb_label.text = shown


func _kb_key(k: String) -> void:
	match k:
		"DEL":
			_kb_text = _kb_text.left(maxi(_kb_text.length() - 1, 0))
		"SPACE":
			if _kb_text.length() < Slots.NAME_MAX and _kb_text != "":
				_kb_text += " "
		"OK":
			_kb_done()
			return
		_:
			if _kb_text.length() < Slots.NAME_MAX:
				_kb_text += k
	_kb_show()


func _kb_done() -> void:
	var n := _kb_slot
	if _kb_rename or _kb_forced:
		Slots.rename(n, _kb_text)
		_close_keyboard()
		if _kb_forced:
			_leave(n)
		return
	_close_keyboard()
	if Slots.create(n, _kb_text):
		_leave(n)


func _close_keyboard() -> void:
	if _kb:
		_kb.queue_free()
		_kb = null
	mode = "orbs"
	_set_hints([PRUI.A + ["Select"], PRUI.B + ["Back"]])
	_refresh()


# ------------------------------------------------------------ motion
func _process(delta: float) -> void:
	_t += delta
	if _title:
		_title.position.x -= 220.0 * delta
		if _title.position.x < -_title.size.x:
			_title.position.x = float(_title_vp.size.x)
	for c in _cubes:
		var base: Vector3 = c.get_meta("base")
		var s: float = c.get_meta("seed")
		c.position = base + Vector3(sin(_t * 0.7 + s) * 0.12, sin(_t * 0.9 + s * 2.0) * 0.16, cos(_t * 0.6 + s) * 0.1)
		c.rotation = Vector3(_t * 0.4 + s, _t * 0.55 + s * 0.5, _t * 0.3)
	for i in _orbs.size():
		var target := 1.18 + sin(_t * 5.0) * 0.04 if i == sel else 1.0
		var sc := lerpf(_orbs[i].scale.x, target, 1.0 - exp(-10.0 * delta))
		_orbs[i].scale = Vector3.ONE * sc
		_orb_nums[i].scale = Vector3.ONE * sc
