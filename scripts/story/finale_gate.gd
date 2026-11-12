extends Node3D
## The pearly gates on the Finale's sky road (Nov 12, Rauel): shut as you
## come up through the clouds, they swing open when the first car (you or
## Ernesto) gets near, with their creak and a fanfare of trumpets.
## (Nov 12, Rauel: "I heard no fanfare": it was a quiet recording on the
## ambience bus, and it went off when Ernesto got there. It now plays for
## you, as you come up to the gates, at the music's loudness.)
## Its children "DoorL" and "DoorR" are the doors' hinges: each swings
## `open_deg` about its hinge, away from the cars, so the road ahead clears.

@export var trigger := 170.0
@export var open_deg := 100.0
@export var open_time := 2.6
@export var gate_sound: AudioStream
@export var fanfare: AudioStream

var _l: Node3D
var _r: Node3D
var _t := -1.0
var _check := 0.0
var _played := false


func _ready() -> void:
	_l = get_node_or_null("DoorL") as Node3D
	_r = get_node_or_null("DoorR") as Node3D


func _process(delta: float) -> void:
	if _t < 0.0 or not _played:
		_check -= delta
		if _check <= 0.0:
			_check = 0.15
			for c in get_tree().get_nodes_in_group("cars"):
				var dist := (c as Node3D).global_position.distance_to(global_position)
				if _t < 0.0 and dist < trigger:
					_open()
				if not _played and dist < trigger + 90.0 and not bool(c.get("bot")):
					_fanfare()
	if _t < 0.0:
		return
	if _t >= 1.0:
		return
	_t = minf(_t + delta / open_time, 1.0)
	var a := deg_to_rad(open_deg) * smoothstep(0.0, 1.0, _t)
	if _l:
		_l.rotation.y = a
	if _r:
		_r.rotation.y = PI - a


func _open() -> void:
	_t = 0.0
	if gate_sound:
		var s := AudioStreamPlayer3D.new()
		s.stream = gate_sound
		s.bus = "SFX"
		s.unit_size = 60.0
		s.max_distance = 600.0
		s.volume_db = 4.0
		add_child(s)
		s.play()



func _fanfare() -> void:
	_played = true
	if fanfare:
		var f := AudioStreamPlayer.new()
		f.stream = fanfare
		f.bus = "SFX"
		f.volume_db = 9.0     # (the recording sits about 9 dB under the music)
		add_child(f)
		f.play()
