class_name TrackAmbience
extends Node3D
## Background sound for a track: wind everywhere, plus crowd murmur coming
## from wherever spectators are (any Marker3D children of this node), plus
## the place's own loops from PlaceAmbience (a park, the mall, a garage).
## The RaceManager calls cheer() for the lap roar.

## Wind loudness (dB).
@export var wind_db := -14.0
## Crowd murmur loudness at each spectator spot (dB).
@export var crowd_db := 2.0
## How far the crowd murmur carries.
@export var crowd_range := 60.0

var _cheer: AudioStreamPlayer
var _cheer_small: AudioStream
var _cheer_big: AudioStream


func _ready() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = load(SfxPath.sfx(PlaceAmbience.wind_for(self)))
	wind.bus = "Ambience"
	wind.volume_db = wind_db
	wind.autoplay = true
	add_child(wind)

	var murmur: AudioStream = load("res://assets/sfx/crowd_murmur_loop.ogg")
	for spot in get_children():
		if spot is Marker3D:
			var p := AudioStreamPlayer3D.new()
			p.stream = murmur
			p.bus = "Ambience"
			p.volume_db = crowd_db
			p.unit_size = crowd_range * 0.25
			p.max_distance = crowd_range * 3.0
			p.autoplay = true
			spot.add_child(p)

	_cheer = AudioStreamPlayer.new()
	_cheer.bus = "Ambience"
	add_child(_cheer)
	_cheer_small = load("res://assets/sfx/crowd_cheer.wav")
	_cheer_big = load("res://assets/sfx/crowd_cheer_big.ogg")
	# The place's own loops (park birds, the mall, the garage...).
	PlaceAmbience.add_loops(self)
	_keep_under_music.call_deferred()


## (Nov 4, Rauel: "Background sounds should come through the music, but NOT
## overshadow it... if it's long, it should stay in the background.") Every
## looping sound on this track's Ambience bus (the wind, the crowd stands,
## the builders' and PlaceAmbience's loops) is kept at least UNDER_MUSIC dB
## below the music, even right next to it. One-shots (the cheer) are left
## alone. The music plays at Music.TARGET_LUFS on the Music bus.
const UNDER_MUSIC := 6.0
## Loops louder than the usual -24 LUFS beds (measured with ffmpeg ebur128).
const LOOP_LUFS := {"crowd_murmur_loop.ogg": -15.0}   # (Nov 29: was the .wav)


func _keep_under_music() -> void:
	var root := owner if owner else get_parent()
	if root == null:
		return
	var music_bus := AudioServer.get_bus_index("Music")
	var amb_bus := AudioServer.get_bus_index("Ambience")
	if music_bus < 0 or amb_bus < 0:
		return
	var music_at := float(load("res://scripts/music.gd").TARGET_LUFS) + AudioServer.get_bus_volume_db(music_bus)
	for n in root.find_children("*", "", true, false):
		if n == _cheer or not (n is AudioStreamPlayer or n is AudioStreamPlayer3D):
			continue
		if str(n.get("bus")) != "Ambience":
			continue
		var st: AudioStream = n.get("stream")
		if st == null or not _loops(st):
			continue
		var lufs := float(LOOP_LUFS.get(st.resource_path.get_file(), -24.0))
		# Its loudest (at full volume, right beside it) <= the music - UNDER_MUSIC.
		var most := music_at - UNDER_MUSIC - lufs - AudioServer.get_bus_volume_db(amb_bus)
		n.set("volume_db", minf(float(n.get("volume_db")), most))


static func _loops(st: AudioStream) -> bool:
	if st is AudioStreamWAV:
		return (st as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if st is AudioStreamOggVorbis:
		return (st as AudioStreamOggVorbis).loop
	if st is AudioStreamMP3:
		return (st as AudioStreamMP3).loop
	return false


## The crowd roars. big = the finish (longer, louder).
func cheer(big := false) -> void:
	_cheer.stream = _cheer_big if big else _cheer_small
	_cheer.volume_db = 0.0 if big else -3.0
	_cheer.play()
	var music := get_node_or_null("/root/Music")
	if music:
		music.duck(4.0 if big else 2.5)
