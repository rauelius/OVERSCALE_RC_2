extends TutorialMode
## (Nov 25) BattlesVille's tutorial on the Merry Den Mall Rooftop: just you
## (no damage, Q11) and the dummies the steps need: computer cars that sit
## still and never shoot (Q10). The match never ends on its own. Targets are
## placed ahead of where you are; the pipe for the hop step is a plain grey
## bar drawn in code (Q9).

var bm: BattleManager
var _acc := 0.0
var _flag := false
var _tricks0 := 0
var _ammo0 := 0
var _wrecks := 0
var _target: Node3D
var _dummies: Array[RCCar] = []
var _pipe: Node3D
var _since := 0.0


func car() -> RCCar:
	return bm.player if bm else null


func _rig() -> BattleRig:
	return car().battle as BattleRig if car() else null


func setup() -> void:
	bm = manager as BattleManager


func hold(on: bool) -> void:
	if car() == null:
		return
	if on:
		car().controls_enabled = false
	elif bm.running:
		car().controls_enabled = true


func _physics_process(_delta: float) -> void:
	if car() == null:
		return
	var rig := _rig()
	if rig:
		rig.invulnerable = true   # (Q11: nobody loses the tutorial)
		rig.health = maxf(rig.health, 100.0)
	for d in _dummies:
		if is_instance_valid(d):
			d.controls_enabled = false


func _fwd() -> Vector3:
	var f := -car().global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _spot(ahead: float, side := 0.0) -> Vector3:
	var f := _fwd()
	var r := f.cross(Vector3.UP)
	return ground_at(car().global_position + f * ahead + r * side)


## A dummy: a computer car that sits still (its AI switched off).
func _dummy(ahead: float, side := 0.0) -> RCCar:
	var others: Array = Roster.DRIVERS.filter(func(d): return str(d.id) != car().driver_id)
	var d: Dictionary = others.pick_random()
	var p := _spot(ahead, side) + Vector3.UP * 0.5
	var xf := Transform3D(Basis.looking_at(-_fwd(), Vector3.UP), p)
	var c := bm._build_car(bm.cars.size(), false, d, xf, 1, 0.3, 1)
	var ai := c.get_node_or_null("BattleAI")
	if ai:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	c.controls_enabled = false
	(c.battle as BattleRig).invulnerable = false
	(c.battle as BattleRig).damaged.connect(_on_dummy_hurt.bind(c))
	(c.battle as BattleRig).wrecked_by.connect(func(by: Node, _src: String):
		if by == car():
			_wrecks += 1)
	_dummies.append(c)
	bm._update_left()
	return c


var _hurt_by_gun := false
var _hurt_big := false


func _on_dummy_hurt(amount: float, by: Node, _c: RCCar) -> void:
	if by != car():
		return
	_hurt_by_gun = true
	if amount >= 7.0:
		_hurt_big = true   # (a missile or rocket (14+ before armor), not a bullet (~3))


func _ammo() -> int:
	var n := 0
	for k in _rig().ammo:
		n += int(_rig().ammo[k])
	return n


func begin_step(id: String, _resumed: bool) -> void:
	_acc = 0.0
	_flag = false
	_since = 0.0
	_hurt_by_gun = false
	_hurt_big = false
	match id:
		"drive":
			_target = ring(_spot(22.0), _fwd(), 3.0)
		"turbo":
			car()._set_boost(100.0)
		"hop":
			_add_pipe()
		"gun":
			_alive_dummy(16.0)
		"trick":
			_tricks0 = _rig().tricks_done
		"weapon":
			_alive_dummy(18.0)
			_ammo0 = _ammo()
			if _ammo0 <= 0:
				_rig().ammo["missile"] = 1   # (no trick weapon left: one to try)
				_ammo0 = 1
		"pickup":
			_rig().picked_up.connect(_on_pickup, CONNECT_ONE_SHOT)
			# The nearest ready box gets a ring.
			var best: Node3D = null
			for n in get_tree().get_nodes_in_group("battle_pickups"):
				var p := n as Node3D
				if p and float(p.get("_wait")) <= 0.0 and (best == null or p.global_position.distance_to(car().global_position) < best.global_position.distance_to(car().global_position)):
					best = p
			if best:
				_target = ring(ground_at(best.global_position), best.global_position - car().global_position, 2.6)
		"special":
			_rig().special = 100.0
			_rig().special_fired.connect(func(_n): _flag = true, CONNECT_ONE_SHOT)
		"final":
			_wrecks = 0
			_dummy(20.0, -6.0)
			_dummy(24.0, 6.0)


func _on_pickup(_kind: String) -> void:
	_flag = true


func _on_jump() -> void:
	_flag = true


## The step's dummy, alive in front of you (a new one if it was wrecked).
func _alive_dummy(ahead: float) -> void:
	for d in _dummies:
		if is_instance_valid(d) and not (d.battle as BattleRig).out and not (d.battle as BattleRig).wrecked:
			return
	_dummy(ahead)


func _add_pipe() -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.22
	cm.height = 7.0
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.57, 0.6)
	mat.metallic = 0.6
	mat.roughness = 0.4
	mi.material_override = mat
	_pipe = Node3D.new()
	_pipe.name = "TutorialPipe"
	_pipe.add_child(mi)
	mi.rotation.z = PI * 0.5   # (lying across the road)
	(bm.get_parent() as Node3D).add_child(_pipe)
	_pipe.global_position = _spot(14.0) + Vector3.UP * 0.22
	_pipe.look_at(_pipe.global_position + _fwd(), Vector3.UP)
	if not car().jumped.is_connected(_on_jump):
		car().jumped.connect(_on_jump)


func check(id: String, delta: float) -> bool:
	var c := car()
	if c == null:
		return false
	_since += delta
	match id:
		"drive":
			return at_ring(_target, 5.0)
		"turbo":
			if c.is_boosting:
				_acc += delta
			return _acc >= 0.5
		"hop":
			return _flag
		"drift":
			return c.is_drifting and c._drift_time >= 0.8
		"gun":
			return _hurt_by_gun
		"trick":
			return _rig().tricks_done > _tricks0
		"weapon":
			if _hurt_big:
				return true
			_alive_dummy(18.0)
			# (Q12) Missed and out of weapons: one more missile.
			if _ammo() <= 0 and _since > 3.0:
				_rig().ammo["missile"] = 1
				_since = 0.0
			return false
		"pickup", "special":
			return _flag
		"final":
			return _wrecks >= 2
	return false


func end_step(id: String) -> void:
	super.end_step(id)
	if id == "hop" and _pipe and is_instance_valid(_pipe):
		_pipe.queue_free()
	if id == "":
		for d in _dummies:
			if is_instance_valid(d):
				d.queue_free()
