extends Node3D
## Pairs of red eyes in the dark (Dudleytown's hidden shortcut). Each child
## is one pair; each blinks on its own clock: open a few seconds, a quick
## blink, and now and then shut for a while before opening again.

@export var seed_val := 1011

var _rng := RandomNumberGenerator.new()
var _pairs: Array[Node3D] = []
var _left: Array[float] = []    # seconds until each pair changes
var _open: Array[bool] = []


func _ready() -> void:
	_rng.seed = seed_val
	for c in get_children():
		var n := c as Node3D
		if n == null:
			continue
		_pairs.append(n)
		var start_open := _rng.randf() < 0.7
		_open.append(start_open)
		n.visible = start_open
		_left.append(_rng.randf_range(0.2, 3.0))


func _process(delta: float) -> void:
	for i in _pairs.size():
		_left[i] -= delta
		if _left[i] > 0.0:
			continue
		var was_open := _open[i]
		_open[i] = not was_open
		_pairs[i].visible = _open[i]
		if was_open:
			# Shut: usually a blink, sometimes gone for a while.
			_left[i] = _rng.randf_range(0.09, 0.16) if _rng.randf() < 0.75 else _rng.randf_range(0.8, 2.6)
		else:
			_left[i] = _rng.randf_range(1.2, 4.5)
