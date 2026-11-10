class_name RealmZone
extends Area3D
## (Nov 10, the Finale's sky) Another world while you're inside: the nodes
## in group `hide_group` (Connecticut's ground, sea and scenery) are hidden,
## the ones in `show_group` (the Earth far below) shown, the camera sees
## much further, and the fog thins to a high-altitude haze. Everything goes
## back when you leave. Only this computer's players count (not the AI).

@export var size := Vector3(100, 100, 100)
@export var hide_group := "realm_ground"
@export var show_group := "realm_sky"
@export var far := 60000.0
@export var fog_color := Color(0.62, 0.74, 0.9)
@export var fog_density := 0.00003

var _inside := 0
var _on := false
var _env: Environment
var _base_far := 0.0
var _base_fog := Color.WHITE
var _base_density := 0.0
var _base_sky_affect := 1.0
var _cam: Camera3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside += 1)
	body_exited.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = maxi(_inside - 1, 0))
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		# (The track's own fog, from the start: zones fading in and out
		# around this one never get mistaken for it.)
		_base_fog = _env.fog_light_color
		_base_density = _env.fog_density
		_base_sky_affect = _env.fog_sky_affect
	for n in get_tree().get_nodes_in_group(show_group):
		(n as Node3D).visible = false


func _process(_d: float) -> void:
	if _inside > 0 and not _on:
		_switch(true)
	elif _inside == 0 and _on:
		_switch(false)
	if _on and _env:
		# (Held every frame: the cloud zone below fades its own fog back.)
		_env.fog_light_color = fog_color
		_env.fog_density = fog_density
		_env.fog_sky_affect = 0.0   # (the sky stays itself with the camera seeing far)


func _switch(on: bool) -> void:
	_on = on
	for n in get_tree().get_nodes_in_group(hide_group):
		(n as Node3D).visible = not on
	for n in get_tree().get_nodes_in_group(show_group):
		(n as Node3D).visible = on
	if on:
		_cam = get_viewport().get_camera_3d()
		if _cam:
			_base_far = _cam.far
			_cam.far = far
	else:
		if is_instance_valid(_cam):
			_cam.far = _base_far
		if _env:
			_env.fog_light_color = _base_fog
			_env.fog_density = _base_density
			_env.fog_sky_affect = _base_sky_affect


func _exit_tree() -> void:
	if _on:
		_switch(false)
