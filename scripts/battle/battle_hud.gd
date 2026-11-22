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
## (Nov 21) The meters' names: this far under the frame, this far in from
## its left end (px, 1600 x 900); LIVES this far above the portrait.
const LABEL_GAP := 4.0
const LABEL_IN := 10.0
const LIVES_GAP := 4.0
## (Nov 21, Rauel) Health under LOW_HEALTH: the meter's fill pulses red.
const LOW_HEALTH := 25.0
const LOW_PULSE_HZ := 2.0
var face: FACE
## (Nov 20, Rauel: "racing HUD style") The racing gauge for health, boost,
## the special and the target, tinted; opponents left in the racing digits.
var _health_g: BoostHUD
var _turbo_g: BoostHUD
var _special_g: BoostHUD
var _target_g: BoostHUD
var _left_box: HBoxContainer
var _left_key := ""
const HEALTH_TINT := Color(0.35, 1.0, 0.4, 0.85)
const SPECIAL_TINT := Color(1.0, 0.85, 0.2, 0.85)
## (Nov 20, Rauel) A light fisheye at the screen's edges while boosting
## (racing's lens, without its colour fringe). One player only; not on
## Phone-Class (a full-screen pass).
const FISH_BOOST := 0.32
var _fish: ColorRect
var _fish_mat: ShaderMaterial
const TARGET_TINT := Color(1.0, 0.3, 0.25, 0.85)
const LEFT_H := 58.0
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
	var S := get_node_or_null("/root/Settings")
	if role == "full" and not (S and S.has_method("phoneish") and S.phoneish()):
		_fish = ColorRect.new()
		_fish.name = "Fisheye"
		_fish.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fish_mat = ShaderMaterial.new()
		_fish_mat.shader = load("res://shaders/fisheye.gdshader")
		_fish_mat.set_shader_parameter("amount", 0.0)
		_fish_mat.set_shader_parameter("tint", 0.0)
		_fish.material = _fish_mat
		_fish.visible = false
		_root.add_child(_fish)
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
	_target_name = PRUI.label(_target, "", 20, "heavy", Color(1, 0.55, 0.5))
	_target_name.position = Vector2(6, 0)
	_target_bar = _bar(_target, Rect2(16, 34, 220, 14), Color(1, 0.3, 0.25))
	_target_bar.visible = false
	_target_g = _gauge(_target, Vector2(0, 26), 280.0, TARGET_TINT)
	_target_hp = PRUI.label(_target, "", 20, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_target_hp.position = Vector2(200, -2)
	_target_hp.size = Vector2(76, 26)
	_target.visible = false
	# Lives and health, bottom left.
	var bl := Control.new()
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_top = -222
	bl.offset_left = 24
	_meters.add_child(bl)
	_bl = bl
	# The face portrait in the corner; lives and health move right of it.
	face = FACE.new()
	face.name = "Face"
	face.width = FACE_WIDTH
	_meters.add_child(face)
	face.visible = false
	# (Nov 21, Rauel, design/nov21-battle-hud-questions.md) LIVES sits just
	# above the portrait (lined up with its frame's left edge); the health
	# number is gone (the meter says it); HEALTH and BOOST sit 4 px under
	# their meters' left ends. Nothing runs under Shen's box any more.
	_lives = PRUI.label(_meters, "", 26, "display", Color(1, 0.6, 0.55))
	_lives.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_health = _bar(bl, Rect2(18, 62, 350, 24), Color(0.3, 0.9, 0.35))
	_health.visible = false
	_health_txt = PRUI.label(bl, "", 30, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_health_txt.visible = false
	_health_g = _gauge(bl, Vector2(0, 34), 430.0, HEALTH_TINT)
	_under(bl, "HEALTH", Vector2(0, 34), 430.0)
	# Boost, bottom middle-right.
	var bm := Control.new()
	bm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bm.offset_top = -160
	bm.offset_left = -810
	_meters.add_child(bm)
	_turbo = _bar(bm, Rect2(18, 28, 264, 22), Color(0.35, 0.65, 1.0))
	_turbo.visible = false
	_turbo_g = _gauge(bm, Vector2(0, 22), 300.0, Color(1, 1, 1, 0))
	_under(bm, "BOOST", Vector2(0, 22), 300.0)
	# Special and weapons, bottom right.
	_weapons = Control.new()
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapons.offset_left = -404
	_weapons.offset_top = -156
	_meters.add_child(_weapons)
	PRUI.panel(_weapons, Rect2(0, 0, 380, 106), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
	# The special: its name and the racing gauge (amber), above the weapons.
	var sp := Control.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.position = Vector2(0, -150)
	_weapons.add_child(sp)
	_special_txt = PRUI.label(sp, "", 22, "display", PRUI.AMBER)
	_special_txt.position = Vector2(18, 0)
	_special = _bar(sp, Rect2(18, 34, 344, 10), PRUI.AMBER)
	_special.visible = false
	_special_g = _gauge(sp, Vector2(0, 26), 380.0, SPECIAL_TINT)
	_weapon = PRUI.label(_weapons, "GUN ONLY", 24, "display", Color.WHITE)
	_weapon.position = Vector2(18, 10)
	_ammo = PRUI.label(_weapons, "", 16, "heavy", PRUI.DIM)
	_ammo.position = Vector2(18, 42)
	_jam = PRUI.label(_weapons, "", 16, "heavy", Color(1, 0.4, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	_jam.position = Vector2(200, 16)
	_jam.size = Vector2(162, 22)
	_heat_txt = PRUI.label(_weapons, "GUN", 16, "heavy", PRUI.DIM)
	_heat_txt.position = Vector2(18, 70)
	_heat = _bar(_weapons, Rect2(150, 76, 212, 12), Color(1.0, 0.6, 0.15))
	# Rauel's item art (Oct 11): the selected weapon (or the gun) beside the
	# panel, and the special orb by the special's name.
	for k in ["missile", "homing", "mine", "rear", "gun", "special"]:
		var p := "res://assets/ui/battle/items/%s.png" % k
		if ResourceLoader.exists(p):
			_icons[k] = load(p)
	_weapon_icon = TextureRect.new()
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.position = Vector2(-100, 6)
	_weapon_icon.size = Vector2(96, 96)
	_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.add_child(_weapon_icon)
	if _icons.has("special"):
		var orb := TextureRect.new()
		_special_orb = orb
		orb.texture = _icons["special"]
		orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		orb.position = Vector2(334, -150)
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
	_left.visible = false
	# (Nov 20) Racing's digits + the words in the HUD's display font.
	_left_box = HBoxContainer.new()
	_left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_left_box.add_theme_constant_override("separation", 10)
	_left_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_left_box.offset_left = -400
	_left_box.offset_right = 400
	_left_box.offset_top = 14
	_left_box.offset_bottom = 14 + LEFT_H
	_root.add_child(_left_box)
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
	_hint.visible = false   # (Nov 21, Rauel: no tip line at the bottom any more, in every mode)
	if role == "shared":
		_meters.visible = false
		_flash.visible = false
	elif role == "player":
		_feed.visible = false
		_hint.visible = false
	if rig:
		watch(rig)   # (watched before the HUD was in the tree)


## (Nov 21) A meter's name, 4 px under the left end of its frame (the
## gauge art's frame: x 15-717, y 58-196 of 724 x 230).
func _under(parent: Control, text: String, at: Vector2, w: float) -> Label:
	var k := w / BoostHUD.ART.x
	var l := PRUI.label(parent, text, 16, "heavy", PRUI.DIM)
	l.position = at + Vector2(15.0 * k + LABEL_IN, 196.0 * k + LABEL_GAP)
	return l


func _gauge(parent: Control, at: Vector2, w: float, tint: Color) -> BoostHUD:
	var g := BoostHUD.new()
	g.width = w
	g.tint = tint
	g.position = at
	parent.add_child(g)
	return g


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
			_special_orb.position = Vector2(326, -158)
			_special_orb.size = Vector2(44, 44)
	if face and rig and rig.car:
		face.set_character(rig.car.driver_id)
		if rig.wrecked:
			face.lost_life()
		_bl.offset_left = FACE_WIDTH + 8.0 if face.has_face() else 24.0   # (Nov 20: the gauge clear of the portrait)
		_place_lives()


## LIVES just above the portrait's frame (or where the portrait would be).
func _place_lives() -> void:
	var lh := 34.0
	if face and face.has_face():
		var fh := face.size.y if face.size.y > 1.0 else FACE_WIDTH * ReactionArt.FRAME_SIZE.y / ReactionArt.FRAME_SIZE.x
		_lives.offset_left = face.offset_left + LABEL_IN
		_lives.offset_bottom = face.offset_bottom - fh - LIVES_GAP
	else:
		_lives.offset_left = 24.0 + LABEL_IN
		_lives.offset_bottom = -232.0
	_lives.offset_top = _lives.offset_bottom - lh
	_lives.offset_right = _lives.offset_left + 300.0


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
	set_left_text(("%d OPPONENT%s LEFT" % [n, "" if n == 1 else "S"]) if n > 0 else "")


## "12 CARS LEFT": the number in racing's digit art, the words beside it.
func set_left_text(t: String) -> void:
	_left.text = t
	if t == _left_key or _left_box == null:
		return
	_left_key = t
	for c in _left_box.get_children():
		_left_box.remove_child(c)
		c.queue_free()
	var num := ""
	var i := 0
	while i < t.length() and t[i] >= "0" and t[i] <= "9":
		num += t[i]
		i += 1
	var digits := HBoxContainer.new()
	digits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	digits.add_theme_constant_override("separation", -2)
	if num != "":
		_left_box.add_child(digits)
	for ch in num:
		var p := "res://assets/ui/hud/digits/%s.png" % ch
		if not ResourceLoader.exists(p):
			continue
		var tex := load(p) as Texture2D
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(LEFT_H * float(tex.get_width()) / float(tex.get_height()), LEFT_H)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		digits.add_child(r)
	var words := t.substr(i).strip_edges()
	if words != "":
		var l := PRUI.label(_left_box, words, 34, "display", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0.22, 0.12, 0.06))
		l.add_theme_constant_override("outline_size", 10)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER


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
	var hc := Color(0.3, 0.9, 0.35) if rig.health > 50.0 else (PRUI.AMBER if rig.health > LOW_HEALTH else Color(1, 0.3, 0.2))
	if rig.health < LOW_HEALTH and rig.health > 0.0:
		# (Nov 21) Low: bright red, pulsing.
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * LOW_PULSE_HZ)
		hc = Color(1.0, 0.12, 0.08).lerp(Color(0.45, 0.04, 0.03), k)
	(_health.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = hc
	_health_g.set_boost(rig.health)
	_health_g.set_tint(Color(hc.r, hc.g, hc.b, HEALTH_TINT.a))
	_turbo.value = rig.car.boost
	_turbo_g.set_boost(rig.car.boost)
	_turbo_g.boosting = rig.car.is_turbo()
	if _fish:
		var fa := move_toward(float(_fish_mat.get_shader_parameter("amount")), FISH_BOOST if rig.car.is_turbo() else 0.0, delta * 1.6)
		_fish_mat.set_shader_parameter("amount", fa)
		_fish_mat.set_shader_parameter("aspect", _fish.size.x / maxf(_fish.size.y, 1.0))
		_fish.visible = fa > 0.005
	_radar.me = rig.car
	_update_target()
	_special.value = rig.special
	_special_g.set_boost(rig.special)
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
		if _target_g.value != r.health:
			_target_g.set_boost(r.health)
		_target_hp.text = str(int(ceil(r.health)))
