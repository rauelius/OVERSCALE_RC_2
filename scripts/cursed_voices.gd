class_name CursedVoices
extends Area3D
## Dudleytown's cursed passage: while you're inside, voices come out of the
## dark around you every few seconds - a child laughing, a man sobbing, a
## dog barking - always from somewhere you can't see.

@export var size := Vector3(80, 20, 80)
@export var sounds: Array[String] = ["child_laugh", "man_sob", "dog_bark"]
@export var every := Vector2(2.5, 5.0)     ## seconds between voices (min, max)
@export var db := -4.0
## How far the voice carries (AudioStreamPlayer3D unit size), and whether it
## comes from ahead off to the side (you drive past it) instead of behind.
@export var unit := 12.0
@export var ahead := false

var _player: RCCar
var _wait := 1.5
var _last := -1
var _streams := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar and not (b as RCCar).bot: _player = b)
	body_exited.connect(func(b): if b == _player: _player = null)
	for s in sounds:
		var path := "res://assets/sfx/%s.wav" % s
		if ResourceLoader.exists(path):
			_streams[s] = load(path)


func _process(delta: float) -> void:
	if _player == null or _streams.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(every.x, every.y)
	var keys := _streams.keys()
	var k := randi() % keys.size()
	if k == _last and keys.size() > 1:
		k = (k + 1) % keys.size()
	_last = k
	# Somewhere off to the side or behind, never in the headlights.
	var back := _player.global_basis.z * (-1.0 if ahead else 1.0)
	var side := _player.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
	var where := _player.global_position + back * randf_range(4.0, 14.0) * (2.0 if ahead else 1.0) + side * randf_range(4.0, 10.0) + Vector3.UP * randf_range(0.5, 3.0)
	var p := AudioStreamPlayer3D.new()
	p.bus = "Ambience"
	p.stream = _streams[keys[k]]
	p.volume_db = db
	p.unit_size = unit
	p.pitch_scale = randf_range(0.9, 1.08)
	get_parent().add_child(p)
	p.global_position = where
	p.play()
	p.finished.connect(p.queue_free)
