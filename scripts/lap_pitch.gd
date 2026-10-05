extends AudioStreamPlayer3D
## A looping sound that goes slowly wrong as the race goes on (the
## animatronic stage's song): in tune on lap 1, a little flat and wobbly
## on lap 2, more so on lap 3.

@export var wobble := 0.03
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	var lap := Weapons.race_lap(get_tree())
	var drift := 0.0 if lap <= 1 else (0.035 if lap == 2 else 0.08)
	var w := 0.0 if lap <= 1 else wobble * (lap - 1)
	pitch_scale = maxf(1.0 - drift + sin(_t * 1.7) * w, 0.5)
