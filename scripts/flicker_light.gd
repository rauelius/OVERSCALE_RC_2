extends OmniLight3D
## A candle or torch: the light wavers a little round `base`.

@export var base := 2.0
@export var amount := 0.22
var _t := 0.0


func _ready() -> void:
	_t = randf() * 20.0


func _process(delta: float) -> void:
	_t += delta
	light_energy = base * (1.0 + amount * (sin(_t * 13.0) * 0.5 + sin(_t * 7.3 + 1.0) * 0.3 + sin(_t * 23.0 + 2.0) * 0.2))
