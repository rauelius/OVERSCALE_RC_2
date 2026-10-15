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
	wind.stream = load("res://assets/sfx/%s.wav" % PlaceAmbience.wind_for(self))
	wind.bus = "Ambience"
	wind.volume_db = wind_db
	wind.autoplay = true
	add_child(wind)

	var murmur: AudioStream = load("res://assets/sfx/crowd_murmur_loop.wav")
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
	_cheer_big = load("res://assets/sfx/crowd_cheer_big.wav")
	# The place's own loops (park birds, the mall, the garage...).
	PlaceAmbience.add_loops(self)


## The crowd roars. big = the finish (longer, louder).
func cheer(big := false) -> void:
	_cheer.stream = _cheer_big if big else _cheer_small
	_cheer.volume_db = 0.0 if big else -3.0
	_cheer.play()
	var music := get_node_or_null("/root/Music")
	if music:
		music.duck(4.0 if big else 2.5)
