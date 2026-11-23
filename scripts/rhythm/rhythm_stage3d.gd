class_name RhythmStage3D
extends Node3D
## Music Lounge's stage (Nov 1, 2026; the only one since Nov 2; Rauel: "a little stage over
## at Winona's cafe, Summers Brew ... the characters playing instruments
## (Lucius & Jozi: Lucius plays, Jozi dances)"). Built in code: the cafe (stage, counter, tables, warm lights),
## the band (TripoDancer models with Rauel's Mixamo instrument clips and
## the free instrument models, assets/models/instruments/), a slow camera.
## RhythmGame drives it with:
##   setup(chart, lead, picks)   who plays: the lead on guitar, three others
##   count_in() / update(t, delta, boost) / on_hit(combo) / on_miss(streak)
##   on_boost() / finish(won)
## The show around it (Nov 1, Rauel's "The Stage Comes Alive"): RhythmShow3D
## (camera director, mood lighting, beams, video wall, crowd, effects,
## crowd sounds, the opening and the ending).
## The band (the 3D cast has one playing loop per instrument, Oct 27): they
## play from the count-in; a cleared song ends with everyone dancing
## (instruments down), a failed one with them standing. No solos, misses or
## walk-ons yet.

const INSTR := "res://assets/models/instruments/%s.glb"
## The parts, in the order they're handed out (the lead plays the first).
const ROLES := ["guitar", "bass", "drums", "mic"]
## Each part's clip (instruments_mixamo.res) and where they stand (on the
## stage: x across, z towards the audience; the stage floor is FLOOR_Y).
const CLIP := {"guitar": "Guitar_Playing", "bass": "BASS_PLAYING", "drums": "Playing_Drums", "mic": "Microphone1"}
## (Out to the sides: the note highway covers the middle of the screen.)
const SLOT := {"guitar": Vector3(-1.95, 0, -3.3), "bass": Vector3(-3.45, 0, -4.0), "drums": Vector3(2.2, 0, -5.0), "mic": Vector3(3.65, 0, -3.4)}
## The clips' own tempo (a guess: one strum per beat at this tempo), so the
## band plays at the song's speed (TEST NEEDED by ear).
const CLIP_BPM := 110.0
const FLOOR_Y := 0.4
## The drummer and the kit stand on a riser, so they show over the drums.
const RISER := 0.45
const FEET := ["mixamorig_LeftToeBase", "mixamorig_RightToeBase", "mixamorig_LeftFoot", "mixamorig_RightFoot"]
## The drum kit model (real size): its stool's middle, its bass drum's
## middle, and the stool's seat height (metres, the model's own space).
const KIT_STOOL := Vector3(0.054, 0, 0.42)
const KIT_KICK := Vector3(0.27, 0, -0.4)
const KIT_SEAT_H := 0.39
## How far in front of the spine a guitar's or bass's body sits (metres).
const BODY_FRONT := 0.13
const DRUM_YAW := -0.6
## Stage and room (metres).
const ROOM := Rect2(-7.5, -6.5, 15.0, 13.0)   # x, z
const ROOM_H := 3.8
const STAGE := Rect2(-4.6, -6.5, 9.2, 3.9)    # x, z
## The camera: from the audience, drifting a little.
const CAM_FROM := Vector3(0.0, 1.6, 1.3)
const CAM_AT := Vector3(0.0, 1.25, -4.0)

var performers: Array = []     # [{"id", "role", "node", "dancer", "props": {}}]
var lead := ""
var chart: RhythmChart
var _cam: Camera3D
var _spots: Array[SpotLight3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _t := 0.0
var _boost := false
var _flash := 0.0
var _done := false
var _counted := false
var _mats := {}
## Screenshots: the camera stays where it's put.
var hold_camera := false:
	set(v):
		hold_camera = v
		if show:
			show.hold_camera = v
var show: RhythmShow3D
## (Nov 22, Rauel: design/nov22-lounge-stages.md) Which stage: RhythmVenue.LIST
## id. Set before setup(); defaults to the one picked last on this save.
var venue_id := ""
var venue: RhythmVenue
var song_time := 0.0   # (the song's clock, for the stages: update())
## Who plays what, set before the stage is built (role -> driver id), so a
## stage can build things for each player (the convoy's cars).
var lineup_plan := {}


static func is_available() -> bool:
	return ResourceLoader.exists(TripoDancer.INSTRUMENTS) and ResourceLoader.exists(INSTR % "guitar")


## Who can be in the band: drivers the player has, with a 3D model.
static func players() -> Array:
	var out: Array = []
	for d in Roster.DRIVERS:
		var id := str(d.id)
		if TripoDancer.has_model(id):
			out.append(id)
	return out


func setup(c: RhythmChart, lead_id := "", picks: Array = []) -> void:
	chart = c
	var pool := players()
	lead = lead_id if pool.has(lead_id) else (str(pool[0]) if not pool.is_empty() else "")
	var band: Array = [lead]
	for p in picks:
		if pool.has(str(p)) and not band.has(str(p)) and band.size() < ROLES.size():
			band.append(str(p))
	var rest := pool.filter(func(x): return not band.has(x))
	rest.shuffle()
	while band.size() < ROLES.size() and not rest.is_empty():
		band.append(rest.pop_front())
	for i in band.size():
		lineup_plan[ROLES[i]] = str(band[i])
	_build_venue()
	for i in band.size():
		_add_player(str(band[i]), ROLES[i])
	_cam = Camera3D.new()
	_cam.fov = 58.0
	add_child(_cam)
	_cam.look_at_from_position(CAM_FROM, CAM_AT)
	_cam.make_current()
	show = RhythmShow3D.new()
	show.name = "Show"
	add_child(show)
	show.setup(self, chart, _cam)


## The song list's backdrop (Nov 2): the cafe and its lights, nobody on
## stage, a few customers wandering (RhythmShow3D.idle), a slow camera.
## Drive it with update(t, delta, false).
func setup_idle() -> void:
	_build_venue()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.look_at_from_position(CAM_FROM, CAM_AT)
	_cam.make_current()
	show = RhythmShow3D.new()
	show.name = "Show"
	show.idle = true
	add_child(show)
	show.setup(self, null, _cam)


func ids() -> Array:
	return performers.map(func(p): return p.id)


func lineup() -> Dictionary:
	var out := {}
	for p in performers:
		out[p.role] = p.id
	return out


# ------------------------------------------------------------ the band
func _add_player(id: String, role: String) -> void:
	var slot: Vector3 = venue.slots.get(role, SLOT[role]) if venue else SLOT[role]
	var at: Vector3 = slot + Vector3(0, FLOOR_Y + (RISER if role == "drums" else 0.0), 0)
	var node := TripoDancer.make(id, 1.0)
	if node == null:
		return
	add_child(node)
	node.position = at
	# (The models' boxes don't follow the playing moves, so close shots
	# could cull a player who's plainly in view: a wide margin.)
	for m in node.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).extra_cull_margin = 2.0
	# (The drummer turned three-quarters to the middle, so they show past the kit.)
	# The player (the one with the instrument) and, for Lucius & Jozi, Jozi
	# dancing beside him (Rauel: "Lucius can play the instrument, Jozi dances").
	var dancer: TripoDancer = node as TripoDancer
	if dancer == null:
		var kids := node.get_children().filter(func(k): return k is TripoDancer)
		if kids.size() >= 2:
			dancer = kids[0]
			(kids[0] as Node3D).position = Vector3.ZERO
			var side := -1.0 if at.x < 0.0 else 1.0
			(kids[1] as Node3D).position = Vector3(side * 0.95, 0, 0.35)
			(kids[1] as TripoDancer).auto = true
	if dancer == null:
		return
	dancer.auto = false
	dancer.play_clip(CLIP[role], TripoDancer.INSTRUMENTS, 0.0)
	dancer.set_speed(_tempo_scale())
	var props := {}
	# (The instrument models are real size, for someone 1.75 m tall; the
	# players are toy size, so each instrument is scaled to its player.)
	var size := float(TripoDancer.HEIGHT_CM.get(dancer.driver_id, 170)) / 170.0 / 1.75
	match role:
		"guitar":
			props["guitar"] = _prop("guitar", size)
		"bass":
			props["bass"] = _prop("bass_guitar", size)
		"mic":
			props["mic"] = _prop("microphone", size)
		"drums":
			# The kit turned so the bass drum faces the crowd (Rauel: sitting
			# straight at the bass drum), its own stool under the drummer.
			var kit := _prop("drum_kit", size)
			kit.rotation.y = PI + DRUM_YAW
			kit.position = at - kit.basis * KIT_STOOL
			var kick: Vector3 = kit.position + kit.basis * KIT_KICK
			node.rotation.y = atan2(kick.x - at.x, kick.z - at.z)
			_box(Vector3(2.4, RISER, 2.3), Vector3(at.x, FLOOR_Y + RISER * 0.5, at.z + 0.35), _mat("riser", Color(0.16, 0.1, 0.07), 0.6))
			_box(Vector3(2.4, 0.05, 0.06), Vector3(at.x, FLOOR_Y + RISER - 0.02, at.z + 1.5), _mats["stage_edge"])
			props["kit"] = kit
			props["stick_l"] = _stick(size)
			props["stick_r"] = _stick(size)
	performers.append({"id": id, "role": role, "node": node, "dancer": dancer, "props": props, "size": size})


func _prop(model: String, size: float) -> Node3D:
	var n := (load(INSTR % model) as PackedScene).instantiate() as Node3D
	n.scale = Vector3.ONE * size
	add_child(n)
	return n


func _stick(size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.009
	c.bottom_radius = 0.012
	c.height = 0.41 * size / 0.555   # (a real stick, for a player Tabitha's height)
	c.top_radius *= size / 0.555
	c.bottom_radius *= size / 0.555
	m.mesh = c
	m.material_override = _mat("stick", Color(0.85, 0.72, 0.5), 0.6)
	add_child(m)
	return m


func _tempo_scale() -> float:
	var bpm := chart.bpm if chart and chart.bpm > 0.0 else CLIP_BPM
	# (Fast songs at half time.)
	while bpm > CLIP_BPM * 1.45:
		bpm *= 0.5
	return clampf(bpm / CLIP_BPM, 0.7, 1.35)


## Keeps the instruments in the players' hands each frame: a guitar's body
## at the strumming (right) hand with the neck towards the other hand, the
## mic in the hand nearer the face, the sticks along the forearms.
func _place_props() -> void:
	for p in performers:
		var d: TripoDancer = p.dancer
		var props: Dictionary = p.props
		if not is_instance_valid(d):
			continue
		var rh := d.bone_at("mixamorig_RightHand")
		var lh := d.bone_at("mixamorig_LeftHand")
		var face := (d.global_basis * Vector3.BACK).normalized()   # (the models face +z)
		face = Vector3(face.x, 0, face.z).normalized()
		for key in ["guitar", "bass"]:
			if not props.has(key):
				continue
			var g: Node3D = props[key]
			# The body sits on the front of the belly (Rauel: it went through
			# them): between the belly and the strumming hand, but pushed out
			# to BODY_FRONT in front of the spine, with the neck to the other hand.
			var spine := d.bone_at("mixamorig_Spine")
			if spine == Vector3.ZERO:
				continue
			var c0 := spine.lerp(rh, 0.4)
			var centre := c0 - face * face.dot(c0 - spine) + face * BODY_FRONT
			var neck := (lh - centre)
			if neck.length() < 0.05:
				continue
			neck = neck.normalized()
			var f := (face - neck * face.dot(neck)).normalized()
			var b: Basis
			var body_local: Vector3
			if key == "guitar":
				# (Its neck runs along -z, the body at z 0 to -0.37; thin in y.)
				b = Basis(f.cross(-neck), f, -neck)
				body_local = Vector3(0, 0, -0.2)
			else:
				# (The bass: the neck runs up +y, the body at the bottom; thin in z.)
				b = Basis(neck.cross(f), neck, f)
				body_local = Vector3(0, -0.32, 0)
			b = b.orthonormalized()
			var sz := float(p.size)
			g.global_transform = Transform3D(b.scaled(Vector3.ONE * sz), centre - b * body_local * sz)
		if props.has("mic"):
			var head := d.bone_at("mixamorig_Head")
			var hand := rh if rh.distance_to(head) < lh.distance_to(head) else lh
			# (Aimed at the mouth, just in front of the face, not the head bone
			# inside the neck.)
			var mouth := head + face * 0.08 + Vector3.UP * 0.03
			var up := (mouth - hand).normalized()
			if up.length() > 0.1:
				var side := up.cross(face).normalized()
				var mb := Basis(side, up, side.cross(up)).orthonormalized()
				(props.mic as Node3D).global_transform = Transform3D(mb.scaled(Vector3.ONE * float(p.size)), hand - up * 0.02)
		for k in [["stick_l", "mixamorig_LeftHand", "mixamorig_LeftForeArm"], ["stick_r", "mixamorig_RightHand", "mixamorig_RightForeArm"]]:
			if not props.has(k[0]):
				continue
			var hand := d.bone_at(k[1])
			var arm := d.bone_at(k[2])
			var dir := (hand - arm).normalized()
			if dir.length() < 0.1:
				continue
			var side := dir.cross(Vector3.UP).normalized()
			if side.length() < 0.1:
				side = Vector3.RIGHT
			var sb := Basis(side, dir, side.cross(dir)).orthonormalized()
			(props[k[0]] as Node3D).global_transform = Transform3D(sb, hand + dir * 0.14)
		# The drummer sits on the kit's stool: once, lift or lower them so
		# their hips settle on its top.
		if p.role == "drums" and not p.get("seated", false) and _t > 0.5:
			var hips := d.bone_at("mixamorig_Hips")
			if hips != Vector3.ZERO:
				p["seated"] = true
				var top := FLOOR_Y + RISER + KIT_SEAT_H * float(p.size)
				(p.node as Node3D).position.y += top + 0.03 - hips.y


# ------------------------------------------------------------ RhythmGame calls
func count_in() -> void:
	_counted = true


func on_hit(combo: int) -> void:
	if combo > 0 and combo % 25 == 0 and show:
		show.milestone(combo % 100 == 0)


func on_miss(_lost_streak: int) -> void:
	pass


func on_boost() -> void:
	if show:
		show.boost()


func finish(won: bool) -> void:
	_done = true
	if show:
		show.finish(won)
	for p in performers:
		var d: TripoDancer = p.dancer
		if not is_instance_valid(d):
			continue
		d.set_speed(1.0)
		if won:
			# Instruments down, everyone dances.
			for k in p.props:
				if k != "kit":
					(p.props[k] as Node3D).visible = false
			d.auto = true
			d._dance_next()
		else:
			d.play_clip(TripoDancer.IDLE, "", 0.5)


## Dancers (Jozi; everyone after a win) dance moves made for flat ground,
## and some dip their feet up to 13 cm into the stage (Rauel, Nov 2): when
## their lowest foot is under the floor, they're lifted by the difference,
## and settle back when it's clear. (Not the drummer, up on the riser.)
func _keep_feet_up() -> void:
	for p in performers:
		if p.role == "drums" or not is_instance_valid(p.node):
			continue
		for d in (p.node as Node3D).find_children("*", "TripoDancer", true, false):
			var dn := d as TripoDancer
			if not dn.auto:
				continue
			var low := INF
			for b in FEET:
				var at := dn.bone_at(b)
				if at != Vector3.ZERO:
					low = minf(low, at.y)
			if low == INF:
				continue
			# (Never lower than where they were put.)
			if not dn.has_meta("rest_y"):
				dn.set_meta("rest_y", dn.position.y)
			var rest: float = dn.get_meta("rest_y")
			if low < FLOOR_Y:
				dn.position.y += FLOOR_Y - low
			elif dn.position.y > rest:
				dn.position.y = maxf(dn.position.y - (low - FLOOR_Y), rest)


func update(song_t: float, delta: float, boost_on: bool) -> void:
	_t += delta
	_boost = boost_on
	if not _done:
		_place_props()
	_keep_feet_up()
	if show:
		show.update(song_t, delta, boost_on)
	# The string lights over the stage twinkle on the beat.
	var beat := 0.0
	if chart and chart.bpm > 0.0:
		beat = exp(-fposmod(song_t * chart.bpm / 60.0, 1.0) * 6.0)
	song_time = song_t
	if venue:
		venue.update(delta, beat, show.mood if show else 0.0, show._hype if show else 0.0, show.started if show else false)
	for bl in _bulbs:
		(bl.material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 + beat * 1.2


# ------------------------------------------------------------ the cafe
func _mat(key: String, c: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


func _box(size: Vector3, at: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation.y = rot_y
	add_child(m)
	return m


func _cyl(r: float, h: float, at: Vector3, mat: Material, r_top := -1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r_top < 0.0 else r_top
	c.height = h
	c.radial_segments = 20
	m.mesh = c
	m.material_override = mat
	m.position = at
	add_child(m)
	return m


## (Nov 22) Builds the picked stage (RhythmVenue), then the four front spots.
func _build_venue() -> void:
	if venue_id == "":
		venue_id = RhythmVenue.last_pick()
	venue = RhythmVenue.make(venue_id)
	venue.st = self
	_mat("stage_edge", Color(0.95, 0.75, 0.45), 0.4, 0.0, 1.2)   # (the drum riser's edge too)
	venue.build(self)
	_build_spots()


func _build_cafe() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.035, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.42, 0.33)
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	env.environment = e
	add_child(env)
	var wood := _mat("floor", Color(0.42, 0.26, 0.15), 0.7)
	var wall := _mat("wall", Color(0.72, 0.6, 0.47), 0.9)
	var brick := _mat("brick", Color(0.55, 0.27, 0.19), 0.95)
	var dark := _mat("dark_wood", Color(0.2, 0.12, 0.07), 0.6)
	var cx := ROOM.position.x + ROOM.size.x * 0.5
	var cz := ROOM.position.y + ROOM.size.y * 0.5
	# Floor, ceiling, walls.
	_box(Vector3(ROOM.size.x, 0.1, ROOM.size.y), Vector3(cx, -0.05, cz), wood)
	_box(Vector3(ROOM.size.x, 0.1, ROOM.size.y), Vector3(cx, ROOM_H + 0.05, cz), _mat("ceiling", Color(0.32, 0.22, 0.15), 0.9))
	_box(Vector3(ROOM.size.x, ROOM_H, 0.2), Vector3(cx, ROOM_H * 0.5, ROOM.position.y - 0.1), brick)
	_box(Vector3(0.2, ROOM_H, ROOM.size.y), Vector3(ROOM.position.x - 0.1, ROOM_H * 0.5, cz), wall)
	_box(Vector3(0.2, ROOM_H, ROOM.size.y), Vector3(ROOM.end.x + 0.1, ROOM_H * 0.5, cz), wall)
	_box(Vector3(ROOM.size.x, ROOM_H, 0.2), Vector3(cx, ROOM_H * 0.5, ROOM.end.y + 0.1), wall)
	# Ceiling beams.
	for k in 5:
		_box(Vector3(ROOM.size.x, 0.22, 0.2), Vector3(cx, ROOM_H - 0.11, ROOM.position.y + 1.5 + k * 2.6), dark)
	# Windows on the left wall: evening blue.
	for k in 3:
		_box(Vector3(0.05, 1.5, 1.6), Vector3(ROOM.position.x + 0.01, 1.7, -1.5 + k * 2.6), _mat("window", Color(0.12, 0.2, 0.42), 0.1, 0.0, 0.6))
		_box(Vector3(0.08, 1.65, 0.08), Vector3(ROOM.position.x + 0.03, 1.7, -1.5 + k * 2.6), dark)
	# The stage: a low wooden platform, a curtain behind, string lights.
	var sc := Vector3(STAGE.position.x + STAGE.size.x * 0.5, FLOOR_Y * 0.5, STAGE.position.y + STAGE.size.y * 0.5)
	_box(Vector3(STAGE.size.x, FLOOR_Y, STAGE.size.y), sc, _mat("stage", Color(0.3, 0.18, 0.1), 0.55))
	_box(Vector3(STAGE.size.x, 0.06, 0.08), Vector3(sc.x, FLOOR_Y - 0.03, STAGE.end.y), _mat("stage_edge", Color(0.95, 0.75, 0.45), 0.4, 0.0, 1.2))
	var curtain := _mat("curtain", Color(0.42, 0.06, 0.08), 0.95)
	for k in 12:
		_box(Vector3(0.78, ROOM_H - 0.3, 0.12), Vector3(STAGE.position.x + 0.38 + k * 0.77, (ROOM_H - 0.3) * 0.5, ROOM.position.y + 0.12 + (k % 2) * 0.08), curtain)
	var bulb := _mat("bulb", Color(1.0, 0.8, 0.45), 0.3, 0.0, 2.5)
	for k in 18:
		var x := STAGE.position.x + 0.3 + k * (STAGE.size.x - 0.6) / 17.0
		var sag := sin(float(k) / 17.0 * PI) * 0.35
		var bl := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.05
		s.height = 0.1
		bl.mesh = s
		bl.material_override = bulb
		bl.position = Vector3(x, ROOM_H - 0.45 - sag, STAGE.end.y - 0.15)
		add_child(bl)
		_bulbs.append(bl)
	# The counter on the right: wood front, a top, an espresso machine,
	# a pastry case, mugs; a blank board above (no words).
	var cz2 := -0.4
	_box(Vector3(1.0, 1.05, 5.5), Vector3(ROOM.end.x - 1.2, 0.52, cz2), dark)
	_box(Vector3(1.2, 0.06, 5.7), Vector3(ROOM.end.x - 1.2, 1.08, cz2), _mat("counter_top", Color(0.85, 0.8, 0.72), 0.3))
	var chrome := _mat("chrome", Color(0.8, 0.8, 0.82), 0.2, 0.9)
	_box(Vector3(0.6, 0.5, 0.75), Vector3(ROOM.end.x - 1.3, 1.36, cz2 - 1.6), chrome)
	_box(Vector3(0.55, 0.42, 1.1), Vector3(ROOM.end.x - 1.25, 1.32, cz2 + 0.8), _mat("glass", Color(0.8, 0.9, 0.95, 0.35), 0.05))
	(_mats["glass"] as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for k in 4:
		_box(Vector3(0.14, 0.1, 0.14), Vector3(ROOM.end.x - 1.25, 1.15, cz2 + 0.45 + k * 0.22), _mat("pastry", Color(0.85, 0.55, 0.25), 0.8))
	_box(Vector3(0.06, 1.0, 2.2), Vector3(ROOM.end.x + 0.02, 2.4, cz2), _mat("board", Color(0.08, 0.1, 0.09), 0.9))
	var mug := _mat("mug", Color(0.95, 0.93, 0.88), 0.4)
	for k in 5:
		_cyl(0.045, 0.1, Vector3(ROOM.end.x - 1.0, 1.16, cz2 - 0.6 + k * 0.18), mug)
	# Tables and chairs for the audience.
	var table := _mat("table", Color(0.35, 0.22, 0.13), 0.5)
	var chair := _mat("chair", Color(0.25, 0.32, 0.22), 0.7)
	# (Behind the crowd standing at the stage.)
	for spot in [Vector3(-4.8, 0, 3.4), Vector3(-1.9, 0, 3.9), Vector3(1.6, 0, 3.7), Vector3(4.7, 0, 3.2), Vector3(-3.4, 0, 5.4), Vector3(3.1, 0, 5.5)]:
		_cyl(0.42, 0.04, spot + Vector3(0, 0.76, 0), table)
		_cyl(0.05, 0.74, spot + Vector3(0, 0.37, 0), dark)
		_cyl(0.06, 0.1, spot + Vector3(0, 0.83, 0), mug)
		for a in [0.6, 2.6, 4.4]:
			var o := Vector3(cos(a), 0, sin(a)) * 0.7
			_box(Vector3(0.4, 0.05, 0.4), spot + o + Vector3(0, 0.46, 0), chair)
			_box(Vector3(0.05, 0.45, 0.05), spot + o + Vector3(0, 0.22, 0), dark)
	# Plants in the corners.
	var leaf := _mat("plant", Color(0.2, 0.42, 0.18), 0.8)
	for p in [Vector3(ROOM.position.x + 0.6, 0, ROOM.position.y + 4.6), Vector3(ROOM.end.x - 0.6, 0, ROOM.position.y + 0.8), Vector3(ROOM.position.x + 0.7, 0, ROOM.end.y - 0.7)]:
		_cyl(0.28, 0.5, p + Vector3(0, 0.25, 0), _mat("pot", Color(0.6, 0.32, 0.2), 0.8), 0.32)
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.0
		ball.mesh = sm
		ball.material_override = leaf
		ball.position = p + Vector3(0, 1.05, 0)
		add_child(ball)


func _build_cafe_lamps() -> void:
	# Warm pendant lamps over the room.
	var shade := _mat("lamp", Color(1.0, 0.75, 0.4), 0.5, 0.0, 1.4)
	for p in [Vector3(-4.0, 0, 1.5), Vector3(0.0, 0, 2.5), Vector3(4.0, 0, 1.5), Vector3(-2.0, 0, 5.0), Vector3(2.5, 0, 5.0)]:
		_cyl(0.13, 0.14, p + Vector3(0, ROOM_H - 0.35, 0), shade, 0.05)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.78, 0.5)
		o.light_energy = 1.4
		o.omni_range = 5.5
		o.position = p + Vector3(0, ROOM_H - 0.55, 0)
		add_child(o)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 20, 0)
	fill.light_energy = 0.25
	fill.light_color = Color(1.0, 0.85, 0.7)
	add_child(fill)


## Stage spots from the front, on the band (every stage).
func _build_spots() -> void:
	var h := venue.spot_height if venue else ROOM_H - 0.3
	for i in 4:
		var s := SpotLight3D.new()
		var x := -3.0 + i * 2.0
		s.position = Vector3(x, h, venue.spot_z if venue else -1.6)
		add_child(s)
		s.basis = Basis.looking_at(Vector3(x * 0.8, FLOOR_Y + 1.0, -4.2) - s.position)
		s.spot_range = 7.0 + maxf(h - 3.5, 0.0) * 1.5
		s.spot_angle = 26.0
		s.light_energy = 3.2
		s.light_color = Color(1.0, 0.82, 0.6)
		s.shadow_enabled = i == 1
		_spots.append(s)
