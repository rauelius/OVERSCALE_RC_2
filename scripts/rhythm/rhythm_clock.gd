class_name RhythmClock
extends Node
## Song time for the rhythm mode, taken from the audio, not from frame time:
##
##   time = playback position + time since the last mix - output latency - offset
##
## (Godot's recommended audio sync). `offset` is the player's calibration in
## seconds (see RhythmSave): + means their taps land late. Before the song
## starts there's a lead-in counted on the system clock, so notes can scroll
## in before the first beat; it ends exactly where the audio clock begins, so
## the time never jumps.

signal song_finished

var player: AudioStreamPlayer
## Seconds; + = the player taps late. Judging and drawing use time().
var offset := 0.0

enum { IDLE, LEAD_IN, PLAYING, DONE }
var state := IDLE

var _from := 0.0
var _audio_at_usec := 0      # when the audio starts (end of the lead-in)
var _paused := false
var _pause_usec := 0
var _paused_raw := 0.0
var _done_raw := 0.0
var _done_usec := 0
var _last := -INF
var _last_usec := 0


func _init() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	player.name = "Song"


func _ready() -> void:
	add_child(player)
	player.finished.connect(_on_finished)


func set_stream(stream: AudioStream) -> void:
	player.stream = stream
	# (Nov 4) The songs evened out, as everywhere (Music.song_gain).
	player.volume_db = RhythmSession.MUSIC.song_gain(stream.resource_path) if stream else 0.0


func length() -> float:
	return player.stream.get_length() if player.stream else 0.0


## Start at `from` seconds into the song, after `lead_in` seconds of count-in.
func start(from := 0.0, lead_in := 2.0) -> void:
	player.stop()
	_from = maxf(from, 0.0)
	_paused = false
	_last = -INF
	state = LEAD_IN
	_audio_at_usec = Time.get_ticks_usec() + int(maxf(lead_in, 0.0) * 1000000.0)
	if lead_in <= 0.0:
		_begin_audio()


func stop() -> void:
	player.stop()
	state = IDLE
	_paused = false


func set_paused(on: bool) -> void:
	if on == _paused or state == IDLE or state == DONE:
		return
	var now := Time.get_ticks_usec()
	if on:
		_paused_raw = raw_time()
		_pause_usec = now
		_paused = true
		player.stream_paused = true
	else:
		if state == LEAD_IN:
			_audio_at_usec += now - _pause_usec
		_paused = false
		player.stream_paused = false
		_last = -INF


func is_paused() -> bool:
	return _paused


func _process(_delta: float) -> void:
	if state == LEAD_IN and not _paused and Time.get_ticks_usec() >= _audio_at_usec:
		_begin_audio()


func _begin_audio() -> void:
	state = PLAYING
	player.play(_from)


func _on_finished() -> void:
	if state != PLAYING:
		return
	_done_raw = length() - AudioServer.get_output_latency()
	_done_usec = Time.get_ticks_usec()
	state = DONE
	song_finished.emit()


## Audio time without the player's calibration offset.
func raw_time() -> float:
	if _paused:
		return _paused_raw
	var latency := AudioServer.get_output_latency()
	match state:
		LEAD_IN:
			# (Never past the start: a long frame, such as a big scene's first
			# render, mustn't run the song's notes by before the audio starts.)
			return minf(_from - float(_audio_at_usec - Time.get_ticks_usec()) / 1000000.0, _from) - latency
		PLAYING:
			return player.get_playback_position() + AudioServer.get_time_since_last_mix() - latency
		DONE:
			return _done_raw + float(Time.get_ticks_usec() - _done_usec) / 1000000.0
	return _from - latency


## Song time for judging and drawing notes.
## The audio position only moves when a chunk is mixed, so it arrives in
## small jumps. While the song plays, the time runs on the system clock and
## is pulled 15% of the way toward the audio time on each call: smooth notes,
## no drift, never backwards. A gap of more than 0.1 s (a seek, a stall)
## snaps straight to the audio time.
func time() -> float:
	var audio := raw_time() - offset
	var now := Time.get_ticks_usec()
	var t := audio
	if state == PLAYING and not _paused and _last_usec != 0 and not is_inf(_last):
		var predicted := _last + float(now - _last_usec) / 1000000.0
		var err := audio - predicted
		if absf(err) <= 0.1:
			t = maxf(predicted + err * 0.15, _last)
	_last = t
	_last_usec = now
	return t
