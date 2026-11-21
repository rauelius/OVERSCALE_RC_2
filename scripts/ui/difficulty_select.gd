extends Control
## (Nov 18) The difficulty step as a screen of its own (Story cups and boss
## races, "race this cup again"): RaceDifficulty.pick_then() comes here; the
## pick runs RaceDifficulty.pending, which starts the race.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.03, 0.03, 0.035)
	add_child(black)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music.mode_song)   # (Nov 21: the mode you came from)
	DifficultyPicker.open(self, _go)


func _go() -> void:
	var then := RaceDifficulty.pending
	RaceDifficulty.pending = Callable()
	if then.is_valid():
		then.call()
	else:
		load("res://scripts/menu.gd").call("go_main", get_tree())
