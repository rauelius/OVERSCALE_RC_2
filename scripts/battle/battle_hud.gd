class_name BattleHUD
extends CanvasLayer
## Battlesville's HUD (the doc's compact per-player display): health,
## turbo and special meters, lives, the selected weapon and all ammo, how
## many opponents are left, a kill feed, big messages (3 2 1 FIGHT /
## WRECKED / WINNER) and a red flash when you're hit.
## Roles: "full" (one player: everything), "player" (one split-screen
## view: that player's meters, flash and their own messages), "shared"
## (split screen, full screen on top: the countdown, the feed, the result).
## Everything is anchored, so it fits any view.

var rig: BattleRig
var role := "full"
var _health: ProgressBar
var _health_txt: Label
var _turbo: ProgressBar
var _special: ProgressBar
var _special_txt: Label
var _lives: Label
var _weapon: Label
var _ammo: Label
var _jam: Label
var _heat: ProgressBar
var _heat_txt: Label
var _left: Label
var _feed: VBoxContainer
var _msg: Label
var _sub: Label
var _msg_t := 0.0
var _hint: Label
var _flash: ColorRect
var _root: Control
var _meters: Control
var _weapons: Control


func _ready() -> void:
	layer = 5 if role != "shared" else 6
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 0.1, 0.05, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	# Meters, top left.
	_meters = Control.new()
	_meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meters.position = Vector2(24, 20)
	_root.add_child(_meters)
	PRUI.panel(_meters, Rect2(0, 0, 420, 194), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	PRUI.label(_meters, "HEALTH", 18, "heavy", PRUI.DIM).position = Vector2(22, 8)
	_health = _bar(_meters, Rect2(22, 32, 300, 26), Color(0.3, 0.9, 0.35))
	_health_txt = PRUI.label(_meters, "100", 30, "display", Color.WHITE)
	_health_txt.position = Vector2(334, 22)
	PRUI.label(_meters, "TURBO", 18, "heavy", PRUI.DIM).position = Vector2(22, 68)
	_turbo = _bar(_meters, Rect2(22, 92, 170, 14), Color(0.35, 0.65, 1.0))
	PRUI.label(_meters, "SPECIAL", 18, "heavy", PRUI.DIM).position = Vector2(212, 68)
	_special = _bar(_meters, Rect2(212, 92, 170, 14), PRUI.AMBER)
	_special_txt = PRUI.label(_meters, "", 18, "heavy", PRUI.AMBER)
	_special_txt.position = Vector2(22, 118)
	_lives = PRUI.label(_meters, "", 22, "heavy", Color(1, 0.55, 0.5))
	_lives.position = Vector2(22, 150)
	# Weapons, top right.
	_weapons = Control.new()
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_weapons.offset_left = -424
	_weapons.offset_top = 20
	_root.add_child(_weapons)
	PRUI.panel(_weapons, Rect2(0, 0, 400, 140), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_weapon = PRUI.label(_weapons, "GUN ONLY", 30, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_weapon.position = Vector2(20, 6)
	_weapon.size = Vector2(360, 40)
	_ammo = PRUI.label(_weapons, "", 18, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo.position = Vector2(20, 50)
	_ammo.size = Vector2(360, 26)
	_jam = PRUI.label(_weapons, "", 18, "heavy", Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	_jam.position = Vector2(20, 76)
	_jam.size = Vector2(360, 26)
	# The machine gun's heat.
	_heat_txt = PRUI.label(_weapons, "GUN", 18, "heavy", PRUI.DIM)
	_heat_txt.position = Vector2(30, 104)
	_heat = _bar(_weapons, Rect2(160, 110, 210, 14), Color(1.0, 0.6, 0.15))
	_left = PRUI.label(_root, "", 30, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_left.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_left.offset_left = -300
	_left.offset_right = 300
	_left.offset_top = 20
	_left.offset_bottom = 60
	_feed = VBoxContainer.new()
	_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_feed.offset_left = -424
	_feed.offset_right = -24
	_feed.offset_top = 176
	_feed.add_theme_constant_override("separation", 2)
	_root.add_child(_feed)
	_msg = PRUI.label(_root, "", 76, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_msg.set_anchors_preset(Control.PRESET_CENTER)
	_msg.offset_left = -700
	_msg.offset_right = 700
	_msg.offset_top = -190
	_msg.offset_bottom = -100
	_sub = PRUI.label(_root, "", 28, "heavy", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_sub.set_anchors_preset(Control.PRESET_CENTER)
	_sub.offset_left = -700
	_sub.offset_right = 700
	_sub.offset_top = -100
	_sub.offset_bottom = -60
	_hint = PRUI.label(_root, "", 20, "medium", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -760
	_hint.offset_right = 760
	_hint.offset_top = -44
	_hint.offset_bottom = -14
	if role == "shared":
		_meters.visible = false
		_weapons.visible = false
		_flash.visible = false
	elif role == "player":
		_feed.visible = false
		_hint.visible = false


func _bar(parent: Control, r: Rect2, col: Color) -> ProgressBar:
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
	parent.add_child(b)
	return b


func watch(r: BattleRig) -> void:
	if rig and is_instance_valid(rig) and rig.damaged.is_connected(_on_damaged):
		rig.damaged.disconnect(_on_damaged)
	rig = r
	if rig and not rig.damaged.is_connected(_on_damaged):
		rig.damaged.connect(_on_damaged)


func _on_damaged(amount: float, _by: Node) -> void:
	_flash.color.a = clampf(0.12 + amount * 0.012, 0.12, 0.4)


func set_left(n: int) -> void:
	_left.text = ("%d OPPONENT%s LEFT" % [n, "" if n == 1 else "S"]) if n > 0 else ""


func set_left_text(t: String) -> void:
	_left.text = t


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
	if rig == null or not is_instance_valid(rig) or role == "shared":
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
	_lives.text = ("LIVES %d" % rig.lives) if rig.max_lives > 1 else ""
	var w := rig.current_weapon()
	_weapon.text = (str(BattleRig.NAMES[w]) + "  x%d" % int(rig.ammo[w])) if w != "" else "GUN ONLY"
	var parts: Array[String] = []
	for k in BattleRig.WEAPONS:
		var n := int(rig.ammo[k])
		if n > 0:
			parts.append("%s %d" % [str(BattleRig.NAMES[k]).split(" ")[0], n])
	_ammo.text = "   ".join(parts) if not parts.is_empty() else "pick up weapon crates"
	_jam.text = "JAMMED" if rig.is_jammed() else ""
	_heat.value = rig.heat * 100.0
	var hot := Color(1.0, 0.25, 0.1) if rig.overheated else Color(1.0, 0.6, 0.15).lerp(Color(1.0, 0.25, 0.1), rig.heat)
	(_heat.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = hot
	_heat_txt.text = "OVERHEATED" if rig.overheated else "GUN"
	_heat_txt.modulate.a = (0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.012))) if rig.overheated else 1.0
