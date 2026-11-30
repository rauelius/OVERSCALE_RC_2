class_name NetRace
extends Node
## One online race on this computer (the RaceManager adds it; Net passes the
## messages in). See scripts/net/net.gd for how online play works.
##
## Cars: every car in the race has an id (its grid slot in Net.roster).
## This computer drives its player's car (and, on the host, the AI racers):
## those are "ours", and ~30 times a second we send where they are. The rest
## are puppets (RCCar.net_puppet): we show them where their computer says
## they were DELAY seconds ago, sliding between the messages, so they move
## smoothly even when a message is late.

## Floats per car in a message. (Nov 19: +2, the items held: see _item_code.)
const STRIDE := 25
## (Nov 19) Items by number in the race messages (0 = none).
const ITEMS := ["", "dart", "balloon", "shield", "gum", "top", "surge", "drone", "sus", "slam", "tornado", "combs",
	"dart3", "top3", "espresso", "espresso3", "cold", "coffee", "bomb", "wrench", "hammer", "bee", "robe", "spot",
	"spring", "gum1", "gold"]
## Physics ticks between messages (60 Hz physics: 30 messages a second).
const SEND_EVERY := 2
## Other cars are shown this far behind (two messages' worth and a bit).
const DELAY := 0.085
## No new message: keep a car going in a straight line at most this long.
const MAX_AHEAD := 0.25
## A jump this big between two messages is a reset/teleport: jump, don't slide.
const SNAP_DIST := 25.0
## The host waits this long for everyone to be ready, then starts anyway.
const READY_WAIT := 30.0

var rm: RaceManager
## By id: the car, its racer entry (RaceManager.racers), who drives it.
var cars: Array = []
var racers: Array = []
var owner_peer: Array = []
var _buf := {}            # id -> [[t, PackedFloat32Array], ...]
var _tick := 0
var _ready_peers := {}    # peer -> true (host: everyone whose intro is done)
var _go_sent := false
var _wait_t := -1.0
var _wait_msg := 0.0
var _gone := {}           # peers that left
## (Tests) how many messages came in, item events seen.
var snaps_in := 0
var events_in := {}


static func _net() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Net") if tree else null


## Online and racing (the car/weapon hooks check this before anything else).
static func racing() -> bool:
	var n := _net()
	return n != null and n.racing() and n.race != null


func setup(manager: RaceManager, by_id: Array, racer_by_id: Array) -> void:
	rm = manager
	cars = by_id
	racers = racer_by_id
	owner_peer.clear()
	var me := int(_net().my_id())
	for i in cars.size():
		var e: Dictionary = _net().roster[i]
		owner_peer.append(int(e.peer) if int(e.peer) != 0 else 1)
		var c := cars[i] as RCCar
		c.set_meta("net_id", i)
		if owner_peer[i] != me:
			c.net_puppet = true
			c.controls_enabled = false
			_puppet_physics_off.call_deferred(c)
			if int(e.peer) != 0:
				_name_tag(c, str(e.name))
		else:
			# (Nov 19) Our cars' air tricks: the others flash them too.
			var id := i
			c.air_trick_done.connect(func(_n: String, chain: int, _g: float): _net().send_event("trick", [id, chain]))
			c.air_trick_landed.connect(func(n: int): _net().send_event("trick_land", [id, n]))
			# (Nov 29) Our mega-boosts: the others see the cone and ring.
			c.mega_changed.connect(func(on: bool): _net().send_event("mega", [id, on]))
			# (Nov 19) Our cars' launches: the others play them (the charge
			# itself comes in the race messages' flags).
			c.launched.connect(func(kind: String): _net().send_event("launch", [id, kind]))
	_net().race = self


func _puppet_physics_off(c: RCCar) -> void:
	if not is_instance_valid(c):
		return
	c.set_physics_process(false)
	for ch in c.get_children():
		if ch.has_method("_physics_process") and not (ch is Camera3D):
			ch.set_physics_process(false)


func mine(id: int) -> bool:
	return id >= 0 and id < owner_peer.size() and int(owner_peer[id]) == int(_net().my_id())


## Host: every car in `data` really is `peer`'s (no one moves someone else's car).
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


# ------------------------------------------------------------ sending

func _physics_process(delta: float) -> void:
	_tick += 1
	if _tick % SEND_EVERY == 0:
		_send()
	_move_puppets(delta)
	if _net().is_host():
		_host_start_check(delta)
		if rm.state == RaceManager.State.FINISHED and _tick % 30 == 0:
			_send_final_times()
	elif _wait_t >= 0.0 and rm.state == RaceManager.State.COUNTDOWN and rm._countdown > 900.0:
		_wait_t += delta
		_waiting_text(delta)


func _send() -> void:
	var data := PackedFloat32Array()
	for i in cars.size():
		if not mine(i) or not is_instance_valid(cars[i]):
			continue
		var c := cars[i] as RCCar
		if not c.is_inside_tree():
			continue
		var r: Dictionary = racers[i]
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var v := c.velocity
		if c.bee != null and is_instance_valid(c.bee):
			v = (c.bee as BeeRide).velocity_now()   # (the car waits; the bee flies it)
		var f := c.net_flags()
		if bool(r.get("crossed", false)):
			f |= 256
		data.append_array([i, p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w,
			c.speed, c.net_steer(), f, v.x, v.y, v.z,
			float(r.get("next", 0)), float(r.get("laps_done", 0)), float(r.get("progress", 0.0)),
			float(r.get("finish_time", -1.0)), float(r.get("rel", 0.0)),
			_item_code(c.item, c.orbit._models.size() if c.orbit and is_instance_valid(c.orbit) else 0),
			_sides_code(c)])
	if not data.is_empty():
		_net().send_snap(_net().host_time(), data)


## Host: every car's finish time, sent with "race over" (Oct 17: a car's
## last snapshot, the one with its finish, can arrive after that message or
## not at all, and that car showed no time on the others' results).
func final_times() -> Array:
	var out := []
	for r in racers:
		out.append(float((r as Dictionary).get("finish_time", -1.0)) if r is Dictionary else -1.0)
	return out


## Host, after the race is called: the AI racers still crossing the line
## (their times reach the others reliably, not only in a snapshot).
var _final_sent: Array = []

func _send_final_times() -> void:
	var t := final_times()
	if t != _final_sent:
		_final_sent = t
		_net().send_event("final_times", [t])


func _apply_final(times: Array) -> void:
	for id in mini(times.size(), racers.size()):
		if mine(id) or not (racers[id] is Dictionary):
			continue
		var r: Dictionary = racers[id]
		if float(times[id]) >= 0.0 and float(r.get("finish_time", -1.0)) < 0.0:
			r.finish_time = float(times[id])
			rm.net_racer_finished(r)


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
			continue   # (old news)
		b.append([t, rec])
		if b.size() > 40:
			b.pop_front()
		_buf[id] = b
		# Where they are in the race: their computer's count.
		var r: Dictionary = racers[id]
		var was_done := float(r.finish_time) >= 0.0
		r.next = int(rec[18])
		r.laps_done = int(rec[19])
		r.progress = float(rec[20])
		r.finish_time = float(rec[21])
		r.rel = float(rec[22])
		r.crossed = int(rec[14]) & 256 != 0
		if not was_done and float(r.finish_time) >= 0.0:
			rm.net_racer_finished(r)


func _move_puppets(delta: float) -> void:
	var rt := float(_net().host_time()) - DELAY
	for id in _buf:
		var c := cars[id] as RCCar
		if not is_instance_valid(c) or not c.is_inside_tree() or not c.net_puppet:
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
			# Nothing newer yet: keep it going the way it was, for a moment.
			p += v * minf(rt - ta, MAX_AHEAD)
		var jump := c.global_position.distance_to(p) > SNAP_DIST
		c.global_transform = Transform3D(Basis(q.normalized()), p)
		if jump or snapped:
			c.reset_physics_interpolation()
		var body := c.get_node_or_null("Body") as Node3D
		c.net_apply_flags(int(a[14]))
		_apply_items(c, a)
		c.speed = spd
		c.velocity = v
		c.net_puppet_tick(steer, delta)
		if body:
			body.quaternion = bq.normalized()


## (Nov 19) An item as a number: its place in ITEMS, plus 100 x how many of
## a circling three are left.
static func _item_code(it: String, left: int) -> float:
	return float(maxi(ITEMS.find(it), 0) + 100 * left)


## (Nov 28) The two slots beside the selected one, in one number.
func _sides_code(c: RCCar) -> float:
	var out := 0
	var k := 1
	for i in 3:
		if i != c.sel:
			out += maxi(ITEMS.find(c.slots[i]), 0) * k
			k *= 100
	return float(out)


## (Nov 19) Another computer's car: the items it holds (for Oh Rob-E and
## the odds), and its circling three (so they can bump into this
## computer's car). No HUD and no signals: just the values.
func _apply_items(c: RCCar, a: PackedFloat32Array) -> void:
	if a.size() < STRIDE:
		return
	var code := int(a[23])
	var it: String = ITEMS[clampi(code % 100, 0, ITEMS.size() - 1)]
	var left := code / 100
	# (Nov 28: three slots) The selected item in the middle, the other two
	# beside it (which side doesn't matter for another computer's car).
	c.sel = 1
	c.item = it
	var sides := int(a[24])
	c.slots[0] = ITEMS[clampi(sides % 100, 0, ITEMS.size() - 1)]
	c.slots[2] = ITEMS[clampi((sides / 100) % 100, 0, ITEMS.size() - 1)]
	var has_orbit := c.orbit != null and is_instance_valid(c.orbit)
	if OrbitItems.KINDS.has(it) and left > 0:
		if not has_orbit or c.orbit.kind != it:
			if has_orbit:
				c.orbit.clear()
			OrbitItems.deploy(c, it)
		while c.orbit and c.orbit._models.size() > left:
			var m: Node3D = c.orbit._models.pop_back()
			m.queue_free()
	elif has_orbit:
		c.orbit.clear()


# ------------------------------------------------------------ events

## A car of ours used an item: the others launch the same thing from the
## same spot (each computer then decides what it hits on its own car).
static func item_used(car: RCCar, item: String, back: bool) -> void:
	if not racing() or not car.has_meta("net_id"):
		return
	var target := -1
	var t: RCCar = null
	# (Nov 19) One of a circling three goes as the single item (the others
	# see that car's three circle from the race messages).
	if item == "dart3":
		item = "dart"
	elif item == "top3":
		item = "top"
	elif item == "espresso3":
		item = "espresso"
	if item == "drone":
		t = DroneAttack.pick_target(car)
	elif item == "top":
		t = TopOfDoom.pick_target(car, back)
	elif item == "robe":
		# Oh Rob-E: the same racer everywhere, and whether it's the item or
		# the combs he's after (sent as `back`).
		t = RobE.pick_target(car, true)
		back = t == null
		if t == null:
			t = RobE.pick_target(car, false)
	if t and t.has_meta("net_id"):
		target = int(t.get_meta("net_id"))
	_net().send_event("item", [int(car.get_meta("net_id")), item, 1 if back else 0,
		car.global_transform, car.speed, target])


## (Nov 19) Our car took a honeycomb (a track comb by number, a dropped one
## by key): gone for everyone.
static func send_comb(index: int, key: String) -> void:
	if racing():
		_net().send_event("comb", [index, key])


## (Nov 19) Combs knocked out of our car: they land on the others' roads
## where they landed here.
static func send_drop(car: RCCar, spots: Array, keys: Array) -> void:
	if racing() and car.has_meta("net_id"):
		_net().send_event("drop", [int(car.get_meta("net_id")), spots, keys])


## (Nov 19) Oh Rob-E took `it` (or `n` combs) from our car for a car another
## computer drives: that computer gives it to its car.
static func send_robbed(owner_car: RCCar, it: String, count: int, n: int) -> void:
	if not racing() or not owner_car.has_meta("net_id"):
		return
	_net().send_event("robbed", [int(owner_car.get_meta("net_id")), it, count, n])


## Our car ran into a car another computer drives: that computer gets the
## shove (we already took ours).
static func send_bump(from: RCCar, other: RCCar, push: Vector3, closing: float) -> void:
	if not racing() or not other.has_meta("net_id") or not from.has_meta("net_id"):
		return
	_net().send_event("bump", [int(other.get_meta("net_id")), push, int(from.get_meta("net_id")), closing])


func on_event(kind: String, args: Array, from: int) -> void:
	events_in[kind] = int(events_in.get(kind, 0)) + 1
	match kind:
		"item":
			_remote_item(int(args[0]), str(args[1]), int(args[2]), args[3], float(args[4]), int(args[5]))
		"bump":
			var id := int(args[0])
			if mine(id) and is_instance_valid(cars[id]):
				var c := cars[id] as RCCar
				var src := int(args[2])
				if src >= 0 and src < cars.size() and is_instance_valid(cars[src]):
					c._shove_cool[cars[src]] = Time.get_ticks_msec() + 250   # (don't shove twice)
				c.velocity += args[1] as Vector3
				c.car_bumped.emit(float(args[3]))
		"comb":
			Honeycomb.take_remote(rm.get_tree(), int(args[0]), str(args[1]))
		"drop":
			var did := int(args[0])
			if did >= 0 and did < cars.size() and not mine(did) and is_instance_valid(cars[did]):
				var spots: Array = args[1]
				Honeycomb.drop_from(cars[did] as RCCar, spots.size(), spots, args[2])
		"launch":
			var lid := int(args[0])
			if lid >= 0 and lid < cars.size() and not mine(lid) and is_instance_valid(cars[lid]):
				var lc := cars[lid] as RCCar
				if lc.launch_fx and is_instance_valid(lc.launch_fx):
					lc.launch_fx.launch(str(args[1]))
				if str(args[1]) == "charged" and lc._fx:
					lc._fx.launch_flames(1.6)
		"trick", "trick_land":
			var tid := int(args[0])
			if tid >= 0 and tid < cars.size() and not mine(tid) and is_instance_valid(cars[tid]):
				var fx: CarEffects = (cars[tid] as RCCar)._fx
				if fx:
					if kind == "trick":
						fx.trick_flash(int(args[1]))
					else:
						fx.trick_landing_flash(int(args[1]))
		"mega":
			var mid := int(args[0])
			if mid >= 0 and mid < cars.size() and not mine(mid) and is_instance_valid(cars[mid]):
				var mc := cars[mid] as RCCar
				if bool(args[1]):
					mc._mega_fx().start(false)
				elif mc.mega_fx:
					mc.mega_fx.stop()
		"robbed":
			var oid := int(args[0])
			if mine(oid) and is_instance_valid(cars[oid]):
				RobE.give(cars[oid] as RCCar, str(args[1]), int(args[2]), int(args[3]))
		"ready":
			if _net().is_host():
				_ready_peers[from] = true
		"countdown":
			_wait_t = -1.0
			rm.net_countdown(float(args[0]))
		"race_over":
			if not args.is_empty() and args[0] is Array:
				_apply_final(args[0])
			rm.net_race_over()
		"final_times":
			if not args.is_empty() and args[0] is Array:
				_apply_final(args[0])
		"stragglers":
			rm.net_stragglers()
		"left":
			_player_left(int(args[0]))


func _remote_item(id: int, item: String, back: int, xf: Transform3D, spd: float, target: int) -> void:
	if id < 0 or id >= cars.size() or mine(id) or not is_instance_valid(cars[id]):
		return
	var c := cars[id] as RCCar
	# Launch it from where that car really is (it's a moment ahead of what we show).
	var keep := c.global_transform
	var keep_speed := c.speed
	var keep_item := c.item
	c.global_transform = xf
	c.speed = spd
	c.item = item
	Weapons.forced_target = cars[target] if target >= 0 and target < cars.size() and is_instance_valid(cars[target]) else null
	Weapons.forced_combs = item == "robe" and back == 1
	Weapons.use(c, back)
	Weapons.forced_target = null
	Weapons.forced_combs = false
	c.global_transform = keep
	c.speed = keep_speed
	# (Nov 19) What it holds comes from the race messages; a Gumdrop or
	# Gum Drops keep going (one per use).
	if c.item == item or c.item == "":
		c.item = keep_item if keep_item != "" or (item != "gum" and item != "gum1") else item


## A player left: their car goes (out of the race, out of sight).
func _player_left(peer: int) -> void:
	_gone[peer] = true
	_ready_peers.erase(peer)
	for i in cars.size():
		if int(owner_peer[i]) != peer or not is_instance_valid(cars[i]):
			continue
		var c := cars[i] as RCCar
		c.visible = false
		c.collision_layer = 0
		c.collision_mask = 0
		c.remove_from_group("cars")
		c.global_position = Vector3(0, -5000, 0)
		_buf.erase(i)
		if rm.state != RaceManager.State.FINISHED:
			rm.net_racer_left(racers[i])   # (after the finish they stay in the results)
	if _net().is_host():
		rm.net_check_over()


# ------------------------------------------------------------ the start

## Our intro is done: tell the host (the host counts itself).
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
		print("NetRace: countdown (ready %s of %s, waited %.1f s)" % [_ready_peers.keys(), _net().players.keys(), _wait_t])
		# GO in 3.2 s on the host's clock (the countdown is 3 s; a little
		# extra so the message reaches everyone first).
		var go := float(_net().host_time()) + 3.2
		_net().send_event("countdown", [go])
		rm.net_countdown(go)
	else:
		_waiting_text(delta)


func _waiting_text(delta: float) -> void:
	_wait_msg -= delta
	if _wait_msg <= 0.0:
		_wait_msg = 2.0
		rm.hud.show_countdown_text("WAITING FOR PLAYERS...")


func _name_tag(c: RCCar, text: String) -> void:
	var l := Label3D.new()
	l.name = "NameTag"
	l.text = text.to_upper()
	l.font = PRUI.font("heavy")
	l.font_size = 64
	l.pixel_size = 0.012
	l.outline_size = 14
	l.modulate = PRUI.AMBER
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.position = Vector3(0, 1.9, 0)
	c.add_child(l)
