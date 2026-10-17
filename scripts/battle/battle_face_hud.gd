extends CharacterReactionHUD
## Battlesville's face portrait (Oct 17, Rauel): the driver's face in the
## racing portrait frame, bottom left of each player's screen, drawn as
## short animations. No class_name (load it with preload, as BattleHUD does).
##
## The art: assets/ui/battle/faces/<driver>.webp, built by
## tools/battle_faces/build_battle_faces.py from the generated sheets. Each
## atlas is 4 frames across by 6 reactions down (ROW): idle, got hit, hit an
## enemy, picked up an item, won the match, lost a life. A reaction plays its
## frames as key poses (start, peak, follow-through, hold) with a short blend
## between them; the frame, flash, shake, pop and glow come from
## CharacterReactionHUD.
##
## Which reaction wins when two happen together: PRIORITY. Won and lost a
## life hold their last frame (until back_in() or the end); the others go
## back to idle. A driver with no atlas (the Tour's hidden drivers) shows
## nothing: has_face() is false.

const DIR := "res://assets/ui/battle/faces/%s.webp"
const ROW := {"idle": 0, "got_hit": 1, "hit_enemy": 2, "pickup": 3, "win": 4, "lost_life": 5}
const PRIORITY := {"idle": 0, "pickup": 1, "hit_enemy": 2, "got_hit": 3, "lost_life": 4, "win": 5}
## Seconds on frames 1-3 of a one-shot reaction, then how long frame 4 holds.
const TIMES := [0.08, 0.3, 0.22]
const HOLD := 0.55
const BLEND := 0.07
## A small hit (the gun) only restarts "got hit" this often; it always shakes.
const SMALL_HIT := 8.0
const SMALL_GAP := 1.6

var face_tex: Texture2D
var reaction := "idle"
var _held := false          # win / lost a life: stays on its last frame
var _seq: Array = []        # [[frame, seconds], ...]; seconds < 0 = hold
var _i := 0
var _left := 0.0
var _from := Vector2i.ZERO  # (frame, row) blending from
var _to := Vector2i.ZERO
var _blend := 1.0
var _small_ms := 0
var _enemy_ms := 0
var _face_mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	_face_mat = ShaderMaterial.new()
	_face_mat.shader = preload("res://shaders/battle_face.gdshader")
	_face_mat.set_shader_parameter("mask", load(ReactionArt.DIR + ReactionArt.MASK))
	portrait_texture.material = _face_mat
	_mat = _face_mat      # (the base class sets flash / bright / glow on _mat)
	_play("idle")


static func has_art(id: String) -> bool:
	return id != "" and ResourceLoader.exists(DIR % id)


func has_face() -> bool:
	return face_tex != null


func set_character(id: String) -> void:
	driver_id = id
	var d := Roster.driver(id)
	if nameplate:
		nameplate.text = (str(d.get("first", "")) if str(d.get("first", "")) != "" else str(d.get("last", ""))).to_upper()
	face_tex = load(DIR % id) if has_art(id) else null
	visible = face_tex != null
	if _face_mat and face_tex:
		_face_mat.set_shader_parameter("sheet", face_tex)
	_held = false
	_play("idle")


## (The base class's still-portrait sheets aren't used here.)
func _apply_texture() -> void:
	pass


# ------------------------------------------------------------ reactions

func got_hit(amount := 10.0) -> void:
	_flash = Color(1.0, 0.12, 0.08, clampf(0.35 + amount * 0.02, 0.35, 0.75))
	_shake_left = 0.25
	var now := Time.get_ticks_msec()
	if amount < SMALL_HIT and now - _small_ms < int(SMALL_GAP * 1000.0):
		return
	if amount < SMALL_HIT:
		_small_ms = now
	_pop = -0.04
	_react("got_hit")


func hit_enemy(amount := 10.0) -> void:
	var now := Time.get_ticks_msec()
	if amount < SMALL_HIT and now - _enemy_ms < 2500:
		return
	_enemy_ms = now
	_glow = Color(1.0, 0.7, 0.2, 0.8)
	_pop = maxf(_pop, 0.06)
	_react("hit_enemy")


func picked_up(_kind := "") -> void:
	_glow = Color(1.0, 0.85, 0.35, 0.9)
	_pop = maxf(_pop, 0.08)
	_react("pickup")


func lost_life() -> void:
	_flash = Color(1.0, 0.12, 0.08, 0.8)
	_shake_left = 0.4
	_pop = -0.06
	_react("lost_life", true)


func won() -> void:
	_glow = Color(1.0, 0.8, 0.3, 1.0)
	_pop = 0.12
	_react("win", true, true)


## The match is lost: hold the lost-a-life face.
func lost_match() -> void:
	_react("lost_life", true, true)


## Back in after a wreck.
func back_in() -> void:
	if reaction == "win":
		return
	_held = false
	_play("idle")


func _react(kind: String, hold := false, force := false) -> void:
	if not force:
		if _held and int(PRIORITY[kind]) <= int(PRIORITY[reaction]):
			return
		# A bigger reaction still playing (not yet on its hold) isn't cut.
		if reaction != "idle" and not _held and _i < 3 and int(PRIORITY[kind]) < int(PRIORITY[reaction]):
			return
	_held = hold
	if kind == reaction and kind == "got_hit" and _i >= 1:
		_play(kind, 1)      # hit again: straight back to the impact
	else:
		_play(kind)


func _play(kind: String, start := 0) -> void:
	reaction = kind
	_seq.clear()
	if kind == "idle":
		# A blink and a glance, at slightly different times each loop.
		_seq = [[0, randf_range(2.2, 3.6)], [1, 0.06], [2, 0.1], [1, 0.06], [0, randf_range(1.2, 2.2)], [3, randf_range(0.9, 1.4)]]
	else:
		for f in 3:
			_seq.append([f, TIMES[f]])
		_seq.append([3, -1.0 if _held else HOLD])
	_i = clampi(start, 0, _seq.size() - 1)
	_left = float(_seq[_i][1])
	_show(int(_seq[_i][0]))


func _show(frame: int) -> void:
	var cell := Vector2i(frame, int(ROW[reaction]))
	if cell == _to:
		return
	_from = _to if _blend >= 0.5 else _from
	_to = cell
	_blend = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if _seq.is_empty():
		return
	if _left >= 0.0:
		_left -= delta
		if _left < 0.0:
			if _i + 1 < _seq.size():
				_i += 1
				_left = float(_seq[_i][1])
				_show(int(_seq[_i][0]))
			elif reaction == "idle":
				_play("idle")
			else:
				_held = false
				_play("idle")
	_blend = minf(_blend + delta / BLEND, 1.0)
	if _face_mat:
		_face_mat.set_shader_parameter("region_a", _region(_from))
		_face_mat.set_shader_parameter("region_b", _region(_to))
		_face_mat.set_shader_parameter("mixv", _blend)


func _region(c: Vector2i) -> Vector4:
	return Vector4(c.x * 0.25, c.y / 6.0, 0.25, 1.0 / 6.0)
