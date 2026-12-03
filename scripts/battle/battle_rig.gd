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
##   the driver's special (Y) when its meter's full (in 20 to 42 s by
##   driver: BattleSpecials.CHARGE_TIME)
##   ramming damage (heavier cars take less, hit harder)
## Wrecked at 0 health (or a lethal drop).
## What the specials can do to a car (specials v2, Oct 13):
##   stun(): "emp" crawl with no shooting, boost or special; "freeze" no
##     driving, shooting or special; "pin" no driving (the gun still works).
##     When one ends the car can't be stunned again for 3 s.
##   make_invincible(): no damage, knockback or stuns for a while.
##   instant_wreck(): loses a life now, invincible or giant or not.
##   start_homing(): every shot it fires homes in (and hits harder).
##   set_size(): a bigger (or smaller) car, body and collision both.

signal damaged(amount: float, by: Node)
signal wrecked_by(by: Node, source: String)
signal special_fired(name: String)
## A pickup was collected (BattlePickup): "health", "turbo", "weapon" or "special".
signal picked_up(kind: String)

const WEAPONS := ["missile", "homing", "mine", "rear", "ricochet"]
const NAMES := {"missile": "MISSILE", "homing": "HOMING ROCKET", "mine": "MINE", "rear": "REAR MISSILE", "ricochet": "RICOCHET MISSILE"}
## Battle-only handling per driver (the doc's car descriptions): armor
## (damage taken x), speed x, mass x.
const BUILD := {
	"anthony": [0.72, 0.92, 1.35], "samantha": [1.25, 1.08, 0.8], "tyrone": [0.75, 0.97, 1.3],
	"tabitha": [1.0, 1.0, 1.0], "casandra": [0.85, 0.98, 1.15], "vincenzo": [0.95, 1.02, 1.0],
	"chase": [0.95, 1.0, 1.0], "amelia": [0.95, 1.0, 0.95], "wilson": [1.22, 1.08, 0.85],
	"noah": [0.7, 0.9, 1.4], "snakes": [0.95, 1.01, 1.0], "olivia": [1.3, 1.12, 0.8],
	# (Oct 29) Rauel's new drivers, from their cars' classes (suggestions).
	"thenny": [0.8, 0.96, 1.3], "eliza": [0.6, 0.88, 1.6], "shen": [1.05, 1.04, 0.9],
	"lucius_jozi": [0.85, 0.99, 1.15], "saint_germain": [0.75, 1.08, 1.2], "vice_dean": [0.95, 1.0, 1.0],
	"winona": [0.95, 1.0, 1.0],   # (Nov 3: medium, like her car)
	"mr_e": [0.8, 0.96, 1.3], "grey": [1.2, 1.06, 0.85],   # (Nov 5: heavy and light, like their cars)
}

var car: RCCar
var health := 100.0
var armor := 1.0
var special := 0.0
var team := -1
## When last_hit_by last hit (the HUD shows who you are fighting).
var last_hit_time := -100.0
var wrecked := false
## (The ricochet missile, Oct 14: the Connecticut Tour's; weapon crates
## never hold it, so elsewhere it's never in the list.)
var ammo := {"missile": 0, "homing": 0, "mine": 0, "rear": 0, "ricochet": 0}
var selected := 0
var kills := 0
var damage_dealt := 0.0
## damage_dealt split by what did it ("gun", "hammer", "bee"...), for
## balance runs (tools/tests/battle_balance.gd).
var damage_by_source := {}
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
## (Nov 21, Rauel: "I've landed outside the play area with no way of getting
## back in") The arena is where its nav points, spawns and pickups are: a
## spot on the ground within AREA_NEAR of one is surely in it (only those
## are kept as safe spots). (Dec 2: leaving the arena is now its outer line,
## below; the reset button held RESET_HOLD seconds puts the car in at the
## furthest spawn; a tap still just rights it where it is.)
## (AI matches, Nov 21: the cars got at most 14-36 m from one; Powder Ridge 36.)
const AREA_NEAR := 12.0
const RESET_HOLD := 1.0
var _reset_held := 0.0
## (Dec 2, Rauel's 40 answers: "WAY too easy to go out of bounds ... and
## never be able to get back in") The arena's outer line: the rectangle each
## level is built in (its fences and walls are on its edges; the Tour
## versions share them), moved out LINE_GROW past any of the level's spawns,
## pickups or route points that sit beyond it. From GO on, a car past the
## line for OUT_TIME seconds (in the air too, except where the outside is a
## drop: there the fall comes first) is put back at the spawn furthest from
## its enemies: no penalty, BACK IN!, 1.5 s of protection. A stunned car
## waits for the stun to end. (It replaces the Nov 21 check, 48 m from every
## route point, spawn and pickup.)
const ARENA_RECTS := {
	"daffodil": Rect2(-150, -90, 300, 180), "hartford": Rect2(-136, -92, 260, 184),
	"heitmann": Rect2(-86, -72, 172, 144), "missile_site": Rect2(-100, -76, 200, 156),
	"powder_ridge": Rect2(-190, -92, 340, 184), "rooftop": Rect2(-120, -96, 240, 192),   # (the roof, built at 150 x 120 and scaled 1.6x)
	"trailer_park": Rect2(-82, -82, 164, 150), "washington_park": Rect2(-86, -72, 172, 144),
}
const DROP_EDGES := ["rooftop"]
const OUT_TIME := 1.0
const LINE_GROW := 10.0
var _line_out := 0.0
static var _line := Rect2()
static var _line_drop := false
static var _area_pts: PackedVector3Array = PackedVector3Array()
static var _area_at := -100.0
static var _area_of := 0   # (the BattleManager they're from: a new arena reads afresh)
signal fell_off
var invulnerable := true        # (the countdown: no damage)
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

## The special meter fills in the driver's own charge time
## (BattleSpecials.CHARGE_TIME: longer the bigger the special's reach).
func special_rate() -> float:
	return 100.0 / BattleSpecials.charge_time(car.driver_id)

## Stuns (Olivia's EMP, Casandra's freeze, Anthony's spikes).
const STUN_IMMUNITY := 3.0
const EMP_CRAWL := 7.0           # top speed while EMP'd (m/s)
const STUN_BLOCKS := {
	"emp": ["boost", "battle_gun", "battle_fire", "battle_special"],
	"freeze": ["accelerate", "brake", "pitch_up", "pitch_down", "steer_left", "steer_right", "jump", "boost", "drift", "battle_drift", "reset", "battle_gun", "battle_fire", "battle_special"],
	"pin": ["accelerate", "brake", "pitch_up", "pitch_down", "steer_left", "steer_right", "jump", "boost", "drift", "battle_drift", "reset"],
}
var stun_kind := ""              # "", "emp", "freeze" or "pin"
var stun_left := 0.0
var stun_immune_left := 0.0
var invincible_left := 0.0
## (Nov 5) Slowed (the Vice Dean's JAM SESSION, Winona's DON'T BE LATTE):
## top speed `slow_by` lower (0.7 = 70%) for `slow_left` more seconds.
var slow_left := 0.0
var slow_by := 0.0
## (Nov 5) Steering reversed (T-Henny's RIZZ-QUIZ) for this many more seconds.
var confused_left := 0.0
## Shots this car fires home in while this runs, and hit this much harder.
var homing_left := 0.0
var shot_damage_mul := 1.0
## Bigger car (Noah's NOT TODAY): its scale and how long it has left.
var size_scale := 1.0
## The car's own size (1; a Connecticut Tour boss 2, Oct 29): the Giant
## pickup grows from it, and the car settles back to it.
var base_size := 1.0
var giant_left := 0.0
var _base_jump := 0.0
var _base_mass := 1.0
var _col: CollisionShape3D
var _col_radius := 0.4
var _col_height := 2.0
var _col_y := 0.4
var _status_fx: Node3D
var _status_fx_kind := ""
var _land_wave_cool := 0.0
signal stunned(kind: String, seconds: float)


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
	# (Nov 20, Rauel) Racing's air tricks on Y in the air (Y on the ground
	# is still the special). Each finished trick: TRICK_REWARD.
	car.air_tricks = true
	car.trick_by_rig = true
	car.trick_hit_cancels = true
	car.air_trick_boost = TRICK_BOOST
	car.air_trick_chain_bonus = 0.0
	car.air_trick_done.connect(_on_air_trick)
	car.air_trick_cut.connect(func(): _trick_chain = 0)
	_base_jump = car.jump_velocity
	_base_mass = car.mass
	_col = car.get_node_or_null("Collision") as CollisionShape3D
	if _col and _col.shape is CapsuleShape3D:
		# (Its own copy: the scene's capsule is shared by every car.)
		_col.shape = _col.shape.duplicate()
		_col_radius = (_col.shape as CapsuleShape3D).radius
		_col_height = (_col.shape as CapsuleShape3D).height
		_col_y = _col.position.y


func _physics_process(delta: float) -> void:
	if guard_t > 0.0:
		guard_t -= delta
		car.visible = guard_t <= 0.0 or fmod(guard_t, 0.24) < 0.14
	if wrecked:
		return
	_flash = maxf(_flash - delta, 0.0)
	if car.net_puppet:
		_puppet_status(delta)
		return   # (online: another computer drives it and decides its wrecks)
	_update_status(delta)
	_tick_tricks(delta)
	if car.global_position.y < (kill_height_override if kill_height_override != INF else car.kill_height + 2.0):
		fell()
		return
	_safe_t -= delta
	if _safe_t <= 0.0 and car.is_on_floor() and car.controls_enabled and not _near_lethal(car.global_position, 4.0):
		_safe_t = 0.25
		# (Dec 2) Safe: near the arena's points AND inside its outer line.
		if area_distance(car.global_position) <= AREA_NEAR and not past_line(car.global_position):
			_safe.append([Time.get_ticks_msec() / 1000.0, car.global_transform])
			if _safe.size() > 14:
				_safe.pop_front()
	# (Dec 2) Past the arena's outer line: back in at the furthest spawn.
	if not invulnerable and past_line(car.global_position):
		if stun_kind == "" and (car.is_on_floor() or not _line_drop):
			_line_out += delta
			if _line_out >= OUT_TIME:
				put_back_far()
				return
	else:
		_line_out = 0.0
	if not car.bot and car.controls_enabled:
		if Input.is_action_pressed(car.input_prefix + "reset"):
			_reset_held += delta
			if _reset_held >= RESET_HOLD:
				_reset_held = 0.0
				put_back_far()   # (Dec 2: the furthest spawn, not the last safe spot)
				return
		else:
			_reset_held = 0.0
	if not car.controls_enabled:
		return
	# Turbo refills after a moment off it.
	if car.is_boosting:
		_boost_idle = 0.0
	else:
		_boost_idle += delta
		if _boost_idle > 2.0 and car.boost < 100.0:
			car._set_boost(minf(car.boost + 15.0 * delta, 100.0))
	special = minf(special + special_rate() * delta, 100.0)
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
			Weapons.play_at(car.get_parent(), car.global_position, "bv_overheat", -9.0)
		var fwd := -car.global_basis.z
		var side := car.global_basis.x * (0.35 if randf() < 0.5 else -0.35)
		# (Each round plays its own shot sound: BattleShot.)
		BattleShot.fire(car, "gun", car.global_position + car.global_basis.y * 0.7 + fwd * 1.4 + side, fwd + Vector3(randf_range(-0.02, 0.02), randf_range(-0.01, 0.03), 0), 140.0 + car.velocity.length())
	if car._just_pressed("battle_next"):
		_cycle(1)
	if car._just_pressed("battle_prev"):
		_cycle(-1)
	if car._just_pressed("battle_fire") and not jammed:
		fire_weapon()
	# (Nov 20, Rauel) Y in the air is the tricks (the car does them).
	if car._just_pressed("battle_special") and not jammed and not _in_air():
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


## (Nov 20, Rauel) A finished air trick: +1 missile, +1 homing rocket,
## +12.5% boost (the car adds it: air_trick_boost) and +10% special.
const TRICK_BOOST := 12.5
const TRICK_SPECIAL := 10.0
var tricks_done := 0          ## (for the tests)
var _trick_chain := 0


func _on_air_trick(_trick_name: String, chain: int, _boost: float) -> void:
	tricks_done += 1
	_trick_chain = chain
	give_ammo("missile", 1)
	give_ammo("homing", 1)
	add_special(TRICK_SPECIAL)


func _in_air() -> bool:
	return not car.is_on_floor() and not car.on_magnetic and not car.is_grinding


## Racing's trick glow (the car leaves it to us), and its landing flash.
func _tick_tricks(delta: float) -> void:
	car.air_trick_blocked = is_jammed() or stun_kind != "" or not car.controls_enabled
	if car.air_trick != "" and car.air_trick_blocked:
		car.cancel_air_trick()
	var flying := _in_air()
	var want := 1.0 if car.air_trick != "" or (flying and car.air_trick_chain > 0) else 0.0
	car.air_trick_glow = move_toward(car.air_trick_glow, want, delta * (8.0 if want > 0.0 else 2.0))
	if not flying and _trick_chain > 0:
		if car._fx:
			car._fx.trick_landing_flash(_trick_chain)
		_trick_chain = 0


func give_ammo(w: String, n: int) -> void:
	ammo[w] = int(ammo[w]) + n
	if current_weapon() == "":
		selected = WEAPONS.find(w)


func fire_weapon() -> void:
	if not can_shoot():
		return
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
		"ricochet":
			BattleShot.fire(car, "ricochet", car.global_position + up * 0.8 + fwd * 1.8, fwd, 64.0 + car.velocity.length())
		"mine":
			var m := BattleMine.new()
			m.owner_car = car
			car.get_parent().add_child(m)
			m.global_position = car.global_position - fwd * 2.2
			if NetBattle.me and NetBattle.me.is_mine(car):
				NetBattle.me.send_mine(m)   # (online: on every computer)
	if current_weapon() == "":
		_cycle(1)


func use_special() -> void:
	if not can_shoot():
		return   # (EMP'd or frozen: no specials)
	if special < 100.0:
		return
	special = 0.0
	specials_used += 1
	var which := forced_special
	var n := BattleSpecials.fire(self, which)
	special_fired.emit(n)
	if NetBattle.me and NetBattle.me.is_mine(car):
		NetBattle.me.send_special(car, which if which != "" else BattleSpecials.special_id(car.driver_id))   # (online: it goes off on every computer)


## Online (Nov 8, part 3a): another computer's car fired its special; it
## goes off here too, from this puppet. Every computer runs it, and each
## lets it hurt only its own cars (a puppet takes nothing here), so the
## car's own computer decides what it did to that car.
func net_special(which: String) -> void:
	special = 0.0
	specials_used += 1
	var n := BattleSpecials.fire(self, which)
	special_fired.emit(n)


## (Tests) fire this special instead of the driver's own.
var forced_special := ""


## Online: a puppet's status (stunned, slowed, giant...) as its own computer
## last said (NetBattle sets the timers and net_size); shown, never run.
var net_size := 1.0

func _puppet_status(delta: float) -> void:
	if size_scale != net_size:
		set_size(move_toward(size_scale, net_size, GROW_RATE * delta))
	_refresh_fx()


func add_special(v: float) -> void:
	special = minf(special + v, 100.0)


func heal(v: float) -> void:
	if car.has_meta("boss"):
		v *= armor   # (a Connecticut Tour boss: its health is in bigger points)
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
## (Nov 20) The least damage one hit does for the attacker's "attack" line.
const ATTACK_LINE_HIT := 6.0

func take_damage(amount: float, by: Node, push := Vector3.ZERO, source := "") -> bool:
	if car.net_puppet:
		return false   # (online, part 1: its own computer decides what hurts it)
	if wrecked or invulnerable or guard_t > 0.0 or invincible_left > 0.0 or amount <= 0.0:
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
			if NetBattle.me:
				NetBattle.me.note_dealt(by, real)   # (online: the others add it too)
			var dbs: Dictionary = br.get("damage_by_source")
			dbs[source] = float(dbs.get(source, 0.0)) + real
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
	if by != car and not car.bot and not car.net_puppet:
		DriverVoice.say(car.driver_id, "hit", -1, by)   # (Nov 25: about who hit you)
	# (Nov 20, Rauel) A player's attack landing (not a wreck: that's a taunt):
	# their "attack" line, once the story session's recordings are in.
	var att := by as RCCar
	if att and att != car and is_instance_valid(att) and not att.bot and not att.net_puppet and real >= ATTACK_LINE_HIT and health > 0.0:
		DriverVoice.say(att.driver_id, "attack", -1, car)   # (Nov 25: about who you hit)
	if health <= 0.0:
		health = 0.0
		wreck(by, source)
	return true


func flashing() -> bool:
	return _flash > 0.0


func wreck(by: Node, source := "") -> void:
	if car.net_puppet:
		return   # (online: its own computer says when; see net_wreck)
	if wrecked or invulnerable:
		return   # (the countdown, or the round's over: nobody's wrecked now)
	if guard_t > 0.0 and source != "drop" and source != "fall":
		return
	wrecked = true
	_clear_effects()
	lives = maxi(lives - 1, 0)
	out = lives <= 0
	health = 0.0
	if by == null:
		by = last_hit_by
	if by != null and by != car:
		var br: Node = by.get("battle")
		if br:
			br.set("kills", int(br.get("kills")) + 1)
		# (Nov 6) A player who wrecks someone gets a taunt in.
		var kc := by as RCCar
		if kc and not kc.bot and not kc.net_puppet:
			DriverVoice.say(kc.driver_id, "overtake", -1, car)   # (Nov 25: about the wreck)
	car.controls_enabled = false
	car.bot_input = {}
	BattleFX.boom(car.get_parent(), car.global_position + Vector3.UP * 0.5, 6.0)
	Weapons.play_at(car.get_parent(), car.global_position, BattleFX.take("bv_wreck", 2), -3.0)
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


## Online (Nov 7): another computer's car was wrecked there; the same here,
## with that computer's count of lives.
func net_wreck(by: Node, source: String, lives_left: int, is_out: bool) -> void:
	if wrecked:
		return
	wrecked = true
	_clear_effects()
	lives = lives_left
	out = is_out
	health = 0.0
	if by != null and by != car:
		var br: Node = by.get("battle")
		if br:
			br.set("kills", int(br.get("kills")) + 1)
		var kc := by as RCCar
		if kc and not kc.bot and not kc.net_puppet:
			DriverVoice.say(kc.driver_id, "overtake", -1, car)   # (Nov 25: about the wreck)
	BattleFX.boom(car.get_parent(), car.global_position + Vector3.UP * 0.5, 6.0)
	Weapons.play_at(car.get_parent(), car.global_position, BattleFX.take("bv_wreck", 2), -3.0)
	car.collision_layer = 0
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
	_clear_effects()
	stun_immune_left = 0.0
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
	if wrecked or invulnerable or car.net_puppet:
		return
	if invincible_left <= 0.0:
		if health <= 10.0:
			wreck(last_hit_by, "fall")
			return
		health -= 10.0
		damaged.emit(10.0, null)
	put_back()
	back_in_message()


## (Nov 21) Back at the latest safe spot in the arena (a fall, thrown out of
## it, or the reset button held), no damage here.
func put_back() -> void:
	if wrecked or car.net_puppet:
		return
	if stun_kind != "":
		_end_stun()   # (back on solid ground, free)
	_line_out = 0.0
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
	put_back_to(xf)


## (Nov 22) Put down at `xf` (its position, facing level along it), no
## damage: a put-back to a chosen spot (a wedged Tour boss).
func put_back_to(xf: Transform3D, a_fall := true) -> void:
	if wrecked or car.net_puppet:
		return
	if stun_kind != "":
		_end_stun()
	_line_out = 0.0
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
	if a_fall:
		fell_off.emit()   # (the Tour's fall rules: not for an out-of-bounds put-back)


## (Dec 2) Out of bounds, or Back held: in at the spawn furthest from this
## car's enemies (the BattleManager picks it, as for a revive), no penalty.
func put_back_far() -> void:
	if wrecked or car.net_puppet:
		return
	var bm := get_tree().get_first_node_in_group("battle_manager")
	var xf: Transform3D = bm.call("far_spawn", car) if bm and bm.has_method("far_spawn") else car.respawn_point()
	put_back_to(xf, false)
	back_in_message()


## "BACK IN!" on this car's own screen (players only; no sound).
func back_in_message() -> void:
	var bm := get_tree().get_first_node_in_group("battle_manager")
	var h = bm.call("_hud_of", car) if bm and bm.has_method("_hud_of") else null
	if h:
		h.message("BACK IN!", "", PRUI.ORANGE, 1.0)


## (Dec 2) Past the arena's outer line (see ARENA_RECTS). The line is read
## again with the arena's points (every 2 s: a Tour level can open a way).
func past_line(p: Vector3) -> bool:
	area_distance(p)   # (refreshes the points and the line)
	if _line.size == Vector2.ZERO:
		return false
	return not _line.has_point(Vector2(p.x, p.z))


func _near_lethal(p: Vector3, margin: float) -> bool:
	for z in get_tree().get_nodes_in_group("battle_lethal"):
		var a := z as Node3D
		var ex: Vector3 = a.get_meta("extent", Vector3.ONE)
		var l := a.global_transform.affine_inverse() * p
		if absf(l.x) < ex.x + margin and absf(l.y) < ex.y + margin and absf(l.z) < ex.z + margin:
			return true
	return false


## (Nov 21) How far (across the ground) `p` is from the arena: its nearest
## nav point, spawn or pickup. The list is read again every 2 s (a
## Connecticut Tour level can open a new way through).
func area_distance(p: Vector3) -> float:
	var now := Time.get_ticks_msec() / 1000.0
	var bm := get_tree().get_first_node_in_group("battle_manager")
	var of := bm.get_instance_id() if bm else 0
	if now - _area_at > 2.0 or _area_pts.is_empty() or of != _area_of:
		_area_at = now
		_area_of = of
		_area_pts = PackedVector3Array()
		var tree := get_tree()
		for g in ["battle_nav", "battle_spawn"]:
			for n in tree.get_nodes_in_group(g):
				_area_pts.append((n as Node3D).global_position)
		for holder in tree.get_nodes_in_group("battle_pickups"):
			for n in (holder as Node).find_children("*", "Node3D", false, false):
				_area_pts.append((n as Node3D).global_position)
		# (Dec 2) The outer line, out past any point beyond the rectangle.
		var id := str(bm.get("arena_id")) if bm else ""
		_line = ARENA_RECTS.get(id, Rect2())
		_line_drop = id in DROP_EDGES
		if _line.size != Vector2.ZERO:
			for q in _area_pts:
				if not _line.has_point(Vector2(q.x, q.z)):
					_line = _line.merge(Rect2(q.x - LINE_GROW, q.z - LINE_GROW, LINE_GROW * 2.0, LINE_GROW * 2.0))
	if _area_pts.is_empty():
		return 0.0
	var best := INF
	for q in _area_pts:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length_squared())
	return sqrt(best)


## The reset button in this mode: no respawn, just back on its wheels
## where it is (a moment of no control).
func right_car() -> void:
	if wrecked or stun_kind == "freeze" or stun_kind == "pin":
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
	# Noah's NOT TODAY: every real landing as a giant is a shockwave.
	if giant_left > 0.0 and not wrecked and fall > 5.0 and _land_wave_cool <= 0.0:
		_land_wave_cool = 0.5
		BattleSpecials.landing_wave(car)
		if NetBattle.me and NetBattle.me.is_mine(car):
			NetBattle.me.send_landing(car)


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


# ------------------------------------------------------------ status effects
## Specials v2 (Rauel, Oct 13). Starting numbers, for playtests:
const GIANT_SCALE := 2.0         # Noah: "doubles in size"
const GIANT_JUMP := 1.6
const GROW_RATE := 3.0           # scale a second (about a third of a second to double)

## The gun, weapons and special work (not while EMP'd or frozen).
func can_shoot() -> bool:
	return stun_kind != "emp" and stun_kind != "freeze"


func is_stunned() -> bool:
	return stun_kind != ""


## Stun this car: "emp" (crawl, no shooting, boost or special), "freeze"
## (nothing) or "pin" (can't drive; the gun still works). Not while it's
## already stunned, in its 3 s after one, invincible, or just back in.
## True if it took.
func stun(kind: String, seconds: float, by: Node = null) -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or invincible_left > 0.0 or car.net_puppet:
		return false
	if stun_kind != "" or stun_immune_left > 0.0 or not STUN_BLOCKS.has(kind):
		return false
	if by != null and by != car and is_instance_valid(by) and not BattleFX.is_enemy(by, car):
		return false
	stun_kind = kind
	stun_left = seconds
	car.blocked_actions.clear()
	for a in STUN_BLOCKS[kind]:
		car.blocked_actions[a] = true
	car.hold(0.0)   # (off any rail, out of a hover; a "negative effect" cue)
	if by != null and by != car:
		last_hit_by = by
		last_hit_time = Time.get_ticks_msec() / 1000.0
	Weapons.play_at(car.get_parent(), car.global_position, {"emp": "zap", "freeze": "glass_crack", "pin": "wall_hit"}[kind], 0.0)
	stunned.emit(kind, seconds)
	return true


func _end_stun() -> void:
	if stun_kind == "":
		return
	stun_kind = ""
	stun_left = 0.0
	stun_immune_left = STUN_IMMUNITY
	car.blocked_actions.clear()


## (Nov 5) Slowed: top speed `by` lower (0.1 = 10%) for `seconds`. Not
## while invincible or just back in; the stronger slow wins. True if it took.
func slow(by: float, seconds: float, from: Node = null) -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or invincible_left > 0.0 or car.net_puppet:
		return false
	if from != null and from != car and is_instance_valid(from) and not BattleFX.is_enemy(from, car):
		return false
	if slow_left <= 0.0 or by >= slow_by:
		slow_by = clampf(by, 0.0, 0.95)
	slow_left = maxf(slow_left, seconds)
	return true


## (Nov 5) Steering reversed for `seconds` (T-Henny's RIZZ-QUIZ). Not while
## invincible or just back in. True if it took.
func confuse(seconds: float, from: Node = null) -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or invincible_left > 0.0 or car.net_puppet:
		return false
	if from != null and from != car and is_instance_valid(from) and not BattleFX.is_enemy(from, car):
		return false
	confused_left = maxf(confused_left, seconds)
	car.steer_reversed = true
	return true


## (Nov 5, Grey's GREY STILL PLAYS) Boost meter empty, no missiles or
## rockets left (mines kept), and the machine gun overheated. Not while
## invincible or just back in. True if it took.
func drain() -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or invincible_left > 0.0 or car.net_puppet:
		return false
	car._set_boost(0.0)
	_boost_idle = 0.0   # (and it starts refilling only after the usual pause)
	for w in ["missile", "homing", "rear", "ricochet"]:
		ammo[w] = 0
	heat = 1.0
	overheated = true
	Weapons.play_at(car.get_parent(), car.global_position, "bv_overheat", -6.0)
	return true


## No damage, knockback or stuns for `seconds` (Tyrone's HAMMER THYME).
## Shakes off a stun it's in.
func make_invincible(seconds: float) -> void:
	invincible_left = maxf(invincible_left, seconds)
	_end_stun()
	stun_immune_left = 0.0


## Wrecked now, a life gone: ignores invincibility and giant form (Tabitha's
## blast, Samantha's 1-health kill). Not during the countdown or the few
## seconds after coming back in. True if it took.
func instant_wreck(by: Node, source := "instant") -> bool:
	if wrecked or invulnerable or guard_t > 0.0 or car.net_puppet:
		return false
	if car.has_meta("boss"):
		# (A Connecticut Tour boss isn't wrecked outright: a big hit, a
		# twelfth of its health.)
		return take_damage(12.0 / maxf(armor, 0.001), by, Vector3.ZERO, source)
	if by != null and by != car and is_instance_valid(by) and not BattleFX.is_enemy(by, car):
		return false
	invincible_left = 0.0
	if by != null and by != car:
		last_hit_by = by
	var lost := health
	health = 0.0
	damaged.emit(lost, by)
	wreck(by, source)
	return true


## Every shot this car fires homes in, and does `damage_mul` x damage,
## for `seconds` (Chase's AIM-BOT).
func start_homing(seconds: float, damage_mul := 1.0) -> void:
	homing_left = seconds
	shot_damage_mul = damage_mul


## Noah's NOT TODAY: grows to GIANT_SCALE, jumps higher; the landings are
## shockwaves (_on_landed). (Oct 23, Rauel: no health any more; it was +40,
## and before Oct 13 a full heal. Tyrone's HAMMER THYME lost its +40 too.)
func start_giant(seconds: float) -> void:
	giant_left = seconds
	car.jump_velocity = _base_jump * GIANT_JUMP


## The car's size: the body (model and wheels), the collision capsule (its
## bottom stays on the ground) and the mass, all by `k`.
func set_size(k: float) -> void:
	size_scale = k
	var body := car.get_node_or_null("Body") as Node3D
	if body:
		body.scale = Vector3.ONE * k
	if _col and _col.shape is CapsuleShape3D:
		var cap := _col.shape as CapsuleShape3D
		cap.radius = _col_radius * k
		cap.height = _col_height * k
		_col.position.y = _col_y * k
	car.mass = _base_mass * k
	if _status_fx and is_instance_valid(_status_fx):
		_status_fx.scale = Vector3.ONE * k


func _update_status(delta: float) -> void:
	if stun_kind != "":
		stun_left -= delta
		if stun_left <= 0.0:
			_end_stun()
		else:
			_slow_down(delta)
	else:
		stun_immune_left = maxf(stun_immune_left - delta, 0.0)
	invincible_left = maxf(invincible_left - delta, 0.0)
	if confused_left > 0.0:
		confused_left -= delta
		if confused_left <= 0.0:
			confused_left = 0.0
			car.steer_reversed = false
	if slow_left > 0.0:
		slow_left -= delta
		if stun_kind == "":
			var top := (car.boost_speed if car.is_boosting else car.max_speed) * (1.0 - slow_by)
			_cap_speed(top, 50.0 * delta)
	if homing_left > 0.0:
		homing_left -= delta
		if homing_left <= 0.0:
			homing_left = 0.0
			shot_damage_mul = 1.0
	_land_wave_cool -= delta
	if giant_left > 0.0:
		giant_left -= delta
		if giant_left <= 0.0:
			giant_left = 0.0
			car.jump_velocity = _base_jump
	var want := (GIANT_SCALE if giant_left > 0.0 else 1.0) * base_size
	if size_scale != want:
		var nxt := move_toward(size_scale, want, GROW_RATE * delta)
		# (Only grow where there's room overhead: never into a ceiling.)
		if nxt < size_scale or _headroom(nxt):
			set_size(nxt)
	_refresh_fx()


## A stunned car slows to a crawl (EMP) or a stop (freeze, pin).
func _slow_down(delta: float) -> void:
	# (A firm brake rather than an easing: this runs after the car's own
	# tick, so an easing settles where the car's acceleration balances it,
	# well over the crawl.)
	_cap_speed(EMP_CRAWL if stun_kind == "emp" else 0.0, (60.0 if stun_kind == "emp" else 120.0) * delta)


## Brings the car's speed down to `cap` by `step` this tick.
func _cap_speed(cap: float, step: float) -> void:
	if absf(car.speed) > cap:
		car.speed = move_toward(car.speed, signf(car.speed) * cap, step)
	if car.is_on_floor():
		var h := Vector3(car.velocity.x, 0.0, car.velocity.z)
		if h.length() > cap:
			h = h.normalized() * move_toward(h.length(), cap, step)
			car.velocity.x = h.x
			car.velocity.z = h.z


func _headroom(k: float) -> bool:
	var top := car.global_position + car.global_basis.y * (1.1 * k + 0.2)
	var q := PhysicsRayQueryParameters3D.create(car.global_position + car.global_basis.y * 0.3, top)
	var ex: Array[RID] = [car.get_rid()]
	q.exclude = ex
	return car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Back to normal at once (wrecked, or back in for a new life).
func _clear_effects() -> void:
	_end_stun()
	stun_immune_left = 0.0
	invincible_left = 0.0
	slow_left = 0.0
	slow_by = 0.0
	confused_left = 0.0
	car.steer_reversed = false
	homing_left = 0.0
	shot_damage_mul = 1.0
	giant_left = 0.0
	if _base_jump > 0.0:
		car.jump_velocity = _base_jump
	if size_scale != base_size:
		set_size(base_size)
	_refresh_fx()


## What the car's under, for the look on the car and the HUD.
func status_kind() -> String:
	if stun_kind != "":
		return stun_kind
	if invincible_left > 0.0:
		return "invincible"
	if homing_left > 0.0:
		return "homing"
	return ""


func status_left() -> float:
	match status_kind():
		"emp", "freeze", "pin":
			return stun_left
		"invincible":
			return invincible_left
		"homing":
			return homing_left
	return giant_left


## The look of a status on the car: sparks and a flicker (EMP), an ice
## shell (freeze), spikes stuck in round it (pin), a gold glow
## (invincible), a red targeting ring (homing).
func _refresh_fx() -> void:
	var k := status_kind()
	if k == _status_fx_kind:
		if _status_fx and is_instance_valid(_status_fx):
			_animate_fx(k)
		return
	_status_fx_kind = k
	if _status_fx and is_instance_valid(_status_fx):
		_status_fx.queue_free()
	_status_fx = null
	if k == "":
		return
	var L := car.model_length
	var fx := Node3D.new()
	fx.name = "StatusFX"
	car.add_child(fx)
	_status_fx = fx
	fx.scale = Vector3.ONE * size_scale
	match k:
		"emp":
			var l := OmniLight3D.new()
			l.name = "Light"
			l.light_color = Color(0.45, 0.8, 1.0)
			l.omni_range = L * 3.0
			l.position.y = L * 0.4
			fx.add_child(l)
			var ring := MeshInstance3D.new()
			ring.name = "Ring"
			var tm := TorusMesh.new()
			tm.inner_radius = L * 0.62
			tm.outer_radius = L * 0.7
			ring.mesh = tm
			var m := Weapons.lit(Color(0.5, 0.85, 1.0, 0.7), 0.2, 5.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ring.material_override = m
			ring.position.y = L * 0.3
			fx.add_child(ring)
			var sp := Weapons.puffs(Color(0.55, 0.9, 1.0), 14, 0.25, 0.12)
			sp.spread = 180.0
			sp.initial_velocity_min = 2.0
			sp.initial_velocity_max = 5.0
			sp.position.y = L * 0.35
			fx.add_child(sp)
			sp.emitting = true
		"freeze":
			var ice := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(L * 0.75, L * 0.5, L * 1.12)
			ice.mesh = bm
			var m := Weapons.lit(Color(0.65, 0.9, 1.0, 0.45), 0.05, 0.6)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic_specular = 1.0
			ice.material_override = m
			ice.position.y = L * 0.25
			ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(ice)
		"pin":
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 0)]:
				fx.add_child(BattleSpecials.spike_mesh(L * 0.75, Vector3(c.x * L * 0.42, L * 0.2, c.y * L * 0.6)))
		"invincible":
			var glow := MeshInstance3D.new()
			glow.name = "Ring"
			var sm := SphereMesh.new()
			sm.radius = L * 0.62
			sm.height = L * 0.8
			glow.mesh = sm
			var m := Weapons.lit(Color(1.0, 0.8, 0.2, 0.25), 0.3, 2.5)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			glow.material_override = m
			glow.position.y = L * 0.25
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(glow)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.3)
			l.light_energy = 2.0
			l.omni_range = L * 3.0
			l.position.y = L * 0.5
			fx.add_child(l)
		"homing":
			var ring := MeshInstance3D.new()
			ring.name = "Ring"
			var tm := TorusMesh.new()
			tm.inner_radius = L * 0.28
			tm.outer_radius = L * 0.33
			ring.mesh = tm
			ring.material_override = Weapons.lit(Color(1.0, 0.15, 0.1), 0.3, 4.0)
			ring.position.y = L * 0.75
			fx.add_child(ring)
			for s in 4:
				var tick := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(L * 0.05, L * 0.03, L * 0.16)
				tick.mesh = b
				tick.material_override = ring.material_override
				var a := s * PI * 0.5
				tick.position = Vector3(sin(a), 0.0, cos(a)) * L * 0.32
				tick.rotation.y = a
				ring.add_child(tick)


func _animate_fx(k: String) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	match k:
		"emp":
			var l := _status_fx.get_node_or_null("Light") as OmniLight3D
			if l:
				l.light_energy = 0.5 + 3.5 * float(randf() < 0.45)
			var r := _status_fx.get_node_or_null("Ring") as Node3D
			if r:
				r.rotation = Vector3(sin(t * 7.0) * 0.4, t * 9.0, cos(t * 5.0) * 0.4)
		"invincible":
			var r := _status_fx.get_node_or_null("Ring") as Node3D
			if r:
				r.scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 10.0))
		"homing":
			var r := _status_fx.get_node_or_null("Ring") as Node3D
			if r:
				r.rotation.y = t * 3.0
