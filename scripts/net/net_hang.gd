class_name NetHang
extends Node
## Basher Park's Online Hang-Out Mode (Nov 8, Rauel: "Local and Online
## multiplayer should play basically the same"). StuntHang adds it when the
## lobby started a Basher Park game (Net.hanging()); Net passes the messages
## in, as for a race or a BattlesVille match.
##
## Each computer runs its own player's run, exactly as a solo Hang-Out
## player (its StuntManager: car, tricks, score, clock, the park's edge).
## This sends where its car is ~30 times a second with its score; the
## others' cars are ghosts here (no collisions), shown where their computer
## says they were DELAY seconds ago. The start: everyone's park loaded, then
## the host's countdown; every clock runs from the host's GO. At the end each
## sends its final score ("final") and the results wait for everyone's (or
## FINAL_WAIT seconds). Then the host picks Rematch or Lobby.

## Floats per car: id, where, turned, the body's lean (flips and spins),
## speed, steer, flags, velocity, score, the combo in progress.
const STRIDE := 20
const SEND_EVERY := 2
const DELAY := 0.085
const MAX_AHEAD := 0.25
const SNAP_DIST := 25.0
const READY_WAIT := 30.0
const FINAL_WAIT := 4.0

static var me: NetHang

var hang: Node
## Roster id -> car (ours and the ghosts).
var cars := {}
var my_id := -1
var go_time := -1.0
var _buf := {}
var _tick := 0
var _ready_peers := {}
var _go_sent := false
var _wait_t := -1.0
var _final_wait := -1.0
## (Tests)
var snaps_in := 0
var events_in := {}


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


static func online() -> bool:
	var n := _net()
	return n != null and n.hanging()


func _ready() -> void:
	me = self
	_net().race = self


func _exit_tree() -> void:
	var n := _net()
	if n and n.race == self:
		n.race = null
	if me == self:
		me = null


func mine(id: int) -> bool:
	return id == my_id


## Host: every car in `data` really is `peer`'s.
func owns_all(peer: int, data: PackedFloat32Array) -> bool:
	var roster: Array = _net().roster
	for k in range(0, data.size(), STRIDE):
		var id := int(data[k])
		if id < 0 or id >= roster.size() or int(roster[id].peer) != peer:
			return false
	return true


# ------------------------------------------------------------ the cars
## Our roster id (the corner we start from) and the others' ghost cars.
func setup(h: Node, my_car: RCCar, parent: Node, start: Transform3D) -> void:
	hang = h
	var roster: Array = _net().roster
	for i in roster.size():
		if int(roster[i].peer) == int(_net().my_id()):
			my_id = i
	cars[my_id] = my_car
	my_car.set_meta("net_id", my_id)
	for i in roster.size():
		if i == my_id:
			continue
		var e: Dictionary = roster[i]
		var c := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		c.name = "Ghost_" + str(e.name).replace(" ", "") + str(i)
		c.use_garage = false
		Garage.apply(c, int(e.car))
		var paint: Color = e.paint
		if paint.a > 0.0:
			c.paint_color = paint
		c.driver_id = str(e.driver)
		c.set_meta("driver_name", str(e.name))
		c.set_meta("net_id", i)
		c.player_index = -1
		c.net_puppet = true
		c.controls_enabled = false
		c.transform = start.translated_local(Vector3(4.0 * i, 0, 0))
		parent.add_child(c)
		# A ghost: drives through everything here (its own computer moves it).
		c.collision_layer = 0
		c.collision_mask = 0
		_ghost_off.call_deferred(c)
		var tag := Label3D.new()
		tag.text = str(e.name).to_upper()
		tag.font_size = 72
		tag.pixel_size = 0.01
		tag.outline_size = 18
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.modulate = PRUI.ORANGE.lightened(0.2)
		tag.position = Vector3(0, 2.4, 0)
		c.add_child(tag)
		cars[i] = c


func _ghost_off(c: RCCar) -> void:
	if not is_instance_valid(c):
		return
	c.set_physics_process(false)
	for ch in c.get_children():
		if ch is Camera3D:
			continue
		if ch.has_method("_physics_process"):
			ch.set_physics_process(false)


func car_of(id: int) -> RCCar:
	return cars.get(id) as RCCar if cars.has(id) and is_instance_valid(cars[id]) else null


# ------------------------------------------------------------ sending
func _physics_process(delta: float) -> void:
	_tick += 1
	if _tick % SEND_EVERY == 0:
		_send()
	_move_ghosts(delta)
	if _net().is_host():
		_host_start_check(delta)
	if go_time >= 0.0:
		hang.call("net_clock", float(_net().host_time()) - go_time)
	if _final_wait >= 0.0:
		_final_wait += delta
		if _final_wait > FINAL_WAIT or hang.call("all_final"):
			_final_wait = -1.0
			hang.call("show_results_now")


func _send() -> void:
	var c := car_of(my_id)
	if c == null or not c.is_inside_tree():
		return
	var m: Node = hang.call("my_manager")
	var p := c.global_position
	var q := c.global_basis.get_rotation_quaternion()
	var body := c.get_node_or_null("Body") as Node3D
	var bq := body.quaternion if body else Quaternion.IDENTITY
	var v := c.velocity
	var combo := 0.0
	if m and m.rig:
		combo = float(m.rig.combo_base) * float(m.rig.multiplier())
	var data := PackedFloat32Array([my_id, p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w,
		c.speed, c.net_steer(), c.net_flags(), v.x, v.y, v.z, float(m.score) if m else 0.0, combo])
	_net().send_snap(_net().host_time(), data)


# ------------------------------------------------------------ receiving
func on_snap(t: float, data: PackedFloat32Array) -> void:
	snaps_in += 1
	for k in range(0, data.size() - STRIDE + 1, STRIDE):
		var id := int(data[k])
		if id == my_id or not cars.has(id):
			continue
		var rec := data.slice(k, k + STRIDE)
		var b: Array = _buf.get(id, [])
		if not b.is_empty() and t <= float(b[-1][0]):
			continue
		b.append([t, rec])
		if b.size() > 40:
			b.pop_front()
		_buf[id] = b
		hang.call("net_score", id, int(rec[18]), int(rec[19]))


func _move_ghosts(delta: float) -> void:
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
		c.net_apply_flags(int(a[14]))
		c.speed = spd
		c.velocity = v
		c.net_puppet_tick(steer, delta)
		var body := c.get_node_or_null("Body") as Node3D
		if body:
			body.quaternion = bq.normalized()


# ------------------------------------------------------------ events
func on_event(kind: String, args: Array, from: int) -> void:
	events_in[kind] = int(events_in.get(kind, 0)) + 1
	match kind:
		"ready":
			if _net().is_host():
				_ready_peers[from] = true
		"countdown":
			_set_go(float(args[0]))
		"final":
			hang.call("net_final", int(args[0]), int(args[1]), int(args[2]))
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
					hang.call("net_left", i)


## Our park is loaded and our car in: tell the host.
func local_ready() -> void:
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
		var go := float(_net().host_time()) + 3.2
		_net().send_event("countdown", [go])
		_set_go(go)


func _set_go(go: float) -> void:
	go_time = go
	hang.call("net_countdown", maxf(go - float(_net().host_time()), 0.05))


## Our run's over: our final score to everyone; the results once theirs are in.
func send_final(score: int, best_combo: int) -> void:
	_net().send_event("final", [my_id, score, best_combo])
	_final_wait = 0.0
