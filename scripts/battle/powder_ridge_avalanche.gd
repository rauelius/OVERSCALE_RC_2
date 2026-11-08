extends Node3D
## Flurry Ridge's avalanches (Battlesville arena 6, "The Drop Zone"). A
## tagged strip of slope `length` long (down local -Z, level) and `width`
## across. Every `period` seconds it lets go, with its tell first:
##   warning (`warn` s): the fracture line at the top cracks open and glows,
##     snow dust spits off it, a crack and a rumble
##   running: a front of tumbling snow `depth` deep slides down the strip at
##     `speed` (following the ground), damage `dps` to cars in it and one
##     shove downhill as it catches each car; it stops at the strip's end
##     (before the road), its powder cloud settles
## Damage is credited like a hazard volume's (to whoever hit the car last).
## Builder: tools/build_battle_powder_ridge.gd.

@export var length := 50.0
@export var width := 18.0
@export var depth := 5.0
@export var period := 30.0
@export var warn := 2.2
@export var speed := 11.0
@export var dps := 22.0
@export var shove := 9.0
## 0..1: where in its cycle it starts.
@export var phase := 0.0

var _t := 0.0
var _state := 0          # 0 quiet, 1 warning, 2 running
var _front := 0.0
var _hit := {}
var _line: MeshInstance3D
var _line_mat: StandardMaterial3D
var _spit: CPUParticles3D
var _cloud: CPUParticles3D
var _wall: MeshInstance3D
var _scan := 0.0
var _ground_y := 0.0


func _ready() -> void:
	add_to_group("battle_net_sync")
	_t = phase * period
	# The fracture line across the top (dark crack, glows in the warning).
	_line_mat = StandardMaterial3D.new()
	_line_mat.albedo_color = Color(0.3, 0.38, 0.5)
	_line_mat.emission_enabled = true
	_line_mat.emission = Color(0.6, 0.85, 1.0)
	_line_mat.emission_energy_multiplier = 0.0
	var lm := BoxMesh.new()
	lm.size = Vector3(width, 0.06, 0.3)
	_line = MeshInstance3D.new()
	_line.mesh = lm
	_line.material_override = _line_mat
	_line.position = Vector3(0, 0.08, 0)   # (the builder puts this node on the ground)
	add_child(_line)
	_spit = Weapons.puffs(Color(0.95, 0.97, 1.0, 0.75), 30, 1.1, 0.5)
	_spit.direction = Vector3.UP
	_spit.spread = 35.0
	_spit.initial_velocity_min = 2.0
	_spit.initial_velocity_max = 4.0
	_spit.gravity = Vector3(0, -2.0, 0)
	_spit.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spit.emission_box_extents = Vector3(width * 0.5, 0.2, 0.3)
	_spit.position = _line.position
	add_child(_spit)
	# The front: a rolling wall of snow, and its powder cloud.
	_wall = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 1.6
	cap.height = width
	cap.radial_segments = 10
	cap.rings = 3
	_wall.mesh = cap
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.94, 0.96, 1.0)
	wm.roughness = 1.0
	_wall.material_override = wm
	_wall.rotation = Vector3(0, 0, PI * 0.5)
	_wall.visible = false
	add_child(_wall)
	_cloud = Weapons.puffs(Color(0.93, 0.95, 1.0, 0.6), 70, 1.8, 1.6)
	_cloud.direction = Vector3(0, 0.6, -1)
	_cloud.spread = 40.0
	_cloud.initial_velocity_min = 3.0
	_cloud.initial_velocity_max = 7.0
	_cloud.gravity = Vector3(0, 0.6, 0)
	_cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_cloud.emission_box_extents = Vector3(width * 0.5, 0.8, 1.0)
	add_child(_cloud)


## The ground's height under a local point (one ray, straight down).
func _ground(local: Vector3) -> float:
	var p := global_transform * Vector3(local.x, 0, local.z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 60.0)
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else p.y


## (Online, Nov 8) Starts from the top of its cycle at the match's start,
## on every computer at once (BattleManager.hazards_hold, group battle_net_sync).
func net_sync(_seed: int) -> void:
	_t = phase * period


func _physics_process(delta: float) -> void:
	if BattleManager.hazards_hold:
		return
	_t += delta
	match _state:
		0:
			if _t >= period - warn:
				_state = 1
				_t = 0.0
				_spit.emitting = true
				Weapons.play_at(self, global_position + Vector3.UP, "glass_crack", 2.0)
				Weapons.play_at(self, global_position + Vector3.UP, "rumble", 4.0)
		1:
			_line_mat.emission_energy_multiplier = 1.5 + 1.5 * sin(_t * 18.0)
			_line.scale = Vector3(1.0, 1.0, 1.0 + _t / warn * 3.0)
			if _t >= warn:
				_state = 2
				_t = 0.0
				_front = 0.0
				_hit.clear()
				_spit.emitting = false
				_wall.visible = true
				_cloud.emitting = true
				_ground_y = _ground(Vector3.ZERO)
				Weapons.play_at(self, global_position + Vector3.UP, "rumble", 6.0)
		2:
			_front += speed * delta
			_line_mat.emission_energy_multiplier = maxf(_line_mat.emission_energy_multiplier - delta * 2.0, 0.0)
			var local := Vector3(0, 0, -_front)
			_scan -= delta
			if _scan <= 0.0:
				_scan = 0.1
				_ground_y = _ground(local)
			var y := _ground_y - global_position.y
			_wall.position = Vector3(0, y + 0.9, -_front)
			_cloud.position = Vector3(0, y + 1.2, -_front)
			_hurt()
			if _front >= length:
				_state = 0
				_t = 0.0
				_wall.visible = false
				_cloud.emitting = false
				_line.scale = Vector3.ONE


func _hurt() -> void:
	var inv := global_transform.affine_inverse()
	var dt := get_physics_process_delta_time()
	var down := -global_basis.z
	down.y = 0.0
	down = down.normalized()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		var lp := inv * car.global_position
		if absf(lp.x) > width * 0.5 + 0.8 or lp.z > -_front + depth or lp.z < -_front - 1.0:
			continue
		if absf(car.global_position.y - (_ground_y + 1.0)) > 4.0:
			continue
		var r: Node = car.get("battle")
		if r == null:
			continue
		var by: Node = r.get("last_hit_by")
		if not _hit.has(car):
			_hit[car] = true
			r.call("take_damage", dps * 0.4, by, down * shove + Vector3.UP * 3.0, "hazard")
		else:
			r.call("take_damage", dps * dt, by, Vector3.ZERO, "hazard")
