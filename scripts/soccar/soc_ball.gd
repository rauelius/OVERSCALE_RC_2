class_name SocBall
extends RigidBody3D
## The WheelBall ball (Rauel's Soc-Car design doc, Oct 9; the mode was
## Soc-Car until Oct 15). It rolls and bounces
## off the arena by itself (a RigidBody with its own, floatier gravity);
## the cars don't push it physically (they're on another collision layer):
## each tick it checks every car's hitbox and, if they touch, works out the
## hit itself: the car's motion goes into the ball (center hits push it
## along, low hits lift it, side hits redirect it), plus a little extra
## "shot" along the line from the car to the ball, more for a dodge.
## A car boosting next to it blows it away (its exhaust, strongest straight
## behind the car), and a sonic boom's shockwave knocks it away from the car
## (Oct 13, Rauel). It's a little heavier since Oct 13 too (Rauel: "bouncing
## around too much"): it falls faster and bounces lower.

signal touched(car: RCCar)
signal floor_hit

const RADIUS := 1.6
const GRAVITY := 19.0     # (was 16 before Oct 13)
const MAX_SPEED := 64.0   # (75 with the faster cars)
const RESTITUTION := 0.5  # off a car (was 0.55)
## Ball / car mass (Oct 15, Rauel: "the ball is a little heavier" than the
## reference game's, whose ball is 1/6 of its car): a hit gives the ball
## less of the car's speed (~1.8x instead of ~2.1x).
const BALL_CAR_MASS := 0.25
## Soft touches (dribbles, the ball on the roof) barely bounce; full
## RESTITUTION from a 12 m/s closing speed.
const SOFT_RESTITUTION := 0.1
const BOUNCE := 0.5       # off the arena (was 0.6)
## Boost exhaust: how far behind the car it reaches (m from the exhaust to
## the ball's surface) and how hard it pushes the ball at the exhaust, straight
## behind the car (m/s each second; beside the car about a third, ahead of
## it nothing). It fades with distance squared, like a real blast.
const BLAST_RANGE := 4.5
const BLAST_ACCEL := 26.0
const EXHAUST := Vector3(0, 0.45, 1.25)   # the back of the car, car space
## A sonic boom's shockwave: its reach (m from the car to the ball's surface)
## and the kick at point blank (m/s), fading with distance squared, so the
## closer the car passes the harder it goes, like a strong gust (Oct 14,
## Rauel: it should knock the ball around, "but not extremely"; was 7 m and
## 9 m/s, hardly seen). SocRig blows the other cars about with it too.
const BOOM_RANGE := 9.0
const BOOM_KICK := 15.0
## ...and it knocks a carried ball off the carrier's nose only with at least
## this kick (m/s; about 3 m from the ball). Oct 16: any kick at all did, so
## a car going supersonic 9-10 m away dropped the ball with a 0.1 m/s puff,
## before its tackle could land. Weaker, the carry holds it.
const BOOM_STRIP := 6.0
## Static charge (Oct 14, Rauel; SocRig): a charged car within PULL_RANGE
## (m, car to ball) pulls the ball toward its nose at PULL_ACCEL (m/s each
## second, more the closer it is), and once it's within CATCH_DIST of the
## carry point it sticks there, held by a spring. It comes loose when another
## car touches the ball, when an opponent rams the carrier at KNOCK_CLOSING
## or more while boosting (a tackle: SocManager.fumble_chance, Oct 15; a hit
## without boost never does), when the carrier passes it on (the powerslide
## button: FLING_SPEED along the nose, a little up), or if it gets torn
## away (CARRY_BREAK). A car that's just lost it can't take it straight back.
const PULL_RANGE := 9.0
const PULL_ACCEL := 40.0
const CATCH_DIST := 1.4
const CARRY := Vector3(0, 0.7, -2.9)     ## the carry point, car space (on the nose)
const CARRY_SPRING := 20.0
const CARRY_BREAK := 4.5
const KNOCK_CLOSING := 9.0
const FLING_SPEED := 22.0
const FLING_UP := 7.0
## Car hitbox (half sizes, about the car's middle): a little bigger than
## the car's own collision, so a touch looks like a touch.
const HALF := Vector3(0.72, 0.48, 1.18)
const HIT_CENTER := Vector3(0, 0.45, 0)

var cars: Array[RCCar] = []
## Bodies the ball goes through (the 3-point goals' car screens, SocField):
## left out of its own shape queries too. SocManager fills it.
var pass_through: Array[RID] = []
var last_touch: RCCar = null
var carrier: RCCar = null      ## the car carrying the ball (static charge)
var _no_catch := {}            ## car -> seconds before it can catch again
var _cool := {}
var _was_on_floor := false
var _shadow: MeshInstance3D
var _impact: AudioStreamPlayer3D
## Rauel's recorded ball hits (Oct 15): three takes, one picked per hit.
var _impact_takes: Array[AudioStream] = []
var _sound_cool := 0.0


func _ready() -> void:
	add_to_group("soc_ball")
	gravity_scale = 0.0
	mass = 1.0
	continuous_cd = true
	can_sleep = false
	max_contacts_reported = 8
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.03
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.4
	collision_layer = 1 << 9          # (layer 10: the cars don't collide with it)
	collision_mask = 1
	var pm := PhysicsMaterial.new()
	pm.bounce = BOUNCE
	pm.friction = 0.35
	physics_material_override = pm
	process_physics_priority = 10     # after the cars have moved
	_impact = AudioStreamPlayer3D.new()
	for f in ["dodgeball_impact", "dodgeball_impact_2", "dodgeball_impact_3"]:
		if ResourceLoader.exists("res://assets/sfx/%s.wav" % f):
			_impact_takes.append(load("res://assets/sfx/%s.wav" % f))
	_impact.stream = _impact_takes[0] if not _impact_takes.is_empty() else null
	_impact.bus = "SFX"
	_impact.max_distance = 90.0
	add_child(_impact)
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
	release()
	_no_catch.clear()
	_was_on_floor = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var v := state.linear_velocity
	v.y -= GRAVITY * state.step
	if v.length() > MAX_SPEED:
		v = v.normalized() * MAX_SPEED
	state.linear_velocity = v
	# The main floor (for the zero-clock rule): a contact below the ball
	# that faces straight up, near floor level.
	var on_floor := false
	var impact := 0.0
	_sound_cool = maxf(0.0, _sound_cool - state.step)
	for i in state.get_contact_count():
		impact = maxf(impact, state.get_contact_impulse(i).length())
		# "Local" identifies this body's contact; Godot supplies the normal
		# in world axes. Rotating it again would make a spinning ball miss landings.
		var n := state.get_contact_local_normal(i)
		if n.y > 0.9 and state.transform.origin.y < RADIUS + 0.6:
			on_floor = true
	if on_floor and not _was_on_floor:
		floor_hit.emit.call_deferred()
	_was_on_floor = on_floor
	if impact > 2.0 and _sound_cool <= 0.0:
		_sound_cool = 0.09
		_play_impact.call_deferred(impact)


func _play_impact(strength: float) -> void:
	if _impact == null:
		return
	if _impact_takes.size() > 1:
		_impact.stream = _impact_takes.pick_random()
	# (The recorded takes keep their sharp crack, so the files sit 4 dB
	# under the old synthesized hit; the +4 here puts them back level.)
	_impact.volume_db = clampf(-18.0 + strength * 0.45, -18.0, 2.0)
	_impact.pitch_scale = lerpf(1.12, 0.85, clampf(strength / 60.0, 0.0, 1.0))
	_impact.play()


func on_main_floor() -> bool:
	return _was_on_floor


func _physics_process(delta: float) -> void:
	for k in _cool.keys():
		_cool[k] = float(_cool[k]) - delta
	for k in _no_catch.keys():
		_no_catch[k] = float(_no_catch[k]) - delta
		if float(_no_catch[k]) <= 0.0:
			_no_catch.erase(k)
	if not freeze:
		_static_pull(delta)
		# (A frozen ball is dead: the kickoff wait, or in the net after a
		# goal while the scorer takes a victory roll. Nobody can touch it.)
		_boost_blast(delta)
		_resolve_car_contacts()
	if carrier:
		_hold(delta)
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


## All contacts use the same starting state, so a pinch does not depend on
## which team was added to the cars array first. Single touches stay identical.
func _resolve_car_contacts() -> void:
	var at := global_position
	var incoming := linear_velocity
	var correction := Vector3.ZERO
	var impulse := Vector3.ZERO
	var count := 0
	var active: Array[RCCar] = []
	for c in cars:
		if is_instance_valid(c) and c.visible and c.is_inside_tree():
			active.append(c)
	active.sort_custom(func(a, b): return a.get_instance_id() < b.get_instance_id())
	var knocked: RCCar = null
	for c in active:
		if c == carrier:
			continue
		var contact := _contact(c, at, incoming)
		if contact.is_empty():
			continue
		if carrier:
			knocked = c
		correction += (contact.out as Vector3) - at
		impulse += (contact.velocity as Vector3) - incoming
		count += 1
	if count == 0:
		return
	if knocked:
		release()        # another car got to it: it's loose
	var out := at + correction / count
	# Pushed out of a car only as far as the arena allows: a car upside down
	# on top of the ball (a mirrored dodge at kickoff) would otherwise put it
	# through the floor (found Oct 13).
	if out.distance_to(at) > 0.001:
		var q := PhysicsShapeQueryParameters3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = RADIUS * 0.95
		q.shape = sphere
		q.transform = Transform3D(Basis.IDENTITY, at)
		q.motion = out - at
		q.collision_mask = 1
		var ex: Array[RID] = [get_rid()]
		ex.append_array(pass_through)
		q.exclude = ex
		var safe := get_world_3d().direct_space_state.cast_motion(q)
		if safe.size() == 2 and safe[0] < 1.0:
			out = at + (out - at) * safe[0]
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(global_basis, out))
	global_position = out
	linear_velocity = (incoming + impulse).limit_length(MAX_SPEED)


func _contact(c: RCCar, at: Vector3, incoming: Vector3) -> Dictionary:
	var xf := c.global_transform
	var local := xf.affine_inverse() * at - HIT_CENTER
	var closest := local.clamp(-HALF, HALF)
	var d := local - closest
	var dist := d.length()
	var inside := dist < 0.001
	if dist >= RADIUS and not inside:
		return {}
	var n_local := d / dist if not inside else Vector3(0, 1, 0)
	var n := (xf.basis * n_local).normalized()
	# The ball square under the car's floor (all four wheels on it): a flip
	# reset, the dodge comes back (SocRig).
	if n_local.y < -0.85 and absf(local.x) < 0.45 and absf(local.z) < 0.7 and c.stunt != null and c.stunt.has_method("wheels_on_ball"):
		c.stunt.call("wheels_on_ball")
	var hit_point := xf * (closest + HIT_CENTER)
	# Out of the car.
	var out := hit_point + n * (RADIUS + 0.02)
	var v := incoming
	var cv := c.velocity
	var rel := v - cv
	var vn := rel.dot(n)
	if vn < 0.0:
		var e := lerpf(SOFT_RESTITUTION, RESTITUTION, clampf((-vn - 2.0) / 10.0, 0.0, 1.0))
		v -= n * vn * (1.0 + e) / (1.0 + BALL_CAR_MASS)
		# The shot: along the line from the car's middle to the ball, flatter
		# than it really is, stronger for a quick hit, more for a dodge.
		var key := c.get_instance_id()
		if float(_cool.get(key, 0.0)) <= 0.0:
			# Closing speed powers a shot; sideways skimming should only nudge it.
			var dv := minf(-vn, 46.0)
			var line := at - xf * HIT_CENTER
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
				_play_impact(dv)
	# (The car feels it a little.)
	if vn < -4.0:
		c.speed *= 0.97
	return {"out": out, "velocity": v}


## Boost exhaust from any car boosting near the ball: a push away from the
## car's tail, full straight behind it, about a third beside it, none
## ahead of it, fading to nothing at BLAST_RANGE.
func _boost_blast(delta: float) -> void:
	var push := Vector3.ZERO
	for c in cars:
		if is_instance_valid(c) and c.visible and c.is_boosting:
			push += blast_from(c, global_position) * delta
	if push != Vector3.ZERO:
		linear_velocity = (linear_velocity + push).limit_length(MAX_SPEED)


## The exhaust's push on a ball centred at `at` from boosting car `c`, in m/s
## each second (zero out of range or ahead of the car).
func blast_from(c: RCCar, at: Vector3) -> Vector3:
	var xf := c.global_transform
	var to := at - xf * EXHAUST
	var d := maxf(to.length() - RADIUS, 0.0)
	if d >= BLAST_RANGE or to.length() < 0.01:
		return Vector3.ZERO
	var dir := to.normalized()
	var back := dir.dot(xf.basis.z.normalized())   # 1 straight behind, -1 ahead
	var spread := (0.3 + 0.7 * smoothstep(-0.2, 1.0, back)) * smoothstep(-0.8, -0.3, back)
	var fade := 1.0 - d / BLAST_RANGE
	return dir * BLAST_ACCEL * spread * fade * fade


# ------------------------------------------------------------ static charge

func _rig(c: RCCar) -> SocRig:
	return c.stunt as SocRig if c and c.stunt is SocRig else null


## Charged cars pull the ball in, and catch it once it's at the nose.
func _static_pull(delta: float) -> void:
	if carrier:
		return
	var best: RCCar = null
	var bd := PULL_RANGE
	for c in cars:
		if not is_instance_valid(c) or not c.visible or _no_catch.has(c):
			continue
		var r := _rig(c)
		if r == null or not r.is_charged():
			continue
		var d := global_position.distance_to(c.global_transform * CARRY)
		if d < bd:
			bd = d
			best = c
	if best == null:
		return
	if bd < CATCH_DIST:
		carrier = best
		_rig(best).carrying = true
		last_touch = best
		touched.emit(best)
		Weapons.play_at(get_parent(), global_position, "magnet_lock", -6.0)
		return
	var to := best.global_transform * CARRY - global_position
	var pull := PULL_ACCEL * (1.0 + 1.5 * (1.0 - bd / PULL_RANGE))
	# (Toward the nose, and the car's own motion, so it doesn't trail behind.)
	var want := best.velocity + to.normalized() * minf(to.length() * 4.0, 18.0)
	linear_velocity = linear_velocity.move_toward(want, pull * delta).limit_length(MAX_SPEED)


## Carried: held on the nose by a spring, moving with the car.
func _hold(delta: float) -> void:
	var r := _rig(carrier)
	if not is_instance_valid(carrier) or not carrier.visible or r == null or not r.carrying:
		release(false)
		return
	var target := carrier.global_transform * CARRY
	var off := target - global_position
	if off.length() > CARRY_BREAK:
		release()      # torn away (a wall, a bad landing)
		return
	linear_velocity = (carrier.velocity + off * CARRY_SPRING).limit_length(MAX_SPEED)
	angular_velocity = angular_velocity.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))


## The ball's loose: the carrier loses the charge and can't catch it again
## for a moment.
func release(lose := true) -> void:
	if carrier == null:
		return
	var c := carrier
	carrier = null
	if is_instance_valid(c):
		_no_catch[c] = 1.2
		var r := _rig(c)
		if r and lose:
			r.lose_charge()
		elif r:
			r.carrying = false


## An opponent rammed the carrier: knocked loose, off the way it was hit.
## (The Oct 14 rule, any hard ram; since Oct 15 SocManager uses fumble() for
## boosted tackles instead. Kept for anything that still wants a plain knock.)
func knock_loose(by: RCCar) -> void:
	if carrier == null:
		return
	var away := (global_position - by.global_position)
	away.y = 0.0
	release()
	linear_velocity = (linear_velocity + away.normalized() * 8.0 + Vector3.UP * 5.0).limit_length(MAX_SPEED)
	last_touch = by


## A tackle knocked it off its carrier (SocManager, Oct 15): it pops loose
## off the carrier's nose, mostly along the hit (`hit_dir`, flat, from the
## hitter into the carrier), a little away from the carrier and up, harder
## for a harder hit (`closing`, m/s). The carrier can't take it straight
## back (release), and the hitter not for a moment either, so it's loose.
func fumble(by: RCCar, hit_dir: Vector3, closing: float) -> void:
	if carrier == null:
		return
	var c := carrier
	var away := global_position - c.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -c.global_basis.z
	var along := Vector3(hit_dir.x, 0.0, hit_dir.z)
	along = along.normalized() if along.length() > 0.01 else away
	var dir := (along * 0.7 + away * 0.3).normalized()
	release()
	var pop := 6.0 + 0.3 * clampf(closing, 0.0, 40.0)
	linear_velocity = (c.velocity * 0.6 + dir * pop + Vector3.UP * (4.0 + 0.1 * clampf(closing, 0.0, 40.0))).limit_length(MAX_SPEED)
	last_touch = by
	if by:
		_no_catch[by] = 0.5


## The carrier passes it on (SocRig: the powerslide button).
func fling(c: RCCar) -> void:
	if NetSoc.me and NetSoc.me.ball_action("fling", c):
		return   # (online, a joiner: the host's ball, Nov 9)
	if carrier != c:
		return
	release()
	var nose := -c.global_basis.z
	linear_velocity = (c.velocity + nose * FLING_SPEED + Vector3.UP * FLING_UP).limit_length(MAX_SPEED)
	last_touch = c
	touched.emit(c)


## A sonic boom (SocRig) went off at `car`: the shockwave knocks the ball.
func shockwave(car: RCCar) -> void:
	if NetSoc.me and NetSoc.me.ball_action("boom", car):
		return   # (online, a joiner: the host's ball, Nov 9)
	if car == carrier:
		return
	var kick := shockwave_kick(car, global_position)
	if carrier:
		if kick.length() < BOOM_STRIP:
			return
		release()
	if kick != Vector3.ZERO:
		linear_velocity = (linear_velocity + kick).limit_length(MAX_SPEED)


## A sonic boom's kick on a ball centred at `at` (m/s): away from the car, a
## little upward, fading to nothing at BOOM_RANGE.
func shockwave_kick(car: RCCar, at: Vector3) -> Vector3:
	var to := at - car.global_transform * HIT_CENTER
	var d := maxf(to.length() - RADIUS, 0.0)
	if d >= BOOM_RANGE or to.length() < 0.01:
		return Vector3.ZERO
	var fade := 1.0 - d / BOOM_RANGE
	return (to.normalized() + Vector3.UP * 0.15).normalized() * BOOM_KICK * fade * fade
