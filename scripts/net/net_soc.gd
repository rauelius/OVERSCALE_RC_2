class_name NetSoc
extends Node
## Wheel-Ball online (Nov 8, Rauel; part 1: 1v1, one player per computer).
## SocManager adds it when the lobby started a Wheel-Ball match
## (Net.wheeling()); Net passes the messages in, as for the other modes.
##
## Each computer drives its own car and sends where it is ~60 times a
## second (and what it's doing: boost, a dodge, its static charge); the
## others' cars are puppets here, shown where their computer says they were
## DELAY seconds ago. The HOST runs the ball, the clock and the score: its
## snapshots carry the ball (BALL_ID), and it decides goals, kickoffs,
## overtime and the end, sent as events. A joiner's ball is frozen and
## follows the host's, a moment behind and run forward along its own
## motion (so it doesn't lag the joiner's car). The start: everyone's arena
## loaded, then the host's countdown.
##
## (Part 3, Nov 9) Contact: whoever's computer drives the hitting car
## decides. A supersonic tackle on a car ("car_tackle"): the others show it,
## the victim's computer slows it. A tackle on the ball's carrier: a
## joiner asks the host ("fumble_ask"), the host knocks the ball loose and
## tells everyone ("fumble"). Carrying: the host's ball says who has it
## (the ball record's carrier); a joiner's pass ("fling") and sonic boom
## ("boom") go to the host's ball. Bumps shove the other computer's car.

## Floats per record: a car (id, where, turned, the body's lean, speed,
## steer, flags, velocity, the rig's state, static charge, its time left,
## boost), or the ball (BALL_ID, where, velocity, spin, carrier id, last
## touch id, the clock, zero ball, overtime, frozen).
## (Nov 20) + the body's offset (an air trick's lift) and the trick glow.
const STRIDE := 26
const BALL_ID := 99
const SEND_EVERY := 1
## A puppet car: this far behind its computer (s). Low: a joiner's car
## touches the host's ball this much late.
const DELAY := 0.035
## The joiner's ball: this far behind the host, then run forward.
const BALL_DELAY := 0.0
const MAX_AHEAD := 0.2
const SNAP_DIST := 25.0
const READY_WAIT := 30.0

static var me: NetSoc

var manager: Node
## Roster id -> car (ours and the puppets).
var cars := {}
var my_id := -1
## (Part 2) Host: the computer players' ids (it drives them and sends them).
var bots: Array = []
var _buf := {}
var _ball_buf: Array = []
var _tick := 0
var _ready_peers := {}
var _started := false
var _wait_t := -1.0
## (Part 3) Who has the ball, by the host's ball (-1: nobody).
var carrier_id := -1
## (Tests)
var snaps_in := 0
var events_in := {}
var ball_snaps_in := 0


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


static func online() -> bool:
	var n := _net()
	return n != null and n.has_method("wheeling") and bool(n.call("wheeling"))


func _ready() -> void:
	me = self
	_net().race = self


func _exit_tree() -> void:
	var n := _net()
	if n and n.race == self:
		n.race = null
	if me == self:
		me = null


func is_host() -> bool:
	return bool(_net().is_host())


## Host: every car in `data` really is `peer`'s (no ball from a joiner).
func owns_all(peer: int, data: PackedFloat32Array) -> bool:
	var roster: Array = _net().roster
	for k in range(0, data.size(), STRIDE):
		var id := int(data[k])
		if id < 0 or id >= roster.size() or int(roster[id].peer) != peer:
			return false
	return true


func car_of(id: int) -> RCCar:
	return cars.get(id) as RCCar if cars.has(id) and is_instance_valid(cars[id]) else null


func id_of(c: RCCar) -> int:
	if c == null:
		return -1
	for id in cars:
		if cars[id] == c:
			return int(id)
	return -1


## The roster entry of our car, and each car by its roster id (SocManager
## makes them; a puppet: net_puppet, no AI, its rig quiet).
func add_car(id: int, c: RCCar, mine: bool, host_bot := false) -> void:
	cars[id] = c
	c.set_meta("net_id", id)
	if mine or host_bot:
		# (Nov 20) Our cars' air tricks: the others flash them too.
		c.air_trick_done.connect(func(_n: String, chain: int, _g: float): send("trick", [id, chain]))
		c.launched.connect(func(kind: String): send("launch", [id, kind]))
		(func():
			var r := c.get_node_or_null("SocRig") as SocRig
			if r:
				r.trick_landed.connect(func(n: int): send("trick_land", [id, n]))).call_deferred()
	if mine:
		my_id = id
		return
	if host_bot:
		bots.append(id)
		return
	c.net_puppet = true
	c.controls_enabled = false
	_quiet.call_deferred(c)


func _quiet(c: RCCar) -> void:
	if not is_instance_valid(c):
		return
	c.set_physics_process(false)
	for ch in c.get_children():
		if ch is Camera3D or ch is SocRig:
			continue
		if ch.has_method("_physics_process"):
			ch.set_physics_process(false)
	var r := c.get_node_or_null("SocRig")
	if r:
		r.set_physics_process(false)


# ------------------------------------------------------------ sending
func _physics_process(delta: float) -> void:
	_tick += 1
	if _tick % SEND_EVERY == 0:
		_send()
	_move_puppets(delta)
	if not is_host():
		_move_ball()
	else:
		_host_start_check(delta)


func _car_rec(id: int, c: RCCar) -> PackedFloat32Array:
	var p := c.global_position
	var q := c.global_basis.get_rotation_quaternion()
	var body := c.get_node_or_null("Body") as Node3D
	var bq := body.quaternion if body else Quaternion.IDENTITY
	var v := c.velocity
	var r := c.get_node_or_null("SocRig") as SocRig
	var bits := 0
	var charge := 0.0
	var left := 0.0
	if r:
		if r.dodging():
			bits |= 1
		if r.is_supersonic():
			bits |= 2
		if r.carrying:
			bits |= 4
		if r.is_tackled():
			bits |= 8
		charge = r.meter()   # (Nov 20: with this jump's tricks)
		left = r.static_left
	var bpos := body.position if body else Vector3.ZERO
	return PackedFloat32Array([id, p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w,
		c.speed, c.net_steer(), c.net_flags(), v.x, v.y, v.z, bits, charge, left, c.boost,
		bpos.x, bpos.y, bpos.z, c.air_trick_glow])


func _ball_rec() -> PackedFloat32Array:
	var b: SocBall = manager.ball
	var p := b.global_position
	var v := b.linear_velocity
	var w := b.angular_velocity
	var out := PackedFloat32Array([BALL_ID, p.x, p.y, p.z, v.x, v.y, v.z, w.x, w.y, w.z,
		id_of(b.carrier), id_of(b.last_touch), manager.time_left, 1.0 if manager.zero_ball else 0.0,
		1.0 if manager.overtime else 0.0, 1.0 if b.freeze else 0.0])
	out.resize(STRIDE)
	return out


func _send() -> void:
	var c := car_of(my_id)
	if c == null or not c.is_inside_tree():
		return
	var data := _car_rec(my_id, c)
	if is_host():
		for id in bots:
			var b := car_of(int(id))
			if b and b.is_inside_tree():
				data.append_array(_car_rec(int(id), b))
		if manager and manager.ball:
			data.append_array(_ball_rec())
	_net().send_snap(_net().host_time(), data)


# ------------------------------------------------------------ receiving
func on_snap(t: float, data: PackedFloat32Array) -> void:
	snaps_in += 1
	for k in range(0, data.size() - STRIDE + 1, STRIDE):
		var id := int(data[k])
		var rec := data.slice(k, k + STRIDE)
		if id == BALL_ID:
			if is_host():
				continue
			ball_snaps_in += 1
			if not _ball_buf.is_empty() and t <= float(_ball_buf[-1][0]):
				continue
			_ball_buf.append([t, rec])
			if _ball_buf.size() > 40:
				_ball_buf.pop_front()
			continue
		if id == my_id or not cars.has(id) or bots.has(id):
			continue
		var b: Array = _buf.get(id, [])
		if not b.is_empty() and t <= float(b[-1][0]):
			continue
		b.append([t, rec])
		if b.size() > 40:
			b.pop_front()
		_buf[id] = b


func _move_puppets(delta: float) -> void:
	var rt := float(_net().host_time()) - DELAY
	for id in _buf:
		var c := car_of(id)
		if c == null or not c.is_inside_tree():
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
		c.visible = true
		c.net_apply_flags(int(a[14]))
		c.speed = spd
		c.velocity = v
		c.boost = a[21]
		c.net_puppet_tick(steer, delta)
		var body := c.get_node_or_null("Body") as Node3D
		if body:
			body.quaternion = bq.normalized()
			body.position = Vector3(a[22], a[23], a[24])   # (Nov 20: an air trick's pose)
		c.air_trick_glow = a[25]
		var r := c.get_node_or_null("SocRig") as SocRig
		if r:
			var bits := int(a[18])
			# (Part 3) Tackled: the doors open, the smoke, while its computer says.
			if bits & 8 != 0 and not r.is_tackled():
				r.tackle()
			elif bits & 8 == 0 and r.is_tackled():
				r.call("_end_tackle")
			r.set("_dodging", bits & 1 != 0)
			r.set("_supersonic", bits & 2 != 0)
			# (Part 3) Carrying: the host's ball decides (on the host, its
			# own; on a joiner, the ball record's carrier).
			if not is_host():
				r.carrying = int(id) == carrier_id
			r.static_charge = a[19]
			r.static_left = a[20]


## A joiner's ball: the host's, BALL_DELAY behind, between two snapshots,
## or run on along its motion (with gravity) past the last one.
func _move_ball() -> void:
	var ball: SocBall = manager.ball if manager else null
	if ball == null or _ball_buf.is_empty():
		return
	var rt := float(_net().host_time()) - BALL_DELAY
	var b := _ball_buf
	while b.size() >= 2 and float(b[1][0]) <= rt:
		b.pop_front()
	var a: PackedFloat32Array = b[0][1]
	var ta := float(b[0][0])
	var p := Vector3(a[1], a[2], a[3])
	var v := Vector3(a[4], a[5], a[6])
	var w := Vector3(a[7], a[8], a[9])
	var frozen := a[15] > 0.5
	if b.size() >= 2:
		var nb: PackedFloat32Array = b[1][1]
		var tb := float(b[1][0])
		var k := clampf((rt - ta) / maxf(tb - ta, 0.001), 0.0, 1.0)
		var p2 := Vector3(nb[1], nb[2], nb[3])
		if p.distance_to(p2) > SNAP_DIST:
			p = p2 if k >= 0.5 else p
		else:
			p = p.lerp(p2, k)
			v = v.lerp(Vector3(nb[4], nb[5], nb[6]), k)
	elif rt > ta and not frozen:
		var dt := minf(rt - ta, MAX_AHEAD)
		p += v * dt + Vector3.DOWN * 0.5 * SocBall.GRAVITY * dt * dt
		p.y = maxf(p.y, SocBall.RADIUS)
	var jump := ball.global_position.distance_to(p) > SNAP_DIST
	ball.freeze = true
	ball.global_position = p
	ball.linear_velocity = v
	ball.angular_velocity = w
	if jump:
		ball.reset_physics_interpolation()
	# Who has it, and who touched it last (the HUD, the goal's scorer).
	_set_carrier(int(a[10]))
	var last := car_of(int(a[11]))
	if last:
		ball.last_touch = last
	# The clock (the host's).
	manager.net_clock(a[12], a[13] > 0.5, a[14] > 0.5)


## A joiner: the host's ball's carrier. Our car: carrying while it says so,
## and the charge is gone once it lets go (passed, knocked loose).
func _set_carrier(id: int) -> void:
	var was := carrier_id
	carrier_id = id if cars.has(id) else -1
	var c := car_of(my_id)
	var r := c.get_node_or_null("SocRig") as SocRig if c else null
	if r == null:
		return
	r.carrying = carrier_id == my_id
	if was == my_id and carrier_id != my_id:
		r.lose_charge()


## Our car or, on the host, one of its computer players.
func owns(id: int) -> bool:
	return id == my_id or (is_host() and bots.has(id))


## (Part 3) SocBall: a joiner's car passed the ball (SocRig) or set off a
## sonic boom: the host's ball does it. Returns true when it went to the host.
func ball_action(kind: String, c: RCCar) -> bool:
	var id := id_of(c)
	if kind == "boom" and owns(id):
		send("boom", [id])   # (everyone's own cars feel the gust)
	if is_host():
		return false
	if kind == "fling" and id == my_id:
		send("fling", [id])
	return true


## A sonic boom on another computer: its gust on our own cars (SocRig._boom).
func _gust(from: RCCar) -> void:
	for id in cars:
		var other := car_of(int(id))
		if other == null or other == from or not owns(int(id)) or not other.visible:
			continue
		var to := other.global_position - from.global_position
		var fade := 1.0 - to.length() / SocRig.GUST_RANGE
		if fade <= 0.0 or to.length() < 0.01:
			continue
		other.external_velocity += (to.normalized() + Vector3.UP * 0.2).normalized() * SocRig.GUST_KICK * fade * fade


# ------------------------------------------------------------ events
func on_event(kind: String, args: Array, from: int) -> void:
	events_in[kind] = int(events_in.get(kind, 0)) + 1
	match kind:
		"bump":
			# Another computer's car ran into one of ours: the shove.
			var id := int(args[0])
			var c := car_of(id)
			if c and owns(id):
				var src := car_of(int(args[2]))
				if src:
					c._shove_cool[src] = Time.get_ticks_msec() + 250   # (don't shove twice)
				c.velocity += args[1] as Vector3
				c.car_bumped.emit(float(args[3]))
		"launch":
			var lc := car_of(int(args[0]))
			if lc and not owns(int(args[0])):
				if lc.launch_fx and is_instance_valid(lc.launch_fx):
					lc.launch_fx.launch(str(args[1]))
				if str(args[1]) == "charged" and lc._fx:
					lc._fx.launch_flames(1.6)
		"trick", "trick_land":
			var tc := car_of(int(args[0]))
			if tc and not owns(int(args[0])) and tc._fx:
				if kind == "trick":
					tc._fx.trick_flash(int(args[1]))
				else:
					tc._fx.trick_landing_flash(int(args[1]))
		"car_tackle":
			manager.net_car_tackle(car_of(int(args[0])), car_of(int(args[1])))
		"fumble_ask":
			if is_host():
				manager.net_fumble_ask(car_of(int(args[0])), car_of(int(args[1])), args[2] as Vector3, float(args[3]))
		"fumble":
			if not is_host():
				manager._fumble_fx(car_of(int(args[1])), car_of(int(args[0])))
		"fling":
			var c := car_of(int(args[0]))
			if is_host() and c and manager.ball:
				manager.ball.fling(c)
		"boom":
			var c := car_of(int(args[0]))
			if c:
				if is_host() and manager.ball:
					manager.ball.shockwave(c)
				_gust(c)
		"ready":
			if is_host():
				_ready_peers[from] = true
		"kickoff":
			if not is_host():
				manager.net_kickoff(float(args[0]), bool(args[1]), int(args[2]), int(args[3]))
		"goal":
			if not is_host():
				manager.net_goal(int(args[0]), int(args[1]), car_of(int(args[2])), int(args[3]), int(args[4]))
		"time_up":
			if not is_host():
				manager.net_time_up(int(args[0]), int(args[1]))
		"overtime":
			if not is_host():
				manager.net_overtime()
		"over":
			if not is_host():
				manager.net_over(int(args[0]), int(args[1]))
		"left":
			var peer := int(args[0])
			_ready_peers.erase(peer)
			var roster: Array = _net().roster
			for i in roster.size():
				if int(roster[i].peer) == peer and cars.has(i):
					_buf.erase(i)
					var c := car_of(i)
					if c:
						c.visible = false
					manager.net_left(c, str(roster[i].name))


## Our arena is loaded and our car in: tell the host.
func local_ready() -> void:
	if is_host():
		_ready_peers[1] = true
	else:
		_net().send_event("ready", [])


func _host_start_check(delta: float) -> void:
	if _started or not _ready_peers.has(1):
		return
	_wait_t = maxf(_wait_t, 0.0) + delta
	var all := true
	for id in _net().players.keys():
		if not _ready_peers.has(int(id)):
			all = false
	var most := float(OS.get_environment("NET_READY_WAIT")) if OS.has_environment("NET_READY_WAIT") else READY_WAIT
	if all or _wait_t > most:
		_started = true
		manager.net_begin()


## Host: a kickoff, GO at host time `go` (SocManager._kickoff).
func send_kickoff(go: float, first: bool, s0: int, s1: int) -> void:
	_net().send_event("kickoff", [go, first, s0, s1])


func send_goal(team: int, points: int, scorer: RCCar, s0: int, s1: int) -> void:
	_net().send_event("goal", [team, points, id_of(scorer), s0, s1])


func send(kind: String, args: Array = []) -> void:
	_net().send_event(kind, args)


func started() -> bool:
	return _started


func host_time() -> float:
	return float(_net().host_time())
