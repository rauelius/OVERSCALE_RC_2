class_name SocHUD
extends CanvasLayer
## WheelBall's HUD: the scoreboard top centre (blue score, the clock, orange
## score; OVERTIME counts up), the boost dial bottom right with the ball
## camera state under it, and big centre messages (3, 2, 1, GO! / GOAL!).
## (Nov 1, Rauel) Your driver's face box bottom left, as in the other modes
## (BattlesVille's animated faces), and after a goal the scorer's
## celebration picture (assets/ui/soccar/goal/<driver>.png) pops up over
## the field, see-through, then blows up and fades.

const FACE := preload("res://scripts/battle/battle_face_hud.gd")
const FACE_WIDTH := 300.0
const GOAL_ART := "res://assets/ui/soccar/goal/%s.png"
var face: FACE
var _celebrate: TextureRect
var _celebrate_tw: Tween
var _fireworks: Control
## The celebration picture's box (it keeps its shape inside), and where it
## ends up (the screen's middle, a little low).
const CEL_SIZE := Vector2(960, 650)
const CEL_END := Vector2(800, 470)

var car: RCCar
var rig: SocRig
var _blue: Label
var _orange: Label
var _clock: Label
var _ot: Label
var _msg: Label
var _sub: Label
var _msg_t := 0.0
var _dial: Control
var _meter: TextureProgressBar   # Rauel's meter art (Oct 11), when it's there
var _boost_n: Label
var _cam: Label
var _hint: Label
var _names: Label
var _static: Control             # the static-charge ring outside the boost dial (Oct 14)
var _static_l: Label
var _team_l: Array = []


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Scoreboard.
	var sb := Control.new()
	sb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sb.offset_left = -230
	sb.offset_right = 230
	sb.offset_top = 14
	sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sb)
	PRUI.panel(sb, Rect2(0, 0, 110, 74), Color(0.12, 0.32, 0.8, 0.88), Color(0.5, 0.75, 1.0), 0.0)
	PRUI.panel(sb, Rect2(350, 0, 110, 74), Color(0.85, 0.38, 0.08, 0.88), Color(1.0, 0.72, 0.4), 0.0)
	PRUI.panel(sb, Rect2(116, 0, 228, 74), PRUI.PANEL, PRUI.LINE, 0.0)
	_blue = PRUI.label(sb, "0", 56, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_blue.position = Vector2(0, 2)
	_blue.size = Vector2(110, 70)
	_orange = PRUI.label(sb, "0", 56, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_orange.position = Vector2(350, 2)
	_orange.size = Vector2(110, 70)
	_clock = PRUI.label(sb, "5:00", 50, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_clock.position = Vector2(116, 4)
	_clock.size = Vector2(228, 64)
	_ot = PRUI.label(sb, "", 18, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_ot.position = Vector2(116, 76)
	_ot.size = Vector2(228, 24)
	# Rauel's team crests (Oct 11) beside the scores.
	for side: Array in [["team_blue", -84.0], ["team_orange", 466.0]]:
		var tp := "res://assets/ui/soccar/%s.png" % side[0]
		if ResourceLoader.exists(tp):
			var crest := TextureRect.new()
			crest.texture = load(tp)
			crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			crest.position = Vector2(float(side[1]), -4)
			crest.size = Vector2(78, 78)
			crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sb.add_child(crest)
	# Each team's drivers under its crest (Oct 14, Rauel: "we need a way to
	# know who's on which team").
	_team_l = []
	for side: Array in [[-240.0, Color(0.6, 0.8, 1.0), HORIZONTAL_ALIGNMENT_RIGHT], [350.0, Color(1.0, 0.72, 0.42), HORIZONTAL_ALIGNMENT_LEFT]]:
		var tl := PRUI.label(sb, "", 18, "heavy", side[1], side[2])
		tl.position = Vector2(float(side[0]), 80)
		tl.size = Vector2(350, 70)
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		_team_l.append(tl)
	_names = PRUI.label(sb, "", 17, "heavy", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_names.position = Vector2(-120, 100)
	_names.size = Vector2(700, 24)
	# Messages.
	_msg = PRUI.label(root, "", 96, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_msg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg.offset_left = -700
	_msg.offset_right = 700
	_msg.offset_top = 200
	_msg.offset_bottom = 310
	_sub = PRUI.label(root, "", 30, "heavy", Color(1, 1, 1, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sub.offset_left = -700
	_sub.offset_right = 700
	_sub.offset_top = 312
	_sub.offset_bottom = 356
	# Boost dial, bottom right.
	var bp := Control.new()
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bp.offset_left = -230
	bp.offset_top = -250
	root.add_child(bp)
	_dial = Control.new()
	_dial.position = Vector2(10, 0)
	_dial.size = Vector2(190, 190)
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	bp.add_child(_dial)
	if ResourceLoader.exists("res://assets/ui/soccar/meter_full.png"):
		# The full ring revealed clockwise over the empty one, round from the
		# gap at the bottom.
		_meter = TextureProgressBar.new()
		_meter.texture_under = load("res://assets/ui/soccar/meter_empty.png")
		_meter.texture_progress = load("res://assets/ui/soccar/meter_full.png")
		_meter.nine_patch_stretch = true
		_meter.fill_mode = TextureProgressBar.FILL_CLOCKWISE
		_meter.radial_initial_angle = 205.0
		_meter.radial_fill_degrees = 310.0
		_meter.position = Vector2(0, -10)
		_meter.size = Vector2(210, 210)
		_meter.max_value = 100.0
		_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.add_child(_meter)
		_dial.visible = false
	_static = Control.new()
	_static.position = Vector2(0, -10)
	_static.size = Vector2(210, 210)
	_static.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_static.draw.connect(_draw_static)
	bp.add_child(_static)
	_static_l = PRUI.label(bp, "", 17, "heavy", Color(1.0, 0.62, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
	_static_l.position = Vector2(-40, -44)
	_static_l.size = Vector2(290, 24)
	_boost_n = PRUI.label(bp, "33", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_boost_n.position = Vector2(10, 52)
	_boost_n.size = Vector2(190, 70)
	var bl := PRUI.label(bp, "BOOST", 16, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	bl.position = Vector2(10, 118)
	bl.size = Vector2(190, 22)
	_cam = PRUI.label(bp, "BALL CAM  (SELECT)", 17, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_cam.position = Vector2(0, 202)
	_cam.size = Vector2(210, 24)
	if ResourceLoader.exists("res://assets/ui/soccar/ball.png"):
		var ball := TextureRect.new()
		ball.texture = load("res://assets/ui/soccar/ball.png")
		ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ball.position = Vector2(30, 200)
		ball.size = Vector2(28, 28)
		ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.add_child(ball)
	# The goal celebration (under everything else).
	_celebrate = TextureRect.new()
	_celebrate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_celebrate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_celebrate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_celebrate.size = CEL_SIZE
	_celebrate.pivot_offset = CEL_SIZE * 0.5
	_celebrate.visible = false
	root.add_child(_celebrate)
	root.move_child(_celebrate, 0)
	# The face box, bottom left.
	face = FACE.new()
	face.name = "Face"
	face.width = FACE_WIDTH
	face.visible = false
	root.add_child(face)
	_hint = PRUI.label(root, "", 19, "medium", Color(1, 1, 1, 0.68), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -640
	_hint.offset_right = 640
	_hint.offset_top = -40
	_hint.offset_bottom = -12
	_hint.visible = false   # (Nov 21, Rauel: no tip line at the bottom any more, in every mode)


func _draw_dial() -> void:
	var c := _dial.size * 0.5
	var r := 82.0
	_dial.draw_circle(c, r + 8.0, Color(0, 0, 0, 0.45))
	_dial.draw_arc(c, r, PI * 0.75, PI * 2.25, 48, Color(1, 1, 1, 0.12), 14.0, true)
	var f := clampf(car.boost / 100.0, 0.0, 1.0) if car else 0.0
	if f > 0.005:
		var col := Color(1.0, 0.62, 0.15) if car.is_boosting else Color(1.0, 0.78, 0.3)
		_dial.draw_arc(c, r, PI * 0.75, PI * 0.75 + PI * 1.5 * f, 48, col, 14.0, true)


## The static charge: an orange ring round the boost dial, filling as it
## builds, running down while it lasts, full and pulsing while carrying.
func _draw_static() -> void:
	if rig == null:
		return
	var f := rig.meter()
	var full := rig.static_left > 0.0 or rig.carrying
	if rig.carrying:
		f = 1.0
	elif rig.static_left > 0.0:
		f = rig.static_left / SocRig.STATIC_TIME
	if f <= 0.005 and not full:
		return
	var c := _static.size * 0.5
	var r := 112.0
	var a0 := PI * 0.75
	_static.draw_arc(c, r, a0, a0 + PI * 1.5, 48, Color(1, 0.55, 0.15, 0.18), 9.0, true)
	var col := Color(1.0, 0.55, 0.12)
	if full:
		col = col.lerp(Color(1.0, 0.85, 0.5), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	_static.draw_arc(c, r, a0, a0 + PI * 1.5 * clampf(f, 0.0, 1.0), 48, col, 9.0, true)


func set_score(blue: int, orange: int) -> void:
	_blue.text = str(blue)
	_orange.text = str(orange)


func set_clock(seconds: float, overtime := false, zero_ball := false) -> void:
	var s := maxi(int(ceil(seconds)) if not overtime else int(floor(seconds)), 0)
	_clock.text = ("+" if overtime else "") + "%d:%02d" % [s / 60, s % 60]
	_ot.text = "OVERTIME" if overtime else ("BALL'S STILL LIVE" if zero_ball else "")
	_clock.add_theme_color_override("font_color", Color(1, 0.4, 0.3) if (not overtime and seconds < 30.0) else Color.WHITE)


func set_names(text: String) -> void:
	_names.text = text


func set_teams(blue: Array, orange: Array) -> void:
	(_team_l[0] as Label).text = "\n".join(PackedStringArray(blue))
	(_team_l[1] as Label).text = "\n".join(PackedStringArray(orange))


## (Nov 20, Rauel) The ball cam's button for this player's device: Select
## on a controller, R on the keyboard.
func _cam_button() -> String:
	var P := get_node_or_null("/root/Players")
	if P == null or rig == null or rig.car == null:
		return "SELECT"
	var dev := int(P.last_device)
	var pre := rig.car.input_prefix
	if pre.begins_with("p") and P.multi():
		var i := int(pre.substr(1, pre.find("_") - 1)) - 1
		if i >= 0 and i < P.slots.size():
			dev = int(P.slots[i].device)
	return "R" if dev < 0 else "SELECT"


func set_hint(text: String) -> void:
	_hint.text = text


## The face box shows `id`'s face (hidden if they have none).
func set_face(id: String) -> void:
	if face:
		face.set_character(id)


## The scorer's celebration picture (Nov 1, Rauel: "coming out of the goal
## getting bigger and bigger as fireworks are shot off the image"): it
## starts tiny at the goal (`from`, a screen point; the middle if unknown),
## flies out to the middle of the screen growing all the way, keeps growing
## while fireworks burst off its edges, then blows up and fades. A little
## see-through, so the play behind still shows. Returns false without art.
func celebrate(id: String, seconds := 2.6, from := Vector2(-1, -1)) -> bool:
	return celebrate_art(GOAL_ART % id, seconds, from)


## (Nov 5) The same with any picture (the story's other teams celebrating
## together, SocStory.team_art).
func celebrate_art(p: String, seconds := 2.6, from := Vector2(-1, -1)) -> bool:
	if _celebrate == null or not ResourceLoader.exists(p):
		return false
	# (Nov 8) This HUD's own screen (a split-screen view is its own size).
	var vp := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1600, 900)
	var end := Vector2(vp.x * 0.5, vp.y * CEL_END.y / 900.0)
	if from.x < 0.0:
		from = end
	from = from.clamp(Vector2(60, 60), vp - Vector2(60, 60))
	_celebrate.texture = load(p)
	_celebrate.visible = true
	_celebrate.modulate = Color(1, 1, 1, 0.0)
	_celebrate.scale = Vector2.ONE * 0.08
	_celebrate.position = from - CEL_SIZE * 0.5
	if _celebrate_tw and _celebrate_tw.is_valid():
		_celebrate_tw.kill()
	var tw := _celebrate.create_tween()
	_celebrate_tw = tw
	var out_t := 1.0
	# Out of the goal to the middle, growing (one step, three properties)...
	tw.tween_property(_celebrate, "modulate:a", 0.88, 0.25)
	tw.parallel().tween_property(_celebrate, "position", end - CEL_SIZE * 0.5, out_t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_celebrate, "scale", Vector2.ONE * 0.8, out_t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# ...still growing while the fireworks go off...
	tw.tween_property(_celebrate, "scale", Vector2.ONE * 1.12, maxf(seconds - out_t - 0.2, 0.3))
	# ...then it blows up and fades.
	tw.tween_property(_celebrate, "scale", Vector2.ONE * 1.8, 0.5).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_celebrate, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): _celebrate.visible = false)
	_fireworks_sound(seconds)
	# The fireworks: bursts off the picture's edges, more as it grows.
	var bursts := 12
	for i in bursts:
		var at := 0.35 + float(i) * (seconds - 0.2) / float(bursts)
		get_tree().create_timer(at).timeout.connect(_firework)
	return true


## (Nov 21, Rauel: fireworks kept going after leaving Wheel-Ball) The
## recording is 26.8 s and played whole on the Music autoload, which outlives
## the match, one more copy per goal. Now one player on this HUD (it goes
## with the match), faded out with the picture.
var _fw_player: AudioStreamPlayer
var _fw_tween: Tween
const FIREWORKS := "res://assets/sfx/fireworks_rauel.ogg"


func _fireworks_sound(seconds: float) -> void:
	if not ResourceLoader.exists(FIREWORKS):
		return
	if _fw_player == null:
		_fw_player = AudioStreamPlayer.new()
		_fw_player.name = "Fireworks"
		_fw_player.bus = "SFX"
		_fw_player.stream = load(FIREWORKS)
		add_child(_fw_player)
	if _fw_tween and _fw_tween.is_valid():
		_fw_tween.kill()
	_fw_player.volume_db = -6.0
	_fw_player.play()
	_fw_tween = create_tween()
	_fw_tween.tween_interval(maxf(seconds, 0.5))
	_fw_tween.tween_property(_fw_player, "volume_db", -60.0, 1.5)
	_fw_tween.tween_callback(_fw_player.stop)


static var _spark: Texture2D


static func _spark_tex() -> Texture2D:
	if _spark == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.85))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_spark = t
	return _spark


## One firework burst off a random spot on the celebration picture's edge.
func _firework() -> void:
	if _celebrate == null or not _celebrate.visible:
		return
	if _fireworks == null:
		_fireworks = Control.new()
		_fireworks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fireworks.set_anchors_preset(Control.PRESET_FULL_RECT)
		_celebrate.get_parent().add_child(_fireworks)
		_celebrate.get_parent().move_child(_fireworks, _celebrate.get_index() + 1)
	var half := CEL_SIZE * 0.5 * _celebrate.scale.x
	var c := _celebrate.position + CEL_SIZE * 0.5
	var ang := randf() * TAU
	var at := c + Vector2(cos(ang) * half.x * 0.6, sin(ang) * half.y * 0.75)
	var fw := CPUParticles2D.new()
	fw.position = at
	fw.one_shot = true
	fw.explosiveness = 0.95
	fw.amount = 70
	fw.lifetime = 1.1
	fw.spread = 180.0
	fw.direction = Vector2(cos(ang), sin(ang))
	fw.initial_velocity_min = 240.0
	fw.initial_velocity_max = 560.0
	fw.gravity = Vector2(0, 260)
	fw.damping_min = 60.0
	fw.damping_max = 120.0
	# Round, glowing sparks (a soft dot, added light), not squares.
	fw.texture = _spark_tex()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fw.material = add
	fw.scale_amount_min = 0.35
	fw.scale_amount_max = 0.8
	var hue := randf()
	var ramp := Gradient.new()
	ramp.set_color(0, Color.from_hsv(hue, 0.25, 1.0, 1.0))
	ramp.set_color(1, Color.from_hsv(fmod(hue + 0.08, 1.0), 0.9, 1.0, 0.0))
	fw.color_ramp = ramp
	_fireworks.add_child(fw)
	fw.emitting = true
	fw.finished.connect(fw.queue_free)


func message(text: String, sub := "", color := Color.WHITE, seconds := 1.6) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_sub.text = sub
	_msg_t = seconds


func _process(delta: float) -> void:
	if car and is_instance_valid(car):
		_boost_n.text = str(int(round(car.boost)))
		if _meter:
			_meter.value = car.boost
		_dial.queue_redraw()
		_static.queue_redraw()
		if rig:
			_static_l.text = ("TACKLED  ·  NO BOOST  %d" % int(ceil(rig.tackled_left))) if rig.is_tackled() else "CARRYING  ·  LB: PASS" if rig.carrying else ("STATIC CHARGE" if rig.static_left > 0.0 else ("CHARGING" if rig.meter() > 0.05 else ""))
	if rig:
		_cam.text = ("BALL CAM  (%s)" if rig.ball_cam else "CAR CAM  (%s)") % _cam_button()
	if _msg_t > 0.0:
		_msg_t -= delta
		var a := clampf(_msg_t / 0.4, 0.0, 1.0)
		_msg.modulate.a = a
		_sub.modulate.a = a
		if _msg_t <= 0.0:
			_msg.text = ""
			_sub.text = ""
