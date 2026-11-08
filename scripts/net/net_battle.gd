class_name NetBattle
extends Node
## One online BattlesVille match on this computer (Nov 7, Rauel: online in
## every mode; BattlesVille next). The BattleManager adds it; Net passes the
## messages in, as for a race (scripts/net/net.gd, net_race.gd).
##
## Part 1, driving together:
## - Cars: every car has an id (its corner, its slot in Net.roster). This
##   computer drives its player's car (the host also its computer cars) and
##   sends where they are ~30 times a second, with their health. The rest
##   are puppets, shown where their computer says they were DELAY seconds
##   ago, sliding between messages.
## - Wrecks and comebacks: the car's own computer decides them and tells
##   everyone ("wrecked", "revived"); every computer then shows the same.
## - The start: everyone's arena loaded, then the host's countdown.
## - The end: the host calls it ("over", with who's left) when one car is
##   left; then the results, and the host takes everyone back to the lobby
##   or into a rematch.
## Fighting other computers' cars (shots, damage, specials, crates) is
## part 2 and 3: for now a puppet takes no damage here.

## Floats per car in a message: id, where, turned, the body's lean, speed,
## steer, flags, velocity, health, kills, special meter, then (Nov 8) its
## status: stun (STUNS), and the seconds left of stun, invincible, slow,
## confused, homing, giant; slow amount; size.
const STRIDE := 30
const STUNS := ["", "emp", "freeze", "pin"]
const SEND_EVERY := 2
const DELAY := 0.085
const MAX_AHEAD := 0.25
const SNAP_DIST := 25.0
const READY_WAIT := 30.0

## This computer's online match (the battle scripts check it), else null.
static var me: NetBattle
var mgr: BattleManager
var cars: Array = []
var owner_peer: Array = []
var _buf := {}
var _tick := 0
var _ready_peers := {}
var _go_sent := false
var _wait_t := -1.0
var _gone := {}
## (Tests) messages in, events seen.
var snaps_in := 0
var events_in := {}


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


## An online BattlesVille match is on.
static func online() -> bool:
	var n := _net()
	return n != null and n.battling()


func setup(manager: BattleManager, by_id: Array) -> void:
	mgr = manager
	cars = by_id
	owner_peer.clear()
	var my := int(_net().my_id())
	for i in cars.size():
		var e: Dictionary = _net().roster[i]
		owner_peer.append(int(e.peer) if int(e.peer) != 0 else 1)
		var c := cars[i] as RCCar
		c.set_meta("net_id", i)
		if owner_peer[i] != my:
			c.net_puppet = true
			c.controls_enabled = false
			_puppet_physics_off.call_deferred(c)
	_net().race = self
	me = self
	# The arena's crates, in the same order on every computer (by where they are).
	pickups = []
	for p in get_tree().get_nodes_in_group("battle_pickups"):
		pickups.append(p)
	pickups.sort_custom(func(a, b):
		var pa: Vector3 = (a as Node3D).global_position
		var pb: Vector3 = (b as Node3D).global_position
		return pa.x < pb.x if absf(pa.x - pb.x) > 0.01 else (pa.z < pb.z if absf(pa.z - pb.z) > 0.01 else pa.y < pb.y))


func _puppet_physics_off(c: RCCar) -> void:
	if not is_instance_valid(c):
		return
	c.set_physics_process(false)
	for ch in c.get_children():
		if ch is BattleRig or ch is Camera3D:
			continue   # (the rig still blinks, smokes and shows its state)
		if ch.has_method("_physics_process"):
			ch.set_physics_process(false)


func mine(id: int) -> bool:
	return id >= 0 and id < owner_peer.size() and int(owner_peer[id]) == int(_net().my_id())


func is_mine(c: RCCar) -> bool:
	return c != null and c.has_meta("net_id") and mine(int(c.get_meta("net_id")))


func id_of(c: Node) -> int:
	return int(c.get_meta("net_id")) if c != null and is_instance_valid(c) and c.has_meta("net_id") else -1


func car_of(id: int) -> RCCar:
	return cars[id] as RCCar if id >= 0 and id < cars.size() and is_instance_valid(cars[id]) else null


## Host: every car in `data` really is `peer`'s.
func owns_all(peer: int, data: PackedFloat32Array) -> bool:
	for k in range(0, data.size(), STRIDE):
		var id := int(data[k])
		if id < 0 or id >= owner_peer.size() or int(owner_peer[id]) != peer:
			return false
	return true


func _exit_tree() -> void:
	var n := _net()
	if n and n.race == self:
		n.race = null
	if me == self:
		me = null


# ------------------------------------------------------------ sending

func _physics_process(delta: float) -> void:
	_tick += 1
	if _tick % SEND_EVERY == 0:
		_send()
	_dealt_t += delta
	if _dealt_t >= DEALT_EVERY and not _dealt.is_empty():
		_dealt_t = 0.0
		_net().send_event("dealt", [_dealt])
		_dealt = {}
	_move_puppets(delta)
	if _net().is_host():
		_host_start_check(delta)


func _send() -> void:
	var data := PackedFloat32Array()
	for i in cars.size():
		if not mine(i) or not is_instance_valid(cars[i]):
			continue
		var c := cars[i] as RCCar
		if not c.is_inside_tree():
			continue
		var rig := c.battle as BattleRig
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var v := c.velocity
		data.append_array([i, p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w,
			c.speed, c.net_steer(), c.net_flags(), v.x, v.y, v.z,
			rig.health if rig else 100.0, float(rig.kills) if rig else 0.0, rig.special if rig else 0.0])
		if rig:
			data.append_array([maxi(STUNS.find(rig.stun_kind), 0), rig.stun_left, rig.invincible_left, rig.slow_left,
				rig.confused_left, rig.homing_left, rig.giant_left, rig.slow_by, rig.size_scale])
		else:
			data.append_array([0, 0, 0, 0, 0, 0, 0, 0, 1])
	if not data.is_empty():
		_net().send_snap(_net().host_time(), data)


# ------------------------------------------------------------ receiving

func on_snap(t: float, data: PackedFloat32Array) -> void:
	snaps_in += 1
	for k in range(0, data.size() - STRIDE + 1, STRIDE):
		var id := int(data[k])
		if id < 0 or id >= cars.size() or mine(id):
			continue
		var rec := data.slice(k, k + STRIDE)
		var b: Array = _buf.get(id, [])
		if not b.is_empty() and t <= float(b[-1][0]):
			continue
		b.append([t, rec])
		if b.size() > 40:
			b.pop_front()
		_buf[id] = b
		var c := car_of(id)
		var rig := c.battle as BattleRig if c else null
		if rig and not rig.wrecked:
			rig.health = rec[18]
			rig.special = rec[20]
			# (Its status, shown on the puppet: BattleRig._puppet_status.)
			rig.stun_kind = STUNS[clampi(int(rec[21]), 0, STUNS.size() - 1)]
			rig.stun_left = rec[22]
			rig.invincible_left = rec[23]
			rig.slow_left = rec[24]
			rig.confused_left = rec[25]
			rig.homing_left = rec[26]
			rig.giant_left = rec[27]
			rig.slow_by = rec[28]
			rig.net_size = rec[29]


func _move_puppets(delta: float) -> void:
	var rt := float(_net().host_time()) - DELAY
	for id in _buf:
		var c := car_of(id)
		if c == null or not c.is_inside_tree() or not c.net_puppet:
			continue
		var b: Array = _buf[id]
		while b.size() >= 2 and float(b[1][0]) <= rt:
			b.pop_front()
		var a: PackedFloat32Array = b[0][1]
		var ta := float(b[0][0])
		var p := Vector3(a[1], a[2], a[3])
		var q := Quaternion(a[4], a[5], a[6], a[7])
		var bq := Quaternion(a[8], a[9], a[10], a[11])
		var spd := a[12]
		var steer := a[13]
		var v := Vector3(a[15], a[16], a[17])
		var snapped := false
		if b.size() >= 2:
			var nb: PackedFloat32Array = b[1][1]
			var tb := float(b[1][0])
			var k := clampf((rt - ta) / maxf(tb - ta, 0.001), 0.0, 1.0)
			var p2 := Vector3(nb[1], nb[2], nb[3])
			if p.distance_to(p2) > SNAP_DIST:
				if k >= 0.5:
					p = p2
					q = Quaternion(nb[4], nb[5], nb[6], nb[7])
					bq = Quaternion(nb[8], nb[9], nb[10], nb[11])
				snapped = true
			else:
				p = p.lerp(p2, k)
				q = q.slerp(Quaternion(nb[4], nb[5], nb[6], nb[7]), k)
				bq = bq.slerp(Quaternion(nb[8], nb[9], nb[10], nb[11]), k)
				spd = lerpf(spd, nb[12], k)
				steer = lerpf(steer, nb[13], k)
				v = v.lerp(Vector3(nb[15], nb[16], nb[17]), k)
		elif rt > ta:
			p += v * minf(rt - ta, MAX_AHEAD)
		var jump := c.global_position.distance_to(p) > SNAP_DIST
		c.global_transform = Transform3D(Basis(q.normalized()), p)
		if jump or snapped:
			c.reset_physics_interpolation()
		c.net_apply_flags(int(a[14]))
		c.speed = spd
		c.velocity = v
		c.net_puppet_tick(steer, delta)
		var body := c.get_node_or_null("Body") as Node3D
		if body:
			body.quaternion = bq.normalized()


# ------------------------------------------------------------ fighting (part 2)
## Every shot, missile and mine our cars fire is sent; the others fly a copy
## from that car. Damage: each computer hurts only its own cars (a puppet
## takes none, BattleRig.take_damage), so whatever copy hits a car on its
## own computer is what counts, the same as for racing's items: the car's
## own computer decides. Wrecks then go out as "wrecked" (with who did it).

const DEALT_EVERY := 0.5
var _dealt := {}
var _dealt_t := 0.0
var shots_in := 0


func send_shot(s: BattleShot) -> void:
	if not is_instance_valid(s):
		return
	_net().send_event("shot", [id_of(s.owner_car), s.kind, s.global_position, s.vel, s.damage, s.turn_rate, id_of(s.target)])


## (Part 3a) Our car fired its special: it goes off on every computer.
func send_special(c: RCCar, which: String) -> void:
	specials_out += 1
	_net().send_event("special", [id_of(c), which])


## Noah's giant landing shockwave (from his own computer's landings).
func send_landing(c: RCCar) -> void:
	_net().send_event("landing", [id_of(c)])


func _remote_special(id: int, which: String) -> void:
	var c := car_of(id)
	if c == null or mine(id) or not c.is_inside_tree():
		return
	var rig := c.battle as BattleRig
	if rig and not rig.wrecked:
		rig.net_special(which)
		specials_in += 1
	else:
		specials_skipped += 1   # (it's wrecked here: the "revived" hasn't come yet)


func _remote_landing(id: int) -> void:
	var c := car_of(id)
	if c == null or mine(id) or not c.is_inside_tree():
		return
	BattleSpecials.landing_wave(c)


# ------------------------------------------------------------ crates (part 3b)
## The host decides who gets a crate: a car's own computer asks ("want"),
## the host checks it's still there and tells everyone ("took", with a
## weapon crate's weapon), and every computer hides it for the same time.

var pickups: Array = []
var pickups_taken := 0


func ask_pickup(p: Node, c: RCCar) -> void:
	var idx := pickups.find(p)
	if idx < 0:
		return
	if _net().is_host():
		_grant(idx, id_of(c))
	else:
		_net().send_event("want", [idx, id_of(c)])


func _grant(idx: int, car_id: int) -> void:
	if idx < 0 or idx >= pickups.size() or not is_instance_valid(pickups[idx]):
		return
	var p := pickups[idx] as BattlePickup
	var c := car_of(car_id)
	if c == null or not p.ready_now() or (c.battle as BattleRig).wrecked:
		return
	var w: String = BattlePickup.roll_weapon() if p.kind == "weapon" else ""
	_net().send_event("took", [idx, car_id, w])
	_took(idx, car_id, w)


func _took(idx: int, car_id: int, w: String) -> void:
	if idx < 0 or idx >= pickups.size() or not is_instance_valid(pickups[idx]):
		return
	var c := car_of(car_id)
	if c:
		(pickups[idx] as BattlePickup).take(c, w)
		pickups_taken += 1


var specials_in := 0
var specials_out := 0
var specials_skipped := 0


func send_mine(m: BattleMine) -> void:
	_net().send_event("mine", [id_of(m.owner_car), m.global_position])


func _remote_shot(args: Array) -> void:
	var c := car_of(int(args[0]))
	if c == null or mine(int(args[0])) or not c.is_inside_tree():
		return
	var v: Vector3 = args[3]
	var s := BattleShot.fire(c, str(args[1]), args[2], v, v.length())
	s.damage = float(args[4])
	s.turn_rate = float(args[5])
	var t := car_of(int(args[6]))
	if t:
		s.target = t
	shots_in += 1


func _remote_mine(args: Array) -> void:
	var c := car_of(int(args[0]))
	if c == null or mine(int(args[0])) or not c.is_inside_tree():
		return
	var m := BattleMine.new()
	m.owner_car = c
	c.get_parent().add_child(m)
	m.global_position = args[1]


## Damage our cars took, by whom (BattleRig.take_damage adds it here as it
## adds it to the attacker): sent twice a second, so every computer's
## results add up the same (BattleRig.damage_dealt).
func note_dealt(by: Node, amount: float) -> void:
	var id := id_of(by)
	if id >= 0:
		_dealt[id] = float(_dealt.get(id, 0.0)) + amount


func _remote_dealt(d: Dictionary, from: int) -> void:
	for k in d:
		var c := car_of(int(k))
		if c == null:
			continue
		var rig := c.battle as BattleRig
		rig.damage_dealt += float(d[k])


# ------------------------------------------------------------ wrecks

## One of our cars was wrecked (BattleManager._on_wrecked): tell everyone.
func send_wrecked(c: RCCar, by: Node, source: String) -> void:
	var rig := c.battle as BattleRig
	_net().send_event("wrecked", [id_of(c), id_of(by), source, rig.lives, rig.out])


## One of our cars is back in at `xf`.
func send_revived(c: RCCar) -> void:
	_net().send_event("revived", [id_of(c), c.global_transform])


func _remote_wrecked(id: int, by_id: int, source: String, lives: int, out: bool) -> void:
	var c := car_of(id)
	if c == null or mine(id):
		return
	var rig := c.battle as BattleRig
	if rig == null or rig.wrecked:
		return
	var by: Node = car_of(by_id)
	rig.net_wreck(by, source, lives, out)


func _remote_revived(id: int, xf: Transform3D) -> void:
	var c := car_of(id)
	if c == null or mine(id):
		return
	var rig := c.battle as BattleRig
	if rig == null or not rig.wrecked or rig.out:
		return
	rig.revive(xf)
	c.controls_enabled = false
	_buf.erase(id)   # (its old trail is from before the wreck)
	mgr.net_revived(c)


# ------------------------------------------------------------ events

func on_event(kind: String, args: Array, from: int) -> void:
	events_in[kind] = int(events_in.get(kind, 0)) + 1
	match kind:
		"wrecked":
			_remote_wrecked(int(args[0]), int(args[1]), str(args[2]), int(args[3]), bool(args[4]))
		"revived":
			_remote_revived(int(args[0]), args[1])
		"shot":
			_remote_shot(args)
		"mine":
			_remote_mine(args)
		"special":
			_remote_special(int(args[0]), str(args[1]))
		"want":
			if _net().is_host():
				_grant(int(args[0]), int(args[1]))
		"took":
			_took(int(args[0]), int(args[1]), str(args[2]))
		"landing":
			_remote_landing(int(args[0]))
		"dealt":
			_remote_dealt(args[0], from)
		"bump":
			# (Another computer's car ran into ours: we get the shove, as in a race.)
			var id := int(args[0])
			if mine(id) and car_of(id):
				var c := car_of(id)
				var src := car_of(int(args[2]))
				if src:
					c._shove_cool[src] = Time.get_ticks_msec() + 250
				c.velocity += args[1] as Vector3
				c.car_bumped.emit(float(args[3]))
		"ready":
			if _net().is_host():
				_ready_peers[from] = true
		"countdown":
			_wait_t = -1.0
			mgr.net_countdown(float(args[0]))
		"over":
			if not _net().is_host():
				var alive: Array[RCCar] = []
				for id in args[0]:
					var c := car_of(int(id))
					if c:
						alive.append(c)
				mgr.net_over(alive)
		"left":
			_player_left(int(args[0]))


## Host: the match is over; `alive` are the cars still in.
func send_over(alive: Array) -> void:
	var ids: Array = []
	for c in alive:
		ids.append(id_of(c))
	_net().send_event("over", [ids])


## A player left: their car is out of the match (and out of sight).
func _player_left(peer: int) -> void:
	_gone[peer] = true
	_ready_peers.erase(peer)
	for i in cars.size():
		if int(owner_peer[i]) != peer or not is_instance_valid(cars[i]):
			continue
		var c := cars[i] as RCCar
		_buf.erase(i)
		mgr.net_car_left(c)


# ------------------------------------------------------------ the start

## Our arena is loaded: tell the host (the host counts itself).
func local_ready() -> void:
	_wait_t = 0.0
	if _net().is_host():
		_ready_peers[1] = true
	else:
		_net().send_event("ready", [])


func _host_start_check(delta: float) -> void:
	if _go_sent or not _ready_peers.has(1):
		return
	_wait_t = maxf(_wait_t, 0.0) + delta
	var all := true
	for id in _net().players.keys():
		if not _ready_peers.has(int(id)):
			all = false
	var most := float(OS.get_environment("NET_READY_WAIT")) if OS.has_environment("NET_READY_WAIT") else READY_WAIT
	if all or _wait_t > most:
		_go_sent = true
		print("NetBattle: countdown (ready %s of %s, waited %.1f s)" % [_ready_peers.keys(), _net().players.keys(), _wait_t])
		var go := float(_net().host_time()) + 3.2
		_net().send_event("countdown", [go])
		mgr.net_countdown(go)
