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
const STATUS_TEXT := {"emp": "SYSTEMS DOWN", "freeze": "FROZEN", "pin": "PINNED",
	"invincible": "INVINCIBLE", "homing": "AIM-BOT", "giant": "GIANT"}
const STATUS_COLOR := {"emp": Color(0.5, 0.85, 1.0), "freeze": Color(0.7, 0.92, 1.0), "pin": Color(1, 0.4, 0.3),
	"invincible": Color(1.0, 0.82, 0.3), "homing": Color(1.0, 0.35, 0.3), "giant": Color(1.0, 0.65, 0.3)}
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
var _weapon_icon: TextureRect
var _icons := {}
## (Oct 24, art pack 1) The special's own icon, once the driver is known:
## assets/ui/battle/specials/<its name>.png ("HONEY BEE" -> honey_bee).
var _special_orb: TextureRect
var _radar: BattleRadar
var _target: Control
var _target_name: Label
var _target_bar: ProgressBar
var _target_hp: Label
## The driver's face portrait, bottom left (Oct 17; scripts/battle/battle_face_hud.gd).
const FACE := preload("res://scripts/battle/battle_face_hud.gd")
const FACE_WIDTH := 300.0
var face: FACE
var _bl: Control


func _ready() -> void:
	# (Oct 9 layout, from Rauel's sketch: radar top left with the enemy
	# you're fighting under it, opponents left at the top, lives and health
	# bottom left, boost bottom middle-right, special and weapons bottom
	# right; the kill feed down the right side.)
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
	_meters = Control.new()
	_meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meters.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_meters)
	# Radar, top left.
	_radar = BattleRadar.new()
	_radar.position = Vector2(24, 20)
	_radar.size = Vector2(190, 190)
	_meters.add_child(_radar)
	# The enemy you're fighting, under it.
	_target = Control.new()
	_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target.position = Vector2(24, 222)
	_meters.add_child(_target)
	PRUI.panel(_target, Rect2(0, 0, 300, 62), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_target_name = PRUI.label(_target, "", 20, "heavy", Color(1, 0.55, 0.5))
	_target_name.position = Vector2(16, 4)
	_target_bar = _bar(_target, Rect2(16, 34, 220, 14), Color(1, 0.3, 0.25))
	_target_hp = PRUI.label(_target, "", 18, "heavy", Color.WHITE)
	_target_hp.position = Vector2(246, 28)
	_target.visible = false
	# Lives and health, bottom left.
	var bl := Control.new()
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_top = -150
	bl.offset_left = 24
	_meters.add_child(bl)
	_bl = bl
	# The face portrait in the corner; lives and health move right of it.
	face = FACE.new()
	face.name = "Face"
	face.width = FACE_WIDTH
	_meters.add_child(face)
	face.visible = false
	_lives = PRUI.label(bl, "", 24, "display", Color(1, 0.6, 0.55))
	_lives.position = Vector2(4, 0)
	PRUI.panel(bl, Rect2(0, 36, 460, 64), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	PRUI.label(bl, "HEALTH", 16, "heavy", PRUI.DIM).position = Vector2(18, 40)
	_health = _bar(bl, Rect2(18, 62, 350, 24), Color(0.3, 0.9, 0.35))
	_health_txt = PRUI.label(bl, "100", 30, "display", Color.WHITE)
	_health_txt.position = Vector2(382, 52)
	# Boost, bottom middle-right.
	var bm := Control.new()
	bm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bm.offset_top = -114
	bm.offset_left = -730
	_meters.add_child(bm)
	PRUI.panel(bm, Rect2(0, 0, 300, 64), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	PRUI.label(bm, "BOOST", 16, "heavy", PRUI.DIM).position = Vector2(18, 4)
	_turbo = _bar(bm, Rect2(18, 28, 264, 22), Color(0.35, 0.65, 1.0))
	# Special and weapons, bottom right.
	_weapons = Control.new()
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapons.offset_left = -404
	_weapons.offset_top = -196
	_meters.add_child(_weapons)
	PRUI.panel(_weapons, Rect2(0, 0, 380, 146), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	_special_txt = PRUI.label(_weapons, "", 22, "display", PRUI.AMBER)
	_special_txt.position = Vector2(18, 4)
	_special = _bar(_weapons, Rect2(18, 34, 344, 10), PRUI.AMBER)
	_weapon = PRUI.label(_weapons, "GUN ONLY", 24, "display", Color.WHITE)
	_weapon.position = Vector2(18, 50)
	_ammo = PRUI.label(_weapons, "", 16, "heavy", PRUI.DIM)
	_ammo.position = Vector2(18, 82)
	_jam = PRUI.label(_weapons, "", 16, "heavy", Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	_jam.position = Vector2(200, 56)
	_jam.size = Vector2(162, 22)
	_heat_txt = PRUI.label(_weapons, "GUN", 16, "heavy", PRUI.DIM)
	_heat_txt.position = Vector2(18, 110)
	_heat = _bar(_weapons, Rect2(150, 116, 212, 12), Color(1.0, 0.6, 0.15))
	# Rauel's item art (Oct 11): the selected weapon (or the gun) beside the
	# panel, and the special orb by the special's name.
	for k in ["missile", "homing", "mine", "rear", "gun", "special"]:
		var p := "res://assets/ui/battle/items/%s.png" % k
		if ResourceLoader.exists(p):
			_icons[k] = load(p)
	_weapon_icon = TextureRect.new()
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.position = Vector2(-100, 30)
	_weapon_icon.size = Vector2(96, 96)
	_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.add_child(_weapon_icon)
	if _icons.has("special"):
		var orb := TextureRect.new()
		_special_orb = orb
		orb.texture = _icons["special"]
		orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		orb.position = Vector2(334, 2)
		orb.size = Vector2(30, 30)
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_weapons.add_child(orb)
	# Opponents left, top middle.
	_left = PRUI.label(_root, "", 30, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_left.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_left.offset_left = -300
	_left.offset_right = 300
	_left.offset_top = 20
	_left.offset_bottom = 60
	# Kill feed down the right.
	_feed = VBoxContainer.new()
	_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_feed.offset_left = -424
	_feed.offset_right = -24
	_feed.offset_top = 24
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
	_hint = PRUI.label(_root, "", 18, "medium", Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -760
	_hint.offset_right = 760
	_hint.offset_top = -34
	_hint.offset_bottom = -8
	if role == "shared":
		_meters.visible = false
		_flash.visible = false
	elif role == "player":
		_feed.visible = false
		_hint.visible = false
	if rig:
		watch(rig)   # (watched before the HUD was in the tree)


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
	if rig and is_instance_valid(rig):
		if rig.damaged.is_connected(_on_damaged):
			rig.damaged.disconnect(_on_damaged)
		if rig.wrecked_by.is_connected(_on_wrecked):
			rig.wrecked_by.disconnect(_on_wrecked)
		if rig.picked_up.is_connected(_on_picked_up):
			rig.picked_up.disconnect(_on_picked_up)
	rig = r
	if rig and not rig.damaged.is_connected(_on_damaged):
		rig.damaged.connect(_on_damaged)
		rig.wrecked_by.connect(_on_wrecked)
		rig.picked_up.connect(_on_picked_up)
	if _special_orb and rig and rig.car:
		var sp_name := BattleSpecials.name_of(rig.car.driver_id).to_lower().replace("'", "").replace("-", "_").replace(" ", "_")
		var sp_p := "res://assets/ui/battle/specials/%s.png" % sp_name
		if sp_name != "" and ResourceLoader.exists(sp_p):
			_special_orb.texture = load(sp_p)
			_special_orb.position = Vector2(326, -6)
			_special_orb.size = Vector2(44, 44)
	if face and rig and rig.car:
		face.set_character(rig.car.driver_id)
		if rig.wrecked:
			face.lost_life()
		_bl.offset_left = FACE_WIDTH - 6.0 if face.has_face() else 24.0


func _on_damaged(amount: float, _by: Node) -> void:
	_flash.color.a = clampf(0.12 + amount * 0.012, 0.12, 0.4)
	if face and face.visible:
		face.got_hit(amount)


func _on_wrecked(_by: Node, _source: String) -> void:
	if face and face.visible:
		face.lost_life()


func _on_picked_up(kind: String) -> void:
	if face and face.visible:
		face.picked_up(kind)


## The manager's calls: this player's shot landed, the match is won or lost,
## back in after a wreck.
func face_hit_enemy(amount: float) -> void:
	if face and face.visible:
		face.hit_enemy(amount)


func face_won() -> void:
	if face and face.visible:
		face.won()


func face_lost_match() -> void:
	if face and face.visible:
		face.lost_match()


func face_back_in() -> void:
	if face and face.visible:
		face.back_in()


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
	_radar.me = rig.car
	_update_target()
	_special.value = rig.special
	var sp := BattleSpecials.name_of(rig.car.driver_id)
	if rig.special >= 100.0:
		_special_txt.text = "%s READY  (Y)" % sp
		_special_txt.modulate.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.006))
	else:
		_special_txt.text = sp
		_special_txt.modulate.a = 0.5
	_lives.text = ("LIVES %d" % rig.lives) if rig.max_lives > 1 else ""
	var w := rig.current_weapon()
	_weapon.text = (str(BattleRig.NAMES[w]) + "  x%d" % int(rig.ammo[w])) if w != "" else "GUN ONLY"
	_weapon_icon.texture = _icons.get(w if w != "" else "gun", _icons.get("missile", null))
	# (Nov 5) The ricochet missile: the missile's icon, orange.
	_weapon_icon.modulate = BattleShot.RICOCHET_ORANGE.lightened(0.15) if w == "ricochet" else Color.WHITE
	var parts: Array[String] = []
	for k in BattleRig.WEAPONS:
		var n := int(rig.ammo[k])
		if n > 0:
			parts.append("%s %d" % [str(BattleRig.NAMES[k]).split(" ")[0], n])
	_ammo.text = "   ".join(parts) if not parts.is_empty() else "pick up weapon crates"
	_jam.text = "JAMMED" if rig.is_jammed() else ""
	# What a special's doing to (or for) this car, and for how long.
	var st := rig.status_kind()
	if st == "" and rig.giant_left > 0.0:
		st = "giant"
	if st != "" and not rig.is_jammed():
		_jam.text = "%s %d" % [STATUS_TEXT[st], ceili(rig.status_left())]
		_jam.add_theme_color_override("font_color", STATUS_COLOR[st])
	else:
		_jam.add_theme_color_override("font_color", Color(1, 0.4, 0.3))
	_heat.value = rig.heat * 100.0
	var hot := Color(1.0, 0.25, 0.1) if rig.overheated else Color(1.0, 0.6, 0.15).lerp(Color(1.0, 0.25, 0.1), rig.heat)
	(_heat.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = hot
	_heat_txt.text = "OVERHEATED" if rig.overheated else "GUN"
	_heat_txt.modulate.a = (0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.012))) if rig.overheated else 1.0


## The enemy you're fighting: the last one you hit (in the last 6 s), else
## the nearest one in front of you within 70 m.
func _update_target() -> void:
	var me := rig.car
	var best: RCCar = null
	var best_t := -1.0
	var now := Time.get_ticks_msec() / 1000.0
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var o := c as RCCar
		if o == null or o == me or not BattleFX.is_alive(o) or not BattleFX.is_enemy(me, o):
			continue
		var r := o.battle as BattleRig
		if r.last_hit_by == me and now - r.last_hit_time < 6.0 and r.last_hit_time > best_t:
			best_t = r.last_hit_time
			best = o
	if best == null:
		var bd := 70.0
		var fwd := -me.global_basis.z
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == null or o == me or not BattleFX.is_alive(o) or not BattleFX.is_enemy(me, o):
				continue
			var to := o.global_position - me.global_position
			var d := to.length()
			if d < bd and fwd.dot(to / maxf(d, 0.01)) > 0.85:
				bd = d
				best = o
	_target.visible = best != null
	if best:
		var r := best.battle as BattleRig
		_target_name.text = Roster.full_name(Roster.driver(best.driver_id)).to_upper() if best.driver_id != "" else str(best.name)
		_target_bar.value = r.health
		_target_hp.text = str(int(ceil(r.health)))
