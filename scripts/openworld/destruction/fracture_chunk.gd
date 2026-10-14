extends RigidBody3D
## One section of a breakable open-world building (fracture_structure.gd).
## Ported Oct 14, 2026 from Rauel's Constructive Destruction
## (scripts/fracture_chunk.gd; its INTEGRATION.md describes the engine).
## Same behaviour: frozen until it's knocked loose or loses its support, then
## real rubble that knocks into other sections, and sinks away once it has
## settled. Changes for Pocket Racing: its collision layers (a standing
## section is a wall the cars hit, layer 1; rubble is on RUBBLE_LAYER, which
## the cars don't collide with but which is pushed aside by them), sizes in
## game units, and shorter-lived rubble (a racing game: the road comes back
## sooner).

const RUBBLE_LAYER := 1 << 15
## Seconds a released section may lie still before it sinks away.
const RUBBLE_LIFETIME := 3.0
## Hard cap for rubble that keeps getting kicked around.
const RUBBLE_MAX_AGE := 10.0
## Falling sections hitting standing ones pass on this share of their energy.
const CHAIN := 0.3

var structure: Node3D
var index := -1
var strength := 4000.0
var energy_damage := 0.0
var anchored := false
var released := false
var initial_position := Vector3.ZERO
var dimensions := Vector3.ONE
var material_kind := "brick"
var hit_timer := 0.0
var previous_velocity := Vector3.ZERO
var rest_time := 0.0
var loose_age := 0.0
var fading := false


func _ready() -> void:
	set_meta("fracture_chunk", true)
	continuous_cd = true
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	collision_layer = 1
	collision_mask = 0
	process_mode = Node.PROCESS_MODE_PAUSABLE
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp = 0.06
	angular_damp = 0.16
	var material := PhysicsMaterial.new()
	material.friction = 0.55
	material.bounce = 0.04
	physics_material_override = material
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not released or fading:
		return
	loose_age += delta
	if sleeping or linear_velocity.length() < 0.3:
		rest_time += delta
	else:
		rest_time = 0.0
	if rest_time > RUBBLE_LIFETIME or loose_age > RUBBLE_MAX_AGE or global_position.y < structure.global_position.y - 60.0:
		fade()


func fade() -> void:
	fading = true
	collision_layer = 0
	collision_mask = 0
	freeze = true
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - dimensions.y - 0.8, 1.8).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)


func absorb_energy(energy: float) -> bool:
	if released:
		return false
	energy_damage += maxf(0.0, energy)
	return energy_damage >= strength


func release(impulse: Vector3 = Vector3.ZERO, hit_point: Vector3 = Vector3.ZERO) -> void:
	if released:
		return
	released = true
	freeze = false
	collision_layer = RUBBLE_LAYER
	# The ground and the standing sections (layer 1; the cars too, so they
	# shove rubble aside). Not other rubble: a falling building's sections
	# would otherwise all be in contact with each other at once, the most
	# expensive physics there is (Oct 14: 70 ms frames headless with it,
	# for a tall building); and it sinks away in a few seconds anyway.
	collision_mask = 1
	sleeping = false
	set_physics_process(true)
	if impulse.length_squared() > 0.0:
		apply_impulse(impulse, hit_point - global_position if hit_point != Vector3.ZERO else Vector3.ZERO)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not released:
		return
	hit_timer = maxf(0.0, hit_timer - state.step)
	if hit_timer == 0.0 and previous_velocity.length() > 4.0:
		for i in state.get_contact_count():
			var collider := state.get_contact_collider_object(i)
			if collider == null or collider == self or not collider.has_meta("fracture_chunk"):
				continue
			var relative := previous_velocity - state.get_contact_collider_velocity_at_position(i)
			var impact := absf(relative.dot(state.get_contact_local_normal(i).normalized()))
			var energy := 0.5 * mass * impact * impact * CHAIN
			var other: Node = collider.get("structure")
			if energy > 500.0 and other != null:
				other.apply_energy.call_deferred(state.get_contact_collider_position(i), energy, relative, 0.6)
				hit_timer = 0.3
				break
	previous_velocity = state.linear_velocity
