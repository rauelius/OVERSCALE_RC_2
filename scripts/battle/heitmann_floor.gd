extends Node3D
## Ward Heitmann House's weak floors (Battlesville arena 8, "Hong Kong
## Krunch"): a patch of burned boards in an upstairs room, `size` across
## (local x, z; this node sits on the floor's top, in the middle of the
## patch). Its tell: drive onto it and the boards creak and sag, dust and
## splinters sift down into the room below for `warn` seconds; then they
## give way and whoever is still on them drops through to the room below
## (an ordinary fall onto a marked floor, `damage` credited to whoever hit
## the car last). The hole stays open `rearm` seconds (longer while anyone
## is over it), then the boards are back.
## Its first child is the boards: a StaticBody3D (collision and looks).
## Builder: tools/build_battle_heitmann.gd.

@export var size := Vector2(7, 7)
@export var warn := 1.3
@export var rearm := 20.0
@export var damage := 8.0

var _state := 0          # 0 armed, 1 creaking (the tell), 2 open
var _t := 0.0
var _scan := 0.0
var _boards: StaticBody3D
var _layer := 1
var _dust: CPUParticles3D


func _ready() -> void:
	_boards = get_child(0) as StaticBody3D if get_child_count() > 0 else null
	if _boards:
		_layer = _boards.collision_layer
	_dust = Weapons.puffs(Color(0.58, 0.52, 0.45, 0.6), 26, 1.5, 0.35)
	_dust.direction = Vector3.DOWN
	_dust.spread = 25.0
	_dust.gravity = Vector3(0, -5, 0)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(size.x * 0.4, 0.1, size.y * 0.4)
	_dust.position = Vector3.DOWN * 1.0
	add_child(_dust)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		0:
			_scan -= delta
			if _scan <= 0.0:
				_scan = 0.15
				if not _cars_on(0.0).is_empty():
					_state = 1
					_t = 0.0
					_dust.emitting = true
					Weapons.play_at(self, global_position, "rattle", 3.0)
		1:
			var k := minf(_t / warn, 1.0)
			if _boards:
				_boards.position = Vector3(randf_range(-0.05, 0.05), -0.3 * k + randf_range(-0.05, 0.05), randf_range(-0.05, 0.05))
			if _t >= warn:
				_give_way()
		2:
			if _t >= rearm and _cars_on(1.0).is_empty():
				_restore()


## Live battle cars over the patch (on it or just above).
func _cars_on(margin: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var inv := global_transform.affine_inverse()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		var lp := inv * car.global_position
		if absf(lp.x) < size.x * 0.5 + margin and absf(lp.z) < size.y * 0.5 + margin and lp.y > -0.6 and lp.y < 3.0:
			out.append(car)
	return out


func _give_way() -> void:
	_state = 2
	_t = 0.0
	_dust.emitting = false
	for car in _cars_on(0.3):
		var r: Node = car.get("battle")
		if r:
			r.call("take_damage", damage, r.get("last_hit_by"), Vector3.DOWN * 2.0, "hazard")
	if _boards:
		_boards.position = Vector3.ZERO
		_boards.collision_layer = 0
		_boards.visible = false
	# Boards and splinters tumbling down, a cloud of dust.
	var planks := CPUParticles3D.new()
	planks.one_shot = true
	planks.amount = 18
	planks.lifetime = 1.6
	planks.explosiveness = 0.85
	planks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	planks.emission_box_extents = Vector3(size.x * 0.4, 0.1, size.y * 0.4)
	planks.direction = Vector3.DOWN
	planks.spread = 30.0
	planks.initial_velocity_min = 1.0
	planks.initial_velocity_max = 3.0
	planks.gravity = Vector3(0, -24, 0)
	planks.angular_velocity_min = -200.0
	planks.angular_velocity_max = 200.0
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.12, 0.35)
	bm.material = Weapons.lit(Color(0.2, 0.15, 0.11), 0.9)
	planks.mesh = bm
	add_child(planks)
	planks.emitting = true
	var cloud := Weapons.puffs(Color(0.55, 0.5, 0.44, 0.55), 22, 1.8, 1.0)
	cloud.one_shot = true
	cloud.explosiveness = 0.8
	cloud.spread = 180.0
	cloud.initial_velocity_min = 1.0
	cloud.initial_velocity_max = 3.5
	cloud.gravity = Vector3(0, -1.5, 0)
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(size.x * 0.4, 0.3, size.y * 0.4)
	add_child(cloud)
	cloud.emitting = true
	# (Nov 23, Q25) The nodes' own methods, not a lambda holding them: a
	# lambda kept the nodes after a scene change freed them ("Lambda capture
	# ... was freed" in the log); a method's hookup goes with its node.
	var gone := get_tree().create_timer(2.5)
	gone.timeout.connect(planks.queue_free)
	gone.timeout.connect(cloud.queue_free)
	Weapons.play_at(self, global_position, "wall_hit", 4.0)


func _restore() -> void:
	_state = 0
	_t = 0.0
	if _boards:
		_boards.position = Vector3.ZERO
		_boards.collision_layer = _layer
		_boards.visible = true
