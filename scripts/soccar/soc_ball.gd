class_name SocBall
extends RigidBody3D
## The Soc-Car ball (Rauel's Soc-Car design doc, Oct 9). It rolls and bounces
## off the arena by itself (a RigidBody with its own, floatier gravity);
## the cars don't push it physically (they're on another collision layer):
## each tick it checks every car's hitbox and, if they touch, works out the
## hit itself: the car's motion goes into the ball (center hits push it
## along, low hits lift it, side hits redirect it), plus a little extra
## "shot" along the line from the car to the ball, more for a dodge.

signal touched(car: RCCar)
signal floor_hit

const RADIUS := 1.6
const GRAVITY := 16.0
const MAX_SPEED := 75.0
const RESTITUTION := 0.55
## Car hitbox (half sizes, about the car's middle): a little bigger than
## the car's own collision, so a touch looks like a touch.
const HALF := Vector3(0.72, 0.48, 1.18)
const HIT_CENTER := Vector3(0, 0.45, 0)

var cars: Array[RCCar] = []
var last_touch: RCCar = null
var _cool := {}
var _was_on_floor := false
var _shadow: MeshInstance3D


func _ready() -> void:
	add_to_group("soc_ball")
	gravity_scale = 0.0
	mass = 1.0
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.03
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.4
	collision_layer = 1 << 9          # (layer 10: the cars don't collide with it)
	collision_mask = 1
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.6
	pm.friction = 0.35
	physics_material_override = pm
	process_physics_priority = 10     # after the cars have moved
	if get_node_or_null("Shape") == null:
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		var sh := SphereShape3D.new()
		sh.radius = RADIUS
		cs.shape = sh
		add_child(cs)
	if get_node_or_null("Mesh") == null:
		_make_look()
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	var q := QuadMesh.new()
	q.size = Vector2(RADIUS * 2.2, RADIUS * 2.2)
	q.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = q
	var sm := ShaderMaterial.new()
	var sh2 := Shader.new()
	sh2.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform float fade = 1.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - smoothstep(0.55, 1.0, d)) * 0.45 * fade;
}
"""
	sm.shader = sh2
	_shadow.material_override = sm
	_shadow.top_level = true
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


func _make_look() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var sp := SphereMesh.new()
	sp.radius = RADIUS
	sp.height = RADIUS * 2.0
	sp.radial_segments = 32
	sp.rings = 16
	mi.mesh = sp
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/soc_ball.gdshader")
	mi.material_override = m
	add_child(mi)
	# A dark outline so the ball reads against any background.
	var ol := MeshInstance3D.new()
	ol.name = "Outline"
	var sp2 := SphereMesh.new()
	sp2.radius = RADIUS * 1.06
	sp2.height = RADIUS * 2.12
	sp2.radial_segments = 24
	sp2.rings = 12
	ol.mesh = sp2
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.albedo_color = Color(0.05, 0.05, 0.08)
	om.cull_mode = BaseMaterial3D.CULL_FRONT
	ol.material_override = om
	ol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ol)


func reset_to(p: Vector3, v := Vector3.ZERO) -> void:
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, p))
	global_position = p
	linear_velocity = v
	angular_velocity = Vector3.ZERO
	last_touch = null
	_cool.clear()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var v := state.linear_velocity
	v.y -= GRAVITY * state.step
	if v.length() > MAX_SPEED:
		v = v.normalized() * MAX_SPEED
	state.linear_velocity = v
	# The main floor (for the zero-clock rule): a contact below the ball
	# that faces straight up, near floor level.
	var on_floor := false
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		if n.y > 0.9 and state.transform.origin.y < RADIUS + 0.6:
			on_floor = true
	if on_floor and not _was_on_floor:
		floor_hit.emit.call_deferred()
	_was_on_floor = on_floor


func _physics_process(delta: float) -> void:
	for k in _cool.keys():
		_cool[k] = float(_cool[k]) - delta
	for c in cars:
		if is_instance_valid(c) and c.visible and c.is_inside_tree():
			_touch(c)
	# The shadow straight below (where it'll land), fading with height.
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 60.0, 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		_shadow.visible = false
	else:
		_shadow.visible = true
		var p: Vector3 = hit["position"]
		_shadow.global_transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.05)
		(_shadow.material_override as ShaderMaterial).set_shader_parameter("fade", clampf(1.0 - (global_position.y - p.y) / 30.0, 0.25, 1.0))


func _touch(c: RCCar) -> void:
	var xf := c.global_transform
	var local := xf.affine_inverse() * global_position - HIT_CENTER
	var closest := local.clamp(-HALF, HALF)
	var d := local - closest
	var dist := d.length()
	var inside := dist < 0.001
	if dist >= RADIUS and not inside:
		return
	var n_local := d / dist if not inside else Vector3(0, 1, 0)
	var n := (xf.basis * n_local).normalized()
	var hit_point := xf * (closest + HIT_CENTER)
	# Out of the car.
	var out := hit_point + n * (RADIUS + 0.02)
	var v := linear_velocity
	var cv := c.velocity
	var rel := v - cv
	var vn := rel.dot(n)
	if vn < 0.0:
		v -= n * vn * (1.0 + RESTITUTION)
		# The shot: along the line from the car's middle to the ball, flatter
		# than it really is, stronger for a quick hit, more for a dodge.
		var key := c.get_instance_id()
		if float(_cool.get(key, 0.0)) <= 0.0:
			var dv := minf(rel.length(), 46.0)
			var line := global_position - xf * HIT_CENTER
			line.y *= 0.35
			line = line.normalized()
			var s := lerpf(0.65, 0.5, clampf(dv / 46.0, 0.0, 1.0))
			if c.stunt != null and c.stunt.has_method("dodging") and bool(c.stunt.call("dodging")):
				s *= 1.3
			v += line * dv * s
			_cool[key] = 0.12
			last_touch = c
			touched.emit(c)
			if dv > 6.0:
				Weapons.play_at(get_parent(), global_position, "bumper", clampf(-14.0 + dv * 0.3, -14.0, 0.0))
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(global_basis, out))
	global_position = out
	linear_velocity = v
	# (The car feels it a little.)
	if vn < -4.0:
		c.speed *= 0.97
