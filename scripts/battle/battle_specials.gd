class_name BattleSpecials
extends RefCounted
## The twelve drivers' specials, Y at a full meter: specials v2 (Rauel,
## Oct 13; project doc claude/battlesville-specials-v2.md).
##   Noah      NOT TODAY      7 s giant: double size, higher jumps, every
##                            landing a shockwave (no health since Oct 23)
##   Tyrone    HAMMER THYME   the hammer drop, plus 5 s invincible (no
##                            health since Oct 23)
##   Chase     AIM-BOT        10 s: every shot he fires homes in, +20% damage
##   Olivia    SYSTEMS DOWN   an EMP round her (22 m): 9 s crawling with no
##                            shooting, boost or specials
##   Casandra  SLAP DOWN      the hand slams down; its shockwave freezes
##                            everyone round her (16 m) for 8 s
##   Anthony   DOWNTIME       spikes up into the air rain down round him
##                            (20 m): 20 damage and 7 s pinned; a red mark
##                            follows you, then stops (ANTHONY_LOCK) so you
##                            can drive out before it lands
##   Amelia    HONEY BEE      8 s: the bee hovers over her and lasers
##                            anyone within 14 m
##   Vincenzo  FUNDED CHAOS   the turret, glowing gold
##   Snakes    FRIDGE IS OPEN the tornado, green
##   Tabitha   BLACK HEART    follows an enemy 5 s, warns 1.5 s, then
##                            wrecks every enemy within 12 m outright
##   Wilson    OLD MAN SPEECH a cane over him whips up a whirlwind: pulls
##                            enemies within 18 m in, 6 damage a second
##   Samantha  HOPPER DRONE   a ghost grasshopper over 15 m round her for
##                            5 s: half your health, or a life if you're on 1
## The newer drivers' own (Nov 5, Rauel; numbers his):
##   St. Germain RESONANCE       8 s of perfect aim (every shot homes in)
##                               and full invincibility
##   Vice Dean   JAM SESSION     a straight wave of music, 40 m x 8 m:
##                               20 damage and 10% slower for 6 s
##   Winona      DON'T BE LATTE  a big wave (26 m): every enemy 70% slower
##                               for 5 s
##   Mr. E       NEED NOT APPLY  12 missiles out in a circle round him
##   Grey        GREY STILL PLAYS a huge wave (30 m): everyone's boost,
##                               missiles and rockets gone, guns overheated
##   T-Henny     RIZZ-QUIZ       music notes spread out 24 m: steering
##                               reversed for 6 s
##   Eliza       COFFEE-TIME     a wave of boiling coffee (16 m): 50 damage
##   Shen        PUPPET MASTER   red strings on up to 3 enemies in 25 m:
##                               dragged behind him for 5 s, 5 damage a second
##   Lucius & Jozi CRESPOVILLE BLESSING  three glowing Crespos (pink,
##                               red/blue, green) circle the car for 10 s; one
##                               touched latches on and blows up 1.5 s later
##                               for 30 damage
## Drivers without their own yet use their stand-in's (Roster.specials_of).
## Plain numbers are starting values for playtests.

const NAMES := {
	"saint_germain": "RESONANCE", "vice_dean": "JAM SESSION", "winona": "DON'T BE LATTE",
	"mr_e": "NEED NOT APPLY", "grey": "GREY STILL PLAYS",
	"thenny": "RIZZ-QUIZ", "eliza": "COFFEE-TIME", "shen": "PUPPET MASTER",
	"lucius_jozi": "CRESPOVILLE BLESSING",
	"anthony": "DOWNTIME", "samantha": "HOPPER DRONE", "tyrone": "HAMMER THYME",
	"tabitha": "BLACK HEART", "casandra": "SLAP DOWN", "vincenzo": "FUNDED CHAOS",
	"chase": "AIM-BOT", "amelia": "HONEY BEE", "wilson": "OLD MAN SPEECH",
	"noah": "NOT TODAY", "snakes": "FRIDGE IS OPEN", "olivia": "SYSTEMS DOWN",
}

## Seconds to charge each driver's special from empty (Oct 13, Rauel:
## "the more AOE the longer the charge", all different). Ordered by how
## much of the arena it reaches: a self buff charges fastest, the 22 m EMP
## slowest; 2 s apart, 31 s on average.
const CHARGE_TIME := {
	"chase": 20.0,      # AIM-BOT: himself only
	"amelia": 22.0,     # HONEY BEE: one target at a time, 14 m
	"vincenzo": 24.0,   # FUNDED CHAOS: the turret, one target at a time
	"snakes": 26.0,     # FRIDGE IS OPEN: a 4.5 m tornado
	"tyrone": 28.0,     # HAMMER THYME: a line about 24 x 7 m
	"noah": 30.0,       # NOT TODAY: 10 m landing waves
	"tabitha": 32.0,    # BLACK HEART: 12 m blast
	"samantha": 34.0,   # HOPPER DRONE: 15 m zone
	"casandra": 36.0,   # SLAP DOWN: 16 m freeze
	"wilson": 38.0,     # OLD MAN SPEECH: 18 m pull
	"anthony": 40.0,    # DOWNTIME: 20 m spike rain
	"olivia": 42.0,     # SYSTEMS DOWN: 22 m EMP
	# (Nov 5, the newer drivers' own; Rauel's numbers)
	"vice_dean": 28.0,      # JAM SESSION: a 40 x 8 m line
	"saint_germain": 30.0,  # RESONANCE: himself only, but aim and invincibility
	"mr_e": 32.0,           # NEED NOT APPLY: 12 missiles round him
	"winona": 42.0,         # DON'T BE LATTE: 26 m slow
	"grey": 44.0,           # GREY STILL PLAYS: 30 m drain
	"lucius_jozi": 30.0,    # CRESPOVILLE BLESSING: three Crespos round the car
	"shen": 36.0,           # PUPPET MASTER: strings on 3 within 25 m
	"eliza": 38.0,          # COFFEE-TIME: a 16 m coffee wave
	"thenny": 40.0,         # RIZZ-QUIZ: notes out to 24 m
}


## The special a driver fires: their own if they have one, else their
## stand-in's (Oct 29), else Noah's.
static func special_id(driver_id: String) -> String:
	if NAMES.has(driver_id):
		return driver_id
	var sid := Roster.specials_of(driver_id)
	return sid if NAMES.has(sid) else "noah"


static func charge_time(driver_id: String) -> float:
	return float(CHARGE_TIME.get(special_id(driver_id), 31.0))


const NOAH_TIME := 7.0
const NOAH_WAVE_RADIUS := 10.0
const NOAH_WAVE_DAMAGE := 14.0
const TYRONE_TIME := 5.0
const CHASE_TIME := 10.0
const CHASE_DAMAGE := 1.2
const OLIVIA_TIME := 9.0
const OLIVIA_RADIUS := 22.0
const CASANDRA_TIME := 8.0
const CASANDRA_RADIUS := 16.0
const ANTHONY_TIME := 7.0
const ANTHONY_RADIUS := 20.0
const ANTHONY_DAMAGE := 20.0
## Oct 23 (Rauel: "the minute they are on red mark they have no escape"): a
## targeted spike's mark follows its car only until the spike's turn to
## drop, then stays where it is this long, flashing, before the spike falls
## (about a third of a second more): time to drive out of it.
const ANTHONY_LOCK := 1.0
const AMELIA_TIME := 8.0
const AMELIA_RANGE := 14.0
const AMELIA_RATE := 0.4
const AMELIA_DAMAGE := 4.0
const TABITHA_FOLLOW := 5.0
const TABITHA_WARN := 1.5
const TABITHA_RADIUS := 12.0
const TABITHA_SPEED := 28.0
const WILSON_TIME := 6.0
const WILSON_RADIUS := 18.0
const WILSON_DPS := 6.0
const WILSON_PULL := 12.0         # m/s in towards him (9 in the first balance run: too easy to drive out of)
const SAMANTHA_TIME := 5.0
const SAMANTHA_RADIUS := 15.0
const SAMANTHA_SPREAD := 0.6      # seconds to spread to full size
const SNAKES_GREEN := Color(0.35, 0.95, 0.4, 0.55)
const SAINT_GERMAIN_TIME := 8.0
const VICE_DEAN_LENGTH := 40.0
const VICE_DEAN_WIDTH := 8.0
const VICE_DEAN_DAMAGE := 20.0
const VICE_DEAN_SLOW := 0.1
const VICE_DEAN_SLOW_TIME := 6.0
const WINONA_RADIUS := 26.0
const WINONA_SLOW := 0.7
const WINONA_TIME := 5.0
const MR_E_MISSILES := 12
const GREY_RADIUS := 30.0
const THENNY_RADIUS := 24.0
const THENNY_TIME := 6.0
const ELIZA_RADIUS := 16.0
const ELIZA_DAMAGE := 50.0
const SHEN_RANGE := 25.0
const SHEN_TARGETS := 3
const SHEN_TIME := 5.0
const SHEN_DPS := 5.0
const SHEN_PULL := 14.0           # m/s towards the spot behind him
const CRESPO_TIME := 10.0
const CRESPO_ORBIT := 3.6         # m from the car
const CRESPO_TOUCH := 1.8         # m: an enemy this close to one gets it
const CRESPO_FUSE := 1.5
const CRESPO_DAMAGE := 30.0


static func name_of(driver_id: String) -> String:
	return NAMES[special_id(driver_id)]


## Fire `rig`'s car's special. Returns its name.
## `which`: a special id to fire instead (online: the one its own computer
## fired; tests).
static func fire(rig: Node, which := "") -> String:
	var car := rig.get("car") as RCCar
	var id := special_id(car.driver_id) if which == "" else which   # (their own, or a stand-in's)
	var fwd := -car.global_basis.z
	var up := car.global_basis.y
	var world := car.get_parent()
	var p := car.global_position
	Weapons.play_at(world, p, "surge_start", 0.0)
	if not car.bot and not car.net_puppet:
		DriverVoice.say(car.driver_id, "special")   # (Nov 6)
	match id:
		"anthony":
			_downtime(car)
		"snakes":
			var tw := Tornado.new()
			tw.owner_car = car
			tw.target = BattleFX.nearest_enemy(car, 150.0)
			tw.color = SNAKES_GREEN
			tw.source = "fridge"
			world.add_child(tw)
			tw.global_position = p + fwd * 6.0
		"tyrone":
			_hammer(car)
			rig.call("make_invincible", TYRONE_TIME)
			Weapons.play_at(world, p, "shield_up", 2.0)
		"tabitha":
			var h := BlackHeart.new()
			h.owner_car = car
			h.target = BattleFX.nearest_enemy(car, 140.0)
			world.add_child(h)
			h.global_position = p + up * 1.5 + fwd * 1.5
		"casandra":
			_slap_down(car)
		"vincenzo":
			var t := Turret.new()
			t.owner_car = car
			world.add_child(t)
			t.global_position = p - fwd * 3.0
		"chase":
			rig.call("start_homing", CHASE_TIME, CHASE_DAMAGE)
			Weapons.play_at(world, p, "magnet_lock", 2.0)
		"amelia":
			var b := HoneyBee.new()
			b.owner_car = car
			world.add_child(b)
			b.global_position = p + up * 1.8
		"wilson":
			var w := OldManSpeech.new()
			w.owner_car = car
			world.add_child(w)
			w.global_position = p
		"noah":
			rig.call("start_giant", NOAH_TIME)
			VFX.ring(world, p, "heavy", 9.0, 0.6)
			Weapons.play_at(world, p, "sus_start", 2.0)
		"samantha":
			var g := GhostHopper.new()
			g.owner_car = car
			world.add_child(g)
			g.global_position = _ground(world, p)
		"olivia":
			_emp(car)
		"saint_germain":
			rig.call("start_homing", SAINT_GERMAIN_TIME, 1.0)
			rig.call("make_invincible", SAINT_GERMAIN_TIME)
			Weapons.play_at(world, p, "magnet_lock", 2.0)
			Weapons.play_at(world, p, "shield_up", 2.0)
		"vice_dean":
			_wave(car, "line", VICE_DEAN_LENGTH, 0.9, Color(0.4, 0.75, 1.0, 0.28), true, func(o: Node3D):
				var away := -car.global_basis.z
				BattleFX.hurt(o, VICE_DEAN_DAMAGE, car, (away + Vector3.UP * 0.5) * 4.0, "jam")
				var r: Node = o.get("battle")
				if r:
					r.call("slow", VICE_DEAN_SLOW, VICE_DEAN_SLOW_TIME, car))
		"winona":
			VFX.ring(world, p, "neutral", WINONA_RADIUS * 2.3, 0.8)
			_wave(car, "ring", WINONA_RADIUS, 0.8, Color(0.72, 0.5, 0.32, 0.55), false, func(o: Node3D):
				var r: Node = o.get("battle")
				if r and r.call("slow", WINONA_SLOW, WINONA_TIME, car):
					Weapons.play_at(world, o.global_position, "glass_crack", -6.0))
		"mr_e":
			BattleShot.net_quiet = true   # (online: every computer fires these itself)
			for i in MR_E_MISSILES:
				var a := TAU * i / MR_E_MISSILES
				var dir := (fwd * cos(a) + car.global_basis.x * sin(a))
				dir.y = 0.0
				dir = dir.normalized()
				BattleShot.fire(car, "missile", p + up * 0.9 + dir * 2.0, dir, 62.0)
			BattleShot.net_quiet = false
		"thenny":
			VFX.ring(world, p, "sonic", THENNY_RADIUS * 2.3, 0.8)
			_wave(car, "ring", THENNY_RADIUS, 0.9, Color(1.0, 0.45, 0.85, 0.5), true, func(o: Node3D):
				var r: Node = o.get("battle")
				if r and r.call("confuse", THENNY_TIME, car):
					Weapons.play_at(world, o.global_position, "zap", -6.0))
		"eliza":
			VFX.ring(world, p, "heavy", ELIZA_RADIUS * 2.3, 0.7)
			Weapons.play_at(world, p, "splash", 2.0)
			_wave(car, "ring", ELIZA_RADIUS, 0.55, Color(0.42, 0.24, 0.1, 0.75), false, func(o: Node3D):
				var away := o.global_position - car.global_position
				away.y = 0.0
				away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
				BattleFX.hurt(o, ELIZA_DAMAGE, car, (away + Vector3.UP * 0.6) * 8.0, "coffee")
				VFX.flash(world, o.global_position + Vector3.UP, 2.5, Color(0.6, 0.38, 0.2)), 0.6)
		"shen":
			var ps := PuppetStrings.new()
			ps.owner_car = car
			world.add_child(ps)
			ps.global_position = p
		"lucius_jozi":
			var co := CrespoOrbs.new()
			co.owner_car = car
			world.add_child(co)
			co.global_position = p
			Weapons.play_at(world, p, "shield_up", 0.0)
		"grey":
			VFX.ring(world, p, "electric", GREY_RADIUS * 2.3, 0.9)
			_wave(car, "ring", GREY_RADIUS, 1.0, Color(0.62, 0.64, 0.68, 0.5), false, func(o: Node3D):
				var r: Node = o.get("battle")
				if r:
					r.call("drain"))
	return name_of(id)


## (Nov 5) A SpecialWave from `car`: a "ring" round it or a "line" ahead.
static func _wave(car: RCCar, shape: String, reach: float, time: float, color: Color, notes: bool, on_hit: Callable, glow := -1.0) -> void:
	var w := SpecialWave.new()
	w.glow = glow
	w.owner_car = car
	w.shape = shape
	w.reach = reach
	w.width = VICE_DEAN_WIDTH
	w.time = time
	w.color = color
	w.notes = notes
	w.on_hit = on_hit
	car.get_parent().add_child(w)
	w.global_position = _ground(car.get_parent(), car.global_position)


static func _after(node: Node, seconds: float, f: Callable) -> void:
	node.get_tree().create_timer(seconds).timeout.connect(func():
		if is_instance_valid(node): f.call())


## A ring of force round the car: damage and a shove out (and a ring you see).
static func _ring_wave(car: RCCar, radius: float, dmg: float, knock: float, color: Color, src: String) -> void:
	var p := car.global_position
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var d := o.global_position.distance_to(p)
		if d > radius:
			continue
		var away := o.global_position - p
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
		var k := 1.0 - d / radius * 0.5
		BattleFX.hurt(o, dmg * k, car, (away + Vector3.UP * 0.7) * knock * k, src)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 48
	ring.mesh = tm
	var m := Weapons.lit(color, 0.3, 3.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	car.get_parent().add_child(ring)
	ring.global_position = p + Vector3.UP * 0.4
	# Rauel's shockwave ring art (Oct 11) over the glow ring.
	VFX.ring(car.get_parent(), p, "sonic" if src == "sonic" else "heavy", radius * 2.3, 0.7)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.5, radius), 0.45)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(ring.queue_free)
	Weapons.play_at(car.get_parent(), p, "hand_slam", 2.0)


## Tyrone: the hammer comes down 5 in front, then a shockwave runs on ahead.
static func _hammer(car: RCCar) -> void:
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var at := car.global_position + fwd * 5.0
	var h := Node3D.new()
	var toy := SpecialModels.make("hammer", 10.5)
	if toy:
		# Head at the far (-Z) end of the model: put it where the box head was.
		toy.position = Vector3(0, 0, 10.5 * 0.5 - 1.3)
		h.add_child(toy)
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(4.0, 2.4, 2.4)
	head.mesh = hb
	head.material_override = Weapons.lit(Color(0.35, 0.36, 0.4), 0.3)
	var handle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.35
	cm.height = 9.0
	handle.mesh = cm
	handle.material_override = Weapons.lit(Color(0.5, 0.32, 0.18), 0.8)
	handle.position = Vector3(0, 0, 4.5)
	handle.rotation.x = PI * 0.5
	if toy == null:
		h.add_child(head)
		h.add_child(handle)
	else:
		head.free()
		handle.free()
	car.get_parent().add_child(h)
	h.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 9.0)
	var tw := h.create_tween()
	tw.tween_property(h, "global_transform", Transform3D(Basis.looking_at(fwd, Vector3.UP), at + Vector3.UP * 1.2), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Weapons.play_at(h.get_parent(), at, "hand_slam", 4.0)
		BattleFX.boom(h.get_parent(), at, 4.0, Color(0.9, 0.8, 0.6))
		VFX.ring(h.get_parent(), at, "hammer", 18.0, 0.8)
		for c in h.get_tree().get_nodes_in_group("battle_cars"):
			var o := c as Node3D
			if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
				continue
			var rel := o.global_position - at
			var along := rel.dot(fwd)
			var side := absf(rel.dot(fwd.cross(Vector3.UP)))
			if along > -3.0 and along < 24.0 and side < 3.5:
				BattleFX.hurt(o, 34.0 * (1.0 - maxf(along, 0.0) / 40.0), car, (fwd + Vector3.UP * 0.8) * 16.0, "hammer"))
	tw.tween_interval(0.6)
	tw.tween_callback(h.queue_free)


## Noah's giant landing: a ring of force round him (rig._on_landed).
static func landing_wave(car: RCCar) -> void:
	_ring_wave(car, NOAH_WAVE_RADIUS, NOAH_WAVE_DAMAGE, 16.0, Color(1.0, 0.55, 0.2), "not_today")


## Stun every enemy car within `radius` of `at` (flat distance, and not a
## whole floor away). Returns how many took it.
static func _stun_round(car: RCCar, at: Vector3, radius: float, kind: String, seconds: float) -> int:
	var n := 0
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as RCCar
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var rel := o.global_position - at
		if Vector2(rel.x, rel.z).length() > radius or absf(rel.y) > 6.0:
			continue
		if o.battle and bool(o.battle.call("stun", kind, seconds, car)):
			n += 1
	return n


## Olivia: an EMP ring out from her car; everyone it reaches crawls.
static func _emp(car: RCCar) -> void:
	var world := car.get_parent()
	var p := car.global_position
	VFX.ring(world, p, "electric", OLIVIA_RADIUS * 2.3, 0.7)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 64
	ring.mesh = tm
	var m := Weapons.lit(Color(0.45, 0.85, 1.0), 0.2, 5.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	world.add_child(ring)
	ring.global_position = p + Vector3.UP * 0.6
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.8, 1.0)
	l.light_energy = 8.0
	l.omni_range = OLIVIA_RADIUS
	world.add_child(l)
	l.global_position = p + Vector3.UP * 2.0
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(OLIVIA_RADIUS, 2.0, OLIVIA_RADIUS), 0.4)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.chain().tween_callback(func():
		ring.queue_free()
		l.queue_free())
	Weapons.play_at(world, p, "zap", 4.0)
	Weapons.play_at(world, p, "sonic_boom", 0.0)
	_stun_round(car, p, OLIVIA_RADIUS, "emp", OLIVIA_TIME)


## Casandra: the hand comes down just ahead of her, and its shockwave
## freezes everyone round her. The ring on the ground shows the reach for
## the half second before it lands.
static func _slap_down(car: RCCar) -> void:
	var world := car.get_parent()
	var flat := -car.global_basis.z
	flat.y = 0.0
	flat = flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD
	var at := car.global_position + flat * 4.0
	var mark := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = CASANDRA_RADIUS - 0.5
	cm.outer_radius = CASANDRA_RADIUS
	cm.rings = 64
	mark.mesh = cm
	var m := Weapons.lit(Color(0.85, 0.3, 1.0), 0.3, 2.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.6
	mark.material_override = m
	world.add_child(mark)
	mark.global_position = car.global_position + Vector3.UP * 0.15
	var hand_mat := Weapons.lit(Color(0.75, 0.45, 1.0, 0.8), 0.3, 1.5)
	var hand: Node3D = SpecialModels.make("hand", 10.0)
	if hand:
		hand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		SpecialModels.tint(hand, hand_mat)
		hand.rotation.y = atan2(-flat.x, -flat.z)   # fingers pointing the way she's driving
	else:
		var box := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(7, 1.4, 9)
		box.mesh = hm
		box.material_override = hand_mat
		hand = box
	world.add_child(hand)
	hand.global_position = at + Vector3.UP * 30.0
	var tw := hand.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(hand, "global_position", at + Vector3.UP * 0.8, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Weapons.play_at(hand.get_parent(), at, "hand_slam", 4.0)
		VFX.ring(hand.get_parent(), at, "neutral", CASANDRA_RADIUS * 2.3, 0.7)
		if is_instance_valid(car):
			# (Round her where she is now, so she can't drive out of her own reach.)
			_stun_round(car, car.global_position, CASANDRA_RADIUS, "freeze", CASANDRA_TIME))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		hand.queue_free()
		mark.queue_free())


## A stand-in spike (no model yet): a dark metal cone, point down.
static func spike_mesh(length: float, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = length * 0.12
	cm.bottom_radius = 0.0
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = Weapons.lit(Color(0.28, 0.29, 0.32), 0.35)
	(mi.material_override as StandardMaterial3D).metallic = 0.8
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Anthony: a volley of spikes shoots up, then rains down round him: one
## for each enemy within 20 m (a red mark on the ground follows them, then
## stops and flashes for ANTHONY_LOCK before the spike drops: get out of it)
## and a scatter more that land where they land. A spike that lands on a
## car does 20 damage and pins it.
static func _downtime(car: RCCar) -> void:
	var world := car.get_parent()
	var p := car.global_position
	var hit := {}
	var n := 0
	for c in car.get_tree().get_nodes_in_group("battle_cars"):
		var o := c as RCCar
		if o == car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(car, o):
			continue
		var rel := o.global_position - p
		if Vector2(rel.x, rel.z).length() <= ANTHONY_RADIUS and absf(rel.y) < 6.0:
			_spike(car, o, o.global_position, 0.9 + n * 0.08, hit)
			n += 1
	for i in 10:
		var a := randf() * TAU
		var r := sqrt(randf()) * ANTHONY_RADIUS
		_spike(car, null, p + Vector3(cos(a) * r, 0.0, sin(a) * r), 0.9 + (n + i) * 0.05, hit)
	Weapons.play_at(world, p, "drone_launch", 2.0)
	for i in n + 10:
		var up := spike_mesh(1.8)
		up.rotation.x = PI   # (point up on the way out)
		world.add_child(up)
		up.global_position = p + Vector3.UP * 1.2
		var t := up.create_tween()
		t.tween_property(up, "global_position", p + Vector3(randf_range(-3, 3), 26.0 + i * 0.4, randf_range(-3, 3)), 0.45).set_ease(Tween.EASE_OUT)
		t.tween_callback(up.queue_free)


static func _spike(car: RCCar, target: RCCar, spot: Vector3, delay: float, hit: Dictionary) -> void:
	var s := Spike.new()
	s.owner_car = car
	s.target = target
	s.spot = spot
	s.delay = delay
	s.hit = hit
	car.get_parent().add_child(s)


## One of Anthony's spikes coming down: waits `delay` up high, then drops.
## With a target it stays over it (and its red mark under it) until then;
## then the mark stops and flashes for ANTHONY_LOCK before it falls.
class Spike:
	extends Node3D
	var owner_car: RCCar
	var target: RCCar
	var spot := Vector3.ZERO
	var delay := 1.0
	var hit: Dictionary
	var _age := 0.0
	var _h := 30.0
	var _mesh: MeshInstance3D
	var _mark: MeshInstance3D
	var _ground := Vector3.ZERO
	var _locked := false

	func _ready() -> void:
		_mesh = BattleSpecials.spike_mesh(2.2)
		add_child(_mesh)
		_mark = MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 1.8
		dm.bottom_radius = 1.8
		dm.height = 0.05
		_mark.mesh = dm
		var mm := Weapons.lit(Color(1.0, 0.2, 0.1, 0.55), 0.3, 2.0)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mark.material_override = mm
		get_parent().add_child.call_deferred(_mark)
		_place()

	func _place() -> void:
		if target and is_instance_valid(target) and BattleFX.is_alive(target) and _age < delay:
			spot = target.global_position
		else:
			target = null
		_ground = BattleSpecials._ground(get_parent() as Node3D, spot)
		global_position = _ground + Vector3.UP * (_h + 0.8)
		if _mark.is_inside_tree():
			_mark.global_position = _ground + Vector3.UP * 0.06

	func _physics_process(delta: float) -> void:
		_age += delta
		var lock := BattleSpecials.ANTHONY_LOCK if target != null or _locked else 0.0
		if _age > delay and target != null:
			_locked = true
		if _age > delay + lock:
			_h -= 85.0 * delta   # (about a third of a second down)
		_place()
		if _locked and _mark.is_inside_tree():
			# (flashing: it won't follow any more)
			(_mark.material_override as StandardMaterial3D).albedo_color.a = 0.35 + 0.45 * absf(sin(_age * 14.0))
		if _h > 0.0:
			return
		_mark.queue_free()
		Weapons.play_at(get_parent(), _ground, "wall_hit", -2.0)
		if is_instance_valid(owner_car):
			for c in get_tree().get_nodes_in_group("battle_cars"):
				var o := c as RCCar
				if o == owner_car or hit.has(o) or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
					continue
				var rel := o.global_position - _ground
				if Vector2(rel.x, rel.z).length() < 2.4 and absf(rel.y) < 3.0:
					hit[o] = true
					BattleFX.hurt(o, ANTHONY_DAMAGE, owner_car, Vector3.ZERO, "spikes")
					if o.battle:
						o.battle.call("stun", "pin", ANTHONY_TIME, owner_car)
		set_physics_process(false)
		get_tree().create_timer(1.2).timeout.connect(queue_free)


# ---------------------------------------------------------------- specials v2, Job 2
## Things the bots should get away from (Tabitha's heart once it's about to
## go off, Samantha's ghost zone, Wilson's pull) are in the "battle_danger"
## group with owner_car, danger_at() and danger_radius() (0 = not now).

## A ground point under `p` (cars ignored), or `p` if there's nothing.
static func _ground(world: Node3D, p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 12.0)
	var ex: Array[RID] = []
	for c in world.get_tree().get_nodes_in_group("battle_cars"):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else p


## A flat ring on the ground (torus), for showing a reach.
static func _ground_ring(radius: float, color: Color, glow := 2.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.45
	tm.outer_radius = radius
	tm.rings = 64
	tm.ring_segments = 6
	mi.mesh = tm
	var m := Weapons.lit(color, 0.3, glow)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.scale = Vector3(1.0, 0.15, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Amelia's HONEY BEE: hovers over her car and fires eye lasers at any
## enemy that comes close (and that it can see).
class HoneyBee:
	extends Node3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _model: Node3D

	func _ready() -> void:
		_model = Node3D.new()
		add_child(_model)
		var toy := SpecialModels.make("bee", 1.7)
		if toy:
			_model.add_child(toy)
		else:
			var body := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.8
			s.height = 1.6
			body.mesh = s
			body.material_override = Weapons.lit(Color(1.0, 0.8, 0.1), 0.3, 0.5)
			_model.add_child(body)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.3)
		l.light_energy = 1.5
		l.omni_range = 5.0
		add_child(l)
		Weapons.play_at(get_parent(), global_position, "drone_launch", -4.0)

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age > AMELIA_TIME or not is_instance_valid(owner_car) or not BattleFX.is_alive(owner_car):
			BattleFX.boom(get_parent(), global_position, 1.5, Color(1.0, 0.8, 0.1))
			queue_free()
			return
		var home := owner_car.global_position + Vector3.UP * (2.6 + sin(_age * 4.0) * 0.25)
		global_position = global_position.lerp(home, 1.0 - exp(-10.0 * delta))
		_t -= delta
		var target := _nearest()
		if target:
			var to := target.global_position - global_position
			_model.rotation.y = atan2(-to.x, -to.z)
			if _t <= 0.0:
				_t = AMELIA_RATE
				_laser(target)
		else:
			_model.rotation.y += 1.5 * delta

	func _nearest() -> Node3D:
		var best: Node3D = null
		var bd := AMELIA_RANGE
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as Node3D
			if o == owner_car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
				continue
			var d := o.global_position.distance_to(owner_car.global_position)
			if d < bd and _sees(o):
				bd = d
				best = o
		return best

	func _sees(o: Node3D) -> bool:
		var q := PhysicsRayQueryParameters3D.create(global_position, o.global_position + Vector3.UP * 0.5)
		var ex: Array[RID] = []
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

	func _laser(o: Node3D) -> void:
		var a := global_position
		var b := o.global_position + Vector3.UP * 0.5
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.06
		cm.height = a.distance_to(b)
		cm.radial_segments = 6
		cm.rings = 1
		beam.mesh = cm
		var m := Weapons.lit(Color(1.0, 0.25, 0.15, 0.9), 0.3, 8.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam.material_override = m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(beam)
		beam.global_position = (a + b) * 0.5
		beam.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.FORWARD)
		beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := beam.create_tween()
		tw.tween_property(m, "albedo_color:a", 0.0, 0.15)
		tw.tween_callback(beam.queue_free)
		BattleFX.hurt(o, AMELIA_DAMAGE, owner_car, Vector3.ZERO, "bee")
		Weapons.play_at(get_parent(), a, "zap", -10.0)


## Tabitha's BLACK HEART: follows an enemy for a while, stops, pulses a
## warning (a red ring shows the reach), then goes off: every enemy within
## reach is wrecked outright, invincible or giant or not. Can't be shot.
class BlackHeart:
	extends Node3D
	var owner_car: RCCar
	var target: Node3D
	var _age := 0.0
	var _vel := Vector3.ZERO
	var _model: Node3D
	var _glow: OmniLight3D
	var _ring: MeshInstance3D
	var _at := Vector3.ZERO

	func _ready() -> void:
		add_to_group("battle_danger")
		_model = Node3D.new()
		add_child(_model)
		var toy := SpecialModels.make("heart", 1.9)
		if toy:
			_model.add_child(toy)
		else:
			var body := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.7
			s.height = 1.4
			body.mesh = s
			body.material_override = Weapons.lit(Color(0.1, 0.0, 0.05), 0.3, 1.5)
			_model.add_child(body)
		_glow = OmniLight3D.new()
		_glow.light_color = Color(0.8, 0.0, 0.2)
		_glow.light_energy = 2.5
		_glow.omni_range = 6.0
		add_child(_glow)
		Weapons.play_at(get_parent(), global_position, "drone_launch", -4.0)

	func warning() -> bool:
		return _age >= TABITHA_FOLLOW

	func danger_at() -> Vector3:
		return _at

	func danger_radius() -> float:
		return TABITHA_RADIUS if warning() else 0.0

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age < TABITHA_FOLLOW:
			if target == null or not is_instance_valid(target) or not BattleFX.is_alive(target):
				target = BattleFX.nearest_enemy(owner_car, 140.0) if is_instance_valid(owner_car) else null
			var want := (target.global_position + Vector3.UP * 2.5) if target else global_position + _vel * 0.2
			var to := want - global_position
			_vel = _vel.lerp(to.normalized() * TABITHA_SPEED * clampf(to.length() / 3.0, 0.0, 1.0), 1.0 - exp(-4.0 * delta))
			global_position += _vel * delta
			_model.rotation.y += 2.0 * delta
			_model.position.y = sin(_age * 5.0) * 0.15
			return
		if _ring == null:
			# Stop and warn.
			_at = BattleSpecials._ground(get_parent() as Node3D, global_position)
			_ring = BattleSpecials._ground_ring(TABITHA_RADIUS, Color(1.0, 0.1, 0.15, 0.75), 3.0)
			get_parent().add_child(_ring)
			_ring.global_position = _at + Vector3.UP * 0.12
			Weapons.play_at(get_parent(), global_position, "chomp", 2.0)
		var w := (_age - TABITHA_FOLLOW) / TABITHA_WARN
		var beat := absf(sin(_age * lerpf(6.0, 22.0, w)))
		_model.scale = Vector3.ONE * (1.0 + w * 0.8 + beat * 0.25)
		_glow.light_energy = 2.5 + beat * 8.0 * (0.4 + w)
		_glow.omni_range = 6.0 + w * 10.0
		(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.35 + beat * 0.6
		if w >= 1.0:
			_go_off()

	func _go_off() -> void:
		var world := get_parent()
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == owner_car or not BattleFX.is_alive(o) or (is_instance_valid(owner_car) and not BattleFX.is_enemy(owner_car, o)):
				continue
			var rel := o.global_position - _at
			if Vector2(rel.x, rel.z).length() <= TABITHA_RADIUS and absf(rel.y) < 8.0:
				o.battle.call("instant_wreck", owner_car if is_instance_valid(owner_car) else null, "heart")
		BattleFX.boom(world, global_position, TABITHA_RADIUS, Color(0.7, 0.0, 0.15))
		VFX.ring(world, _at, "heavy", TABITHA_RADIUS * 2.3, 0.8)
		Weapons.play_at(world, global_position, "sonic_boom", 4.0)
		if _ring:
			_ring.queue_free()
		queue_free()


## Samantha's HOPPER DRONE: a ghostly grasshopper spreads over the ground
## round where she was; anyone in it loses half their health (once each),
## and anyone on 1 health (or less) in it loses a life.
class GhostHopper:
	extends Node3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _done := {}
	var _hopper: Node3D
	var _disc: MeshInstance3D
	var _disc_mat: StandardMaterial3D
	var _ring: MeshInstance3D

	func _ready() -> void:
		add_to_group("battle_danger")
		var ghost := Weapons.lit(Color(0.65, 1.0, 0.7, 0.4), 0.2, 3.0)
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.cull_mode = BaseMaterial3D.CULL_DISABLED
		ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hopper = SpecialModels.make("hopper", 6.5)
		if _hopper == null:
			var s := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 2.5
			sm.height = 3.0
			s.mesh = sm
			_hopper = s
		SpecialModels.tint(_hopper, ghost)
		add_child(_hopper)
		_hopper.position.y = 3.0
		_hopper.scale *= 0.01
		_disc = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.04
		cm.radial_segments = 48
		cm.rings = 1
		_disc.mesh = cm
		_disc_mat = Weapons.lit(Color(0.5, 1.0, 0.6, 0.22), 0.3, 1.5)
		_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_disc.material_override = _disc_mat
		_disc.position.y = 0.1
		_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_disc)
		_ring = BattleSpecials._ground_ring(1.0, Color(0.6, 1.0, 0.65, 0.8), 3.0)
		_ring.position.y = 0.14
		add_child(_ring)
		Weapons.play_at(get_parent(), global_position, "dudleytown_whistle", 2.0)

	func radius() -> float:
		return SAMANTHA_RADIUS * clampf(_age / SAMANTHA_SPREAD, 0.05, 1.0)

	func danger_at() -> Vector3:
		return global_position

	func danger_radius() -> float:
		return SAMANTHA_RADIUS

	func _physics_process(delta: float) -> void:
		_age += delta
		var r := radius()
		_disc.scale = Vector3(r, 1.0, r)
		_ring.scale = Vector3(r, 0.15, r)
		var k := clampf(_age / SAMANTHA_SPREAD, 0.01, 1.0)
		var fade := clampf((SAMANTHA_TIME - _age) / 0.6, 0.0, 1.0)
		_hopper.scale = Vector3.ONE * 6.5 * k
		_hopper.rotation.y += 0.6 * delta
		_hopper.position.y = 3.0 + sin(_age * 2.0) * 0.4
		_disc_mat.albedo_color.a = 0.22 * fade
		if _age > SAMANTHA_TIME:
			queue_free()
			return
		_t -= delta
		if _t > 0.0:
			return
		_t = 0.1
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == owner_car or not BattleFX.is_alive(o) or (is_instance_valid(owner_car) and not BattleFX.is_enemy(owner_car, o)):
				continue
			var rel := o.global_position - global_position
			if Vector2(rel.x, rel.z).length() > r or absf(rel.y) > 6.0:
				continue
			var rig: BattleRig = o.battle
			if rig.health <= 1.0:
				rig.instant_wreck(owner_car, "hopper")
			elif not _done.has(o):
				# Half of what they have, exactly (armor or not).
				if rig.take_damage(rig.health * 0.5 / maxf(rig.armor, 0.01), owner_car, Vector3.ZERO, "hopper"):
					_done[o] = true
					Weapons.play_at(get_parent(), o.global_position, "drone_hit", 0.0)


## Wilson's OLD MAN SPEECH: a cane circles over him and whips up a
## whirlwind that pulls nearby enemies in and wears them down.
class OldManSpeech:
	extends Node3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _cane: Node3D
	var _spin: Node3D
	var _ring: MeshInstance3D

	func _ready() -> void:
		add_to_group("battle_danger")
		_cane = Node3D.new()
		add_child(_cane)
		var wood := Weapons.lit(Color(0.42, 0.26, 0.13), 0.6)
		var shaft := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 2.2
		shaft.mesh = cm
		shaft.material_override = wood
		_cane.add_child(shaft)
		var hook := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.26
		tm.outer_radius = 0.44
		hook.mesh = tm
		hook.material_override = wood
		hook.rotation.x = PI * 0.5
		hook.position = Vector3(0.0, 1.1, -0.35)
		_cane.add_child(hook)
		var tip := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.11
		tc.bottom_radius = 0.11
		tc.height = 0.12
		tip.mesh = tc
		tip.material_override = Weapons.lit(Color(0.15, 0.15, 0.15), 0.5)
		tip.position.y = -1.1
		_cane.add_child(tip)
		_spin = Node3D.new()
		add_child(_spin)
		var wind := Weapons.lit(Color(0.85, 0.85, 0.8, 0.35), 0.8, 0.4)
		wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wind.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 3:
			var w := SpecialModels.make("whirl", 3.5 + i * 2.5)
			if w == null:
				break
			SpecialModels.tint(w, wind)
			w.position.y = 0.3 + i * 0.9
			w.rotation = Vector3(PI, i * 2.0, 0.0)
			w.set_meta("spin", 5.0 + i * 2.0)
			_spin.add_child(w)
		_ring = BattleSpecials._ground_ring(WILSON_RADIUS, Color(0.85, 0.85, 0.75, 0.45), 1.0)
		_ring.position.y = 0.12
		add_child(_ring)
		var dust := Weapons.puffs(Color(0.6, 0.58, 0.55), 40, 1.4, 0.8)
		dust.direction = Vector3.UP
		dust.spread = 70.0
		dust.initial_velocity_min = 3.0
		dust.initial_velocity_max = 7.0
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 6.0
		add_child(dust)
		dust.emitting = true
		Weapons.play_at(get_parent(), global_position, "hiss", 4.0)

	func danger_at() -> Vector3:
		return global_position

	func danger_radius() -> float:
		return WILSON_RADIUS

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age > WILSON_TIME or not is_instance_valid(owner_car) or not BattleFX.is_alive(owner_car):
			queue_free()
			return
		global_position = owner_car.global_position
		var a := _age * 5.0
		_cane.position = Vector3(cos(a) * 1.6, 3.2, sin(a) * 1.6)
		_cane.rotation = Vector3(0.5, -a, 0.0)
		for w in _spin.get_children():
			(w as Node3D).rotation.y += float(w.get_meta("spin")) * delta
		_ring.rotation.y -= 2.0 * delta
		_t -= delta
		var hit := _t <= 0.0
		if hit:
			_t = 0.25
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == owner_car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
				continue
			var rel := owner_car.global_position - o.global_position
			var flat := Vector3(rel.x, 0.0, rel.z)
			var d := flat.length()
			if d > WILSON_RADIUS or absf(rel.y) > 6.0:
				continue
			var rig: BattleRig = o.battle
			if rig.invincible_left <= 0.0 and d > 0.5:
				# In towards him (eased off right next to him).
				o.external_velocity = flat / d * WILSON_PULL * clampf(d / 6.0, 0.0, 1.0)
			if hit:
				BattleFX.hurt(o, WILSON_DPS * 0.25, owner_car, Vector3.ZERO, "cane")


## Vincenzo's turret (FUNDED CHAOS: it glows gold): shoots rounds at
## whoever's nearest and in sight for a while. Shoot it (30 health) to get
## rid of it early.
class Turret:
	extends StaticBody3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _hp := 30.0
	var _head: Node3D
	var _muzzle_y := 0.0   # (the one-piece Tripo turret: its barrel's height over _head)

	## Gold over the model (its own detail still shows) and a warm light.
	func _gold() -> void:
		var g := Weapons.lit(Color(1.0, 0.75, 0.15, 0.22), 0.25, 0.8)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.metallic = 1.0
		for m in find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = g
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.35)
		l.light_energy = 2.0
		l.omni_range = 5.0
		l.position.y = 1.5
		add_child(l)

	func _ready() -> void:
		_gold.call_deferred()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.9
		sh.height = 1.6
		cs.shape = sh
		cs.position.y = 0.8
		add_child(cs)
		# (Oct 24) Rauel's Tripo Auto-Turret: one piece, so the whole of it
		# turns to aim (its base is round).
		var tripo := SpecialModels.make("turret", 2.6) if SpecialModels.is_tripo("turret") else null
		if tripo:
			_head = Node3D.new()
			add_child(_head)
			_head.add_child(tripo)
			_muzzle_y = 2.6 * 0.6
			_settle()
			return
		var toy_base := SpecialModels.make("turret_base", 2.6)
		var toy_head := SpecialModels.make("turret_head", 2.6)
		if toy_base and toy_head:
			add_child(toy_base)
			_head = Node3D.new()
			_head.position.y = SpecialModels.height(toy_base) * 0.8
			add_child(_head)
			_head.add_child(toy_head)
			_settle()
			return
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.6
		bm.bottom_radius = 0.9
		bm.height = 1.2
		base.mesh = bm
		base.material_override = Weapons.lit(Color(0.3, 0.32, 0.35), 0.4)
		base.position.y = 0.6
		add_child(base)
		_head = Node3D.new()
		_head.position.y = 1.4
		add_child(_head)
		var hm := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(1.0, 0.6, 1.4)
		hm.mesh = hb
		hm.material_override = Weapons.lit(Color(0.85, 0.25, 0.2), 0.4)
		_head.add_child(hm)
		var barrel := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.18, 0.18, 1.4)
		barrel.mesh = cm
		barrel.material_override = Weapons.lit(Color(0.15, 0.15, 0.15), 0.4)
		barrel.position = Vector3(0, 0, -1.0)
		_head.add_child(barrel)
		_settle()

	func _settle() -> void:
		# Settle on the ground.
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 5.0)
		var ex: Array[RID] = [get_rid()]
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position = hit.position

	func battle_hit(dmg: float, by: Node) -> void:
		if by == owner_car:
			return
		_hp -= dmg
		if _hp <= 0.0:
			BattleFX.boom(get_parent(), global_position + Vector3.UP, 3.0)
			queue_free()

	func _physics_process(delta: float) -> void:
		_age += delta
		# (Oct 8: 7 seconds, rounds a quarter of a car gun's.)
		if _age > 7.0 or not is_instance_valid(owner_car):
			BattleFX.boom(get_parent(), global_position + Vector3.UP, 2.0)
			queue_free()
			return
		_t -= delta
		var best: Node3D = null
		var bd := 55.0
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as Node3D
			if o == owner_car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
				continue
			var d := o.global_position.distance_to(global_position)
			if d < bd:
				var q := PhysicsRayQueryParameters3D.create(_head.global_position, o.global_position + Vector3.UP * 0.6)
				var ex: Array[RID] = [get_rid(), (o as CollisionObject3D).get_rid()]
				q.exclude = ex
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					bd = d
					best = o
		if best:
			var aim: Vector3 = best.global_position + Vector3.UP * 0.6 + (best.get("velocity") as Vector3) * 0.15
			if _muzzle_y > 0.0:
				# (One piece: it turns, it doesn't tip over.)
				var flat := Vector3(aim.x, _head.global_position.y, aim.z)
				if flat.distance_to(_head.global_position) > 0.1:
					_head.look_at(flat, Vector3.UP)
			else:
				_head.look_at(aim, Vector3.UP)
			if _t <= 0.0:
				_t = 0.14
				var muzzle := _head.global_position + Vector3.UP * _muzzle_y
				var dir := (aim - muzzle).normalized()
				BattleShot.net_quiet = true   # (online: every computer's turret fires its own)
				var shot := BattleShot.fire(owner_car, "gun", muzzle + dir * 1.6, dir, 120.0)
				BattleShot.net_quiet = false
				shot.damage *= 0.25


## The tornado (Snakes's FRIDGE IS OPEN, green; it was Olivia's): drifts
## after the nearest enemy, lifts and flings cars it catches, a little
## damage while they're in it. A car is thrown at most once a second and a
## half, so it can't juggle you forever.
class Tornado:
	extends Node3D
	var owner_car: RCCar
	var target: Node3D
	var color := Color(0.78, 0.8, 0.84, 0.55)
	var source := "tornado"
	var _age := 0.0
	var _thrown := {}
	var _spin: Node3D

	func _ready() -> void:
		_spin = Node3D.new()
		add_child(_spin)
		var wind := Weapons.lit(color, 0.8, 0.6)
		wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wind.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 5:
			# kamionero's whirlwind rings, wider and faster toward the top.
			var w := SpecialModels.make("whirl", 2.6 + i * 1.5)
			if w == null:
				break
			SpecialModels.tint(w, wind)
			w.position.y = 0.2 + i * 1.7
			w.rotation = Vector3(PI, i * 1.3, 0.0)   # each ring flipped to widen upward, like the funnel
			w.position.y += 0.44 * (2.6 + i * 1.5) * 0.5
			w.set_meta("spin", 6.0 + i * 2.5)
			_spin.add_child(w)
		if _spin.get_child_count() > 0:
			_dust()
			return
		for i in 6:
			var r := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.6 + i * 0.55
			tm.outer_radius = 0.9 + i * 0.6
			r.mesh = tm
			var m := Weapons.lit(Color(color.r, color.g, color.b, 0.4), 0.8, 0.3)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			r.material_override = m
			r.position.y = 0.6 + i * 1.6
			_spin.add_child(r)
		_dust()

	func _dust() -> void:
		var dust := Weapons.puffs(Color(0.6, 0.58, 0.55).lerp(Color(color.r, color.g, color.b), 0.35), 30, 1.2, 0.6)
		dust.direction = Vector3.UP
		dust.spread = 30.0
		dust.initial_velocity_min = 4.0
		dust.initial_velocity_max = 9.0
		add_child(dust)
		dust.emitting = true
		Weapons.play_at(get_parent(), global_position, "hiss", 4.0)

	func _physics_process(delta: float) -> void:
		_age += delta
		_spin.rotation.y += 8.0 * delta
		for w in _spin.get_children():
			if w.has_meta("spin"):
				(w as Node3D).rotation.y += float(w.get_meta("spin")) * delta
		if _age > 6.5:
			queue_free()
			return
		if target == null or not is_instance_valid(target) or not BattleFX.is_alive(target):
			target = BattleFX.nearest_enemy(owner_car, 150.0) if is_instance_valid(owner_car) else null
		if target:
			var to := target.global_position - global_position
			to.y = 0.0
			global_position += to.normalized() * minf(15.0 * delta, to.length())
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 4.0, global_position + Vector3.DOWN * 8.0)
		var ex: Array[RID] = []
		for c in get_tree().get_nodes_in_group("battle_cars"):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			global_position.y = (hit.position as Vector3).y
		var now := Time.get_ticks_msec()
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var car := c as RCCar
			if car == owner_car or not BattleFX.is_alive(car) or not BattleFX.is_enemy(owner_car, car):
				continue
			var rel := car.global_position - global_position
			if Vector2(rel.x, rel.z).length() > 4.5:
				continue
			BattleFX.hurt(car, 6.0 * delta, owner_car, Vector3.ZERO, source)
			if int(_thrown.get(car, 0)) < now:
				_thrown[car] = now + 1500
				var out := Vector3(rel.x, 0, rel.z).normalized().rotated(Vector3.UP, 1.2)
				BattleFX.hurt(car, 8.0, owner_car, out * 14.0 + Vector3.UP * 16.0, source)


## (Nov 5) Shen's PUPPET MASTER: red strings from his car to up to three
## enemies within SHEN_RANGE; for SHEN_TIME they're dragged to spots behind
## him and take SHEN_DPS. Invincible cars shake the pull off.
class PuppetStrings:
	extends Node3D
	var owner_car: RCCar
	var _age := 0.0
	var _t := 0.0
	var _targets: Array = []
	var _lines: Array[MeshInstance3D] = []

	func _ready() -> void:
		var picks: Array = []
		for c in get_tree().get_nodes_in_group("battle_cars"):
			var o := c as RCCar
			if o == owner_car or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
				continue
			var d := o.global_position.distance_to(owner_car.global_position)
			if d <= SHEN_RANGE:
				picks.append([d, o])
		picks.sort_custom(func(a, b): return a[0] < b[0])
		var m := Weapons.lit(Color(0.95, 0.08, 0.12), 0.4, 3.0)
		for i in mini(picks.size(), SHEN_TARGETS):
			_targets.append(picks[i][1])
			var ln := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.04
			cy.bottom_radius = 0.04
			cy.height = 1.0
			cy.radial_segments = 6
			ln.mesh = cy
			ln.material_override = m
			ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(ln)
			_lines.append(ln)
		if _targets.is_empty():
			queue_free()

	func _physics_process(delta: float) -> void:
		_age += delta
		if _age > SHEN_TIME or not is_instance_valid(owner_car) or not BattleFX.is_alive(owner_car):
			queue_free()
			return
		global_position = owner_car.global_position
		var fwd := -owner_car.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
		var side := fwd.cross(Vector3.UP)
		_t -= delta
		var hit := _t <= 0.0
		if hit:
			_t = 0.5
		var from := owner_car.global_position + Vector3.UP * 1.6
		for i in _targets.size():
			var o: RCCar = _targets[i]
			var ln := _lines[i]
			if not is_instance_valid(o) or not BattleFX.is_alive(o):
				ln.visible = false
				continue
			var to := o.global_position + Vector3.UP * 0.8
			var v := to - from
			ln.visible = true
			ln.global_transform = Transform3D(Basis(), from + v * 0.5)
			if v.length() > 0.05:
				var y := v.normalized()
				var x := y.cross(Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT).normalized()
				ln.global_basis = Basis(x, y * v.length(), y.cross(x).normalized() * -1.0)
			var rig: BattleRig = o.battle
			if rig.invincible_left > 0.0:
				continue
			# Dragged to its own spot 7 m behind him, spread out.
			var spot := owner_car.global_position - fwd * 7.0 + side * (float(i) - 1.0) * 4.0
			var pull := spot - o.global_position
			pull.y = 0.0
			if pull.length() > 0.8:
				o.external_velocity = pull.normalized() * SHEN_PULL * clampf(pull.length() / 4.0, 0.3, 1.0) + owner_car.velocity * Vector3(1, 0, 1)
			if hit:
				BattleFX.hurt(o, SHEN_DPS * 0.5, owner_car, Vector3.ZERO, "strings")


## (Nov 5) Lucius & Jozi's CRESPOVILLE BLESSING: Ravel, Blobert and Tomee as
## glowing balls (pink, red and blue, green; Rauel: no Crespo art yet)
## circling the car for CRESPO_TIME. An enemy that touches one gets it
## stuck on; it flashes and blows up CRESPO_FUSE later for CRESPO_DAMAGE.
class CrespoOrbs:
	extends Node3D
	var owner_car: RCCar
	var _age := 0.0
	var _orbs: Array[Node3D] = []
	var _stuck := {}   # orb -> [car, fuse left]

	func _ready() -> void:
		for spec in [[Color(1.0, 0.45, 0.8)], [Color(0.95, 0.15, 0.15), Color(0.2, 0.4, 1.0)], [Color(0.35, 0.95, 0.35)]]:
			var orb := Node3D.new()
			for k in spec.size():
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.55
				sm.height = 1.1
				sm.radial_segments = 16
				sm.rings = 8
				if spec.size() == 2:
					sm.is_hemisphere = true
					sm.height = 0.55
					if k == 1:
						mi.rotation.x = PI   # (the blue half below the red)
				mi.mesh = sm
				mi.material_override = Weapons.lit(spec[k], 0.3, 1.2)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				orb.add_child(mi)
			var light := OmniLight3D.new()
			light.light_color = spec[0]
			light.light_energy = 1.2
			light.omni_range = 3.0
			orb.add_child(light)
			add_child(orb)
			_orbs.append(orb)

	func _physics_process(delta: float) -> void:
		_age += delta
		var alive := is_instance_valid(owner_car) and BattleFX.is_alive(owner_car)
		if alive:
			global_position = owner_car.global_position
		var free_left := 0
		for i in _orbs.size():
			var orb := _orbs[i]
			if not is_instance_valid(orb):
				continue
			if _stuck.has(orb):
				var st: Array = _stuck[orb]
				var o: RCCar = st[0]
				st[1] = float(st[1]) - delta
				if is_instance_valid(o):
					orb.global_position = o.global_position + Vector3.UP * 1.4
				orb.visible = fmod(float(st[1]), 0.2) > 0.08
				if float(st[1]) <= 0.0:
					_boom(orb, o)
				continue
			if _age > CRESPO_TIME or not alive:
				orb.queue_free()
				continue
			free_left += 1
			var a := _age * 2.6 + TAU * i / 3.0
			orb.global_position = owner_car.global_position + Vector3(cos(a) * CRESPO_ORBIT, 1.3 + sin(_age * 4.0 + i) * 0.2, sin(a) * CRESPO_ORBIT)
			for c in get_tree().get_nodes_in_group("battle_cars"):
				var e := c as RCCar
				if e == owner_car or not BattleFX.is_alive(e) or not BattleFX.is_enemy(owner_car, e):
					continue
				if e.global_position.distance_to(orb.global_position) <= CRESPO_TOUCH:
					_stuck[orb] = [e, CRESPO_FUSE]
					Weapons.play_at(get_parent(), e.global_position, "magnet_lock", 0.0)
					break
		if free_left == 0 and _stuck.is_empty() and (_age > CRESPO_TIME or not alive or _age > 0.1):
			queue_free()

	func _boom(orb: Node3D, o: RCCar) -> void:
		_stuck.erase(orb)
		var at := orb.global_position
		orb.queue_free()
		BattleFX.boom(get_parent(), at, 3.5)
		if is_instance_valid(o) and BattleFX.is_alive(o) and is_instance_valid(owner_car):
			BattleFX.hurt(o, CRESPO_DAMAGE, owner_car, Vector3.UP * 6.0, "crespo")

