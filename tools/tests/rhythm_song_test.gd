extends SceneTree
## Music Lounge: play each song's stage for a few seconds (Oct 31, Rauel: some
## songs crash, "The Cabin Has Ears" for one). env SONGS (comma list; default
## every song), SECONDS (default 8). Prints RHYTHM_SONG <id> ok / the errors.
##   godot --headless --path . -s res://tools/tests/rhythm_song_test.gd
var songs: Array = []
var i := -1
var f := 0
var secs := 8.0


func _initialize() -> void:
	songs = Array(OS.get_environment("SONGS").split(",", false)) if OS.get_environment("SONGS") != "" else RhythmSession.song_ids()
	if OS.get_environment("SECONDS") != "":
		secs = float(OS.get_environment("SECONDS"))
	_next()


func _next() -> void:
	i += 1
	f = 0
	if i >= songs.size():
		print("RHYTHM_SONGS_DONE")
		quit()
		return
	RhythmSession.song_id = str(songs[i])
	print("RHYTHM_SONG ", songs[i])
	change_scene_to_file(RhythmSession.GAME_SCENE)


func _process(_d: float) -> bool:
	f += 1
	if f % 60 == 0:
		print("  frame ", f, " ", Time.get_ticks_msec() / 1000)
	if f > int(secs * 60):
		_next()
	return false
