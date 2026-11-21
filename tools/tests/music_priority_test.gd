extends SceneTree
## Music is priority (Nov 4, Rauel): every song has its measured loudness
## (Music.LUFS) so they play evened out; on a racing track the hush zones
## don't muffle the music, and every looping background sound sits at
## least TrackAmbience.UNDER_MUSIC dB under it. Loads one track (the mall,
## which had six hush zones).
##   godot --headless --path . -s res://tools/tests/music_priority_test.gd
## Prints MUSIC_PRIORITY_RESULT failed=<n>.

const TRACK := "res://scenes/tracks/meriden_square.tscn"
var fails := 0
var f := 0
var level: Node


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var music = load("res://scripts/music.gd")
	var missing := []
	for k in music.TRACKS:
		if not music.LUFS.has(str(music.TRACKS[k]).get_file()):
			missing.append(k)
	_ok(missing.is_empty(), "every song has its loudness, so all play evened out (missing: %s)" % [missing])
	var gains := []
	for k in music.TRACKS:
		gains.append(music.song_gain(str(music.TRACKS[k])))
	_ok(gains.max() - gains.min() < 6.0 and gains.max() <= 3.0,   # (Nov 21: 6; "Skill Issue" is mastered 5 dB hot)
		 "the evening-out stays within a few dB (%.1f to %.1f)" % [gains.min(), gains.max()])
	level = (load(TRACK) as PackedScene).instantiate()
	root.add_child(level)


func _process(_d: float) -> bool:
	f += 1
	if f != 30:
		return false
	var zones := level.find_children("*", "AudioZone", true, false).filter(func(z): return str(z.kind) == "hush")
	_ok(not zones.is_empty() and zones.all(func(z): return not z.is_processing()), "the mall's %d hush zones are off: the music isn't muffled" % zones.size())
	var mb := AudioServer.get_bus_index("Music")
	var muffled := false
	for i in AudioServer.get_bus_effect_count(mb):
		var fx := AudioServer.get_bus_effect(mb, i)
		if fx is AudioEffectLowPassFilter and (fx as AudioEffectLowPassFilter).cutoff_hz < 19000.0:
			muffled = true
	_ok(not muffled, "no filter muffling the Music bus")
	var music_at := float(load("res://scripts/music.gd").TARGET_LUFS) + AudioServer.get_bus_volume_db(mb)
	var amb := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))
	var loud := []
	var n_loops := 0
	for n in level.find_children("*", "", true, false):
		if not (n is AudioStreamPlayer or n is AudioStreamPlayer3D) or str(n.get("bus")) != "Ambience":
			continue
		var st: AudioStream = n.get("stream")
		if st == null or not TrackAmbience._loops(st):
			continue
		n_loops += 1
		var lufs := float(TrackAmbience.LOOP_LUFS.get(st.resource_path.get_file(), -24.0))
		var most := lufs + float(n.get("volume_db")) + amb
		if most > music_at - TrackAmbience.UNDER_MUSIC + 0.01:
			loud.append("%s %.1f" % [n.name, most])
	_ok(n_loops > 0 and loud.is_empty(), "all %d background loops stay %.0f dB under the music (too loud: %s)" % [n_loops, TrackAmbience.UNDER_MUSIC, loud])
	print("MUSIC_PRIORITY_RESULT failed=%d" % fails)
	quit(fails)
	return false
