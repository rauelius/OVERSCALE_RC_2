class_name TutorialMode
extends Node
## (Nov 25) A mode's side of a tutorial (TutorialRunner): what each step
## sets up, when it's done, and holding the car still. Glowing rings for
## "go here" targets are drawn in code (Q2: no new art).

var runner: TutorialRunner
var manager: Node
var _rings: Array[Node3D] = []
var _t := 0.0


## The level's just started (from the manager's _ready).
func setup() -> void:
	pass


## Where the talking box's top edge goes (1600 x 900 HUD units).
func box_top() -> float:
	return 12.0


## The player's car.
func car() -> RCCar:
	return null


func hold(on: bool) -> void:
	var c := car()
	if c and on:
		c.controls_enabled = false
	elif c and not on:
		c.controls_enabled = true


## The lines a step plays when it starts (normally all of them).
func step_lines(_id: String, lines: Array, _resumed: bool) -> Array:
	return lines


func begin_step(_id: String, _resumed: bool) -> void:
	pass


## Is the step done? (Every physics frame while it's on.)
func check(_id: String, _delta: float) -> bool:
	return false


## The step's own lines have all played.
func lines_over(_id: String) -> void:
	pass


## May the reminder play now?
func reminder_ok(_id: String) -> bool:
	return true


## The step's done and its last line played. True: the mode carries on by
## itself (don't start the next step).
func after_step(_id: String) -> bool:
	return false


## Leaving a step ("" = the tutorial's over).
func end_step(_id: String) -> void:
	clear_rings()


func _process(delta: float) -> void:
	_t += delta
	for r in _rings:
		if is_instance_valid(r):
			r.rotation.z += delta * 0.8
			var s := 1.0 + sin(_t * 4.0) * 0.06
			r.scale = Vector3(s, s, s)


# ------------------------------------------------------------ rings
## A glowing ring standing at `at`, facing `facing` (drive through it).
func ring(at: Vector3, facing: Vector3, radius := 3.2) -> Node3D:
	var holder := Node3D.new()
	holder.name = "TutorialRing"
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.35
	tm.outer_radius = radius
	tm.rings = 32
	tm.ring_segments = 10
	mi.mesh = tm
	mi.rotation.x = PI * 0.5   # (a torus lies flat: stand it up)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.7, 0.18, 0.75)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.1)
	mat.emission_energy_multiplier = 2.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var world := manager.get_parent() as Node3D if manager.get_parent() is Node3D else manager.get_tree().current_scene as Node3D
	world.add_child(holder)
	holder.global_position = at + Vector3.UP * radius * 0.9
	var f := Vector3(facing.x, 0.0, facing.z)
	if f.length() > 0.01:
		holder.look_at(holder.global_position + f.normalized(), Vector3.UP)
	_rings.append(holder)
	return holder


func clear_rings() -> void:
	for r in _rings:
		if is_instance_valid(r):
			r.queue_free()
	_rings.clear()


## Is the car within `reach` metres (flat) of the ring?
func at_ring(r: Node3D, reach := 5.0) -> bool:
	var c := car()
	if c == null or r == null or not is_instance_valid(r):
		return false
	var d := r.global_position - c.global_position
	return Vector2(d.x, d.z).length() < reach and absf(d.y) < 7.0


## The ground under a point (for rings and props).
func ground_at(p: Vector3) -> Vector3:
	var w := car().get_world_3d() if car() else null
	if w == null:
		return p
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p + Vector3.DOWN * 40.0)
	if car():
		q.exclude = [car().get_rid()]
	var hit := w.direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else p
