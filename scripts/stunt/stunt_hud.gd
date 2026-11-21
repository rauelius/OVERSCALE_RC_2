class_name StuntHUD
extends CanvasLayer
## Basher Park's HUD: the run clock, banked score and target, the combo in
## progress (its tricks, base x multiplier), the S C A L E letters and
## laptops found, and big messages (LANDED +4,500 / CRASH). In a career run
## (Oct 15) a goals checklist under the letters (set_goals); in a
## competition no letters or laptops (set_collectibles(false)) and the
## medal lines in place of the target (set_target_text).

var _clock: Label
var _score: Label
var _target: Label
var _combo: Label
var _combo_pts: Label
var _letters: Array[Label] = []
var _laptops: Label
var _msg: Label
var _msg_t := 0.0
var _sub: Label
var _hint: Label
var _boost: ProgressBar
var _boost_txt: Label
var _man: Control
var _man_dot: ColorRect
var _lrow: HBoxContainer
var _goals: VBoxContainer
## The car (for the boost meter).
var car: RCCar
## (Nov 21, Rauel: Basher Park's HUD in racing's style) Racing's boost gauge,
## the driver's portrait bottom left (trick poses on a clean landing), the
## letters bigger on a panel, the laptops count in racing's digits.
var boost_meter: BoostHUD
var face: CharacterReactionHUD
var _letters_panel: Control
var _laptop_row: HBoxContainer
var _laptop_key := ""
var _last_pose := ""
const POSE_TIME := 1.5
const LAPTOP_H := 34.0
const FACE_W := 320.0
const WORD := "SCALE"   # (Oct 24, Rauel: was P-O-C-K-E-T)


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	PRUI.panel(root, Rect2(24, 20, 330, 120), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_clock = PRUI.label(root, "5:00", 64, "display", Color.WHITE)
	_clock.position = Vector2(44, 18)
	_score = PRUI.label(root, "0", 40, "heavy", PRUI.AMBER)
	_score.position = Vector2(190, 26)
	_target = PRUI.label(root, "", 20, "medium", PRUI.DIM)
	_target.position = Vector2(190, 76)
	_letters_panel = Control.new()
	_letters_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_letters_panel)
	PRUI.panel(_letters_panel, Rect2(1160, 20, 340, 120), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_lrow = HBoxContainer.new()
	_lrow.position = Vector2(1186, 18)
	_lrow.add_theme_constant_override("separation", 10)
	root.add_child(_lrow)
	for ch in WORD:
		var l := PRUI.label(_lrow, ch, 58, "display", Color(1, 1, 1, 0.22))
		_letters.append(l)
	_laptops = PRUI.label(root, "LAPTOPS", 20, "heavy", Color(0.5, 0.85, 1.0, 0.9))
	_laptops.position = Vector2(1190, 96)
	_laptop_row = HBoxContainer.new()
	_laptop_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_laptop_row.add_theme_constant_override("separation", -2)
	_laptop_row.position = Vector2(1290, 90)
	root.add_child(_laptop_row)
	# The career goals checklist (empty and hidden outside a career run).
	_goals = VBoxContainer.new()
	_goals.position = Vector2(1186, 122)
	_goals.add_theme_constant_override("separation", 2)
	_goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals.visible = false
	root.add_child(_goals)
	_combo = PRUI.label(root, "", 30, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_combo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_combo.offset_left = -700
	_combo.offset_right = 700
	_combo.offset_top = -190
	_combo.offset_bottom = -150
	_combo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combo_pts = PRUI.label(root, "", 44, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_combo_pts.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_combo_pts.offset_left = -400
	_combo_pts.offset_right = 400
	_combo_pts.offset_top = -140
	_combo_pts.offset_bottom = -90
	_msg = PRUI.label(root, "", 76, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_msg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg.offset_left = -600
	_msg.offset_right = 600
	_msg.offset_top = 180
	_msg.offset_bottom = 270
	_sub = PRUI.label(root, "", 28, "heavy", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sub.offset_left = -600
	_sub.offset_right = 600
	_sub.offset_top = 268
	_sub.offset_bottom = 310
	# Boost, bottom right (Oct 9, Rauel: "need a boost meter").
	var bp := Control.new()
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bp.offset_left = -410
	bp.offset_top = -152
	root.add_child(bp)
	_boost_txt = PRUI.label(bp, "BOOST", 18, "heavy", PRUI.DIM)
	_boost_txt.position = Vector2(20, 0)
	boost_meter = BoostHUD.new()
	boost_meter.width = 380.0
	boost_meter.position = Vector2(0, 24)
	bp.add_child(boost_meter)
	_boost = ProgressBar.new()
	_boost.position = Vector2(20, 34)
	_boost.size = Vector2(310, 22)
	_boost.max_value = 100.0
	_boost.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.35, 0.65, 1.0)
	fg.set_corner_radius_all(3)
	_boost.add_theme_stylebox_override("background", bg)
	_boost.add_theme_stylebox_override("fill", fg)
	bp.add_child(_boost)
	_boost.visible = false
	# The manual's balance meter, over the combo.
	_man = Control.new()
	_man.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_man.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_man.offset_left = -170
	_man.offset_right = 170
	_man.offset_top = -250
	_man.offset_bottom = -222
	_man.visible = false
	root.add_child(_man)
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.55)
	bar.size = Vector2(340, 14)
	bar.position = Vector2(0, 7)
	_man.add_child(bar)
	for x: float in [0.0, 300.0]:
		var red := ColorRect.new()
		red.color = Color(1, 0.3, 0.2, 0.75)
		red.size = Vector2(40, 14)
		red.position = Vector2(x, 7)
		_man.add_child(red)
	var mid := ColorRect.new()
	mid.color = Color(0.4, 1, 0.5, 0.6)
	mid.size = Vector2(4, 22)
	mid.position = Vector2(168, 3)
	_man.add_child(mid)
	_man_dot = ColorRect.new()
	_man_dot.color = Color.WHITE
	_man_dot.size = Vector2(10, 28)
	_man.add_child(_man_dot)
	var ml := PRUI.label(_man, "MANUAL  -  gas lifts, ease off drops", 15, "heavy", Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	ml.position = Vector2(0, -20)
	ml.size = Vector2(340, 20)
	_hint = PRUI.label(root, "", 20, "medium", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# (Nov 21) Between the portrait (left) and the boost gauge (right).
	_hint.offset_left = -450   # (the HUD is 1600 wide: x 350..1180)
	_hint.offset_right = 380
	_hint.offset_top = -84   # (three lines: the Oct 14 controls)
	_hint.offset_bottom = -8
	_hint.add_theme_font_size_override("font_size", 17)
	# The driver's portrait, bottom left (racing's frame).
	face = CharacterReactionHUD.new()
	face.name = "CharacterReactionHUD"
	face.full_body = true      # (Nov 21, Rauel: the whole body, 320 px)
	face.width = FACE_W
	root.add_child(face)
	face.visible = false
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.visible = false   # (Nov 21, Rauel: no tip line at the bottom any more, in every mode)


func set_clock(seconds: float) -> void:
	var s := maxi(int(ceil(seconds)), 0)
	_clock.text = "%d:%02d" % [s / 60, s % 60]
	_clock.add_theme_color_override("font_color", Color(1, 0.35, 0.25) if seconds < 30.0 else Color.WHITE)


func set_score(score: int, target: int) -> void:
	_score.text = _commas(score)
	_target.text = "TARGET %s" % _commas(target) if score < target else "TARGET BEATEN!"


func set_combo(base: int, mult: int, names: Array) -> void:
	if names.is_empty():
		_combo.text = ""
		_combo_pts.text = ""
		return
	_combo.text = " + ".join(names)
	_combo_pts.text = "%s  x%d" % [_commas(base), mult]


func set_letters(found: Array) -> void:
	for i in _letters.size():
		var on: bool = WORD[i] in found
		_letters[i].add_theme_color_override("font_color", PRUI.ORANGE if on else Color(1, 1, 1, 0.22))
		# (Nov 21) A found letter glows.
		_letters[i].add_theme_color_override("font_outline_color", Color(1.0, 0.55, 0.1, 0.55) if on else Color(0, 0, 0, 0.5))
		_letters[i].add_theme_constant_override("outline_size", 12 if on else 6)


## Laptops found, of the park's `total` (counted from the park).
func set_laptops(n: int, total := -1) -> void:
	var key := "%d/%d" % [n, total] if total > 0 else str(n)
	_laptops.text = "LAPTOPS"
	if key == _laptop_key:
		return
	_laptop_key = key
	for c in _laptop_row.get_children():
		_laptop_row.remove_child(c)
		c.queue_free()
	for ch in key:
		var p := "res://assets/ui/hud/digits/%s.png" % ("slash" if ch == "/" else ch)
		if not ResourceLoader.exists(p):
			continue
		var tex := load(p) as Texture2D
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(LAPTOP_H * float(tex.get_width()) / float(tex.get_height()), LAPTOP_H)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_laptop_row.add_child(r)


## (Nov 21) The portrait follows this driver (call once the car's in).
func set_driver(id: String) -> void:
	face.set_character(id)


## A clean landing with tricks: a pose (a different one each time), or
## racing's happy / laughing faces until the pose art is in.
func face_pose() -> void:
	if face == null or not face.visible:
		return
	var keys: Array = []
	for k in ReactionArt.POSES:
		if ReactionArt.has_sheet(k):
			keys.append(k)
	if keys.is_empty():
		keys = ["happy", "laughing"]
	if keys.size() > 1:
		keys.erase(_last_pose)
	_last_pose = str(keys.pick_random())
	face.show_custom(_last_pose, POSE_TIME)


## A combo lost: worried for a sloppy landing, hit for a bail or crash.
func face_lost(reason: String) -> void:
	if face == null or not face.visible:
		return
	if reason.contains("LANDING"):
		face.show_custom("worried", 1.2, false)
	elif reason != "RESET":
		face.show_hit()


## The target line under the score, as given (a competition's medal lines).
func set_target_text(text: String) -> void:
	_target.text = text


## Letters and laptops shown (off in a competition: no collectibles).
func set_collectibles(on: bool) -> void:
	_lrow.visible = on
	_laptops.visible = on
	_laptop_row.visible = on
	_letters_panel.visible = on


## The career checklist, or a competition's medal lines: [[text, done],
## ...] (empty: hidden).
func set_goals(lines: Array) -> void:
	for c in _goals.get_children():
		c.queue_free()
	_goals.visible = not lines.is_empty()
	# (The checklist has the laptops line: the separate one makes way.)
	_laptops.visible = lines.is_empty() and _lrow.visible
	_laptop_row.visible = _laptops.visible
	_goals.position.y = (148.0 if _lrow.visible else 24.0) if _goals.visible else 148.0
	for ln in lines:
		var done := bool(ln[1])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_goals.add_child(row)
		var box := Panel.new()
		box.custom_minimum_size = Vector2(16, 16)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_stylebox_override("panel", PRUI.box(PRUI.ORANGE if done else Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.55), 2, 0.0, 2))
		row.add_child(box)
		PRUI.label(row, str(ln[0]), 19, "heavy", PRUI.ORANGE if done else Color(1, 1, 1, 0.82))


func set_manual(active: bool, balance: float) -> void:
	_man.visible = active
	if active:
		# (Positive balance = tipping back: shown to the right.)
		_man_dot.position = Vector2(165.0 + clampf(balance, -1.0, 1.0) * 165.0, 0)


func set_hint(text: String) -> void:
	_hint.text = text


func message(text: String, sub := "", color := Color.WHITE, seconds := 1.6) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_sub.text = sub
	_msg_t = seconds


func _process(delta: float) -> void:
	if car and is_instance_valid(car):
		_boost.value = car.boost
		boost_meter.set_boost(car.boost)
		boost_meter.boosting = car.is_boosting
		var full := car.boost >= 99.9
		(_boost.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.5, 0.85, 1.0) if full else Color(0.35, 0.65, 1.0)
		_boost_txt.text = "BOOST  %d" % int(car.boost) if not car.is_boosting else "BOOSTING"
	if _msg_t > 0.0:
		_msg_t -= delta
		var a := clampf(_msg_t / 0.4, 0.0, 1.0)
		_msg.modulate.a = a
		_sub.modulate.a = a
		if _msg_t <= 0.0:
			_msg.text = ""
			_sub.text = ""


static func _commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
