class_name BattleRig
extends Node
## Battlesville on one car (Rauel's "Battlesville Game Design" doc, Oct 8).
## A child of the RCCar; the car's own driving (steering, grip, surfaces,
## the hop, turbo = the boost meter) is the racing car's. This adds, in
## this mode only:
##   health 100 (no healing but pickups), armor by driver
##   turbo: drains 30 a second, refills 15 a second after 2 s off it
##   the machine gun (RB, unlimited), the selected weapon (B; d-pad
##   cycles): straight missile, homing rocket, mine, rear-fired missile
##   the driver's special (Y) when its meter's full (fills 8 a second)
##   ramming damage (heavier cars take less, hit harder)
## Wrecked at 0 health (or a lethal drop).

signal damaged(amount: float, by: Node)
signal wrecked_by(by: Node, source: String)
signal special_fired(name: String)

const WEAPONS := ["missile", "homing", "mine", "rear"]
const NAMES := {"missile": "MISSILE", "homing": "HOMING ROCKET", "mine": "MINE", "rear": "REAR MISSILE"}
## Battle-only handling per driver (the doc's car descriptions): armor
## (damage taken x), speed x, mass x.
const BUILD := {
	"anthony": [0.72, 0.92, 1.35], "samantha": [1.25, 1.08, 0.8], "tyrone": [0.75, 0.97, 1.3],
	"tabitha": [1.0, 1.0, 1.0], "casandra": [0.85, 0.98, 1.15], "vincenzo": [0.95, 1.02, 1.0],
	"chase": [0.95, 1.0, 1.0], "amelia": [0.95, 1.0, 0.95], "wilson": [1.22, 1.08, 0.85],
	"noah": [0.7, 0.9, 1.4], "snakes": [0.95, 1.01, 1.0], "olivia": [1.3, 1.12, 0.8],
}

var car: RCCar
var health := 100.0
var armor := 1.0
var special := 0.0
var team := -1
## When last_hit_by last hit (the HUD shows who you are fighting).
var last_hit_time := -100.0
var wrecked := false
var ammo := {"missile": 0, "homing": 0, "mine": 0, "rear": 0}
var selected := 0
var kills := 0
var damage_dealt := 0.0
var specials_used := 0
var last_hit_by: Node = null
## Below this you're wrecked (the arena's drop; INF = the car's kill height).
var kill_height_override := INF
## The machine gun heats up as it fires (0..1). At full it overheats and
## won't fire until it's cooled right down; let go before that and it cools
## quickly.
var heat := 0.0
var overheated := false
const HEAT_PER_SHOT := 0.03
const COOL := 0.8
const COOL_OVERHEATED := 0.32
## Where the car was on solid ground lately ([time, transform]): a fall puts
## it back at one of these.
var _safe: Array = []
var _safe_t := 0.0
signal fell_off
var invulnerable := true        # (the countdown: no damage)
var special_hold: Node = null   # Amelia's bee, waiting for the second Y
var _gun_t := 0.0
var _boost_idle := 0.0
var _flash := 0.0
var _jam_until := 0
var _push_budget := 1.0
var _push_ms := 0
## Lives (Oct 8, Rauel): solo, you have 5 and the AI 1; with 2-3 players
## everyone has 5. Set by the BattleManager.
var lives := 1
var max_lives := 1
## Battlesville's own pace: a little slower and heavier than racing.
const MODE_SPEED := 0.88
const MODE_MASS := 1.2
var out := false                 # wrecked with no lives left
var guard_t := 0.0               # just back in: can't be hurt for a moment
var _layer := 1
var _mask := 1
var _smoke: Node3D


func _ready() -> void:
	car = get_parent() as RCCar
	car.battle = self
	_layer = car.collision_layer
	_mask = car.collision_mask
	car.add_to_group("battle_cars")
	var b: Array = BUILD.get(car.driver_id, [1.0, 1.0, 1.0])
	armor = float(b[0])
	# (Oct 11, Rauel: "a little slower with a bit more weight" in this mode.)
	car.max_speed *= float(b[1]) * MODE_SPEED
	car.boost_speed *= float(b[1]) * MODE_SPEED
	car.mass *= float(b[2]) * MODE_MASS
	# Battle tuning (this mode only).
	car.boost = 0.0
	car.boost_drain_rate = 30.0
	car.drift_charge_rate = 0.0
	car.pad_boost_meter = 0.0
	car.max_jumps = 1
	car.jump_velocity = 7.5
	car.wall_slam = false
	car.rammed.connect(_on_rammed)
	car.landed.connect(_on_landed)


func _physics_process(delta: float) -> void:
	if guard_t > 0.0:
		guard_t -= delta
		car.visible = guard_t <= 0.0 or fmod(guard_t, 0.24) < 0.14
	if wrecked:
		return
	_flash = maxf(_flash - delta, 0.0)
	if car.global_position.y < (kill_height_override if kill_height_override != INF else car.kill_height + 2.0):
		fell()
		return
	_safe_t -= delta
	if _safe_t <= 0.0 and car.is_on_floor() and car.controls_enabled and not _near_lethal(car.global_position, 4.0):
		_safe_t = 0.25
		_safe.append([Time.get_ticks_msec() / 1000.0, car.global_transform])
		if _safe.size() > 14:
			_safe.pop_front()
	if not car.controls_enabled:
		return
	# Turbo refills after a moment off it.
	if car.is_boosting:
		_boost_idle = 0.0
	else:
		_boost_idle += delta
		if _boost_idle > 2.0 and car.boost < 100.0:
			car._set_boost(minf(car.boost + 15.0 * delta, 100.0))
	special = minf(special + 8.0 * delta, 100.0)
	_gun_t = maxf(_gun_t - delta, 0.0)
	var jammed := Time.get_ticks_msec() < _jam_until
	var firing := car._pressed("battle_gun") and not overheated
	if not firing or _gun_t > 0.0:
		heat = maxf(heat - (COOL_OVERHEATED if overheated else (COOL if not car._pressed("battle_gun") else 0.0)) * delta, 0.0)
		if overheated and heat <= 0.0:
			overheated = false
	if firing and _gun_t <= 0.0:
		_gun_t = 0.09
		heat = minf(heat + HEAT_PER_SHOT, 1.0)
		if heat >= 1.0:
			overheated = true
			Weapons.play_at(car.get_parent(), car.global_position, "shield_pop", -8.0)
		var fwd := -car.global_basis.z
		var side := car.global_basis.x * (0.35 if randf() < 0.5 else -0.35)
		BattleShot.fire(car, "gun", car.global_position + car.global_basis.y * 0.7 + fwd * 1.4 + side, fwd + Vector3(randf_range(-0.02, 0.02), randf_range(-0.01, 0.03), 0), 140.0 + car.velocity.length())
		if Engine.get_physics_frames() % 3 == 0:
			Weapons.play_at(car.get_parent(), car.global_position, "dart_fire", -16.0)
	if car._just_pressed("battle_next"):
		_cycle(1)
	if car._just_pressed("battle_prev"):
		_cycle(-1)
	if car._just_pressed("battle_fire") and not jammed:
		fire_weapon()
	if car._just_pressed("battle_special") and not jammed:
		use_special()


func _cycle(dir: int) -> void:
	for k in WEAPONS.size():
		selected = posmod(selected + dir, WEAPONS.size())
		if int(ammo[WEAPONS[selected]]) > 0:
			return


func current_weapon() -> String:
	var w: String = WEAPONS[selected]
	if int(ammo[w]) <= 0:
		_cycle(1)
		w = WEAPONS[selected]
	return w if int(ammo[w]) > 0 else ""


func give_ammo(w: String, n: int) -> void:
	ammo[w] = int(ammo[w]) + n
	if current_weapon() == "":
		selected = WEAPONS.find(w)


func fire_weapon() -> void:
	var w := current_weapon()
	if w == "":
		return
	ammo[w] = int(ammo[w]) - 1
	var fwd := -car.global_basis.z
	var up := car.global_basis.y
	match w:
		"missile":
			BattleShot.fire(car, "missile", car.global_position + up * 0.8 + fwd * 1.8, fwd, 70.0 + car.velocity.length())
		"homing":
			var s := BattleShot.fire(car, "homing", car.global_position + up * 1.0 + fwd * 1.8, fwd + Vector3.UP * 0.15, 46.0 + car.velocity.length() * 0.5)
			s.target = BattleFX.nearest_enemy(car, 160.0, 0.2)
		"rear":
			BattleShot.fire(car, "rear", car.global_position + up * 0.8 - fwd * 2.0, -fwd, 60.0)
		"mine":
			var m := BattleMine.new()
			m.owner_car = car
			car.get_parent().add_child(m)
			m.global_position = car.global_position - fwd * 2.2
	if current_weapon() == "":
		_cycle(1)


func use_special() -> void:
	if special_hold != null and is_instance_valid(special_hold):
		special_hold.call("second_press")   # (Amelia's bee: burst into the swarm)
		special_hold = null
		return
	if special < 100.0:
		return
	special = 0.0
	specials_used += 1
	var n := BattleSpecials.fire(self)
	special_fired.emit(n)


func add_special(v: float) -> void:
	special = minf(special + v, 100.0)


func heal(v: float) -> void:
	var previous := health
	health = minf(health + v, 100.0)
	if health > previous:
		for child in car.get_children():
			if child is BattleAI:
				child.health_picked_up()


func jam(seconds: float) -> void:
	_jam_until = Time.get_ticks_msec() + int(seconds * 1000.0)


func is_jammed() -> bool:
	return Time.get_ticks_msec() < _jam_until


## Take a hit. `push` is a shove (knockback). True if it landed.
func take_damage(amount: float, by: Node, push := Vector3.ZERO, source := "") -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or amount <= 0.0:
		return false
	if by != null and by != car and team >= 0 and is_instance_valid(by):
		var obr: Node = by.get("battle")
		if obr and int(obr.get("team")) == team:
			return false   # (team battle: no friendly fire)
	var real := amount * armor
	health -= real
	_flash = 0.25
	if by != null and by != car:
		last_hit_by = by
		last_hit_time = Time.get_ticks_msec() / 1000.0
		var br: Node = by.get("battle")
		if br:
			br.set("damage_dealt", float(br.get("damage_dealt")) + real)
	if push != Vector3.ZERO:
		# Knockback, by mass, and only so much at once (a full rocket
		# spread or a blast plus a ram don't stack into a launch off the map).
		var k := 1.0 / maxf(car.mass, 0.3)
		var now := Time.get_ticks_msec()
		if now - _push_ms > 400:
			_push_budget = 1.0
		_push_ms = now
		var add := push * k * _push_budget
		var flat := Vector2(add.x, add.z)
		if flat.length() > 16.0:
			flat = flat.normalized() * 16.0
		add = Vector3(flat.x, minf(add.y, 9.0), flat.y)
		_push_budget = maxf(_push_budget - 0.45, 0.15)
		car.velocity += add
		if push.y > 2.0:
			car.floor_snap_length = 0.0
			car.set("_launch_left", 0.25)
	damaged.emit(real, by)
	if health <= 0.0:
		health = 0.0
		wreck(by, source)
	return true


func flashing() -> bool:
	return _flash > 0.0


func wreck(by: Node, source := "") -> void:
	if wrecked or invulnerable:
		return   # (the countdown, or the round's over: nobody's wrecked now)
	if guard_t > 0.0 and source != "drop" and source != "fall":
		return
	wrecked = true
	lives = maxi(lives - 1, 0)
	out = lives <= 0
	health = 0.0
	if by == null:
		by = last_hit_by
	if by != null and by != car:
		var br: Node = by.get("battle")
		if br:
			br.set("kills", int(br.get("kills")) + 1)
	car.controls_enabled = false
	car.bot_input = {}
	BattleFX.boom(car.get_parent(), car.global_position + Vector3.UP * 0.5, 6.0)
	# A smoking husk, out of everyone's way.
	car.collision_layer = 0
	car.collision_mask = 1
	car.velocity = Vector3(randf_range(-3, 3), 9.0, randf_range(-3, 3))
	var smoke := Weapons.puffs(Color(0.15, 0.15, 0.15), 30, 2.0, 0.8)
	smoke.direction = Vector3.UP
	smoke.gravity = Vector3(0, 3, 0)
	car.add_child(smoke)
	smoke.emitting = true
	_smoke = smoke
	wrecked_by.emit(by, source)


## Back in for the next life at `xf`: full health, empty meters and ammo
## (the doc's restart rule), a couple of seconds no one can hurt you
## (the car blinks).
func revive(xf: Transform3D) -> void:
	wrecked = false
	health = 100.0
	special = 0.0
	for k in ammo:
		ammo[k] = 0
	car.boost = 0.0
	last_hit_by = null
	if _smoke and is_instance_valid(_smoke):
		_smoke.queue_free()
	_smoke = null
	car.collision_layer = _layer
	car.collision_mask = _mask
	car.respawn_speed = 0.0
	car.warp_to(xf)
	car.controls_enabled = true
	guard_t = 2.5


## Fell off the roof (or into the shaft): not a lost life any more (Oct 8,
## Rauel) - back on solid ground where it was a moment ago, 10 health down
## (that can still wreck it).
func fell() -> void:
	if wrecked or invulnerable:
		return
	if health <= 10.0:
		wreck(last_hit_by, "fall")
		return
	health -= 10.0
	damaged.emit(10.0, null)
	var now := Time.get_ticks_msec() / 1000.0
	var xf := Transform3D()
	var found := false
	for i in range(_safe.size() - 1, -1, -1):
		var e: Array = _safe[i]
		if now - float(e[0]) >= 1.2:
			xf = e[1]
			found = true
			break
	if not found and not _safe.is_empty():
		xf = (_safe[0] as Array)[1]
		found = true
	if not found:
		xf = car.respawn_point()
	var fwd := -xf.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = Vector3.FORWARD
	car.respawn_speed = 0.0
	car.warp_to(Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), xf.origin + Vector3.UP * 0.6))
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	_safe.clear()
	guard_t = 1.5
	fell_off.emit()


func _near_lethal(p: Vector3, margin: float) -> bool:
	for z in get_tree().get_nodes_in_group("battle_lethal"):
		var a := z as Node3D
		var ex: Vector3 = a.get_meta("extent", Vector3.ONE)
		var l := a.global_transform.affine_inverse() * p
		if absf(l.x) < ex.x + margin and absf(l.y) < ex.y + margin and absf(l.z) < ex.z + margin:
			return true
	return false


## The reset button in this mode: no respawn, just back on its wheels
## where it is (a moment of no control).
func right_car() -> void:
	if wrecked:
		return
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = Vector3.FORWARD
	car.global_transform = Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), car.global_position + Vector3.UP * 1.2)
	car.velocity = Vector3.ZERO
	car.speed = 0.0


## High landings: a dust ring, no damage any more (Oct 11, Rauel: falling
## off a high point shouldn't cost health; falling out of the arena still
## does, see the fall check).
func _on_landed(fall: float) -> void:
	if fall > 17.0:
		VFX.ring(car.get_parent(), car.global_position, "dust", 7.0, 0.6)


static var _ram_cool := {}

func _on_rammed(other: Node, impact: float) -> void:
	if wrecked or impact < 6.0:
		return
	var orig: Node = other.get("battle")
	if orig == null:
		return
	# (Both cars may report the same bump: count it once.)
	var key := "%d:%d" % [mini(car.get_instance_id(), other.get_instance_id()), maxi(car.get_instance_id(), other.get_instance_id())]
	var now := Time.get_ticks_msec()
	if now < int(_ram_cool.get(key, 0)):
		return
	_ram_cool[key] = now + 400
	if team >= 0 and int(orig.get("team")) == team:
		return   # (no friendly fire)
	# Both take damage; the heavier car takes less, the lighter more.
	var m1 := car.mass
	var m2 := float(other.get("mass"))
	var base := (impact - 5.0) * 0.55
	take_damage(base * (m2 / (m1 + m2)) * 1.4, other, Vector3.ZERO, "ram")
	orig.call("take_damage", base * (m1 / (m1 + m2)) * 1.4, car, Vector3.ZERO, "ram")
