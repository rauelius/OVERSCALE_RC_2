class_name Weapons
extends RefCounted
## Items you pick up from item boxes, and what happens when you use them.
##   dart    — Foam Dart: fires straight ahead, bounces off walls (up to 7
##             times, then it's gone) and spins out the car it hits.
##   balloon — Water Balloon: lobbed forward; bursts into a slippery puddle,
##             or soaks a car directly (spin out).
##   shield  — Bubble Shield: blocks the next hit, for a while.
##   gum     — Gum Drops: three trail behind you (they stop darts and
##             balloons, and gum up cars that run into them); use again to
##             throw one ahead or (holding down) drop one behind (GumDrop).
##             Replaced the Magnet (Oct 8).
## The dart fires ahead (hold down, aim_back, to fire it backward); since
## Oct 8 balloons and gum drops drop behind you by default, and you hold up
## (aim_ahead) to throw them ahead.
##   top     — Top of Doom: a spinning top that hunts down the car ahead of
##             you (held down: the car behind) along the track (TopOfDoom).
##   surge   — Battery Surge: a fresh battery. Faster than boost for a few
##             seconds, full meter, and any car you touch gets zapped.
##   sus     — Track-Sus: invincibility. A fedora, a red-then-gold glow,
##             perfect handling and huge top speed for 20 s; cars you run
##             into are knocked out (+2 s each) (RCCar.start_track_sus).
##   drone   — Drone Attack: a drone flies to the leader and knocks them into
##             a spin; the fuller your boost meter, the longer (DroneAttack).
##   slam    — Seismic Slam (Oct 8, from Battlesville): hop and slam; every
##             car close round you spins out and is shoved away (SeismicSlam).
##   tornado — Tornado (Oct 8, from Battlesville): a twister down the track
##             ahead that throws up every car it meets (RaceTornado).
##   (Nov 18, Phase 5 batch 1; races, offline only for now)
##   dart3     — Triple Foam Dart: three darts circle you (OrbitItems); fire
##               them one by one; the unshot ones guard you.
##   top3      — Triple Top of Doom: three small tops circle you; each one
##               sent off goes full size and hunts.
##   espresso  — Espresso Shot: full boost meter and a speed-pad boost.
##   espresso3 — Espresso Shot x3: three mugs circle you; each use is a shot.
## Who gets what depends on your place: the further back, the better.

const NAMES := {"dart": "FOAM DART", "balloon": "WATER BALLOON", "shield": "SHIELD",
		"gum": "GUM DROPS", "top": "TOP OF DOOM", "surge": "BATTERY SURGE", "drone": "DRONE ATTACK", "sus": "TRACK-SUS", "slam": "SEISMIC SLAM", "tornado": "TORNADO", "combs": "HONEYCOMBS x5",
		"gum1": "GUMDROP", "gold": "GOLDEN ESPRESSO SHOT",
		"dart3": "TRIPLE FOAM DART", "top3": "TRIPLE TOP OF DOOM", "espresso": "ESPRESSO SHOT", "espresso3": "ESPRESSO SHOT x3",
		"cold": "COLD SHOT", "coffee": "BLACK-COFFEE", "bomb": "DA BOMB", "wrench": "WRENCHING IT",
		"hammer": "HAMMER OF TYRONE", "bee": "BEES KNEES", "robe": "OH ROB-E",
		"spot": "SPOTLIGHT SHY", "spring": "SPRINGY"}
const COLORS := {"dart": Color(1.0, 0.55, 0.15), "balloon": Color(0.3, 0.65, 1.0), "shield": Color(0.45, 1.0, 0.85),
		"gum": Color(1.0, 0.35, 0.55), "top": Color(0.95, 0.2, 0.25), "surge": Color(0.55, 0.8, 1.0), "drone": Color(1.0, 0.45, 0.2), "sus": Color(1.0, 0.78, 0.2), "slam": Color(1.0, 0.6, 0.2), "tornado": Color(0.7, 0.8, 0.95), "combs": Color(1.0, 0.78, 0.2),
		"gum1": Color(1.0, 0.35, 0.55), "gold": Color(1.0, 0.8, 0.2),
		"dart3": Color(1.0, 0.55, 0.15), "top3": Color(0.95, 0.2, 0.25), "espresso": Color(0.75, 0.5, 0.3), "espresso3": Color(0.75, 0.5, 0.3),
		"cold": Color(0.7, 0.9, 1.0), "coffee": Color(0.35, 0.2, 0.1), "bomb": Color(0.85, 0.1, 0.2), "wrench": Color(0.8, 0.82, 0.86),
		"hammer": Color(0.75, 0.5, 0.3), "bee": Color(1.0, 0.82, 0.15), "robe": Color(0.55, 0.85, 1.0),
		"spot": Color(1.0, 0.97, 0.75), "spring": Color(0.7, 0.75, 0.8)}


## Pick an item for a car in `place` (1 = leading) out of `total` cars.
## (Nov 18, Rauel, for testing) Every item has the same chance, whatever
## your place. Set false to go back to the place-based odds below.
const EQUAL_ODDS := false   # (Rauel, Nov 18 evening: his odds table now, ItemOdds)
const NEW_ITEMS := ["dart3", "top3", "espresso", "espresso3", "cold", "coffee", "bomb", "wrench", "hammer", "bee", "robe", "spot", "spring"]


static func roll(place: int, total: int, car: RCCar = null) -> String:
	if OS.has_environment("FORCE_ITEM"):   # (tests: FORCE_ITEM=slam,tornado)
		return Array(OS.get_environment("FORCE_ITEM").split(",")).pick_random()
	if not EQUAL_ODDS:
		return ItemOdds.pick(place, total, car)   # (Nov 18 evening: by tier, gap and time; Nov 19: online too)
	var back := 0.0 if total <= 1 else float(place - 1) / float(total - 1)   # 0 = leader, 1 = last
	var weights := {
		"shield": lerpf(0.5, 0.08, back),
		"dart": lerpf(0.45, 0.3, back),
		"balloon": lerpf(0.05, 0.3, back),
		"gum": lerpf(0.14, 0.2, back),
		"surge": lerpf(0.0, 0.16, back),
		"top": lerpf(0.03, 0.14, back),
		# The drone: 5th place or worse only, and 30% rarer than it was (Oct 8).
		"drone": 0.0 if place < 5 else lerpf(0.0, 0.12, back) * 0.7,
		"sus": 0.0 if back < 0.45 else lerpf(0.0, 0.09, back),    # rare, way back only
		# From Battlesville (Oct 8): the slam mid-pack (where you get boxed
		# in), the tornado from the back half.
		"slam": lerpf(0.04, 0.1, back) if back > 0.1 else 0.02,
		"tornado": 0.0 if back < 0.3 else lerpf(0.0, 0.1, back),
		# (Nov 17, Rauel) Five honeycombs at once.
		"combs": 0.16,
	}
	# (Nov 18, Rauel: Phase 5 batch 1; offline races only for now)
	if not _online():
		weights["dart3"] = 0.12 * clampf(1.0 - absf(back - 0.5) * 2.0, 0.0, 1.0)   # mid-pack, uncommon
		weights["top3"] = 0.0 if back < 0.3 else lerpf(0.0, 0.1, back)            # rare, back of the pack
		weights["espresso"] = lerpf(0.0, 0.16, back)                               # like Battery Surge
		weights["espresso3"] = lerpf(0.0, 0.16, back)
		# (Nov 18) Phase 5 batch 2.
		for k in ["cold", "coffee", "bomb", "wrench", "hammer", "bee", "robe", "spot", "spring"]:
			weights[k] = 0.12
	if EQUAL_ODDS:
		# (Rauel, Nov 18) The new Phase 5 items twice as likely as the others.
		for k in weights:
			weights[k] = 2.0 if NEW_ITEMS.has(k) else 1.0
	var sum := 0.0
	for k in weights:
		sum += weights[k]
	var pick := randf() * sum
	for k in weights:
		pick -= weights[k]
		if pick <= 0.0:
			return k
	return "dart"


static func _online() -> bool:
	var n := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Net")
	return n != null and n.racing()


## Online: the car a drone or top goes after when another computer's car
## used it (so it chases the same car everywhere). Set only during use().
static var forced_target: RCCar = null
## (Nov 19) Online: Oh Rob-E goes for combs (no one ahead held an item when
## it was used on the other computer).
static var forced_combs := false


## Use the car's item. `aim` (online, a car another computer drives): 1 =
## backward, 0 = forward, -1 = read this car's stick.
static func use(car: RCCar, aim := -1) -> void:
	var item := car.item
	if item == "" or car.shrink_left > 0.0:
		return
	if item == "spring" and not car.is_on_floor():
		return
	var back := car.aiming_back()
	if item == "balloon" or item == "gum" or item == "gum1" or item == "bomb":
		back = not car.aiming_ahead()   # (these drop behind you unless you hold up)
	if item == "coffee":
		back = false   # (forward only)
	if aim >= 0:
		back = aim == 1
	elif not car.net_puppet:
		NetRace.item_used(car, item, back)   # (online: the other computers do the same)
	if OrbitItems.KINDS.has(item):
		# (Nov 18) One of the circling three. The item stays till the last.
		if car.orbit and is_instance_valid(car.orbit):
			car.orbit.use_one(back)
			car.item_used.emit(item + ("_back" if back else ""))
		else:
			car.set_item("")
		return
	if item == "wrench":
		# (Nov 18) Wrenching It: 7.5 s from the first throw, one per tap (the
		# item goes when the time's up: RCCar._update_weapons).
		if car.throw_wrench():
			car.item_used.emit("wrench")
		return
	if item == "gold":
		# (Nov 18) Golden Espresso Shot: ~7.5 s of unlimited espresso boosts
		# from the first use, one per tap (the item goes when the time's up:
		# RCCar._update_weapons).
		if car.golden_shot():
			car.item_used.emit("gold")
		return
	if item == "gum" or item == "gum1":
		# First use: they pop out behind (three; the single Gumdrop: one).
		# Then one per use, until none are left.
		if car.gum_drops.is_empty():
			GumDrop.deploy(car, 1 if item == "gum1" else GumDrop.COUNT)
			car.item_used.emit("gum_out")
			return
		GumDrop.use_one(car, back)
		car.item_used.emit("gum" + ("_back" if back else ""))
		if car.gum_drops.is_empty():
			car.set_item("")
		return
	car.set_item("")
	car.item_used.emit(item + ("_back" if back else ""))
	var world := car.get_parent()
	match item:
		"dart":
			var dart := FoamDart.new()
			world.add_child(dart)
			dart.launch(car, back)
			play_at(world, car.global_position, "dart_fire", -2.0)
		"cold":
			var snow := ColdShot.new()
			world.add_child(snow)
			snow.launch(car, back)
			play_at(world, car.global_position, "dart_fire", -2.0)
		"coffee":
			var blob := CoffeeBlob.new()
			world.add_child(blob)
			blob.launch(car, false)
			play_at(world, car.global_position, "balloon_throw", -2.0)
		"hammer":
			var hw := HammerWave.new()
			world.add_child(hw)
			hw.launch(car)
		"bee":
			BeeRide.start(car)
		"spot":
			spotlight(car)
		"spring":
			if car.spring_jump(20.0):
				spring_coil(car)
		"robe":
			var rob := RobE.new()
			world.add_child(rob)
			rob.launch(car)
		"bomb":
			var bomb := DaBomb.new()
			world.add_child(bomb)
			bomb.launch(car, not back)
		"balloon":
			var balloon := WaterBalloon.new()
			world.add_child(balloon)
			balloon.launch(car, back)
			play_at(world, car.global_position, "balloon_throw", -2.0)
		"combs":
			car.add_combs(5)   # (Nov 17: five honeycombs)
			car.boost = minf(car.boost + 10.0, 100.0)   # (Nov 28, Rauel Q12: +10% boost too)
			_comb_burst(car)
		"shield":
			car.raise_shield()
		"surge":
			car.start_surge()
		"espresso":
			espresso_shot(car)
		"sus":
			car.start_track_sus()
		"top":
			var top := TopOfDoom.new()
			world.add_child(top)
			top.launch(car, back)
		"slam":
			var slam := SeismicSlam.new()
			world.add_child(slam)
			slam.launch(car)
		"tornado":
			var tw := RaceTornado.new()
			world.add_child(tw)
			tw.launch(car)
			play_at(world, car.global_position, "hammer_wind", -2.0)
		"drone":
			var drone := DroneAttack.new()
			world.add_child(drone)
			drone.launch(car)
			play_at(world, car.global_position, "drone_launch", -1.0)


## Can this car use its item right now? (A drone needs someone to chase.)
## A golden sparkle around a car taking five honeycombs (and the ding).
static func _comb_burst(car: RCCar) -> void:
	var p := puffs(Color(1.0, 0.8, 0.2, 0.9), 18, 0.5, 0.35)
	p.one_shot = true
	p.explosiveness = 0.9
	car.get_parent().add_child(p)
	p.global_position = car.global_position + Vector3.UP * 0.7
	p.emitting = true
	p.finished.connect(p.queue_free)
	var snd := AudioStreamPlayer3D.new()
	snd.stream = Honeycomb._ding_wav()
	snd.bus = &"SFX"
	p.add_child(snd)
	snd.play()


static func can_use(car: RCCar) -> bool:
	if car.shrink_left > 0.0:
		return false   # (Spotlight Shy: no items while small)
	if car.use_lock > 0.0:
		return false   # (Nov 29: just after a wrench or gold ran out)
	if car.item == "spring":
		return car.is_on_floor()   # (Springy: only from the ground)
	if car.item == "drone":
		return DroneAttack.pick_target(car) != null
	return car.item != ""


## True if nothing solid is between two cars.
static func clear_view(a: RCCar, b: RCCar) -> bool:
	var from := a.global_position + a.global_basis.y * 0.6
	var to := b.global_position + b.global_basis.y * 0.6
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [a.get_rid(), b.get_rid()]
	return a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Every car in the scene (player and AI).
## (Nov 18) The racer ahead of `from` (Black-Coffee homes in on it): the
## nearest car in front, within `reach` metres.
static func racer_ahead(from: RCCar, reach: float) -> RCCar:
	var best: RCCar = null
	var bd := reach
	var fwd := -from.global_basis.z
	for c in cars(from.get_tree()):
		var o := c as RCCar
		if o == from:
			continue
		var rel := o.global_position - from.global_position
		var d := rel.length()
		if d < bd and rel.normalized().dot(fwd) > 0.35:
			bd = d
			best = o
	return best


static func cars(tree: SceneTree) -> Array[Node]:
	return tree.get_nodes_in_group("cars")


## A one-shot sound at a spot in the world.
static func play_at(parent: Node, pos: Vector3, sound: String, db := 0.0) -> void:
	var path := SfxPath.sfx(sound)
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.bus = "SFX"
	p.volume_db = db
	p.unit_size = 25.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


static func flat_material(color: Color, alpha := 1.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = 0.45
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## The player's current lap (1 if there's no race running): track hazards
## use it to get wilder each lap.
static func race_lap(tree: SceneTree) -> int:
	var rm := tree.get_first_node_in_group("race_manager")
	if rm == null:
		return 1
	return maxi(int(rm.get("lap")), 1)


## A plain glowing/unshaded or lit material.
static func lit(color: Color, rough := 0.8, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## Puff particles (dust, steam, smoke): a soft sphere that grows and fades.
static func puffs(color: Color, amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Rauel's smoke puff (Oct 11) on camera-facing quads, turned at random;
	# hot colours (fire bursts, sparks) get his flame puff instead.
	var hot := color.r > 0.85 and color.b < 0.55 and color.g > 0.3
	var t := VFX.tex("flame_puff_1" if hot else "smoke_puff")
	if t:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * 2.6
		m.albedo_texture = t
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.disable_receive_shadows = true
		if hot:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.material = m
		p.mesh = q
		p.angle_min = 0.0
		p.angle_max = 360.0
	else:
		var s := SphereMesh.new()
		s.radius = size
		s.height = size * 2.0
		s.radial_segments = 8
		s.rings = 4
		s.material = m
		p.mesh = s
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.85))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = grow
	return p


# --- (Nov 18, Rauel's Phase 5) Espresso Shot -------------------------------
const MUG := "res://assets/models/weapons/coffee_mug.glb"
static var _sip: AudioStreamWAV


## Full boost meter and a speed-pad boost, with flames, a brown steam puff,
## a mug that pops up over the car and shrinks away, and a sip.
static func espresso_shot(car: RCCar) -> void:
	car.espresso()
	var world := car.get_parent()
	var steam := puffs(Color(0.55, 0.36, 0.22, 0.75), 26, 0.9, 0.45)
	steam.one_shot = true
	steam.explosiveness = 0.8
	steam.direction = Vector3.UP
	steam.spread = 50.0
	steam.initial_velocity_min = 1.5
	steam.initial_velocity_max = 3.5
	car.add_child(steam)
	steam.position = Vector3(0, 0.9, 0)
	steam.emitting = true
	steam.finished.connect(steam.queue_free)
	var mug := mug_model(0.7)
	car.add_child(mug)
	mug.position = Vector3(0, 0.9, 0)
	mug.scale = Vector3.ONE * 0.01
	var tw := mug.create_tween()
	tw.tween_property(mug, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mug, "position:y", 1.6, 0.35)
	tw.tween_interval(0.25)
	tw.tween_property(mug, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(mug.queue_free)
	var snd := AudioStreamPlayer3D.new()
	snd.stream = _sip_wav()
	snd.bus = &"SFX"
	snd.unit_size = 25.0
	car.add_child(snd)
	snd.finished.connect(snd.queue_free)
	snd.play()


## Rauel's coffee mug, its longest side `size` metres.
static func mug_model(size: float) -> Node3D:
	return model_sized(MUG, size)


## Any model, its longest side `size` metres, centred.
static func model_sized(path: String, size: float) -> Node3D:
	var holder := Node3D.new()
	var scene := load(path) as PackedScene
	if scene == null:
		return holder
	var inner := Node3D.new()
	holder.add_child(inner)
	var m := scene.instantiate() as Node3D
	inner.add_child(m)
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = _rel(mi as Node3D, inner) * (mi as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if longest > 0.0:
		var k := size / longest
		inner.scale = Vector3.ONE * k
		inner.position = -box.get_center() * k
	return holder


static func _rel(n: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != top:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## A sip and a hiss, made in code: a short slurp (filtered noise sweeping up)
## then a soft steamy hiss.
static func _sip_wav() -> AudioStreamWAV:
	if _sip:
		return _sip
	var rate := 44100
	var n := int(rate * 0.7)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var t := float(i) / rate
		var noise := rng.randf_range(-1.0, 1.0)
		# Slurp (0-0.32 s): a band of noise sweeping up, wobbling.
		var v := 0.0
		if t < 0.32:
			var cut := 0.05 + 0.25 * (t / 0.32) + 0.05 * sin(TAU * 18.0 * t)
			lp += (noise - lp) * cut
			lp2 += (lp - lp2) * cut
			var env := minf(t * 40.0, 1.0) * (1.0 - smoothstep(0.24, 0.32, t))
			v += (lp - lp2) * 3.2 * env
		# Hiss (0.25-0.7 s): bright, soft, fading.
		if t > 0.25:
			var e2 := smoothstep(0.25, 0.32, t) * (1.0 - smoothstep(0.4, 0.7, t))
			v += noise * 0.16 * e2
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	_sip = AudioStreamWAV.new()
	_sip.format = AudioStreamWAV.FORMAT_16_BITS
	_sip.mix_rate = rate
	_sip.data = data
	return _sip


## A sound made in code, at a spot.
static func play_stream(parent: Node, pos: Vector3, stream: AudioStream, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = db
	p.unit_size = 25.0
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


# --- (Nov 18, Rauel's Phase 5, last batch) ----------------------------------
static var _click_hum: AudioStreamWAV
static var _boing: AudioStreamWAV
static var _squish: AudioStreamWAV


## SPOTLIGHT SHY: a sky-wide white flash (every player's screen flashes and
## fades) with a huge light-switch click and hum, and every other racer,
## anywhere, shrinks to 1/3 size and speed for 5 s (RCCar.shrink_down:
## items lost, steer and drift only; the bee, Battery Surge and Track-Sus
## are safe; nothing else stops it).
static func spotlight(car: RCCar) -> void:
	var tree := car.get_tree()
	for c in cars(tree):
		var o := c as RCCar
		if o != car:
			o.shrink_down(5.0)
	var rm := tree.get_first_node_in_group("race_manager")
	if rm:
		for h in rm.get("humans"):
			var hud = h.get("hud")
			if hud and hud.has_method("white_flash"):
				hud.white_flash(0.55 if h.car == car else 0.95)
	var p := AudioStreamPlayer.new()
	p.stream = _click_hum_wav()
	p.bus = &"SFX"
	tree.root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## SPRINGY: a big metal coil pops out under the car where it jumped, then
## shrinks away, with a cartoon boing.
static func spring_coil(car: RCCar) -> void:
	var world := car.get_parent()
	var root := Node3D.new()
	world.add_child(root)
	root.global_transform = Transform3D(car.global_basis, car.global_position)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.78, 0.8, 0.85)
	metal.metallic = 0.9
	metal.roughness = 0.25
	var coil := Node3D.new()
	root.add_child(coil)
	var r := car.model_length * 0.32
	for i in 7:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = r * 0.82
		t.outer_radius = r
		ring.mesh = t
		ring.material_override = metal
		ring.position.y = 0.18 + i * 0.22
		ring.rotation.x = 0.12 if i % 2 == 0 else -0.12   # (a coil's lean)
		coil.add_child(ring)
	coil.scale = Vector3(1.0, 0.05, 1.0)
	var tw := root.create_tween()
	tw.tween_property(coil, "scale", Vector3(1.0, 1.25, 1.0), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(coil, "scale", Vector3(1.0, 1.0, 1.0), 0.12)
	tw.tween_interval(0.25)
	tw.tween_property(coil, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(root.queue_free)
	play_stream(world, car.global_position, _boing_wav(), 2.0)


static func _wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


## A huge light switch: a sharp click and thump, then an electric hum fading.
static func _click_hum_wav() -> AudioStreamWAV:
	if _click_hum:
		return _click_hum
	var rate := 22050
	var n := int(rate * 1.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		if t < 0.03:
			v += rng.randf_range(-1.0, 1.0) * (1.0 - t / 0.03) * 0.9   # click
		if t < 0.25:
			v += sin(TAU * 70.0 * t) * exp(-t * 18.0) * 0.8           # thump
		if t > 0.02:
			var e := minf((t - 0.02) * 10.0, 1.0) * exp(-(t - 0.02) * 1.6)
			v += (sin(TAU * 120.0 * t) * 0.35 + sin(TAU * 240.0 * t) * 0.18 + sin(TAU * 360.0 * t) * 0.08) * e
		out[i] = v
	_click_hum = _wav(out, rate)
	return _click_hum


## A cartoon boing: a tone sweeping up with a wobble that dies away.
static func _boing_wav() -> AudioStreamWAV:
	if _boing:
		return _boing
	var rate := 22050
	var n := int(rate * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var f := 160.0 + 380.0 * (1.0 - exp(-t * 9.0)) + sin(TAU * 14.0 * t) * 70.0 * exp(-t * 4.0)
		ph += f / rate
		out[i] = sin(TAU * ph) * exp(-t * 4.5) * 0.85
	_boing = _wav(out, rate)
	return _boing


## A squish: a wet, falling blurt.
static func squish_wav() -> AudioStreamWAV:
	if _squish:
		return _squish
	var rate := 22050
	var n := int(rate * 0.35)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var cut := 0.35 * exp(-t * 6.0) + 0.03
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cut
		ph += (220.0 * exp(-t * 5.0) + 60.0) / rate
		out[i] = (lp * 2.2 + sin(TAU * ph) * 0.5) * minf(t * 60.0, 1.0) * exp(-t * 7.0)
	_squish = _wav(out, rate)
	return _squish
