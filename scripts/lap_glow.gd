class_name LapGlow
extends Node3D
## Things that change as the race goes on (Jester's Courtyard: more arcade
## cabinets wake up every lap, cracks spread across the glass). This node
## shows from lap `from_lap` on (hidden before), optionally flickering
## like a dying tube or an attract screen.

@export var from_lap := 1
@export var until_lap := 99      ## hidden again after this lap
@export var flicker := 0.0       ## 0 = steady, 1 = very flickery
@export var seed_val := 0

var _t := 0.0


func _ready() -> void:
	_t = float(seed_val) * 1.37
	_update()


func _process(delta: float) -> void:
	_t += delta
	_update()


func _update() -> void:
	var lap := Weapons.race_lap(get_tree())
	var on := lap >= from_lap and lap <= until_lap
	if on and flicker > 0.0:
		# Mostly on, with dropouts that get busier with `flicker`.
		var n := sin(_t * 7.3 + seed_val) * sin(_t * 2.9 + seed_val * 0.7) + sin(_t * 17.0 + seed_val * 1.3) * 0.3
		on = n < 1.0 - flicker * 1.1
	visible = on
