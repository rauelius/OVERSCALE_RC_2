extends SceneTree
## How many straight-road boost pads each track gets: -- <track>...
var tracks: PackedStringArray
var i := 0
var f := 0
var main: Node
func _initialize() -> void:
	tracks = OS.get_cmdline_user_args()
	RaceSetup.mode = "time_trial"
func _process(_d: float) -> bool:
	if main == null:
		if i >= tracks.size():
			quit()
			return false
		main = load("res://scenes/tracks/%s.tscn" % tracks[i]).instantiate()
		root.add_child(main)
		f = 0
	f += 1
	if f == 6:
		var h := main.find_child("StraightPads", true, false)
		var own := main.find_children("*", "BoostPad", true, false).size() - (h.get_child_count() if h else 0)
		var where := []
		if h:
			for p in h.get_children():
				where.append((p as Node3D).global_position.round())
		print("%-22s own %2d  added %2d  %s" % [tracks[i], own, h.get_child_count() if h else 0, where])
		main.queue_free()
		main = null
		i += 1
	return false
