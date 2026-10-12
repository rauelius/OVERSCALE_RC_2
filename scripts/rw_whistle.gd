extends Area3D
## A whistle out of the dark as a driver comes up on Dudleytown's hidden
## shortcut (Oct 11 notes). A box across the road, facing along it (-Z): a
## player's car driving forward into it plays the sound from `source` (a
## world point, the shortcut's mouth), in 3D. Bots don't set it off. The
## recording is loaded at run time, and only if it has been imported, so
## the track works without it.

@export var size := Vector3(16, 6, 3)
@export var source := Vector3.ZERO
@export var sound_path := "res://assets/sfx/dudleytown_whistle.wav"
@export var volume_db := 2.0
@export var unit_size := 14.0
@export var cooldown := 8.0     # seconds before the same car sets it off again

var _player: AudioStreamPlayer3D
var _last := {}   # car instance id -> msec it last set it off


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	add_child(cs)
	if not ResourceLoader.exists(sound_path):
		return
	var stream := load(sound_path) as AudioStream
	if stream == null:
		return
	_player = AudioStreamPlayer3D.new()
	_player.name = "Whistle"
	_player.stream = stream
	_player.bus = "SFX"
	_player.volume_db = volume_db
	_player.unit_size = unit_size
	_player.max_distance = unit_size * 7.0
	_player.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(_player)
	_player.global_position = source
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	var car := body as RCCar
	if car == null or car.bot or _player == null:
		return
	# Only driving on toward the shortcut (not respawned here, not reversing).
	if car.velocity.dot(-global_basis.z) < 3.0:
		return
	var now := Time.get_ticks_msec()
	var id := car.get_instance_id()
	if now - int(_last.get(id, -100000)) < int(cooldown * 1000.0):
		return
	_last[id] = now
	if not _player.playing:
		_player.play()
