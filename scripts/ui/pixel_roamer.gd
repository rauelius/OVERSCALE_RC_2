class_name PixelRoamer
extends Control
## A driver's little pixel sprite with a life of its own inside this box (Oct
## 20, Rauel: the empty space under driver select's grid). They run and walk
## about, jump, cheer, dance and play an instrument, in a random order.
## set_driver() swaps who it is; the new one waves hello. Feet on the box's
## bottom edge; the box only limits where they wander (they can step a little
## past its sides).

## Pixels per sprite pixel.
var pixel_scale := 2
var actor: PixelActor
var _x := -1.0          # where they stand: the middle of the sprite, in the box
var _target := 0.0
var _speed := 0.0       # px a second while moving (0 = acting in place)
var _left := 0.0        # seconds left on this act
var _loop_after := ""   # a move to loop once a one-shot finishes
var _last := ""
var _rng := RandomNumberGenerator.new()

const WALK_SPEED := 34.0   # sprite pixels a second, roughly the art's stride
const RUN_SPEED := 86.0
const JUMP_SPEED := 70.0
## What they get up to, and how often (a higher number comes up more).
const ACTS := {"run": 4, "walk": 2, "jump": 3, "cheer": 3, "dance": 3, "play": 3, "idle": 1}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


func _ready() -> void:
	actor = PixelActor.new()
	actor.pixel_scale = pixel_scale
	add_child(actor)


func set_driver(id: String) -> void:
	if actor == null or id == actor.driver:
		return
	if not actor.set_driver(id):
		return
	if _x < 0.0:
		_x = size.x * 0.3
	_do("victory_2", "idle", 1.6)   # hello!


func _process(delta: float) -> void:
	if actor == null or actor.driver == "":
		return
	var w := 112.0 * pixel_scale
	if _speed > 0.0:
		var step := _speed * delta
		if absf(_target - _x) <= step:
			_x = _target
			_speed = 0.0
			if actor.current() != "jump":
				_next()
		else:
			_x += signf(_target - _x) * step
	_left -= delta
	if _speed == 0.0:
		if _loop_after != "" and actor.is_done():
			actor.play(_loop_after)
			_loop_after = ""
		elif (_left <= 0.0 or actor.current() == "jump") and actor.is_done():
			_next()
	elif actor.current() == "jump" and actor.is_done():
		_speed = 0.0
		_next()
	actor.size = Vector2(w, size.y)
	actor.position = Vector2(_x - w * 0.5, 0.0)


## Plays `first` (then loops `then`, if given) for about `seconds`, in place.
func _do(first: String, then := "", seconds := 2.0, face_front := false) -> void:
	_speed = 0.0
	_left = seconds
	_loop_after = then
	if face_front:
		actor.flip = false
	actor.play(first)


## Moves to a new spot at least `far` px away, with `move` (looping, or a
## one-shot like the jump, which ends the trip when it lands).
func _go(move: String, speed: float, far: float) -> void:
	var lo := 70.0    # (the jump's art leans forward, so keep clear of the sides)
	var hi := maxf(size.x - 100.0, lo + 1.0)
	var t := _rng.randf_range(lo, hi)
	if absf(t - _x) < far:
		t = clampf(_x + far * (1.0 if _x < (lo + hi) * 0.5 else -1.0), lo, hi)
	_target = t
	_speed = speed * pixel_scale
	_left = 99.0
	_loop_after = ""
	actor.flip = _target < _x   # (the sprites face right)
	actor.play(move)


func _next() -> void:
	var total := 0
	for a in ACTS:
		total += int(ACTS[a])
	var act := ""
	for tries in 4:
		var r := _rng.randi_range(1, total)
		for a in ACTS:
			r -= int(ACTS[a])
			if r <= 0:
				act = a
				break
		if act != _last:
			break
	_last = act
	# (Oct 26) Dancing and playing still in a driver's old look: cheer instead.
	if act in ["dance", "play"] and not actor.current_look("dance_" if act == "dance" else "guitar_"):
		act = "cheer"
	match act:
		"run":
			_go("run", RUN_SPEED, size.x * 0.35)
		"walk":
			_go("walk", WALK_SPEED, 90.0)
		"jump":
			_go("jump", JUMP_SPEED, 80.0)
		"cheer":
			_do(["victory", "victory_2", "victory_dance"][_rng.randi_range(0, 2)], "idle", 2.2)
		"dance":
			var dances := ["dance_groove", "dance_signature", "dance_spin", "dance_jump", "dance_freeze"]
			var m: String = dances[_rng.randi_range(0, dances.size() - 1)]
			_do(m, "" if m in ["dance_groove", "dance_signature"] else "idle", 4.0)
		"play":
			var inst: String = ["guitar", "bass", "drums", "mic"][_rng.randi_range(0, 3)]
			var loop := {"guitar": "guitar_strum", "bass": "bass_groove", "drums": "drums_beat", "mic": "mic_sing"}[inst] as String
			_do(inst + "_walk_on", loop, 5.0, true)
		_:
			_do(["idle", "talk"][_rng.randi_range(0, 1)], "", 2.0)
