class_name AudioZone
extends Area3D
## Changes the sound while the player's car is inside:
##   "echo"   - stone echo on the car sounds (inside Castle Craig)
##   "hush"   - the music drops back and goes muffled (the island), so the
##              tyres, water and snakes come forward
## The effect fades in and out on the bus.

@export var kind := "echo"
@export var size := Vector3(20, 20, 20)

var _inside := false
var _fx_bus := -1
var _fx_index := -1
var _amount := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = true)
	body_exited.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = false)
	var bus_name := "SFX" if kind == "echo" else "Music"
	_fx_bus = AudioServer.get_bus_index(bus_name)
	if _fx_bus < 0:
		return
	var fx: AudioEffect
	if kind == "echo":
		var r := AudioEffectReverb.new()
		r.room_size = 0.7
		r.damping = 0.3
		r.wet = 0.0
		r.dry = 1.0
		fx = r
	else:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 20000.0
		fx = lp
	AudioServer.add_bus_effect(_fx_bus, fx)
	_fx_index = AudioServer.get_bus_effect_count(_fx_bus) - 1


func _exit_tree() -> void:
	if _fx_bus >= 0 and _fx_index >= 0 and _fx_index < AudioServer.get_bus_effect_count(_fx_bus):
		AudioServer.remove_bus_effect(_fx_bus, _fx_index)
		if kind == "hush":
			AudioServer.set_bus_volume_db(_fx_bus, _base_db())


var _music_base := INF


func _base_db() -> float:
	if _music_base == INF:
		_music_base = AudioServer.get_bus_volume_db(_fx_bus)
	return _music_base


func _process(delta: float) -> void:
	if _fx_bus < 0 or _fx_index < 0:
		return
	_amount = move_toward(_amount, 1.0 if _inside else 0.0, delta * 2.0)
	var fx := AudioServer.get_bus_effect(_fx_bus, _fx_index)
	if kind == "echo":
		(fx as AudioEffectReverb).wet = 0.45 * _amount
	else:
		(fx as AudioEffectLowPassFilter).cutoff_hz = lerpf(20000.0, 900.0, _amount)
