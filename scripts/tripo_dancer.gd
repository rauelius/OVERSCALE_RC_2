class_name TripoDancer
extends Node3D
## A driver's Tripo model dancing (Oct 26, 2026; Rauel: "have the 3D models
## dance next to the car in the garage"). The models are in
## assets/models/tripo_cast/ (Amelia in her bee costume). The dances are
## Rauel's Mixamo set (Oct 27; the first ones, from the dance studios, looked
## too stiff): 19 dances and an idle for everyone, in
## assets/animations/dances_mixamo.res, made by
## tools/dance/extract_mixamo_dances.gd.
##
## Every Tripo model has the same 65 bones but its own rest pose, so a clip
## is retargeted onto this model when it's first played: each bone's turn
## away from its rest, measured in the skeleton's space on the source rig,
## is put on this model's rest (and the hips' movement is scaled to its
## height). Only one model is in the garage at a time, so that's cheap.
##
##   var d := TripoDancer.make("chase", 0.82)   # null if there's no model
##   add_child(d)

const DIR := "res://assets/models/tripo_cast/%s.glb"
const MODEL := {"amelia": "amelia_bee"}
## (Oct 29) A driver who is two people: both dance, side by side (Lucius
## and Jozi share one driver slot and one car).
const PAIRS := {"lucius_jozi": ["lucius", "jozi"]}
const LIB := "res://assets/animations/dances_mixamo.res"
## Their height in centimetres (claude/art-bible.md).
const HEIGHT_CM := {"noah": 193, "chase": 185, "vincenzo": 185, "snakes": 183, "tyrone": 180, "wilson": 178,
	"anthony": 178, "casandra": 172, "olivia": 168, "samantha": 168, "tabitha": 165, "amelia": 163,
	# (Oct 29) The new drivers (Rauel's story doc where it gives a height).
	"vice_dean": 188, "shen": 180, "saint_germain": 180, "thenny": 178, "lucius": 178, "jozi": 165, "eliza": 163,
	"winona": 168,   # (Nov 3)
	"mr_e": 160, "grey": 183}   # (Nov 5)
const IDLE := "Idle"
const FPS := 30.0
## How long between dances, standing (seconds), and how many times a
## looping dance goes round.
const REST_TIME := Vector2(2.0, 4.0)
const LOOPS := 2

var driver_id := ""
var _model: Node3D
var _skel: Skeleton3D
var _ap: AnimationPlayer
var _src: AnimationLibrary
var _out := AnimationLibrary.new()
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _dancing := false
var _last := ""
var _queue: Array = []
# This model's rest pose: local rotations, and in the skeleton's space.
var _rest_local: Array = []
var _rest_global: Array = []
var _hips_rest := Vector3.ZERO
## (Oct 29) The skeleton's turn inside the model. The launch 12's is none;
## the new drivers' skeletons are turned a quarter-turn, so the dance's turns
## (made on an unturned skeleton) are turned to match, or a bend forward
## comes out as a twist sideways.
var _skel_q := Quaternion.IDENTITY
var _rig_cache := {}   # rig id -> {"global": [Quaternion], "hips": Vector3}
## (Nov 1, the 3D Music Lounge) Off: no dancing on its own; the stage tells
## it what to play (play_clip).
var auto := true
## The instrument clips (tools/dance/extract_mixamo_instruments.gd).
const INSTRUMENTS := "res://assets/animations/instruments_mixamo.res"


static func model_path(id: String) -> String:
	return DIR % str(MODEL.get(id, id))


static func has_model(id: String) -> bool:
	if PAIRS.has(id):
		return ResourceLoader.exists(model_path(str(PAIRS[id][0])))
	return ResourceLoader.exists(model_path(id))


## A dancer for driver `id`, `height_m` tall per 170 cm of their own height
## (so taller drivers stand taller). null without a model.
static func make(id: String, height_per_170 := 0.8) -> Node3D:
	if PAIRS.has(id):
		# The pair: one node holding both, a little apart.
		var pair := Node3D.new()
		pair.name = "TripoPair"
		var ids: Array = PAIRS[id]
		for k in ids.size():
			var one := make(str(ids[k]), height_per_170)
			if one:
				one.position.x = (k - (ids.size() - 1) * 0.5) * 0.42 * height_per_170
				pair.add_child(one)
		return pair
	if not has_model(id):
		return null
	var d := TripoDancer.new()
	d.name = "TripoDancer"
	d.setup(id, height_per_170 * float(HEIGHT_CM.get(id, 170)) / 170.0)
	return d


func setup(id: String, height: float) -> void:
	driver_id = id
	_rng.seed = hash(id) + Time.get_ticks_msec()
	_model = (load(model_path(id)) as PackedScene).instantiate() as Node3D
	add_child(_model)
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tall := _height_of()
	_model.scale = Vector3.ONE * (height / maxf(tall, 0.05))
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_src = load(LIB) as AnimationLibrary
	for b in _skel.get_bone_count():
		var r := _skel.get_bone_rest(b).basis.get_rotation_quaternion()
		_rest_local.append(r)
		var p := _skel.get_bone_parent(b)
		_rest_global.append(r if p < 0 else (_rest_global[p] as Quaternion) * r)
	_hips_rest = _skel.get_bone_rest(0).origin
	var xf := Basis.IDENTITY
	var n: Node = _skel
	while n != _model and n != null:
		if n is Node3D:
			xf = (n as Node3D).transform.basis.orthonormalized() * xf
		n = n.get_parent()
	_skel_q = xf.get_rotation_quaternion()
	_ap = AnimationPlayer.new()
	_ap.name = "DanceAnimations"
	_model.add_child(_ap)
	_ap.root_node = NodePath("..")
	_ap.add_animation_library("dance", _out)
	_play(IDLE, 0.0)
	_t = _rng.randf_range(1.0, 2.0)


func _height_of() -> float:
	var top := 0.0
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (m.get_aabb()).end.y)
	return top if top > 0.0 else 1.0


## The names of the dances this driver can do (all but the stance).
func dances() -> Array:
	var out: Array = []
	for n in _src.get_animation_list():
		if str(n) != IDLE:
			out.append(str(n))
	return out


func _process(delta: float) -> void:
	if not auto:
		return
	_t -= delta
	if _t > 0.0:
		return
	if _dancing:
		_dancing = false
		_play(IDLE)
		_t = _rng.randf_range(REST_TIME.x, REST_TIME.y)
	else:
		_dance_next()


func _dance_next() -> void:
	if _queue.is_empty():
		_queue = dances()
		_queue.shuffle()
		if _queue.size() > 1 and _queue[0] == _last:
			_queue.push_back(_queue.pop_front())
	var clip: String = _queue.pop_front()
	_last = clip
	var a := _play(clip)
	_dancing = true
	if a == null:
		_t = 1.0
		return
	_t = a.length * (LOOPS if a.loop_mode == Animation.LOOP_LINEAR else 1) - 0.3


## (Nov 1) Plays `clip` (from the library at `lib`, the dances if "").
func play_clip(clip: String, lib := "", blend := 0.3) -> Animation:
	if lib == "":
		return _play(clip, blend)
	var keep := _src
	_src = load(lib) as AnimationLibrary
	var a := _play(clip, blend)
	_src = keep
	return a


## How fast the clip plays (1 = as recorded).
func set_speed(s: float) -> void:
	if _ap:
		_ap.speed_scale = s


## Where a bone is in the world ("mixamorig_RightHand"); ZERO if not found.
func bone_at(bone: String) -> Vector3:
	var b := _skel.find_bone(bone) if _skel else -1
	if b < 0:
		return Vector3.ZERO
	return (_skel.global_transform * _skel.get_bone_global_pose(b)).origin


func _play(clip: String, blend := 0.4) -> Animation:
	if not _out.has_animation(clip):
		var a := retarget(clip)
		if a == null:
			return null
		_out.add_animation(clip, a)
	_ap.play("dance/" + clip, blend)
	return _out.get_animation(clip)


## The clip `clip` from the source library, put onto this model.
func retarget(clip: String) -> Animation:
	if not _src.has_animation(clip):
		return null
	var src := _src.get_animation(clip)
	var rig_id := str(src.get_meta("rig", ""))
	var rigs: Dictionary = _src.get_meta("rigs", {})
	if not rigs.has(rig_id):
		return null
	var rig: Dictionary = rigs[rig_id]
	if not _rig_cache.has(rig_id):
		var g: Array = []
		var rest: Array = rig.rest
		var parents: Array = rig.parents
		for b in rest.size():
			var r := (rest[b] as Transform3D).basis.get_rotation_quaternion()
			var p := int(parents[b])
			g.append(r if p < 0 else (g[p] as Quaternion) * r)
		_rig_cache[rig_id] = {"global": g, "hips": (rest[0] as Transform3D).origin}
	var src_global: Array = _rig_cache[rig_id].global
	var src_hips: Vector3 = _rig_cache[rig_id].hips
	var names: Array = rig.names
	var parents_s: Array = rig.parents
	# The source's tracks by bone.
	var rot_track := {}
	var pos_track := -1
	for t in src.get_track_count():
		var bone := str(src.track_get_path(t)).get_slice(":", 1)
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_track[bone] = t
		elif src.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos_track = t
	# This model's bones, by the same names.
	var n := _skel.get_bone_count()
	var tgt_of_src: Array = []
	for b in names.size():
		tgt_of_src.append(_skel.find_bone(str(names[b])))
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = Animation.LOOP_LINEAR if bool(src.get_meta("loop", true)) else Animation.LOOP_NONE
	var skel_path := str(_model.get_path_to(_skel))
	var out_track := {}
	for b in names.size():
		if rot_track.has(str(names[b])) and int(tgt_of_src[b]) >= 0:
			var k := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(k, NodePath(skel_path + ":" + _skel.get_bone_name(int(tgt_of_src[b]))))
			out_track[b] = k
	var hips_k := -1
	if pos_track >= 0:
		hips_k = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(hips_k, NodePath(skel_path + ":" + _skel.get_bone_name(0)))
	var hips_scale := (_skel_q * _hips_rest).y / maxf(src_hips.y, 0.001)
	var to_skel := _skel_q.inverse()
	var frames := int(ceil(src.length * FPS))
	var g_src: Array = []
	g_src.resize(names.size())
	var g_tgt: Array = []
	g_tgt.resize(n)
	for f in frames + 1:
		var time := minf(f / FPS, src.length)
		for b in names.size():
			var p := int(parents_s[b])
			var local: Quaternion
			if rot_track.has(str(names[b])):
				local = src.rotation_track_interpolate(int(rot_track[str(names[b])]), time)
			else:
				local = (rig.rest[b] as Transform3D).basis.get_rotation_quaternion()
			g_src[b] = local if p < 0 else (g_src[p] as Quaternion) * local
		# Each target bone's global = (its source bone's turn from rest) on
		# its own rest; bones with no source keep following their parent.
		for tb in n:
			g_tgt[tb] = null
		for b in names.size():
			var tb := int(tgt_of_src[b])
			if tb < 0:
				continue
			var delta: Quaternion = to_skel * (g_src[b] as Quaternion) * (src_global[b] as Quaternion).inverse() * _skel_q
			g_tgt[tb] = delta * (_rest_global[tb] as Quaternion)
		for b: int in out_track:
			var tb := int(tgt_of_src[b])
			var tp := _skel.get_bone_parent(tb)
			var parent_g: Quaternion = Quaternion.IDENTITY if tp < 0 else (g_tgt[tp] if g_tgt[tp] != null else _rest_global[tp])
			var local_t: Quaternion = parent_g.inverse() * (g_tgt[tb] as Quaternion)
			out.rotation_track_insert_key(int(out_track[b]), time, local_t.normalized())
		if hips_k >= 0:
			var pos := src.position_track_interpolate(pos_track, time)
			out.position_track_insert_key(hips_k, time, _hips_rest + to_skel * ((pos - src_hips) * hips_scale))
	return out
