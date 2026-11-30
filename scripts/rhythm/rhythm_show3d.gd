class_name RhythmShow3D
extends Node3D
## The show around the 3D Summers Brew stage (Nov 1, 2026; Rauel's "The
## Stage Comes Alive", kept at cafe size): a concert-film camera director,
## lights that follow the song's mood with moving beams through haze and
## backlights, a video wall and chasing edge lights, sparks and flashes on
## the big moments, a small cafe crowd that hops, wanders and cheers, and an opening
## and an ending. RhythmStage3D builds the cafe and the band and drives this
## from RhythmGame's calls.
##
## The mood: how busy the chart is right here (notes a second around now)
## sets the colours (quiet: blues and violets; loud: pinks, reds, golds),
## how hard the beams sweep, and how wild the crowd gets.
## The camera: a shot per musical phrase (CUT_BEATS), from a list of kinds
## (SHOTS): wide, a sweep over the crowd, tracking along the band, high,
## from behind the band out over the crowd, push-ins and pull-backs, and a
## close shot of one player at a time (the singer at the mic, the lead with
## the guitar across them, the bass from low, the drummer through the kit),
## framed to the side so the note highway in the middle doesn't hide them.

## Beats per shot (one musical phrase: 4 bars), and the shot lengths it may
## stretch to.
const CUT_BEATS := 16.0
const SHOT_MIN := 4.5
const SHOT_MAX := 9.0
## The shot order (repeating, a little shuffled): "solo" picks the next player.
const SHOTS := ["sweep", "solo", "group_in", "solo", "track", "high", "solo", "behind", "solo", "pull_out"]
## Notes a second for full mood (1.0).
const BUSY_NPS := 6.0
const COOL := [Color(0.25, 0.35, 1.0), Color(0.55, 0.3, 1.0), Color(0.2, 0.7, 0.95)]
const HOT := [Color(1.0, 0.25, 0.6), Color(1.0, 0.2, 0.15), Color(1.0, 0.72, 0.2)]
const SFX_BUS := "MusicModeSfx"

var stage: Node3D            # the RhythmStage3D
var cam: Camera3D
var chart: RhythmChart
var hold_camera := false
var mood := 0.0               # 0 quiet - 1 loud (smoothed)
var started := false          # the song's under way (after the count-in)
var ending := false

var _note_t := PackedFloat32Array()
var _t := 0.0
var _shot := {}               # {"kind", "from", "to", "at_from", "at_to", "fov", "len", "t", "who"}
var _shot_i := -1
var _solo_i := 0
var _beams: Array = []        # [{"light": SpotLight3D, "cone": MeshInstance3D, "phase": float}]
var _backs: Array[SpotLight3D] = []
var _screen_mat: ShaderMaterial
var _strip_mats: Array[ShaderMaterial] = []
var _crowd_mat: ShaderMaterial
var _crowd: MultiMeshInstance3D
var _flash_light: OmniLight3D
var _flash := 0.0
var _hype := 0.0
var _shake := 0.0
var _motes: CPUParticles3D
var _murmur: AudioStreamPlayer
var _players := {}
var _featured := ""           # the role in a close-up (its spotlight goes up)
var _rng := RandomNumberGenerator.new()
## (Nov 22) The stage's wishes (RhythmVenue); a plain one is the cafe's.
var _venue: RhythmVenue = load("res://scripts/rhythm/venues/summers_brew.gd").new()


func setup(st: Node3D, c: RhythmChart, camera: Camera3D) -> void:
	stage = st
	chart = c
	cam = camera
	_rng.randomize()
	if chart:
		for n in chart.notes:
			_note_t.append(float(n.t))
		_note_t.sort()
	var v: RhythmVenue = stage.get("venue")
	if v:
		_venue = v
	_build_haze()
	_build_beams()
	_build_backlights()
	if _venue.video_wall:
		_build_screen()
	if _venue.strips:
		_build_strips()
	_build_crowd()
	_build_fx()
	_flash_light = OmniLight3D.new()
	_flash_light.position = Vector3(0, 3.0, -2.0)
	_flash_light.omni_range = 14.0
	_flash_light.light_energy = 0.0
	add_child(_flash_light)
	# The opening: a wide, the stage glowing, the crowd murmuring.
	_cut("idle" if idle else "wide_open")


# ------------------------------------------------------------ each frame
func update(song_t: float, delta: float, boost_on: bool) -> void:
	_t += delta
	var beat := _beat_phase(song_t)
	if _murmur == null and is_inside_tree():
		if _venue.cheers:
			_murmur = _sound("murmur", "res://assets/sfx/crowd_murmur_loop.ogg", -12.0, true)
		if _venue.ambience != "":
			_sound("ambience", _venue.ambience, _venue.ambience_db, true)
	if not started and not idle and song_t >= RhythmSession.start_time - 0.05 and not ending:
		_start()
	mood = lerpf(mood, _busy(song_t) if started else 0.12, 1.0 - exp(-1.2 * delta))
	if boost_on:
		mood = maxf(mood, 0.85)
	_flash = maxf(_flash - delta * 2.2, 0.0)
	_hype = maxf(_hype - delta * 0.7, 0.0)
	_shake = maxf(_shake - delta * 2.5, 0.0)
	_update_lights(beat, delta, boost_on)
	_update_crowd(beat, delta)
	if _motes:
		_motes.emitting = boost_on
	if not hold_camera:
		_update_camera(song_t, delta)
	if _murmur and _venue.cheers:
		_murmur.volume_db = lerpf(_murmur.volume_db, -26.0 if idle else (-22.0 if started and not ending else -10.0), 1.0 - exp(-0.8 * delta))


func _beat_phase(t: float) -> float:
	if chart == null or chart.bpm <= 0.0:
		return fposmod(_t * 2.0, 1.0)
	return fposmod((t - chart.first_beat) * chart.bpm / 60.0, 1.0)


## How busy the chart is around `t` (0-1).
func _busy(t: float) -> float:
	if _note_t.is_empty():
		return 0.5
	var a := _note_t.bsearch(t - 2.0)
	var b := _note_t.bsearch(t + 2.0)
	return clampf(float(b - a) / 4.0 / BUSY_NPS, 0.0, 1.0)


# ------------------------------------------------------------ RhythmStage3D's calls
## The music starts: the lights open up, a cheer, the camera starts moving.
func _start() -> void:
	started = true
	_flash = 1.0
	_hype = 0.6
	if _venue.cheers:
		_sound("cheer", "res://assets/sfx/crowd_cheer.wav", -6.0)
	_cut("sweep")


func milestone(big := false) -> void:
	_flash = 1.0
	_hype = 1.0 if big else 0.7
	_shake = 0.5
	_sparks()
	if _venue.cheers:
		_sound("cheer", "res://assets/sfx/crowd_cheer_big.ogg" if big else "res://assets/sfx/crowd_cheer.wav", -4.0 if big else -7.0)


func boost() -> void:
	_flash = 1.0
	_hype = 1.0
	_sparks()
	_cut("pull_out")


## The end: the lights hold a dramatic look (backlit), the crowd cheers, a
## closing wide shot.
func finish(won: bool) -> void:
	ending = true
	_flash = 1.0 if won else 0.3
	_hype = 1.0 if won else 0.0
	if won:
		_sparks()
	if _venue.cheers:
		_sound("end", "res://assets/sfx/crowd_cheer_big.ogg", -2.0 if won else -10.0)
	_cut("close_wide")


# ------------------------------------------------------------ camera director
func _update_camera(song_t: float, delta: float) -> void:
	if _shot.is_empty():
		return
	_shot.t = float(_shot.t) + delta
	var k: float = clampf(float(_shot.t) / float(_shot.len), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var from: Vector3 = (_shot.from as Vector3).lerp(_shot.to, e)
	var at: Vector3 = (_shot.at_from as Vector3).lerp(_shot.at_to, e)
	if _shake > 0.0:
		from += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * 0.04 * _shake
	if from.distance_to(at) > 0.01:
		cam.look_at_from_position(from, at)
	cam.fov = lerpf(cam.fov, float(_shot.fov), 1.0 - exp(-4.0 * delta))
	# Cut on the next phrase.
	if started and not ending and float(_shot.t) >= float(_shot.len):
		_next_shot()
	elif idle and float(_shot.t) >= float(_shot.len):
		_cut("idle")


func _shot_len() -> float:
	var beat := 60.0 / chart.bpm if chart and chart.bpm > 0.0 else 0.5
	var l := beat * CUT_BEATS
	while l > SHOT_MAX:
		l *= 0.5
	while l < SHOT_MIN:
		l *= 2.0
	return l


func _next_shot() -> void:
	_shot_i = (_shot_i + 1) % SHOTS.size()
	var kind := str(SHOTS[_shot_i])
	# (Now and then a different one, so the order doesn't feel fixed.)
	if kind != "solo" and _rng.randf() < 0.3:
		kind = ["sweep", "track", "high", "behind", "group_in", "pull_out"][_rng.randi() % 6]
	_cut(kind)


## Sets up a shot of `kind` ("solo": the next player in turn).
func _cut(kind: String) -> void:
	var s := {"kind": kind, "t": 0.0, "len": _shot_len(), "fov": 52.0, "who": ""}
	var band: Array = stage.get("performers")
	_featured = ""
	match kind:
		"wide_open":
			s.merge({"from": Vector3(0, 3.2, 5.8), "to": Vector3(0, 2.9, 4.8), "at_from": Vector3(0, 1.5, -4.0), "at_to": Vector3(0, 1.45, -4.0), "fov": 52.0, "len": 30.0}, true)
		"idle":
			# A slow drift across the back of the room, the stage ahead.
			var side := -1.0 if _rng.randf() < 0.5 else 1.0
			s.merge({"from": Vector3(-2.6 * side, 2.7, 5.4), "to": Vector3(2.6 * side, 2.4, 4.6), "at_from": Vector3(-0.6 * side, 1.3, -4.0), "at_to": Vector3(0.6 * side, 1.25, -4.0), "fov": 55.0, "len": 26.0}, true)
		"sweep":
			# Skimming over the crowd towards the stage.
			var side := -1.0 if _rng.randf() < 0.5 else 1.0
			s.merge({"from": Vector3(3.4 * side, 2.55, 3.4), "to": Vector3(-1.5 * side, 2.35, -1.1), "at_from": Vector3(1.0 * side, 1.2, -4.0), "at_to": Vector3(-0.5 * side, 1.2, -4.4), "fov": 55.0}, true)
		"track":
			var dir := -1.0 if _rng.randf() < 0.5 else 1.0
			s.merge({"from": Vector3(-3.6 * dir, 1.55, -1.7), "to": Vector3(3.6 * dir, 1.55, -1.7), "at_from": Vector3(-3.0 * dir, 1.3, -4.2), "at_to": Vector3(3.0 * dir, 1.3, -4.2), "fov": 50.0}, true)
		"high":
			s.merge({"from": Vector3(-2.5, 3.5, 0.4), "to": Vector3(2.5, 3.5, 0.0), "at_from": Vector3(-0.5, 0.5, -4.2), "at_to": Vector3(0.5, 0.5, -4.2), "fov": 58.0}, true)
		"behind":
			# From the back of the stage, over a player, out at the crowd.
			var p: Dictionary = band[_rng.randi() % band.size()] if not band.is_empty() else {}
			var at: Vector3 = (p.node as Node3D).global_position if not p.is_empty() else Vector3(0, 0.4, -4)
			s.merge({"from": at + Vector3(0.7, 1.75, -1.1), "to": at + Vector3(0.3, 1.9, -1.4), "at_from": Vector3(at.x * 0.3, 1.2, 3.0), "at_to": Vector3(at.x * 0.3, 1.3, 3.0), "fov": 60.0}, true)
		"group_in":
			s.merge({"from": Vector3(0, 2.8, 3.0), "to": Vector3(0, 2.4, -1.2), "at_from": Vector3(0, 1.2, -4.0), "at_to": Vector3(0, 1.25, -4.0), "fov": 54.0}, true)
		"pull_out":
			s.merge({"from": Vector3(0, 2.35, -1.5), "to": Vector3(0, 3.1, 5.2), "at_from": Vector3(0, 1.25, -4.0), "at_to": Vector3(0, 1.2, -4.0), "fov": 56.0}, true)
		"close_wide":
			s.merge({"from": Vector3(0, 2.7, 2.6), "to": Vector3(0, 3.2, 5.8), "at_from": Vector3(0, 1.3, -4.0), "at_to": Vector3(0, 1.3, -4.0), "fov": 55.0, "len": 12.0}, true)
		"solo":
			if band.is_empty():
				_cut("group_in")
				return
			var p: Dictionary = band[_solo_i % band.size()]
			_solo_i += 1
			_featured = str(p.role)
			s.merge(_solo_shot(p), true)
			s.len = float(s.len) * 0.5 if float(s.len) > 6.0 else float(s.len)
		_:
			_cut("group_in")
			return
	# (Nov 22) A stage can swap in its own version of a shot (the convoy's
	# helicopter and chase car).
	var own: Dictionary = _venue.shot(kind, s)
	if not own.is_empty():
		s.merge(own, true)
	_shot = s
	if cam and (_shot.has("from")):
		cam.look_at_from_position(_shot.from, _shot.at_from)


## A close shot of one player, by their part, with them to the side of the
## frame (the highway is in the middle): left-of-stage players on the left.
func _solo_shot(p: Dictionary) -> Dictionary:
	var n: Node3D = p.node
	var at := n.global_position
	var side := -1.0 if at.x < 0.0 else 1.0
	var role := str(p.role)
	var cam_off: Vector3
	var look_h := 1.35
	var fov := 40.0
	match role:
		"mic":
			# (At their face, however tall the singer is.)
			var d = p.get("dancer")
			var head: Vector3 = d.bone_at("mixamorig_Head") if d else Vector3.ZERO
			var tall := head.y - at.y if head != Vector3.ZERO else 0.95
			cam_off = Vector3(-0.5 * side, tall + 0.1, 1.35)
			look_h = tall * 0.9
			fov = 38.0
		"guitar":
			cam_off = Vector3(0.9 * side, 1.25, 1.75)
			look_h = 1.15
		"bass":
			cam_off = Vector3(0.6 * side, 0.55, 1.8)   # (low: looking up)
			look_h = 1.3
			fov = 44.0
		"drums":
			cam_off = Vector3(-1.2, 0.95, 1.55)   # (through the cymbals)
			look_h = 1.0
			fov = 42.0
	var from := at + cam_off
	var subject := at + Vector3(0, look_h, 0)
	# Aim beside them, so they sit in their third of the screen.
	var to_subject := subject - from
	var right := to_subject.cross(Vector3.UP).normalized()
	var aim := subject - right * side * to_subject.length() * 0.3
	var push := (subject - from).normalized() * 0.45
	return {"from": from, "to": from + push, "at_from": aim, "at_to": aim, "fov": fov, "who": str(p.id)}


# ------------------------------------------------------------ lights
func _palette(i: int) -> Color:
	var cool: Color = COOL[i % COOL.size()]
	var hot: Color = HOT[i % HOT.size()]
	return cool.lerp(hot, clampf(mood * 1.3 - 0.15, 0.0, 1.0))


func _update_lights(beat: float, delta: float, boost_on: bool) -> void:
	var pulse := exp(-beat * 6.0)
	var opening := 1.0 if started else 0.35
	var spots: Array = stage.get("_spots")
	var roles := ["bass", "guitar", "drums", "mic"]   # (the front spots, left to right)
	for i in spots.size():
		var s: SpotLight3D = spots[i]
		var target := _palette(i).lerp(Color(1.0, 0.85, 0.65), 0.5)
		s.light_color = s.light_color.lerp(target, 1.0 - exp(-3.0 * delta))
		var featured: bool = _featured != "" and i < roles.size() and str(roles[i]) == _featured
		var base := 3.6 if _featured == "" else (7.5 if featured else 1.6)
		s.light_energy = (base + pulse * 1.5 * mood + _flash * 4.0) * opening
	for i in _beams.size():
		var b: Dictionary = _beams[i]
		var l: SpotLight3D = b.light
		var sp := 0.4 + mood * 1.4
		var ph: float = b.phase
		l.rotation = Vector3(deg_to_rad(-62.0 + sin(_t * sp * 0.7 + ph) * 22.0), deg_to_rad(sin(_t * sp + ph * 2.0) * 38.0), 0)
		var c := _palette(i + 1)
		l.light_color = c
		l.light_energy = (1.5 + mood * 3.0 + pulse * 2.0 * mood + _flash * 3.0) * opening
		((b.cone as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("color", c)
		((b.cone as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("strength", (0.05 + mood * 0.09 + _flash * 0.08) * opening)
	# Backlights: low until the end (silhouettes) or a big moment.
	for i in _backs.size():
		_backs[i].light_color = _palette(i + 2)
		_backs[i].light_energy = (2.0 + mood * 2.0 + (6.0 if ending else 0.0) + _flash * 4.0) * (1.0 if started or ending else 0.6)
	_flash_light.light_energy = _flash * 6.0
	_flash_light.light_color = _palette(0).lerp(Color.WHITE, 0.6)
	if _screen_mat:
		_screen_mat.set_shader_parameter("beat", beat)
		_screen_mat.set_shader_parameter("level", mood)
		_screen_mat.set_shader_parameter("col_a", _palette(0))
		_screen_mat.set_shader_parameter("col_b", _palette(1))
		_screen_mat.set_shader_parameter("glow", (1.2 + _flash * 2.0) * (1.0 if started else 0.5))
		_screen_mat.set_shader_parameter("mode", (_shot_i / 2) % 4 if started else 1)
	for m in _strip_mats:
		m.set_shader_parameter("color", _palette(2).lerp(Color(1.0, 0.85, 0.6), 0.3 if started else 0.7))
		m.set_shader_parameter("speed", 0.6 + mood * 2.5)
		m.set_shader_parameter("glow", 1.6 + pulse * mood + _flash * 2.0)


func _build_haze() -> void:
	var env: WorldEnvironment = stage.find_children("*", "WorldEnvironment", false, false)[0] if not stage.find_children("*", "WorldEnvironment", false, false).is_empty() else null
	if env == null:
		return
	var e := env.environment
	# A little haze so the beams show (Forward+; the beam cones show them anyway).
	if _venue.haze <= 0.0:
		return
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = _venue.haze
	e.volumetric_fog_albedo = Color(0.9, 0.85, 0.8)
	e.volumetric_fog_length = 20.0


func _build_beams() -> void:
	var mat_src := load("res://shaders/light_beam.gdshader") as Shader
	var at: Array = _venue.beam_spots
	if at.is_empty():
		for i in 6:
			at.append(Vector3(-3.75 + i * 1.5, 3.45, -2.9))
	for i in at.size():
		var l := SpotLight3D.new()
		l.position = at[i]
		l.spot_range = 9.0
		l.spot_angle = 9.0
		l.light_energy = 2.0
		l.light_volumetric_fog_energy = 2.5
		add_child(l)
		# The beam you see: a long cone along the light's -z.
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 1.25
		cm.height = 8.0
		cm.radial_segments = 16
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		var m := ShaderMaterial.new()
		m.shader = mat_src
		cone.material_override = m
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.rotation_degrees = Vector3(90, 0, 0)   # (its narrow top at the lamp, opening along -z)
		cone.position = Vector3(0, 0, -4.0)
		l.add_child(cone)
		# The lamp itself.
		var lamp := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.12
		lm.bottom_radius = 0.16
		lm.height = 0.3
		lamp.mesh = lm
		lamp.material_override = stage.call("_mat", "lamp_body", Color(0.08, 0.08, 0.09), 0.4, 0.6)
		lamp.rotation_degrees = Vector3(90, 0, 0)
		l.add_child(lamp)
		_beams.append({"light": l, "cone": cone, "phase": float(i) * 1.3})
	# The truss they hang from.
	if _venue.truss:
		stage.call("_box", Vector3(9.4, 0.18, 0.18), Vector3(0, 3.62, -2.9), stage.call("_mat", "truss", Color(0.15, 0.15, 0.17), 0.4, 0.8))


func _build_backlights() -> void:
	var at: Array = _venue.back_spots
	if at.is_empty():
		at = [Vector3(-2.8, 3.2, -6.2), Vector3(0.0, 3.2, -6.2), Vector3(2.8, 3.2, -6.2)]
	for p: Vector3 in at:
		var x := p.x
		var l := SpotLight3D.new()
		l.position = p
		add_child(l)
		l.basis = Basis.looking_at(Vector3(x * 0.5, 1.2, -1.5) - l.position)
		l.spot_range = 9.0
		l.spot_angle = 30.0
		l.light_energy = 2.0
		l.light_volumetric_fog_energy = 1.5
		_backs.append(l)


## The video wall behind the band (in the curtain's middle).
func _build_screen() -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(4.6, 2.2)
	q.mesh = qm
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = load("res://shaders/stage_screen.gdshader")
	q.material_override = _screen_mat
	q.position = Vector3(-0.6, 2.25, -6.22)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	# A dark frame round it.
	stage.call("_box", Vector3(4.8, 2.4, 0.06), Vector3(-0.6, 2.25, -6.27), stage.call("_mat", "screen_frame", Color(0.03, 0.03, 0.035), 0.5))


## Chasing lights along the stage's front edge and the riser's.
func _build_strips() -> void:
	var sh := load("res://shaders/light_strip.gdshader") as Shader
	for spec in [[Vector3(0, 0.2, -2.58), 9.2, 0.14, 30.0], [Vector3(2.2, 0.62, -3.84), 2.4, 0.07, 10.0]]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(spec[1]), float(spec[2]))
		q.mesh = qm
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("count", float(spec[3]))
		q.material_override = m
		q.position = spec[0]
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_strip_mats.append(m)


# ------------------------------------------------------------ the crowd
## A small cafe crowd (Rauel: 12 at most, a mom-and-pop cafe): a box body
## and a round head each, in everyday clothes colours. Most stand at the
## stage hopping to the beat; a few wander like customers (to a table, the
## counter, back to the stage), stop a while, and go on.
const CROWD_WATCH := [Vector3(-3.4, 0, -1.0), Vector3(-1.9, 0, -0.7), Vector3(-0.5, 0, -1.1), Vector3(0.9, 0, -0.6),
	Vector3(2.4, 0, -1.0), Vector3(-2.7, 0, 0.4), Vector3(1.7, 0, 0.5)]
## Where the wanderers go: the stage front, beside the tables (on the side
## with no chair), and the counter.
const CROWD_SPOTS := [Vector3(-3.0, 0, -0.2), Vector3(-0.3, 0, 0.2), Vector3(3.2, 0, 0.0), Vector3(0.4, 0, 1.6),
	Vector3(-4.05, 0, 2.85), Vector3(-1.15, 0, 3.35), Vector3(2.35, 0, 3.15), Vector3(-2.65, 0, 4.85),
	Vector3(3.85, 0, 4.95), Vector3(5.2, 0, -0.9), Vector3(5.2, 0, 0.5)]
const CROWD_WALK := 0.55    # metres a second
const CROWD_CLOTHES := [Color(0.18, 0.22, 0.35), Color(0.4, 0.28, 0.18), Color(0.35, 0.38, 0.2), Color(0.45, 0.15, 0.18),
	Color(0.45, 0.45, 0.47), Color(0.8, 0.76, 0.65), Color(0.3, 0.42, 0.58), Color(0.13, 0.13, 0.14)]
var _walkers: Array = []    # {i, at, to, wait, h, yaw}
## The song list's backdrop (Nov 2, Rauel): the venue dark, nobody on stage,
## a few customers wandering, a slow camera; the show never starts.
var idle := false
const IDLE_WALKERS := 4


func _build_crowd() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _person_mesh()
	var watch_at: Array = _venue.crowd_watch
	var watch := 0 if idle else watch_at.size()
	var walk_n := mini(IDLE_WALKERS, _venue.walkers) if idle else _venue.walkers
	if _venue.crowd_spots.is_empty():
		walk_n = 0
	if watch + walk_n == 0:
		return
	mm.instance_count = watch + walk_n
	for i in mm.instance_count:
		var h := _rng.randf_range(0.88, 1.05)
		mm.set_instance_color(i, CROWD_CLOTHES[_rng.randi() % CROWD_CLOTHES.size()])
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), 0.0))
		if i < watch:
			var at: Vector3 = watch_at[i] + Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.15, 0.15))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * h), at))
		else:
			var w := {"i": i, "at": _venue.crowd_spots[_rng.randi() % _venue.crowd_spots.size()], "to": Vector3.ZERO, "wait": _rng.randf_range(0.5, 6.0), "h": h, "yaw": 0.0}
			w.to = w.at
			_walkers.append(w)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h), w.at))
	_crowd = MultiMeshInstance3D.new()
	_crowd.multimesh = mm
	_crowd_mat = ShaderMaterial.new()
	_crowd_mat.shader = load("res://shaders/crowd3d.gdshader")
	_crowd.material_override = _crowd_mat
	add_child(_crowd)


func _update_crowd(beat: float, delta: float) -> void:
	if _crowd_mat == null or _crowd == null:
		return
	_crowd_mat.set_shader_parameter("beat", beat)
	_crowd_mat.set_shader_parameter("energy", (0.15 + mood * 0.85) if started else 0.08)
	_crowd_mat.set_shader_parameter("hype", _hype)
	var mm := _crowd.multimesh
	for w: Dictionary in _walkers:
		var at: Vector3 = w.at
		var to: Vector3 = w.to
		var walking := at.distance_to(to) > 0.02
		if walking:
			var step := (to - at).normalized() * minf(CROWD_WALK * delta, at.distance_to(to))
			w.at = at + step
			w.yaw = lerp_angle(float(w.yaw), atan2(step.x, step.z), 1.0 - exp(-6.0 * delta))
		else:
			w.wait = float(w.wait) - delta
			if float(w.wait) <= 0.0:
				w.to = _venue.crowd_spots[_rng.randi() % _venue.crowd_spots.size()]
				w.wait = _rng.randf_range(3.0, 9.0)
			# (Stopped: turn to face the stage.)
			w.yaw = lerp_angle(float(w.yaw), atan2(-at.x * 0.3, -4.0 - at.z), 1.0 - exp(-2.0 * delta))
		# (No legs: a little side-to-side sway as they go.)
		var sway := sin(_t * 7.0 + float(w.i)) * 0.07 if walking else 0.0
		var b := Basis(Vector3.UP, float(w.yaw)) * Basis(Vector3.FORWARD, sway)
		mm.set_instance_transform(int(w.i), Transform3D(b.scaled(Vector3.ONE * float(w.h)), w.at))
		# (Walkers don't hop: custom .w = 1 turns it off in the shader.)
		var c := mm.get_instance_custom_data(int(w.i))
		c.a = 1.0 if walking else 0.0
		mm.set_instance_custom_data(int(w.i), c)


## One crowd member: a block body and a round head (Rauel: "just a head and
## body"), about 0.9 m, a bit shorter than the band. UV.x = 1 on the head.
static func _person_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := BoxMesh.new()
	body.size = Vector3(0.36, 0.6, 0.26)
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.28
	head.radial_segments = 10
	head.rings = 5
	for part: Array in [[body, Vector3(0, 0.3, 0), 0.0], [head, Vector3(0, 0.75, 0), 1.0]]:
		var arrs := (part[0] as PrimitiveMesh).get_mesh_arrays()
		var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		for i: int in arrs[Mesh.ARRAY_INDEX]:
			st.set_uv(Vector2(float(part[2]), 0))
			st.add_vertex((part[1] as Vector3) + verts[i])
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------ effects and sound
func _build_fx() -> void:
	_motes = CPUParticles3D.new()
	_motes.amount = 80
	_motes.lifetime = 4.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(4.5, 0.2, 1.8)
	_motes.position = Vector3(0, 0.6, -4.2)
	_motes.direction = Vector3.UP
	_motes.spread = 25.0
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.8
	_motes.gravity = Vector3(0, 0.15, 0)
	_motes.scale_amount_min = 0.03
	_motes.scale_amount_max = 0.07
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	_motes.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.85, 0.5)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.8, 0.45)
	mm.emission_energy_multiplier = 3.0
	_motes.material_override = mm
	_motes.emitting = false
	add_child(_motes)


## A shower of sparks off the front of the stage.
func _sparks() -> void:
	for x in [-3.8, -1.3, 1.3, 3.8]:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.85
		p.amount = 40
		p.lifetime = 1.3
		p.position = Vector3(x, 0.45, -2.7)
		p.direction = Vector3.UP
		p.spread = 18.0
		p.initial_velocity_min = 3.5
		p.initial_velocity_max = 5.5
		p.gravity = Vector3(0, -6.0, 0)
		p.scale_amount_min = 0.02
		p.scale_amount_max = 0.04
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		p.mesh = bm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.8, 0.35)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.7, 0.3)
		m.emission_energy_multiplier = 4.0
		p.material_override = m
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


## Music Mode's own sound bus (as RhythmGame makes it), as loud as game
## sounds are set in Settings.
static func _ensure_bus() -> void:
	var bi := AudioServer.get_bus_index(SFX_BUS)
	if bi < 0:
		AudioServer.add_bus()
		bi = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, SFX_BUS)
		AudioServer.set_bus_send(bi, "Master")
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx >= 0:
		AudioServer.set_bus_volume_db(bi, AudioServer.get_bus_volume_db(sfx))


## Plays a sound on Music Mode's own bus (as loud as game sounds are set).
func _sound(key: String, path: String, db: float, loop := false) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		return null
	var p: AudioStreamPlayer = _players.get(key)
	if p == null:
		p = AudioStreamPlayer.new()
		add_child(p)
		_players[key] = p
	var s := load(path) as AudioStream
	if loop and s is AudioStreamWAV:
		s = (s as AudioStreamWAV).duplicate()
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	elif loop and s is AudioStreamOggVorbis:
		s = (s as AudioStreamOggVorbis).duplicate()   # (Nov 29: the big loops are OGG now)
		(s as AudioStreamOggVorbis).loop = true
	p.stream = s
	_ensure_bus()
	p.bus = SFX_BUS
	p.volume_db = db
	p.play()
	return p
