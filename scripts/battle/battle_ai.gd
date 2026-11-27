class_name BattleAI
extends Node
## A Battlesville opponent. Like the racing AI it only "presses buttons"
## (the car's bot_input), so it drives with exactly the car you have:
##   hunts the nearest (or weakest) enemy, keeping it in front for the gun
##   picks a weapon for the situation (straight / homing / rear / mine)
##   fires its special when full and the target's in the right spot
##   scavenges: health when hurt, weapon crates when empty, turbo to flee
##   steers round cover (whisker rays) and through the arena's nav points
##   when the way is blocked, never drives off an edge or into a shaft
##   backs out when stuck
## A child of the car (BattleManager adds it).

## 0..1: aim, reactions, how readily it uses what it has.
@export var skill := 0.75

var car: RCCar
var rig: BattleRig
var target: Node3D
var goal := Vector3.ZERO
var mode := "hunt"
var _nav: Array[Vector3] = []
var _links: Array = []         # per nav point: indices it connects to
var _lethal: Array[Node] = []
var _via := Vector3.INF
var _think_t := 0.0
var _health_seek_cooldown := 0.0
## (Nov 21) When the AI goes for health: under this much (late: 2 or fewer
## enemies left), a pack this near (m), and not again for this long after
## one (s). Was 40 / 18, 110 / 35 m, 8 / 18 s.
const HEALTH_LOW := 25.0
const HEALTH_LATE := 15.0
const HEALTH_REACH := 60.0
const HEALTH_REACH_LATE := 30.0
const HEALTH_BREAK := 20.0
const HEALTH_BREAK_LATE := 30.0
var _stuck_t := 0.0
var _reverse_t := 0.0
var _reverse_steer := 0.0
var _stuck_from := Vector3.ZERO
## (Nov 27, Rauel: "I had an enemy (Wilson) trapped inside of a car (one of
## the ones in the background) and I couldn't get to him ... if an enemy is
## at a static location for more than 7 seconds it has to be respawned.")
const STILL_LIMIT := 7.0
const STILL_MOVE := 2.5
var _still_t := 0.0
var _still_from := Vector3.INF
var _fire_t := 0.0
var _strafe := 1.0
var _strafe_t := 0.0
var _jump_t := 0.0
var _rng := RandomNumberGenerator.new()
var _trace_on := OS.has_environment("BAI_TRACE")
var trace: Array[String] = []
var probe_note := ""
const SAFE_DROP := 6.0   # low cover is escapable; rooftop edges are not
## (Nov 16, Rauel: Android at 60 fps) On phones each AI car thinks on every
## other physics step (half of them on the odd steps, half on the even), its
## inputs held in between: its rays (whiskers, edge probes, sight lines) were
## the biggest part of a BattlesVille physics step. Not at 30 steps a second.
static var half_rate := OS.has_feature("mobile")
var _held_dt := 0.0


func _ready() -> void:
	car = get_parent() as RCCar
	_rng.randomize()
	_strafe = 1.0 if _rng.randf() < 0.5 else -1.0
	rebuild_nav()


## The arena's route graph (nav points and the links between them), and
## the lethal zones. Again when the arena changes (a Connecticut Tour
## level opening a new way through).
func rebuild_nav() -> void:
	_nav.clear()
	_links.clear()
	_lethal.assign(get_tree().get_nodes_in_group("battle_lethal"))
	var ids := {}
	var nodes := get_tree().get_nodes_in_group("battle_nav")
	for m in nodes:
		ids[str(m.get_meta("id", m.name))] = _nav.size()
		_nav.append((m as Node3D).global_position)
	for m in nodes:
		var out: Array[int] = []
		for l in m.get_meta("links", PackedStringArray()):
			if ids.has(l):
				out.append(int(ids[l]))
		_links.append(out)
	# (Links go both ways.)
	for i in _links.size():
		for j in _links[i]:
			if not i in _links[j]:
				_links[j].append(i)
	if clear_height > 0.0:
		_prune_low()


## (Nov 22, Rauel: a 3x Tour boss "skips that route") The headroom this car
## needs (0: any). Route points and links with less overhead are left out:
## the AI goes another way round. The arena itself is unchanged.
var clear_height := 0.0
var _blocked: Array[bool] = []


func set_clear_height(h: float) -> void:
	clear_height = h
	rebuild_nav()


func _prune_low() -> void:
	var space := car.get_world_3d().direct_space_state
	var excl: Array[RID] = []
	for c in get_tree().get_nodes_in_group("battle_cars"):
		excl.append((c as CollisionObject3D).get_rid())
	var low := func(g: Vector3) -> bool:
		var q := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 0.5, g + Vector3.UP * clear_height, 1, excl)
		return not space.intersect_ray(q).is_empty()
	var ground := func(s: Vector3) -> Vector3:
		var q := PhysicsRayQueryParameters3D.create(s + Vector3.UP * 2.0, s + Vector3.DOWN * 4.0, 1, excl)
		var hit := space.intersect_ray(q)
		return (hit.position as Vector3) if not hit.is_empty() else s
	_blocked.resize(_nav.size())
	for i in _nav.size():
		_blocked[i] = low.call(_nav[i])
	for i in _links.size():
		var keep: Array[int] = []
		for j in _links[i]:
			if _blocked[i] or _blocked[j]:
				continue
			var a := _nav[i]
			var b := _nav[j]
			var L := a.distance_to(b)
			var ok := true
			var k := 1.0
			while k < L:
				if low.call(ground.call(a.lerp(b, k / L))):
					ok = false
					break
				k += 2.0
			if ok:
				keep.append(j)
		_links[i] = keep


## (Nov 20, Rauel's BattlesVille tricks) In the air with no enemy within
## TRICK_CLEAR and room for a whole trick: a trick now and then (better
## bots more), for the ammo, boost and special it gives.
const TRICK_CLEAR := 25.0
var _tap_next := false

func _think_trick(input: Dictionary, pos: Vector3) -> void:
	if car.is_on_floor() or car.on_magnetic or car.air_trick != "" or car._air_time < 0.04:
		return
	if _rng.randf() > skill * 0.5:
		return
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var o := c as RCCar
		if o and o != car and BattleFX.is_alive(o) and BattleFX.is_enemy(car, o) and o.global_position.distance_to(pos) < TRICK_CLEAR:
			return
	var from := pos + Vector3.UP * 0.3
	var reach := maxf(1.2, -car.velocity.y * RCCar.AIR_TRICK_TIME + 1.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * reach, 1)
	q.exclude = [car.get_rid()]
	# Room: still rising fast enough to stay up a whole trick, or high up.
	var room := car.velocity.y > car.gravity * RCCar.AIR_TRICK_TIME * 0.5 or car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	_tap_next = not _tap_next
	if room and _tap_next:
		input["stunt_lock"] = 1.0


func _physics_process(delta: float) -> void:
	if half_rate and Engine.physics_ticks_per_second >= 50:
		_held_dt += delta
		if (Engine.get_physics_frames() + get_instance_id()) % 2 != 0:
			return   # car.bot_input keeps the last step's
		delta = _held_dt
		_held_dt = 0.0
	if rig == null:
		rig = car.battle as BattleRig
	var input := {}
	if rig == null or rig.wrecked or not car.controls_enabled:
		car.bot_input = input
		_still_t = 0.0
		return
	_watch_still(delta)
	_health_seek_cooldown = maxf(_health_seek_cooldown - delta, 0.0)
	_think_t -= delta
	_fire_t -= delta
	_jump_t -= delta
	_strafe_t -= delta
	# (A danger zone that's just gone live: think again now, not in half a
	# second; there's only a second and a half to get clear of the heart.)
	if mode != "flee" and Engine.get_physics_frames() % 6 == 0 and _escape(car.global_position) != Vector3.INF:
		_think_t = 0.0
	if _think_t <= 0.0:
		_think_t = 0.35 + _rng.randf() * 0.2
		_think()
	var pos := car.global_position
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var aim := _via if _via != Vector3.INF else goal
	# Circle the target at gun range instead of parking on it.
	if mode == "hunt" and target and _via == Vector3.INF:
		var to_t := target.global_position - pos
		to_t.y = 0.0
		var d := to_t.length()
		if d < 16.0:
			if _strafe_t <= 0.0:
				_strafe_t = 2.5 + _rng.randf() * 2.0
				_strafe = -_strafe
			aim = target.global_position + to_t.normalized().cross(Vector3.UP) * _strafe * 10.0 - to_t.normalized() * 6.0
			if _is_drop(aim, pos.y) or not _clear(pos, aim):
				_strafe = -_strafe
				aim = target.global_position + to_t.normalized().cross(Vector3.UP) * _strafe * 10.0 - to_t.normalized() * 6.0
				if _is_drop(aim, pos.y) or not _clear(pos, aim):
					aim = target.global_position
	var to := aim - pos
	to.y = 0.0
	var ang := fwd.signed_angle_to(to.normalized(), Vector3.UP) if to.length() > 0.5 else 0.0
	var steer := clampf(-ang * 2.2, -1.0, 1.0)
	var throttle := 1.0
	if absf(ang) > 1.6 and to.length() < 20.0:
		throttle = 0.45
	# Cover and walls: whiskers.
	var avoid := _whiskers(pos, fwd)
	steer = clampf(steer + avoid, -1.0, 1.0)
	# Edges and shafts: never drive into a drop.
	# (Probed along where we're actually going: a sliding car isn't going
	# where it points.)
	var hv := Vector3(car.velocity.x, 0, car.velocity.z)
	var mdir := hv.normalized() if hv.length() > 4.0 else fwd
	var drop := _drop_ahead(pos, mdir, maxf(hv.length() * 0.55, 5.0))
	var edgy := drop != 0 or _drop_ahead(pos, mdir, maxf(hv.length() * 0.9, 8.0)) != 0
	if drop != 0:
		if car.speed < -1.0:
			# Backing towards it: drive forward out of it (the brake would
			# only reverse us in harder).
			throttle = 1.0
			_reverse_t = 0.0
		else:
			steer = float(drop)
			if car.speed > 12.0:
				throttle = 0.0
			if _drop_ahead(pos, mdir, maxf(hv.length() * 0.3, 3.0)) != 0:
				throttle = -1.0
				if car.speed < 8.0 and _reverse_t <= 0.0 and _drop_ahead(pos, -fwd, 7.0) == 0:
					# Nose at the edge: back off swinging the nose round towards
					# where we want to go (a three-point turn).
					_reverse_t = 0.8
					_reverse_steer = signf(ang) if absf(ang) > 0.1 else float(drop)
	# Stuck against something: back out with the wheel the other way.
	if _reverse_t > 0.0 and _drop_ahead(pos, -fwd, 7.0) != 0:
		_reverse_t = 0.0   # (never back off an edge)
	if _reverse_t > 0.0:
		_reverse_t -= delta
		input["brake"] = 1.0
		_steer(input, _reverse_steer)
		car.bot_input = input
		return
	# (Judged by distance covered, not speed: a car rocking against a
	# wall has speed but goes nowhere.)
	_stuck_t += delta
	if _stuck_t > 1.4:
		var moved := pos.distance_to(_stuck_from)
		_stuck_from = pos
		_stuck_t = 0.0
		if moved < 3.0:
			_reverse_t = 1.0
			# Back away turning the opposite way to where we want to go, so
			# the nose comes round towards it.
			_reverse_steer = signf(ang) if absf(ang) > 0.15 else (1.0 if _rng.randf() < 0.5 else -1.0)
			if car.global_basis.y.y < 0.4:
				rig.right_car()
	if throttle > 0.0:
		input["accelerate"] = throttle
	else:
		input["brake"] = -throttle
	_steer(input, steer)
	if absf(steer) > 0.75 and car.speed > 16.0 and not edgy:
		input["battle_drift"] = 1.0
	# Turbo: a long clear run (or running away).
	if car.boost > 35.0 and absf(ang) < 0.25 and to.length() > 45.0 and avoid == 0.0 and not edgy:
		input["boost"] = 1.0
	elif mode == "flee" and car.boost > 5.0 and absf(ang) < 0.5 and not edgy:
		input["boost"] = 1.0
	_combat(input, pos, fwd)
	# Hop incoming missiles now and then.
	if _jump_t <= 0.0 and _incoming(pos):
		_jump_t = 2.5
		if _rng.randf() < skill * 0.6:
			input["jump"] = 1.0
	_think_trick(input, pos)
	if _trace_on:
		trace.append("%.2f p%s v%s ang%.2f drop%d(%s) edgy%s via%s goal%s in%s" % [Time.get_ticks_msec() / 1000.0, pos.round(), car.velocity.round(), ang, drop, probe_note, edgy, _via.round() if _via != Vector3.INF else "-", goal.round(), input])
		if trace.size() > 40:
			trace.pop_front()
	car.bot_input = input


func _steer(input: Dictionary, s: float) -> void:
	if s < 0.0:
		input["steer_left"] = -s
	elif s > 0.0:
		input["steer_right"] = s


# ------------------------------------------------------------ deciding
func _think() -> void:
	var pos := car.global_position
	target = _pick_target()
	mode = "hunt"
	goal = target.global_position if target else pos
	var empty := true
	for k in BattleRig.WEAPONS:
		if int(rig.ammo[k]) > 0:
			empty = false
	var want := ""
	var late := _enemy_count() <= 2
	# (Nov 21, Rauel: "the enemy goes for the health way too often, it's
	# making battles take forever") Only when badly hurt (was under 40, late
	# under 18), not with a weaker enemy right there to finish, nearer (was
	# 110 m, late 35) and less often (HEALTH_BREAK).
	var finishing: bool = target != null and pos.distance_to(target.global_position) < 25.0 \
			and target.get("battle") != null and float(target.battle.health) < rig.health
	if rig.health < (HEALTH_LATE if late else HEALTH_LOW) and _health_seek_cooldown <= 0.0 and not finishing:
		want = "health"
	elif empty and (target == null or pos.distance_to(target.global_position) > 30.0):
		want = "weapon"
	elif rig.special < 70.0 and target == null:
		want = "special"
	if want != "":
		var pk := _nearest_pickup(want, (HEALTH_REACH_LATE if late else HEALTH_REACH) if want == "health" else 70.0)
		if pk:
			mode = want
			goal = pk.global_position
	# Get away from a special about to get us (Tabitha's heart warning,
	# Samantha's ghost zone, Wilson's pull): that comes first.
	var esc := _escape(pos)
	if esc != Vector3.INF:
		mode = "flee"
		goal = esc
	_route(pos)


## Where to run to if we're in (or at the edge of) an enemy's danger zone,
## else INF. Straight away from its middle to a bit past its edge, turning
## off that line if that spot is a drop.
func _escape(pos: Vector3) -> Vector3:
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	for n in get_tree().get_nodes_in_group("battle_danger"):
		var owner_car: Node = n.get("owner_car")
		if owner_car == null or not is_instance_valid(owner_car) or owner_car == car or not BattleFX.is_enemy(owner_car, car):
			continue
		var r := float(n.call("danger_radius"))
		if r <= 0.0:
			continue
		var c: Vector3 = n.call("danger_at")
		var rel := pos - c
		var flat := Vector3(rel.x, 0.0, rel.z)
		if flat.length() > r + 5.0 or absf(rel.y) > 8.0:
			continue
		var away := flat.normalized() if flat.length() > 1.0 else (fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD)
		for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var p := c + away.rotated(Vector3.UP, a) * (r + 10.0)
			p.y = pos.y
			if not _is_drop(p, pos.y):
				return p
		return c + away * (r + 10.0)
	return Vector3.INF


func _enemy_count() -> int:
	var count := 0
	for other in get_tree().get_nodes_in_group("battle_cars"):
		if other != car and BattleFX.is_alive(other) and BattleFX.is_enemy(car, other):
			count += 1
	return count


func _enemies_near(p: Vector3, r: float) -> int:
	var n := 0
	for other in get_tree().get_nodes_in_group("battle_cars"):
		if other != car and BattleFX.is_alive(other) and BattleFX.is_enemy(car, other) and (other as Node3D).global_position.distance_to(p) < r:
			n += 1
	return n


func health_picked_up() -> void:
	_health_seek_cooldown = HEALTH_BREAK_LATE if _enemy_count() <= 2 else HEALTH_BREAK
	_think_t = 0.0


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var d := o.global_position.distance_to(car.global_position)
		var r: Node = o.get("battle")
		var score := d + float(r.get("health")) * 0.35
		if o == target:
			score -= 15.0   # (stick with it)
		if o == rig.last_hit_by:
			score -= 20.0   # (and get even)
		if score < best_score:
			best_score = score
			best = o
	return best


func _nearest_pickup(kind: String, reach: float) -> Node3D:
	var best: Node3D = null
	var bd := reach
	for p in get_tree().get_nodes_in_group("battle_pickups"):
		var pk := p as Node3D
		if str(pk.get("kind")) != kind or not bool(pk.call("ready_now")):
			continue
		var d := pk.global_position.distance_to(car.global_position)
		if d < bd:
			bd = d
			best = pk
	return best


## Straight there if nothing's in the way; otherwise along the route graph:
## the distances to the goal from every nav point (Dijkstra from the points
## that can see it), then head for the point we can see that's best (our
## distance to it + its distance to the goal), or the one after it once
## we're there.
func _route(pos: Vector3) -> void:
	_via = Vector3.INF
	if _clear(pos, goal) or _nav.is_empty():
		return
	var n := _nav.size()
	var dist: Array[float] = []
	dist.resize(n)
	dist.fill(INF)
	for i in n:
		if _is_blocked(i):
			continue
		if _nav[i].distance_to(goal) < 90.0 and _clear(_nav[i], goal):
			dist[i] = _nav[i].distance_to(goal)
	var any := false
	for i in n:
		if dist[i] < INF:
			any = true
	if not any:
		var k := 0
		for i in n:
			if _nav[i].distance_to(goal) < _nav[k].distance_to(goal):
				k = i
		dist[k] = _nav[k].distance_to(goal)
	var done: Array[bool] = []
	done.resize(n)
	done.fill(false)
	for _it in n:
		var u := -1
		for i in n:
			if not done[i] and dist[i] < INF and (u < 0 or dist[i] < dist[u]):
				u = i
		if u < 0:
			break
		done[u] = true
		for v in _links[u]:
			var nd := dist[u] + _nav[u].distance_to(_nav[v])
			if nd < dist[v]:
				dist[v] = nd
	var best := -1
	var bs := INF
	for i in n:
		if dist[i] == INF or _nav[i].distance_to(pos) > 100.0 or _is_blocked(i):
			continue
		var s := pos.distance_to(_nav[i]) + dist[i]
		if s < bs and _clear(pos, _nav[i]):
			bs = s
			best = i
	if best < 0:
		return
	if pos.distance_to(_nav[best]) < 5.0:
		# There: on to the next point (the one nearer the goal).
		var nb := -1
		for v in _links[best]:
			if dist[v] < dist[best] and (nb < 0 or dist[v] < dist[nb]):
				nb = v
		if nb < 0:
			return   # (the goal's in sight of this one: go straight)
		_via = _nav[nb]
	else:
		_via = _nav[best]


func _is_blocked(i: int) -> bool:
	return i < _blocked.size() and _blocked[i]


func _clear(a: Vector3, b: Vector3) -> bool:
	if absf(a.y - b.y) > 3.5:
		return false   # (a different level: go round by the ramps)
	# Never straight across a shaft or over an edge.
	var d := a.distance_to(b)
	var n := int(d / 4.0)
	for k in range(1, n):
		if _in_lethal(a.lerp(b, float(k) / float(n))):
			return false
	var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.8, b + Vector3.UP * 0.8)
	q.exclude = _car_rids()
	return car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _in_lethal(p: Vector3) -> bool:
	for l in _lethal:
		var a := l as Node3D
		var ext: Vector3 = a.get_meta("extent", Vector3.ZERO)
		var lp := a.global_transform.affine_inverse() * p
		if absf(lp.x) < ext.x + 0.4 and absf(lp.z) < ext.z + 0.4 and lp.y < ext.y + 6.0:
			return true
	return false


func _car_rids() -> Array[RID]:
	var ex: Array[RID] = []
	for c in get_tree().get_nodes_in_group("battle_cars"):
		ex.append((c as CollisionObject3D).get_rid())
	for p in get_tree().get_nodes_in_group("battle_pickups"):
		ex.append((p as CollisionObject3D).get_rid())
	return ex


# ------------------------------------------------------------ driving
func _whiskers(pos: Vector3, fwd: Vector3) -> float:
	var space := car.get_world_3d().direct_space_state
	var reach := clampf(car.speed * 0.45, 5.0, 16.0)
	var push := 0.0
	var ex := _car_rids()
	for a: float in [-0.45, 0.0, 0.45]:
		var dir := fwd.rotated(Vector3.UP, a)
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.6, pos + Vector3.UP * 0.6 + dir * reach)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		if n.y > 0.6:
			continue   # (a ramp: drive up it)
		var k := 1.0 - pos.distance_to(hit.position) / reach
		if a == 0.0:
			push += (1.0 if fwd.cross(n).y < 0.0 else -1.0) * k * 1.4
		else:
			# (a < 0 is the right-hand whisker: something there, steer left)
			push += (-1.0 if a < 0.0 else 1.0) * k
	return clampf(push, -1.0, 1.0)


## -1 / +1 = turn left / right to avoid a drop ahead, 0 = fine.
func _drop_ahead(pos: Vector3, fwd: Vector3, dist: float) -> int:
	var bad := [false, false, false]
	var i := 0
	var space := car.get_world_3d().direct_space_state
	var ex := _car_rids()
	for a: float in [-0.5, 0.0, 0.5]:
		var p := pos + fwd.rotated(Vector3.UP, a) * dist
		# (A wall in the way: that's the whiskers' business, not a drop.)
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.5, p + Vector3.UP * 0.5)
		q.exclude = ex
		var wall := space.intersect_ray(q)
		bad[i] = wall.is_empty() and _is_drop(p, pos.y)
		if bad[i] and _trace_on:
			probe_note = "%s@%s" % [["R", "C", "L"][i], str(p.round())]
		i += 1
	# (probe 0 is to the right, 2 to the left: steer away from the bad side)
	if not bad[1] and not bad[0] and not bad[2]:
		return 0
	if bad[0] and not bad[2]:
		return -1
	if bad[2] and not bad[0]:
		return 1
	return 1 if bad[1] else 0


func _is_drop(p: Vector3, y: float) -> bool:
	if _in_lethal(p):
		return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * (SAFE_DROP + 0.5))
	q.exclude = _car_rids()
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or float(hit.position.y) < y - SAFE_DROP or (hit.normal as Vector3).y < 0.6


func _incoming(pos: Vector3) -> bool:
	for s in car.get_parent().get_children():
		if s is BattleShot and (s as BattleShot).kind != "gun" and (s as BattleShot).owner_car != car:
			var bs := s as BattleShot
			var to := pos - bs.global_position
			if to.length() < 14.0 and bs.vel.normalized().dot(to.normalized()) > 0.9:
				return true
	return false


# ------------------------------------------------------------ fighting
var _cooling := false

func _combat(input: Dictionary, pos: Vector3, fwd: Vector3) -> void:
	if target == null or not BattleFX.is_alive(target):
		return
	var tp := target.global_position
	var to := tp - pos
	var d := to.length()
	var flat := Vector3(to.x, 0, to.z).normalized()
	var dot := fwd.dot(flat)
	var sees := _clear(pos, tp) or absf(pos.y - tp.y) <= 3.5 and _clear(pos + Vector3.UP, tp + Vector3.UP)
	var sloppy := lerpf(0.9, 0.97, skill)
	# (Let the gun cool before it overheats, like a player would.)
	if rig.overheated or rig.heat > 0.88:
		_cooling = true
	elif rig.heat < 0.25:
		_cooling = false
	if sees and d < 75.0 and dot > sloppy and not _cooling:
		input["battle_gun"] = 1.0
	if _fire_t > 0.0 or not sees:
		pass
	else:
		var pick := ""
		if dot > 0.96 and d < 55.0 and int(rig.ammo["missile"]) > 0:
			pick = "missile"
		elif dot > 0.3 and d < 90.0 and d > 12.0 and int(rig.ammo["homing"]) > 0:
			pick = "homing"
		elif dot < -0.92 and d < 40.0 and int(rig.ammo["rear"]) > 0:
			pick = "rear"
		elif dot < -0.7 and d < 22.0 and int(rig.ammo["mine"]) > 0:
			pick = "mine"
		if pick != "" and _rng.randf() < 0.35 + skill * 0.5:
			rig.selected = BattleRig.WEAPONS.find(pick)
			input["battle_fire"] = 1.0
			_fire_t = lerpf(2.4, 1.0, skill)
	if rig.special >= 100.0 and _special_ready(d, dot, sees):
		input["battle_special"] = 1.0
	# Noah's giant: hop near enemies (each landing is a shockwave).
	if rig.giant_left > 0.0 and d < 9.0 and car.is_on_floor() and _jump_t <= 0.0:
		_jump_t = 0.9
		input["jump"] = 1.0
	# Lethal edges: a little push towards trouble for the target is a bonus,
	# but our own bot never jumps on purpose except to dodge.


func _special_ready(d: float, dot: float, sees: bool) -> bool:
	# (Specials v2: Amelia, Casandra and the area ones when enemies are
	# close; Noah and Tyrone when hurt; Tabitha at a group; Chase before a
	# fight. Running from the dangerous ones is _escape.)
	match BattleSpecials.special_id(car.driver_id):
		# (Nov 5, the newer drivers' own)
		"saint_germain":
			return sees and d < 60.0   # (aim and invincibility before a fight)
		"vice_dean":
			return d < 35.0 and dot > 0.9   # (the wave runs straight ahead)
		"winona":
			return d < 20.0   # (the slow, 26 m round her)
		"mr_e":
			return d < 25.0   # (missiles out all round)
		"grey":
			return d < 24.0   # (the drain, 30 m round him)
		"thenny":
			return d < 18.0   # (the notes reach 24 m)
		"eliza":
			return d < 12.0   # (the coffee wave, 16 m)
		"shen":
			return d < 20.0   # (the strings reach 25 m)
		"lucius_jozi":
			return d < 10.0   # (the Crespos circle close)
		"anthony":
			return d < 15.0   # (spike rain, 20 m round him)
		"snakes":
			return d < 40.0 and dot > 0.7   # (the tornado goes after them)
		"tyrone":
			return (rig.health < 50.0 and d < 40.0) or (d < 22.0 and dot > 0.9)
		"noah":
			return rig.health < 50.0 and d < 40.0
		"chase":
			return sees and d < 60.0   # (before a fight)
		"vincenzo":
			return d < 30.0
		"olivia":
			return d < 17.0   # (EMP, 22 m round her)
		"casandra":
			return d < 12.0   # (freeze, 16 m round her)
		"wilson":
			return d < 14.0   # (the pull, 18 m round him)
		"amelia":
			return d < 12.0   # (the bee's lasers reach 14 m)
		"samantha":
			return d < 11.0   # (the ghost zone, 15 m round where she is)
		"tabitha":
			# A group (two or more round her target), or the last one left.
			return d < 80.0 and (_enemies_near(target.global_position, 15.0) >= 2 or _enemy_count() == 1)
		_:
			return d < 90.0 and (sees or car.driver_id == "tabitha")


## Stuck in one spot (inside a parked car, wedged in scenery) for 7 s:
## back in at the spawn furthest from trouble (BattleManager.unstick).
func _watch_still(delta: float) -> void:
	var pos := car.global_position
	if _still_from == Vector3.INF or pos.distance_to(_still_from) > STILL_MOVE:
		_still_from = pos
		_still_t = 0.0
		return
	_still_t += delta
	if _still_t < STILL_LIMIT:
		return
	_still_t = 0.0
	_still_from = Vector3.INF
	var bm := get_tree().get_first_node_in_group("battle_manager")
	if bm and bm.has_method("unstick"):
		bm.call("unstick", car)
