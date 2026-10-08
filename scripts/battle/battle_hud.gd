class_name BattleHUD
extends CanvasLayer
## Battlesville's HUD (the doc's compact per-player display): health,
## turbo and special meters, the selected weapon and all ammo, how many
## opponents are left, a kill feed, big messages (3 2 1 GO / WRECKED /
## WINNER) and a red flash when you're hit.

var rig: BattleRig
var _health: ProgressBar
var _health_txt: Label
var _turbo: ProgressBar
var _special: ProgressBar
var _special_txt: Label
var _weapon: Label
var _ammo: Label
var _left: Label
var _feed: VBoxContainer
var _msg: Label
var _sub: Label
var _msg_t := 0.0
var _hint: Label
var _flash: ColorRect
var _jam: Label
var _root: Control


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 0.1, 0.05, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	PRUI.panel(_root, Rect2(24, 20, 420, 168), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	PRUI.label(_root, "HEALTH", 18, "heavy", PRUI.DIM).position = Vector2(46, 28)
	_health = _bar(Rect2(46, 52, 300, 26), Color(0.3, 0.9, 0.35))
	_health_txt = PRUI.label(_root, "100", 30, "display", Color.WHITE)
	_health_txt.position = Vector2(358, 42)
	PRUI.label(_root, "TURBO", 18, "heavy", PRUI.DIM).position = Vector2(46, 88)
	_turbo = _bar(Rect2(46, 112, 170, 14), Color(0.35, 0.65, 1.0))
	PRUI.label(_root, "SPECIAL", 18, "heavy", PRUI.DIM).position = Vector2(236, 88)
	_special = _bar(Rect2(236, 112, 170, 14), PRUI.AMBER)
	_special_txt = PRUI.label(_root, "", 18, "heavy", PRUI.AMBER)
	_special_txt.position = Vector2(46, 140)
	PRUI.panel(_root, Rect2(1176, 20, 400, 110), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_weapon = PRUI.label(_root, "GUN ONLY", 30, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_weapon.position = Vector2(1196, 26)
	_weapon.size = Vector2(360, 40)
	_ammo = PRUI.label(_root, "", 18, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo.position = Vector2(1196, 70)
	_ammo.size = Vector2(360, 26)
	_jam = PRUI.label(_root, "", 18, "heavy", Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	_jam.position = Vector2(1196, 96)
	_jam.size = Vector2(360, 26)
	_left = PRUI.label(_root, "", 30, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_left.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_left.offset_left = -300
	_left.offset_right = 300
	_left.offset_top = 20
	_left.offset_bottom = 60
	_feed = VBoxContainer.new()
	_feed.position = Vector2(1176, 150)
	_feed.size = Vector2(400, 200)
	_feed.add_theme_constant_override("separation", 2)
	_root.add_child(_feed)
	_msg = PRUI.label(_root, "", 76, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_msg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg.offset_left = -600
	_msg.offset_right = 600
	_msg.offset_top = 180
	_msg.offset_bottom = 270
	_sub = PRUI.label(_root, "", 28, "heavy", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sub.offset_left = -600
	_sub.offset_right = 600
	_sub.offset_top = 268
	_sub.offset_bottom = 310
	_hint = PRUI.label(_root, "", 20, "medium", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -760
	_hint.offset_right = 760
	_hint.offset_top = -44
	_hint.offset_bottom = -14


func _bar(r: Rect2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = r.position
	b.size = r.size
	b.max_value = 100.0
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	_root.add_child(b)
	return b


func watch(r: BattleRig) -> void:
	rig = r
	if rig and not rig.damaged.is_connected(_on_damaged):
		rig.damaged.connect(_on_damaged)


func _on_damaged(amount: float, _by: Node) -> void:
	_flash.color.a = clampf(0.12 + amount * 0.012, 0.12, 0.4)


func set_left(n: int) -> void:
	_left.text = "%d OPPONENT%s LEFT" % [n, "" if n == 1 else "S"] if n > 0 else ""


func set_hint(text: String) -> void:
	_hint.text = text


func feed(text: String, color := Color.WHITE) -> void:
	var l := PRUI.label(_feed, text, 20, "heavy", color, HORIZONTAL_ALIGNMENT_RIGHT)
	l.custom_minimum_size = Vector2(400, 24)
	var tw := l.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	while _feed.get_child_count() > 6:
		_feed.get_child(0).free()


func message(text: String, sub := "", color := Color.WHITE, seconds := 1.6) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_sub.text = sub
	_msg_t = seconds


func _process(delta: float) -> void:
	_flash.color.a = maxf(_flash.color.a - delta * 0.9, 0.0)
	if _msg_t > 0.0:
		_msg_t -= delta
		var a := clampf(_msg_t / 0.4, 0.0, 1.0)
		_msg.modulate.a = a
		_sub.modulate.a = a
		if _msg_t <= 0.0:
			_msg.text = ""
			_sub.text = ""
	if rig == null or not is_instance_valid(rig):
		return
	_health.value = rig.health
	_health_txt.text = str(int(ceil(rig.health)))
	var hc := Color(0.3, 0.9, 0.35) if rig.health > 50.0 else (PRUI.AMBER if rig.health > 25.0 else Color(1, 0.3, 0.2))
	(_health.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = hc
	_turbo.value = rig.car.boost
	_special.value = rig.special
	var sp := BattleSpecials.name_of(rig.car.driver_id)
	if rig.special_hold != null and is_instance_valid(rig.special_hold):
		_special_txt.text = "Y AGAIN: SWARM"
	elif rig.special >= 100.0:
		_special_txt.text = "Y  %s READY" % sp
		_special_txt.modulate.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.006))
	else:
		_special_txt.text = sp
		_special_txt.modulate.a = 0.5
	var w := rig.current_weapon()
	_weapon.text = BattleRig.NAMES[w] + "  x%d" % int(rig.ammo[w]) if w != "" else "GUN ONLY"
	var parts: Array[String] = []
	for k in BattleRig.WEAPONS:
		var n := int(rig.ammo[k])
		if n > 0:
			parts.append("%s %d" % [str(BattleRig.NAMES[k]).split(" ")[0], n])
	_ammo.text = "   ".join(parts) if not parts.is_empty() else "pick up weapon crates"
	_jam.text = "JAMMED" if rig.is_jammed() else ""
