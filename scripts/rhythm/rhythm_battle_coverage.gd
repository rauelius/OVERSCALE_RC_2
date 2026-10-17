class_name RhythmBattleCoverage
extends RhythmCoverage
## Battlesville songs' footage (Oct 17, 2026): a recorded AI free-for-all
## in the song's arena (tools/rhythm/record_battle.gd) played back behind
## the highway: the cars, every shot flying along its recorded path (the
## game's own missiles and tracers, BattleShot, without their physics),
## the explosions at their recorded times (BattleFX.boom, silent: the game
## sounds are muted) and the smoking husks of wrecked cars.
## Filmed by RhythmCoverage's director (the racing replay's cameras, cuts on
## bar lines, framing beside the highway); the camera goes where the
## action is: to the car nearest the next explosion.

const F_HIDDEN := 32
const F_WRECKED := 64

## Shots, sorted by start: {"k": kind, "t0": s, "t1": s, "p": PackedVector3Array}.
var _shots: Array[Dictionary] = []
var _booms: Array = []          # [t, Vector3, size, Color], sorted
var _next_shot_i := 0
var _live := {}                 # shot index -> BattleShot
var _next_boom := 0
var _fx_last_t := -1.0
var _smoke := {}                # car index -> its smoke
var _world: Node3D
## Explosions without their sound (the song menu: game sounds are on there).
var quiet := false


func setup(world: Node3D, f: RhythmFootage, c: RhythmChart) -> void:
	super.setup(world, f, c)
	_world = world
	var src_rate := float(f.meta.get("rate", 15.0))
	for e in f.meta.get("shots", []):
		var p: Array = e.p
		var pts := PackedVector3Array()
		for k in range(0, p.size() - 2, 3):
			pts.append(Vector3(float(p[k]), float(p[k + 1]), float(p[k + 2])) / 100.0)
		if pts.size() < 2:
			continue
		_shots.append({"k": str(e.k), "t0": float(e.f0) / src_rate, "t1": float(e.get("f1", float(e.f0) + pts.size())) / src_rate, "p": pts})
	_shots.sort_custom(func(a, b): return a.t0 < b.t0)
	for b in f.meta.get("booms", []):
		_booms.append([float(b[0]) / src_rate, Vector3(float(b[1]), float(b[2]), float(b[3])), float(b[4]), Color.html(str(b[5]))])
	_booms.sort_custom(func(a, b): return a[0] < b[0])
	for car in cars:
		car.remove_from_group("human_cars")


func _apply(t: float, dt: float) -> void:
	super._apply(t, dt)
	var jumped := _fx_last_t >= 0.0 and (t < _fx_last_t - 0.01 or t > _fx_last_t + 2.0)
	if jumped or _fx_last_t < 0.0:
		_reset_fx(t)
	# Cars: hidden, or a smoking husk.
	for i in cars.size():
		var fl := int(_sample(i, t)[4])
		cars[i].visible = fl & F_HIDDEN == 0
		var husk := fl & F_WRECKED != 0
		if husk and not _smoke.has(i):
			var s := Weapons.puffs(Color(0.15, 0.15, 0.15), 30, 2.0, 0.8)
			s.direction = Vector3.UP
			s.gravity = Vector3(0, 3, 0)
			cars[i].add_child(s)
			s.emitting = true
			_smoke[i] = s
		elif not husk and _smoke.has(i):
			if is_instance_valid(_smoke[i]):
				_smoke[i].queue_free()
			_smoke.erase(i)
	# Shots: in flight now.
	while _next_shot_i < _shots.size() and float(_shots[_next_shot_i].t0) <= t:
		if float(_shots[_next_shot_i].t1) > t:
			_live[_next_shot_i] = _spawn_shot(_shots[_next_shot_i])
		_next_shot_i += 1
	for k in _live.keys():
		var e: Dictionary = _shots[k]
		var node := _live[k] as Node3D
		if t >= float(e.t1) or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_live.erase(k)
			continue
		var a := _shot_at(e, t)
		var b := _shot_at(e, minf(t + 0.03, float(e.t1)))
		node.global_position = a
		if a.distance_to(b) > 0.001:
			node.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	# Explosions (only as time runs forward, not on a jump).
	while _next_boom < _booms.size() and float(_booms[_next_boom][0]) <= t:
		var bm: Array = _booms[_next_boom]
		if not jumped and t - float(bm[0]) < 0.5:
			if quiet:
				VFX.explosion(_world, bm[1], bm[2])
			else:
				BattleFX.boom(_world, bm[1], bm[2], bm[3])
		_next_boom += 1
	_fx_last_t = t


## Where a shot is at `t` (along its recorded path).
func _shot_at(e: Dictionary, t: float) -> Vector3:
	var pts: PackedVector3Array = e.p
	var u := clampf((t - float(e.t0)) / maxf(float(e.t1) - float(e.t0), 0.001), 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(u), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], u - i)


## The game's own look for a shot (BattleShot builds it), with its flight
## and hits turned off: it just goes where it's put.
func _spawn_shot(e: Dictionary) -> Node3D:
	var s := BattleShot.new()
	s.kind = str(e.k)
	s.life = 999.0
	var before := _world.get_child_count()
	_world.add_child(s)
	if quiet:
		# (Its launch sound: played next to it as it's added.)
		for k in range(before, _world.get_child_count()):
			var n := _world.get_child(k)
			if n is AudioStreamPlayer3D:
				(n as AudioStreamPlayer3D).stop()
				n.queue_free()
	s.set_physics_process(false)
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.global_position = _shot_at(e, float(e.t0))
	return s


## After a jump (the loop): no shots left over, carry on from `t`.
func _reset_fx(t: float) -> void:
	for k in _live:
		if is_instance_valid(_live[k]):
			(_live[k] as Node).queue_free()
	_live.clear()
	_next_shot_i = 0
	while _next_shot_i < _shots.size() and float(_shots[_next_shot_i].t0) < t:
		_next_shot_i += 1
	_next_boom = 0
	while _next_boom < _booms.size() and float(_booms[_next_boom][0]) < t:
		_next_boom += 1


## The car to film: the one nearest the next explosion in the coming three
## seconds (where the fight is), else the replay's own choice.
func _pick_focus(opening: bool) -> void:
	var soon := -1
	for k in range(_next_boom, _booms.size()):
		var bt := float(_booms[k][0])
		if bt > _t + 3.0:
			break
		if bt > _t + 0.6:
			soon = k
			break
	if soon < 0 or opening:
		super._pick_focus(opening)
		return
	var at: Vector3 = _booms[soon][1]
	var best := _focus
	var best_d := 25.0
	for i in cars.size():
		if footage.near_respawn(i, _t, 1.5) or int(_sample(i, _t)[4]) & (F_HIDDEN | F_WRECKED) != 0:
			continue
		var d := _car_at(i, float(_booms[soon][0])).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	if best != _focus:
		_focus = best
		_on_car = 1
	else:
		super._pick_focus(opening)


func _exit_tree() -> void:
	super._exit_tree()
	for k in _live:
		if is_instance_valid(_live[k]):
			(_live[k] as Node).queue_free()
