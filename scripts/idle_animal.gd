extends Node3D
## A farm animal standing about (Oct 22; Quaternius' farm animals, CC0,
## assets/models/farm_animals/): its looping Idle starts at a random point
## and speed, so a herd doesn't move in step.


func _ready() -> void:
	for ap: AnimationPlayer in find_children("*", "AnimationPlayer", true, false):
		if ap.autoplay != "":
			ap.play(ap.autoplay)
			ap.speed_scale = randf_range(0.8, 1.15)
			ap.seek(randf() * ap.current_animation_length, true)
