class_name StoryActor
extends Node3D
## (Nov 25, 2026) A cast member's 3D model acting in the Basher Park story,
## playing clips from Rauel's animation library (Rauel: "these needed
## adjusting" before; the worst problem was arms going through the body).
## Built on the garage dancers' idea (TripoDancer): a clip is put onto this
## model when it's first played. Three things are added for the story:
##  - Each bone is lined up by where it points, not by its turn from rest, so
##    a model whose rest pose differs from the library's still matches it.
##  - Arms: each model's chest and hips are measured from its own mesh, and
##    any frame where an elbow, forearm or hand would go inside them turns the
##    upper arm out just enough to rest on the surface (Rauel Q6, Q37).
##  - Feet: "stand" clips keep the lower foot on the ground, "free" clips
##    (falls) never go below it, "sit" clips are left as made (Rauel Q10).
## Clips stay on their spot; the scene moves the actor (Q9). Gestures play
## once and blend back to the idle; idles, talking, dances and walks loop
## (Q11), with 0.3 s blends (Q12). Sized to the parks: about 2.2x real
## size, by the dancers' height table (Q16, Q33).
##
##   var a := StoryActor.make("vice_dean")   # null if there's no model
##   add_child(a)
##   a.use("res://assets/animations/story/high_school.res")
##   a.play("Pointing (Pointing With Arm Bent)")

## The parks are built about 2.2x real size (a bench seat is 1 m tall).
const PARK_SCALE := 2.2
const FPS := 30.0
const BLEND := 0.3
const IDLE := "Breathing Idle"
## (Rauel Q26) Per-character hand tuning: "arm" widens (or narrows, below 1)
## the measured body the arms keep out of; "feet" lifts the ground line, in
## metres at real size.
const TUNE := {
	"vice_dean": {"arm": 1.0, "feet": 0.0},
	"thenny": {"arm": 1.0, "feet": 0.0},
}
## The bones that make up the body the arms keep out of.
const BODY := ["Hips", "Spine", "Spine1", "Spine2"]
const FEET := ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]
## The child each bone points at, when it has more than one.
const AIM := {"Hips": "Spine", "Spine2": "Neck", "LeftHand": "LeftHandMiddle1", "RightHand": "RightHandMiddle1"}
const SLICES := 24
const SECTORS := 16

var driver_id := ""
## Off: no arm fix (tests compare before and after).
var fix_arms := true
## The last retarget's numbers (tests): frames where an arm went into the
## body before the fix, the deepest it went before and after (metres at
## real size), and for "stand" clips how far the lower foot ended up from
## the ground.
var stats := {}
var tune := {"arm": 1.0, "feet": 0.0}
var _model: Node3D
var _skel: Skeleton3D
var _ap: AnimationPlayer
var _src: AnimationLibrary
var _out := AnimationLibrary.new()
var _idle := ""
## The skeleton's place inside the model (its own turn and offset).
var _mx := Transform3D.IDENTITY
var _rest_g: Array = []   # each bone's rest, in the skeleton's space (Transform3D)
var _order: Array = []    # bones, parents first
var _prefix := ""         # "mixamorig_" or whatever the model's bones start with
var _rig_cache := {}
## The measured body, at rest in the model's space: slices from low to high,
## each with a centre (x, z) and SECTORS radii.
var _body_lo := 0.0
var _body_hi := 0.0
var _body: Array = []
var _arm_r := 0.0
var _ground := 0.0


static func key(title: String) -> String:
	var re := RegEx.create_from_string("[^A-Za-z0-9]+")
	return re.sub(title, "_", true).trim_suffix("_")


static func make(id: String, scale := PARK_SCALE) -> StoryActor:
	if not TripoDancer.has_model(id):
		return null
	var a := StoryActor.new()
	a.name = "StoryActor_" + id
	a.setup(id, scale * float(TripoDancer.HEIGHT_CM.get(id, 170)) / 100.0)
	return a


func setup(id: String, height: float) -> void:
	driver_id = id
	tune = TUNE.get(id, tune)
	_model = (load(TripoDancer.model_path(id)) as PackedScene).instantiate() as Node3D
	add_child(_model)
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tall := 0.0
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		tall = maxf(tall, m.get_aabb().end.y)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_model.scale = Vector3.ONE * (height / maxf(tall, 0.05))
	var n: Node = _skel
	while n != _model and n != null:
		if n is Node3D:
			_mx = (n as Node3D).transform * _mx
		n = n.get_parent()
	var depth := {}
	for b in _skel.get_bone_count():
		_rest_g.append(_skel.get_bone_global_rest(b))
		var d := 0
		var p := _skel.get_bone_parent(b)
		while p >= 0:
			d += 1
			p = _skel.get_bone_parent(p)
		depth[b] = d
	_order = range(_skel.get_bone_count())
	_order.sort_custom(func(x, y): return depth[x] < depth[y])
	_prefix = _skel.get_bone_name(0).trim_suffix("Hips")
	_measure_body()
	_ap = AnimationPlayer.new()
	_ap.name = "StoryAnimations"
	_model.add_child(_ap)
	_ap.root_node = NodePath("..")
	_ap.add_animation_library("story", _out)
	_ap.animation_finished.connect(_on_finished)


## Use this clip set (one per park). The idle is played straight away.
func use(lib_path: String) -> void:
	_src = load(lib_path) as AnimationLibrary
	_out = AnimationLibrary.new()
	_ap.remove_animation_library("story")
	_ap.add_animation_library("story", _out)
	_idle = key(IDLE) if _src.has_animation(key(IDLE)) else ""
	if _idle != "":
		play(IDLE, 0.0)


func set_idle(title: String) -> void:
	_idle = key(title)


## Plays a clip by its list name; null if the set doesn't have it.
func play(title: String, blend := BLEND) -> Animation:
	var k := key(title)
	if not _out.has_animation(k):
		var a := retarget(k)
		if a == null:
			push_warning("StoryActor: no clip " + title)
			return null
		_out.add_animation(k, a)
	_ap.play("story/" + k, blend)
	return _out.get_animation(k)


## Holds the clip at `time` seconds (stills and tests).
func hold(title: String, time: float) -> void:
	play(title, 0.0)
	_ap.seek(time, true)
	_ap.pause()


## (The Basher Park Story) Back to the idle if a looping clip is playing.
func settle() -> void:
	if _idle == "" or _ap == null or not _ap.is_playing():
		return
	var cur := str(_ap.current_animation)
	var a := _ap.get_animation(cur) if _ap.has_animation(cur) else null
	if cur != "story/" + _idle and a and a.loop_mode != Animation.LOOP_NONE:
		_ap.play("story/" + _idle, BLEND)


func _on_finished(anim: StringName) -> void:
	if _idle != "" and str(anim) != "story/" + _idle:
		_ap.play("story/" + _idle, BLEND)


func bone(name_: String) -> int:
	return _skel.find_bone(_prefix + name_)


## Where a bone is in the world, by its short name ("RightHand").
func bone_at(name_: String) -> Vector3:
	var b := bone(name_)
	return Vector3.ZERO if b < 0 else (_skel.global_transform * _skel.get_bone_global_pose(b)).origin


# --------------------------------------------------------------- the body
## The chest and hips, from the vertices the body bones move most.
func _measure_body() -> void:
	var pts: Array = []
	var arm_d: Array = []
	var body_bones := {}
	for s in BODY:
		body_bones[bone(s)] = true
	var fa_l := bone("LeftForeArm")
	var hand_l := bone("LeftHand")
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var mx := _model.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() else _rel(m)
		var skin := m.skin
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones_a = arr[Mesh.ARRAY_BONES]
			var weights_a = arr[Mesh.ARRAY_WEIGHTS]
			if bones_a == null or weights_a == null:
				continue
			var per := (bones_a as PackedInt32Array).size() / maxi(verts.size(), 1)
			for v in verts.size():
				var best := -1
				var bw := 0.0
				for j in per:
					var w: float = weights_a[v * per + j]
					if w > bw:
						bw = w
						best = bones_a[v * per + j]
				if best < 0:
					continue
				var bi := best
				if skin and best < skin.get_bind_count():
					bi = skin.get_bind_bone(best)
					if bi < 0:
						bi = _skel.find_bone(skin.get_bind_name(best))
				var p: Vector3 = mx * verts[v]
				if body_bones.has(bi):
					pts.append(p)
				elif bi == fa_l and hand_l >= 0:
					# The forearm's thickness: its distance from the bone line.
					var a := _mpos(fa_l)
					var h := _mpos(hand_l)
					var t := clampf((p - a).dot(h - a) / maxf((h - a).length_squared(), 1e-6), 0.0, 1.0)
					arm_d.append((p - (a + (h - a) * t)).length())
	_ground = INF
	for f in FEET:
		var b := bone(f)
		if b >= 0:
			_ground = minf(_ground, _mpos(b).y)
	if _ground == INF:
		_ground = 0.0
	if arm_d.size() > 0:
		arm_d.sort()
		_arm_r = arm_d[int(arm_d.size() * 0.5)]
	if pts.is_empty():
		return
	_body_lo = INF
	_body_hi = -INF
	for p: Vector3 in pts:
		_body_lo = minf(_body_lo, p.y)
		_body_hi = maxf(_body_hi, p.y)
	_body.clear()
	var buckets: Array = []
	for i in SLICES:
		buckets.append([])
	for p: Vector3 in pts:
		var i := clampi(int((p.y - _body_lo) / maxf(_body_hi - _body_lo, 1e-4) * SLICES), 0, SLICES - 1)
		buckets[i].append(p)
	for i in SLICES:
		var c := Vector2.ZERO
		var list: Array = buckets[i]
		for p: Vector3 in list:
			c += Vector2(p.x, p.z)
		c = c / maxf(list.size(), 1)
		var r := PackedFloat32Array()
		r.resize(SECTORS)
		for p: Vector3 in list:
			var d := Vector2(p.x, p.z) - c
			var s := int(posmod(int(floorf((d.angle() + PI) / TAU * SECTORS)), SECTORS))
			r[s] = maxf(r[s], d.length())
		_body.append({"c": c, "r": r})
	# Empty slices and sectors borrow from their neighbours.
	for i in SLICES:
		if (buckets[i] as Array).is_empty():
			var j := i - 1 if i > 0 else i + 1
			while j >= 0 and j < SLICES and (buckets[j] as Array).is_empty():
				j += 1 if i == 0 else -1
			if j >= 0 and j < SLICES:
				_body[i] = _body[j]
	for sl: Dictionary in _body:
		var r: PackedFloat32Array = sl.r
		for k in 2:
			for s in SECTORS:
				if r[s] <= 0.0:
					r[s] = maxf(r[(s + 1) % SECTORS], r[(s + SECTORS - 1) % SECTORS])
		sl.r = r


func _rel(m: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = m
	while n != _model and n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## A bone's rest position in the model's space.
func _mpos(b: int) -> Vector3:
	return _mx * (_rest_g[b] as Transform3D).origin


## How far inside the body a rest-space point is (> 0 inside), and which way
## is out.
func _inside(p: Vector3) -> Array:
	if _body.is_empty() or p.y < _body_lo or p.y > _body_hi:
		return [0.0, Vector3.ZERO]
	var fi := (p.y - _body_lo) / maxf(_body_hi - _body_lo, 1e-4) * SLICES - 0.5
	var i0 := clampi(int(floorf(fi)), 0, SLICES - 1)
	var i1 := clampi(i0 + 1, 0, SLICES - 1)
	var ft := clampf(fi - floorf(fi), 0.0, 1.0)
	var c: Vector2 = (_body[i0].c as Vector2).lerp(_body[i1].c, ft)
	var d := Vector2(p.x, p.z) - c
	var fs := (d.angle() + PI) / TAU * SECTORS - 0.5
	var s0 := int(posmod(int(floorf(fs)), SECTORS))
	var s1 := (s0 + 1) % SECTORS
	var st := fs - floorf(fs)
	var r0: float = lerpf(_body[i0].r[s0], _body[i0].r[s1], st)
	var r1: float = lerpf(_body[i1].r[s0], _body[i1].r[s1], st)
	var r := lerpf(r0, r1, ft) * float(tune.arm) + _arm_r
	var dist := d.length()
	if dist >= r or dist < 1e-5:
		return [0.0, Vector3.ZERO]
	return [r - dist, Vector3(d.x, 0.0, d.y) / dist]


# ------------------------------------------------------------- retargeting
func _rig_info(rig_id: String) -> Dictionary:
	if _rig_cache.has(rig_id):
		return _rig_cache[rig_id]
	var rig: Dictionary = (_src.get_meta("rigs", {}) as Dictionary)[rig_id]
	var names: Array = rig.names
	var parents: Array = rig.parents
	var sx: Transform3D = rig.get("xf", Transform3D.IDENTITY)
	var g: Array = []
	for b in names.size():
		var p := int(parents[b])
		g.append(rig.rest[b] if p < 0 else (g[p] as Transform3D) * (rig.rest[b] as Transform3D))
	var short: Array = []
	var by_short := {}
	for b in names.size():
		var s := str(names[b]).get_slice(":", 1) if str(names[b]).contains(":") else str(names[b])
		s = s.trim_prefix("mixamorig_").trim_prefix("mixamorig")
		short.append(s)
		by_short[s] = b
	var info := {"rig": rig, "g": g, "sx": sx, "short": short, "by_short": by_short}
	_rig_cache[rig_id] = info
	return info


## Where a bone points at rest, in a model's space: toward the child named in
## AIM, else its only child; ZERO if neither.
func _aim(short_name: String, idx: int, children: Array, pos: Callable, by_short: Dictionary) -> Vector3:
	var c := -1
	if AIM.has(short_name) and by_short.has(AIM[short_name]):
		c = int(by_short[AIM[short_name]])
	elif (children[idx] as Array).size() == 1:
		c = int(children[idx][0])
	if c < 0:
		return Vector3.ZERO
	var d: Vector3 = pos.call(c) - pos.call(idx)
	return d.normalized() if d.length() > 1e-6 else Vector3.ZERO


func retarget(k: String) -> Animation:
	if _src == null or not _src.has_animation(k):
		return null
	var src := _src.get_animation(k)
	var info := _rig_info(str(src.get_meta("rig", "")))
	var rig: Dictionary = info.rig
	var names: Array = rig.names
	var parents: Array = rig.parents
	var short: Array = info.short
	var sx: Transform3D = info.sx
	var sq := sx.basis.get_rotation_quaternion()
	var src_g: Array = info.g
	var nt := _skel.get_bone_count()
	var tq := _mx.basis.get_rotation_quaternion()
	# Source bone -> this model's bone, by name.
	var tgt_of: Array = []
	var src_of := {}
	for b in names.size():
		var tb := bone(str(short[b]))
		tgt_of.append(tb)
		if tb >= 0:
			src_of[tb] = b
	# Children, for where each bone points.
	var s_children: Array = []
	for b in names.size():
		s_children.append([])
	for b in names.size():
		if int(parents[b]) >= 0:
			s_children[int(parents[b])].append(b)
	var t_children: Array = []
	var t_by_short := {}
	for tb in nt:
		t_children.append([])
		t_by_short[_skel.get_bone_name(tb).trim_prefix(_prefix)] = tb
	for tb in nt:
		if _skel.get_bone_parent(tb) >= 0:
			t_children[_skel.get_bone_parent(tb)].append(tb)
	var s_pos := func(b: int) -> Vector3: return sx * (src_g[b] as Transform3D).origin
	var t_pos := func(tb: int) -> Vector3: return _mpos(tb)
	# The fixed turn from each source bone's frame to this model's, so that at
	# the library's rest each bone points the same way as the library's.
	var fix := {}
	for b in names.size():
		var tb := int(tgt_of[b])
		if tb < 0:
			continue
		var sr := sq * (src_g[b] as Transform3D).basis.get_rotation_quaternion()
		var tr := tq * (_rest_g[tb] as Transform3D).basis.get_rotation_quaternion()
		var ds := _aim(str(short[b]), b, s_children, s_pos, info.by_short)
		var dt := _aim(str(short[b]), tb, t_children, t_pos, t_by_short)
		var align := Quaternion.IDENTITY
		if ds != Vector3.ZERO and dt != Vector3.ZERO and AIM.get(str(short[b]), "") != "Spine" and ds.dot(dt) < 0.99999:
			align = Quaternion(dt, ds)
		fix[tb] = sr.inverse() * align * tr
	# Tracks.
	var rot_track := {}
	var pos_track := -1
	for t in src.get_track_count():
		var bn := str(src.track_get_path(t)).get_slice(":", 1)
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_track[bn] = t
		elif src.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos_track = t
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = Animation.LOOP_LINEAR if bool(src.get_meta("loop", false)) else Animation.LOOP_NONE
	out.set_meta("kind", src.get_meta("kind", "stand"))
	var skel_path := str(_model.get_path_to(_skel))
	var out_rot := {}
	for tb in nt:
		var k2 := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(k2, NodePath(skel_path + ":" + _skel.get_bone_name(tb)))
		out_rot[tb] = k2
	var hips_k := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(hips_k, NodePath(skel_path + ":" + _skel.get_bone_name(0)))
	var s_hips_rest: Vector3 = s_pos.call(0)
	var t_hips_rest := _mpos(0)
	var hips_k_scale := t_hips_rest.y / maxf(s_hips_rest.y, 1e-4)
	var kind := str(src.get_meta("kind", "stand"))
	var ground := _ground + float(tune.feet) / maxf(_model.scale.y, 1e-4)
	var arms := [["LeftArm", "LeftForeArm", "LeftHand", "LeftShoulder"], ["RightArm", "RightForeArm", "RightHand", "RightShoulder"]]
	var body_b := {}
	for s in BODY:
		if bone(s) >= 0:
			body_b[s] = bone(s)
	var frames := int(ceil(src.length * FPS))
	var g_src: Array = []
	g_src.resize(names.size())
	var mx_inv := _mx.affine_inverse()
	stats = {"hit_frames": 0, "frames": frames + 1, "before": 0.0, "after": 0.0, "feet": 0.0, "close_t": 0.0}
	var closest := INF
	var to_real := _model.scale.y / PARK_SCALE
	for f in frames + 1:
		var time := minf(f / FPS, src.length)
		for b in names.size():
			var p := int(parents[b])
			var local: Quaternion
			var bn := str(names[b])
			if rot_track.has(bn):
				local = src.rotation_track_interpolate(int(rot_track[bn]), time)
			else:
				local = (rig.rest[b] as Transform3D).basis.get_rotation_quaternion()
			g_src[b] = local if p < 0 else (g_src[p] as Quaternion) * local
		# This model's bones, in its own model space, parents first.
		var G := {}   # model-space rotation
		var P := {}   # model-space position
		var hips_m := t_hips_rest
		if pos_track >= 0:
			var hp := src.position_track_interpolate(pos_track, time)
			var hp_m: Vector3 = sx * hp
			hips_m = t_hips_rest + (hp_m - s_hips_rest) * hips_k_scale
		for tb: int in _order:
			var tp := _skel.get_bone_parent(tb)
			if src_of.has(tb):
				G[tb] = sq * (g_src[int(src_of[tb])] as Quaternion) * (fix[tb] as Quaternion)
			else:
				var lr := (_skel.get_bone_rest(tb)).basis.get_rotation_quaternion()
				G[tb] = (tq if tp < 0 else G[tp]) * lr
			if tp < 0:
				P[tb] = hips_m
			else:
				P[tb] = (P[tp] as Vector3) + (G[tp] as Quaternion) * ((_skel.get_bone_rest(tb)).origin * _mx.basis.get_scale())
		# Arms out of the body (Rauel Q6, Q37).
		# (Rauel Q36) The moment the hands come closest to the body.
		for hn in ["LeftHand", "RightHand"]:
			var hb := bone(hn)
			if hb >= 0:
				var dd := Vector2((P[hb] as Vector3).x - hips_m.x, (P[hb] as Vector3).z - hips_m.z).length()
				if dd < closest:
					closest = dd
					stats.close_t = time
		if not _body.is_empty():
			var before := 0.0
			for arm: Array in arms:
				before = maxf(before, _arm_depth(arm, G, P, body_b))
			if before > 1e-4:
				stats.hit_frames += 1
			stats.before = maxf(stats.before, before * to_real)
			if fix_arms:
				for arm: Array in arms:
					_clear_arm(arm, G, P, body_b)
			var after := 0.0
			for arm: Array in arms:
				after = maxf(after, _arm_depth(arm, G, P, body_b))
			stats.after = maxf(stats.after, after * to_real)
		# Feet (Rauel Q10).
		var lift := 0.0
		if kind == "stand":
			var low := INF
			for fn in FEET:
				var fb := bone(fn)
				if fb >= 0:
					low = minf(low, (P[fb] as Vector3).y)
			if low != INF:
				lift = ground - low
		elif kind == "free":
			var low2 := INF
			for tb: int in P:
				low2 = minf(low2, (P[tb] as Vector3).y)
			if low2 < ground:
				lift = ground - low2
		hips_m.y += lift
		if kind == "stand" and lift != 0.0:
			var low3 := INF
			for fn in FEET:
				var fb := bone(fn)
				if fb >= 0:
					low3 = minf(low3, (P[fb] as Vector3).y + lift)
			stats.feet = maxf(stats.feet, absf(low3 - ground) * to_real)
		# Back to each bone's turn from its parent, in the skeleton's space.
		for tb in nt:
			var tp := _skel.get_bone_parent(tb)
			var parent_g: Quaternion = tq if tp < 0 else G[tp]
			var local_t: Quaternion = parent_g.inverse() * (G[tb] as Quaternion)
			out.rotation_track_insert_key(int(out_rot[tb]), time, local_t.normalized())
		out.position_track_insert_key(hips_k, time, mx_inv * hips_m)
	return out


## Turns the upper arm out until the elbow, forearm and hand are clear of
## the body (G and P are changed in place for the arm's bones).
func _clear_arm(arm: Array, G: Dictionary, P: Dictionary, body_b: Dictionary) -> void:
	var a := bone(arm[0])
	var fa := bone(arm[1])
	var h := bone(arm[2])
	if a < 0 or fa < 0 or h < 0:
		return
	for _pass in 3:
		var worst := 0.0
		var push := Vector3.ZERO
		var at := Vector3.ZERO
		var hand_tip: Vector3 = P[h] + ((P[h] as Vector3) - (P[fa] as Vector3)) * 0.45
		for p: Vector3 in [P[fa], ((P[fa] as Vector3) + (P[h] as Vector3)) * 0.5, P[h], hand_tip]:
			var r := _inside_posed(p, G, P, body_b)
			if float(r[0]) > worst:
				worst = r[0]
				push = r[1]
				at = p
		if worst <= 1e-5:
			return
		var sh: Vector3 = P[a]
		var from := at - sh
		var to := at + push * worst - sh
		if from.length() < 1e-5 or to.length() < 1e-5:
			return
		var q := Quaternion(from.normalized(), to.normalized())
		# Turn the whole arm (and the hand and fingers) about the shoulder.
		for tb: int in G:
			if tb == a or _is_below(tb, a):
				G[tb] = q * (G[tb] as Quaternion)
				P[tb] = sh + q * ((P[tb] as Vector3) - sh)


func _arm_depth(arm: Array, G: Dictionary, P: Dictionary, body_b: Dictionary) -> float:
	var fa := bone(arm[1])
	var h := bone(arm[2])
	if fa < 0 or h < 0:
		return 0.0
	var worst := 0.0
	var hand_tip: Vector3 = P[h] + ((P[h] as Vector3) - (P[fa] as Vector3)) * 0.45
	for p: Vector3 in [P[fa], ((P[fa] as Vector3) + (P[h] as Vector3)) * 0.5, P[h], hand_tip]:
		worst = maxf(worst, float(_inside_posed(p, G, P, body_b)[0]))
	return worst


func _is_below(tb: int, top: int) -> bool:
	var p := _skel.get_bone_parent(tb)
	while p >= 0:
		if p == top:
			return true
		p = _skel.get_bone_parent(p)
	return false


## A posed point taken back into the body's rest shape (through the nearest
## body bone), tested, and the way out turned back to the pose.
func _inside_posed(p: Vector3, G: Dictionary, P: Dictionary, body_b: Dictionary) -> Array:
	var use := -1
	for s in ["Spine2", "Spine1", "Spine", "Hips"]:
		if not body_b.has(s):
			continue
		var b: int = body_b[s]
		use = b
		if p.y >= (P[b] as Vector3).y - 0.02:
			break
	if use < 0:
		return [0.0, Vector3.ZERO]
	var tq := _mx.basis.get_rotation_quaternion()
	var rest_q := tq * (_rest_g[use] as Transform3D).basis.get_rotation_quaternion()
	var turn: Quaternion = rest_q * (G[use] as Quaternion).inverse()
	var rp := _mpos(use) + turn * (p - (P[use] as Vector3))
	var r := _inside(rp)
	if float(r[0]) <= 0.0:
		return r
	return [r[0], (turn.inverse() * (r[1] as Vector3)).normalized()]
