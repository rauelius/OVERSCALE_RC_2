class_name BattleShot
extends Node3D
## Anything Battlesville fires that flies: machine-gun rounds, straight
## missiles, homing rockets, rear-fired missiles, Wilson's ghost missile
## (and the cannon shell and rocket spread, Noah's and Chase's specials
## before specials v2; nothing fires them now). Travels through the arena
## (never instant), hits what it touches, blows up with splash if it has
## any. Cover blocks it (except the ghost missile).

var owner_car: Node3D
var kind := "gun"
var vel := Vector3.ZERO
var damage := 3.0
var splash := 0.0          # blast radius (0 = just the hit)
var knock := 0.0
var target: Node3D         # homing
var turn_rate := 0.0       # radians a second toward the target
var ghost := false         # through walls
var life := 3.0
var drop := 0.0            # gravity on it
var bounces := 0           # ricochets left off walls (the ricochet missile)
var _age := 0.0
var _model: Node3D


## (Online, Nov 8) Shots a special fires: not sent on their own, since every
## computer runs the special and fires them itself (BattleSpecials).
static var net_quiet := false


static func fire(owner: Node3D, kind_: String, from: Vector3, dir: Vector3, speed: float) -> BattleShot:
	var s := BattleShot.new()
	s.owner_car = owner
	s.kind = kind_
	s.vel = dir.normalized() * speed
	match kind_:
		"gun":
			s.damage = 2.2
			s.life = 1.6
		"missile":
			s.damage = 18.0
			s.splash = 5.0
			s.knock = 12.0
			s.life = 4.0
		"homing":
			s.damage = 14.0
			s.splash = 4.0
			s.knock = 9.0
			s.life = 5.0
			s.turn_rate = 2.6
		"rear":
			s.damage = 16.0
			s.splash = 4.5
			s.knock = 10.0
			s.life = 3.0
		"rocket":
			s.damage = 9.0
			s.splash = 3.5
			s.knock = 7.0
			s.life = 3.0
		"shell":
			s.damage = 30.0
			s.splash = 7.0
			s.knock = 26.0
			s.life = 4.0
		"ghost":
			s.damage = 24.0
			s.splash = 4.0
			s.knock = 10.0
			s.life = 7.0
			s.turn_rate = 1.9
			s.ghost = true
		"ricochet":
			# The Connecticut Tour's ricochet missile: bounces off walls and
			# cover (three times), then blows up on the next thing it hits.
			s.damage = 20.0
			s.splash = 4.5
			s.knock = 11.0
			s.life = 5.0
			s.bounces = 3
	# A car with homing on (Chase's AIM-BOT): whatever it fires homes in on
	# the enemy it's fired at, and hits harder.
	var orig: Node = owner.get("battle")
	if orig != null and float(orig.get("homing_left")) > 0.0:
		s.damage *= float(orig.get("shot_damage_mul"))
		s.turn_rate = maxf(s.turn_rate, HOMING_TURN)
		s.target = aim_target(owner, dir)
	s.position = from   # (the arena root sits at the origin)
	owner.get_parent().add_child(s)
	s.global_position = from
	# (Nov 7, online part 2) Our cars' shots fly on every computer too; the
	# end of this frame, so a homing target set after fire() goes with it.
	if NetBattle.me and not net_quiet and NetBattle.me.is_mine(owner as RCCar):
		NetBattle.me.send_shot.call_deferred(s)
	return s


## The homing rocket's turn rate: what any shot gets when its car has homing on.
const HOMING_TURN := 2.6


## The enemy a shot fired from `owner` along `dir` should go for: the
## nearest one within 60 degrees of that way, 140 m out.
static func aim_target(owner: Node3D, dir: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := 140.0
	var d := dir.normalized()
	for c in owner.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == owner or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner, o):
			continue
		var to := o.global_position - owner.global_position
		var dist := to.length()
		if dist < bd and to.normalized().dot(d) > 0.5:
			bd = dist
			best = o
	return best


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	match kind:
		"gun":
			_part(_box(Vector3(0.08, 0.08, 0.9)), Weapons.lit(Color(1.0, 0.85, 0.3), 0.3, 6.0))
		"rocket" when _toy("rocket", 1.4):
			var trail := Weapons.puffs(Color(0.8, 0.8, 0.8), 18, 0.5, 0.15)
			trail.gravity = Vector3.UP
			add_child(trail)
			trail.emitting = true
		"missile", "rear", "homing" when SpecialModels.is_tripo(kind) and _toy("missile" if kind != "homing" else "homing", 1.5):
			# (Oct 24: Rauel's Tripo missile, and the homing rocket; the rear
			# missile reuses the missile.)
			var trail := Weapons.puffs(Color(0.8, 0.8, 0.8), 18, 0.5, 0.25)
			trail.gravity = Vector3.UP
			add_child(trail)
			trail.emitting = true
		"ricochet" when _toy("missile", 1.5):
			# (Nov 5, Rauel: it was invisible) The missile's model, washed
			# orange so it reads as the ricochet one, with its smoke.
			var over := Weapons.lit(RICOCHET_ORANGE, 0.3, 2.0)
			over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			over.albedo_color.a = 0.55
			for mi in _model.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_overlay = over
			var trail := Weapons.puffs(Color(1.0, 0.75, 0.5), 18, 0.5, 0.25)
			trail.gravity = Vector3.UP
			add_child(trail)
			trail.emitting = true
		"missile", "rear", "rocket", "homing", "ricochet":
			var col := Color(0.9, 0.9, 0.92) if kind != "homing" else Color(0.9, 0.2, 0.15)
			if kind == "ricochet":
				col = RICOCHET_ORANGE
			var s := 0.6 if kind == "rocket" else 1.0
			_part(_cylz(0.16 * s, 1.2 * s), Weapons.lit(col, 0.4))
			_part(_box(Vector3(0.18, 0.18, 0.4) * s), Weapons.lit(Color(1.0, 0.5, 0.1), 0.3, 6.0), Vector3(0, 0, 0.75 * s))
			var trail := Weapons.puffs(Color(0.8, 0.8, 0.8), 18, 0.5, 0.25 * s)
			trail.gravity = Vector3.UP
			add_child(trail)
			trail.emitting = true
		"shell" when _toy("shell", 1.7):
			_part(_sphere(0.75), Weapons.lit(Color(1.0, 0.4, 0.1, 0.25), 0.3, 2.0))
		"shell":
			_part(_sphere(0.55), Weapons.lit(Color(0.12, 0.12, 0.13), 0.3))
			_part(_sphere(0.62), Weapons.lit(Color(1.0, 0.4, 0.1, 0.4), 0.3, 2.0))
		"ghost":
			var m := Weapons.lit(Color(0.5, 0.95, 1.0), 0.2, 4.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.6
			var g := SpecialModels.make("ghost", 1.6)
			if g and SpecialModels.is_tripo("ghost"):
				_model.add_child(g)   # (Oct 24: the Tripo ghost missile, its own face and colours)
			elif g:
				SpecialModels.tint(g, m)
				_model.add_child(g)
				for sx: float in [-0.25, 0.25]:   # two little eyes, looking the way it flies
					_part(_sphere(0.12), Weapons.lit(Color(0.02, 0.05, 0.08), 0.4), Vector3(sx, 0.25, -0.62))
			else:
				_part(_sphere(0.6), m)
			var l := OmniLight3D.new()
			l.light_color = Color(0.5, 0.95, 1.0)
			l.light_energy = 2.0
			l.omni_range = 6.0
			add_child(l)
	# Rauel's recordings (Oct 15): a toy crack for each gun round, the can's
	# hiss for a missile launch, a quicker whoosh for the small rockets.
	# Gun raised from -15 to -8 dB (Rauel, Oct 15: "a bit too low"); still
	# under the launches at -6, since it fires many times a second.
	if kind == "gun":
		Weapons.play_at(get_parent(), global_position, BattleFX.take("bv_mg_shot", 3), -8.0)
	elif kind == "shell":
		Weapons.play_at(get_parent(), global_position, "hammer_swing", -6.0)
	elif Time.get_ticks_msec() - _launch_ms > 40:   # (a volley: one launch sound)
		_launch_ms = Time.get_ticks_msec()
		Weapons.play_at(get_parent(), global_position, "bv_rocket_whoosh" if kind == "rocket" else "bv_missile_launch", -6.0)


static var _launch_ms := -100000
## (Nov 5) The ricochet missile's colour: its shot and its HUD icon.
const RICOCHET_ORANGE := Color(1.0, 0.55, 0.15)


## Adds a special's toy model (SpecialModels) if it exists; true if it did.
func _toy(k: String, size: float) -> bool:
	var t := SpecialModels.make(k, size)
	if t:
		_model.add_child(t)
	return t != null


func _part(mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(mi)


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cylz(r: float, h: float) -> Mesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	var am := ArrayMesh.new()
	var arr := c.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = Vector3(v[i].x, v[i].z, v[i].y)
		nn[i] = Vector3(nn[i].x, nn[i].z, nn[i].y)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > life:
		if splash > 0.0:
			_explode(global_position)
		queue_free()
		return
	if target and is_instance_valid(target) and BattleFX.is_alive(target) and turn_rate > 0.0:
		var want := (target.global_position + Vector3.UP * 0.5 - global_position).normalized() * vel.length()
		vel = vel.slerp(want, clampf(turn_rate * delta, 0.0, 1.0))
	vel += Vector3.DOWN * drop * delta
	var from := global_position
	var to := from + vel * delta
	if vel.length() > 0.1:
		look_at(to, Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.FORWARD)
	# Resolve the nearest obstruction first. Testing cars before cover let
	# a fast shot damage a car behind a wall within the same physics tick.
	var hit := {}
	var wall_t := INF
	var seg := to - from
	if not ghost:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		var ex: Array[RID] = []
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			wall_t = (hit.position as Vector3).distance_to(from) / maxf(seg.length(), 0.0001)
	var first_car: Node3D = null
	var first_t := wall_t
	# Cars close to the path (rounds are thin; a car is easier to hit).
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if car == owner_car or not BattleFX.is_alive(car):
			continue
		# (A bigger car, Noah's giant, is a bigger target.)
		var cr: Node = car.get("battle")
		var sz := float(cr.get("size_scale")) if cr != null else 1.0
		var p := car.global_position + Vector3.UP * 0.5 * sz
		var t := clampf((p - from).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		if t < first_t and (from + seg * t).distance_to(p) < (1.4 if kind != "gun" else 1.1) * sz:
			first_car = car
			first_t = t
	if first_car != null:
		_hit_car(first_car, from + seg * first_t)
		return
	if not hit.is_empty() and bounces > 0 and not (hit.collider as Object).has_method("battle_hit") and not (hit.collider as Object).has_method("battle_hit_at"):
		# Off the wall: mirrored about its face, on from where it hit.
		bounces -= 1
		var n: Vector3 = hit.normal
		vel = vel.bounce(n)
		global_position = (hit.position as Vector3) + n * 0.3
		_spark(hit.position)
		return
	if not hit.is_empty():
		var at: Vector3 = hit.position
		if splash > 0.0:
			_explode(at)
		else:
			_spark(at)
		var col: Object = hit.collider
		if col and col.has_method("battle_hit_at"):
			col.call("battle_hit_at", damage, owner_car, at)   # (Nov 27: glass, where it was hit)
		elif col and col.has_method("battle_hit"):
			col.call("battle_hit", damage, owner_car)
		queue_free()
		return
	global_position = to


func _hit_car(car: Node3D, at: Vector3) -> void:
	var push := vel.normalized() * knock
	push.y = maxf(push.y, knock * 0.3)
	BattleFX.hurt(car, damage, owner_car, push, kind)
	if splash > 0.0:
		_explode(at, car)
	else:
		_spark(at)
	queue_free()


func _explode(at: Vector3, direct: Node3D = null) -> void:
	# (The car hit directly already took the full damage.)
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if car == direct:
			continue
		var d := car.global_position.distance_to(at)
		if d > splash:
			continue
		var k := 1.0 - d / splash
		var away := car.global_position - at
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.ZERO
		BattleFX.hurt(car, damage * 0.6 * k * (0.5 if car == owner_car else 1.0), owner_car, (away + Vector3.UP * 0.5) * knock * k, kind)
	BattleFX.blast_props(get_tree(), at, splash, damage, owner_car)
	BattleFX.boom(get_parent(), at, splash, Color(1.0, 0.55, 0.15) if kind != "ghost" else Color(0.5, 0.95, 1.0))


func _spark(at: Vector3) -> void:
	var p := Weapons.puffs(Color(1.0, 0.85, 0.4), 6, 0.2, 0.12)
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 120.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)
