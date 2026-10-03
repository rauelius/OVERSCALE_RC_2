extends SceneTree
func _initialize() -> void:
	for n in ["engine_loop", "road_loop", "skid_loop", "boost_loop", "grind_loop", "wind_loop", "crowd_murmur_loop", "jump"]:
		var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
		print(n, " loop_mode=", s.loop_mode, " len=%.2f stereo=%s format=%d" % [s.get_length(), s.stereo, s.format])
	quit()
