extends CPUParticles3D
## Particles placed by a track generator: start emitting when the track loads.

func _ready() -> void:
	emitting = true
