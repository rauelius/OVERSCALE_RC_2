class_name MudField
extends Node3D
## Thick mud beside the road. Drive off the edge into it and you bog down
## (low grip, low top speed); stay in it too long and something comes up out
## of it for you - a giant hand that squashes the car (Dudleytown), a swamp
## head that swallows it (Jeremy Swamp Road), a pirate's hook that drags it
## under (Captain Kidd's) - and you're put back at the last checkpoint.
##
## Mud is "on the ground, past a road's edge, not too far from one": no
## areas to place, so it lines every road of the track. `areas` (xz
## rectangles) limits it to parts of the map.

@export_enum("hand", "head", "hook") var grabber := "hand"
## Seconds in the mud before it gets you.
@export var grab_after := 7.0
## How far past a road's edge the mud starts, and how far it reaches.
@export var road_margin := 0.8
@export var reach := 34.0
## Only here (xz rectangles); empty = beside every road.
@export var areas: Array[Rect2] = []
## Never here (xz rectangles), e.g. a marsh with its own rules.
@export var exclude_areas: Array[Rect2] = []
## Only between these heights.
@export var y_min := -1.0e9
@export var y_max := 1.0e9
## Mud only on the ground (Terrain), not on roofs or decks.
@export var terrain_only := true
## The fog over the mud (Oct 8): a car flying off the road through it is
## dragged back like mud (its sideways and forward speed bleeds away at
## this rate), so a jump can't carry you off the map. 0 = no fog drag.
@export var air_drag := 0.0
## The bogging down and the grabber (Oct 11, Rauel: off at Dudleytown -
## "I want these environmental effects removed"). The fog drag stays.
@export var bog := true
## How far past the road's edge the fog starts dragging.
@export var air_margin := 3.0

var _roads: Array[RoadPath] = []
var _state := {}       # car -> [seconds in, seconds out, in mud?]
var _busy := {}        # cars being grabbed
var _tick := 0


func _physics_process(delta: float) -> void:
	if _roads.is_empty():
		var root := owner if owner else get_parent()
		var holder := root.get_node_or_null("Roads") if root else null
		if holder:
			for n in holder.find_children("*", "RoadPath", true, false):
				_roads.append(n as RoadPath)
		if _roads.is_empty():
			return
		_dress_ground.call_deferred()
	_tick += 1
	var now := Time.get_ticks_msec()
	var i := 0
	for node in get_tree().get_nodes_in_group("cars"):
		var c := node as RCCar
		i += 1
		if c == null or _busy.has(c) or not c.controls_enabled:
			continue
		var st: Array = _state.get(c, [0.0, 0.0, false, false])
		if st.size() < 4:
			st.append(false)
		if (_tick + i) % 3 == 0:
			st[2] = _in_mud(c)
			st[3] = air_drag > 0.0 and not c.is_on_floor() and c.cannon_left <= 0.0 and _in_fog(c)
		if st[3]:
			var k := exp(-air_drag * delta)
			c.velocity.x *= k
			c.velocity.z *= k
			c.speed *= k
			c.mud_until = now + 160
		if st[2] and bog:
			c.mud_until = now + 160
			c.offtrack_excused_until = now + 400
			st[0] += delta
			st[1] = 0.0
			if st[0] >= grab_after:
				st[0] = 0.0
				_grab(c)
		else:
			st[1] += delta
			if st[1] > 0.6:
				st[0] = 0.0
		_state[c] = st


func _in_mud(c: RCCar) -> bool:
	var p := c.global_position
	if p.y < y_min or p.y > y_max or c.is_grinding:
		return false
	if not areas.is_empty():
		var inside := false
		for r in areas:
			if r.has_point(Vector2(p.x, p.z)):
				inside = true
				break
		if not inside:
			return false
	for r in exclude_areas:
		if r.has_point(Vector2(p.x, p.z)):
			return false
	# On (or just over) the ground, not on a road or anything built.
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 2.0)
	q.exclude = [c.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	if terrain_only and not _is_terrain(hit.collider as Node):
		return false
	var near := INF
	for r in _roads:
		if not r.is_visible_in_tree():
			continue
		var cv := r.curve
		var off := cv.get_closest_offset(r.to_local(p))
		var rp := r.to_global(cv.sample_baked(off))
		if absf(rp.y - p.y) > 8.0:
			continue
		near = minf(near, Vector2(rp.x - p.x, rp.z - p.z).length() - r.width_at(off) * 0.5)
	return near > road_margin and near < reach


## Off the road's edge (by air_margin) and within the fog, any height.
func _in_fog(c: RCCar) -> bool:
	var p := c.global_position
	if not areas.is_empty():
		var inside := false
		for r in areas:
			if r.has_point(Vector2(p.x, p.z)):
				inside = true
				break
		if not inside:
			return false
	for r in exclude_areas:
		if r.has_point(Vector2(p.x, p.z)):
			return false
	var near := INF
	var away := Vector2.ZERO
	for r in _roads:
		if not r.is_visible_in_tree():
			continue
		var cv := r.curve
		var off := cv.get_closest_offset(r.to_local(p))
		var rp := r.to_global(cv.sample_baked(off))
		if absf(rp.y - p.y) > 25.0:
			continue
		var e := Vector2(rp.x - p.x, rp.z - p.z).length() - r.width_at(off) * 0.5
		if e < near:
			near = e
			away = Vector2(p.x - rp.x, p.z - rp.z).normalized()
	# Only while heading away from the road (not on the way back to it).
	var moving_out := Vector2(c.velocity.x, c.velocity.z).dot(away) > 2.0
	return moving_out and near > air_margin and near < reach + 20.0


func _is_terrain(n: Node) -> bool:
	while n and n.get_parent():
		if String(n.name) == "Terrain":
			return true
		n = n.get_parent()
	return false


func _grab(c: RCCar) -> void:
	_busy[c] = true
	c.hold(3.0)
	var g := Grab.new()
	g.kind = grabber
	g.car = c
	g.done.connect(func(): _busy.erase(c))
	get_parent().add_child(g)
	g.global_position = c.global_position


## One grab: builds its monster, plays it out, puts the car back.
class Grab extends Node3D:
	signal done
	var kind := "hand"
	var car: RCCar
	var _t := 0.0
	var _rig: Node3D
	var _a: Node3D          # moving parts (fingers / upper jaw / hook)
	var _b: Node3D          # lower jaw
	var _start := Vector3.ZERO
	var _yaw := 0.0
	var _hit := false
	var _respawned := false
	var _snd: AudioStreamPlayer3D

	var _stamp := 0

	func _ready() -> void:
		_stamp = car._last_respawn_ms
		_start = car.global_position
		var f := -car.global_basis.z
		_yaw = atan2(-f.x, -f.z)
		_snd = AudioStreamPlayer3D.new()
		_snd.bus = "SFX"
		_snd.unit_size = 14.0
		add_child(_snd)
		_rig = Node3D.new()
		add_child(_rig)
		_rig.rotation.y = _yaw
		match kind:
			"hand": _build_hand()
			"head": _build_head()
			_: _build_hook()
		_play("mud_squelch", 2.0)

	func _play(nm: String, db := 0.0) -> void:
		var path := SfxPath.sfx(nm)
		if not ResourceLoader.exists(path):
			return
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 16.0
		p.volume_db = db
		p.stream = load(path)
		add_child(p)
		p.play()

	func _mat(col: Color, rough := 0.8, emit := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		if emit > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = emit
		return m

	func _part(mesh: Mesh, mat: Material, xf: Transform3D, parent: Node3D) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.transform = xf
		parent.add_child(mi)
		return mi

	func _box(size: Vector3) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = size
		return b

	func _capsule(r: float, h: float) -> CapsuleMesh:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = h
		return c

	# -------- the hand: up out of the mud, then down flat on the car
	func _build_hand() -> void:
		var skin := _mat(Color(0.52, 0.44, 0.36), 0.85)   # grey-brown, caked in mud
		_a = Node3D.new()
		_rig.add_child(_a)
		_part(_box(Vector3(5.0, 1.4, 5.5)), skin, Transform3D.IDENTITY, _a)            # palm
		for k in 4:
			var x := -1.9 + k * 1.27
			_part(_capsule(0.55, 4.4 - absf(k - 1.5) * 0.4), skin, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, -0.2, -4.6)), _a)
		_part(_capsule(0.6, 3.2), skin, Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-3.4, -0.2, -0.6)), _a)   # thumb
		_part(_capsule(1.7, 8.0), skin, Transform3D(Basis.IDENTITY, Vector3(0, 4.4, 2.6)), _a)   # wrist and arm
		_a.position = Vector3(0, -9.0, 0)
		_a.rotation.x = -1.2

	# -------- the swamp head: rises under the car and closes its jaws
	func _build_head() -> void:
		var hide_mat := _mat(Color(0.2, 0.3, 0.16), 0.7)
		var mouth := _mat(Color(0.35, 0.06, 0.06), 0.9)
		var tooth := _mat(Color(0.95, 0.92, 0.8), 0.4)
		var eye := _mat(Color(1.0, 0.85, 0.1), 0.3, 3.0)
		_b = Node3D.new()      # lower jaw
		_rig.add_child(_b)
		_part(_box(Vector3(6.0, 1.2, 7.0)), hide_mat, Transform3D(Basis.IDENTITY, Vector3(0, -0.6, -2.5)), _b)
		_part(_box(Vector3(5.2, 0.2, 6.2)), mouth, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -2.5)), _b)
		_a = Node3D.new()      # upper jaw and skull
		_rig.add_child(_a)
		_part(_box(Vector3(6.4, 2.6, 7.4)), hide_mat, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, -2.6)), _a)
		_part(_box(Vector3(5.2, 0.2, 6.2)), mouth, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, -2.5)), _a)
		for s: float in [-1.0, 1.0]:
			_part(SphereMesh.new(), eye, Transform3D(Basis.from_scale(Vector3(0.9, 0.9, 0.9)), Vector3(s * 2.0, 2.9, -4.4)), _a)
		for k in 6:
			var x := -2.3 + k * 0.92
			var pr := PrismMesh.new()
			pr.size = Vector3(0.5, 0.8, 0.5)
			_part(pr, tooth, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, -0.35, -5.6)), _a)
			_part(pr, tooth, Transform3D(Basis.IDENTITY, Vector3(x, 0.4, -5.6)), _b)
		_rig.position = Vector3(0, -7.0, 0)
		_rig.scale = Vector3.ONE * 1.5
		_a.rotation.x = -1.15   # open wide

	# -------- the hook: up out of the mud ahead of the car, over, and drag
	# it under (ahead, so the camera behind sees it coming)
	func _build_hook() -> void:
		var iron := _mat(Color(0.55, 0.56, 0.6), 0.35)
		var sleeve := _mat(Color(0.35, 0.12, 0.1), 0.9)
		_a = Node3D.new()
		_rig.add_child(_a)
		_part(_capsule(1.3, 7.0), sleeve, Transform3D(Basis.IDENTITY, Vector3(0, -3.5, 0)), _a)
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.28
		shaft.bottom_radius = 0.35
		shaft.height = 3.5
		_part(shaft, iron, Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)), _a)
		for k in 9:
			var a := PI * k / 8.0
			var seg := CylinderMesh.new()
			seg.top_radius = 0.26 - k * 0.02
			seg.bottom_radius = 0.28 - k * 0.02
			seg.height = 0.9
			var p := Vector3(0, 3.4 + sin(a) * 1.4, -1.4 + cos(a) * 1.4)
			_part(seg, iron, Transform3D(Basis(Vector3.RIGHT, a), p), _a)
		_a.position = Vector3(0, -8.0, -5.0)
		_a.rotation.y = PI   # the hook's curl faces back at the car
		_a.scale = Vector3.ONE * 1.6

	func _process(delta: float) -> void:
		if not is_instance_valid(car):
			queue_free()
			return
		_t += delta
		# Something else already put the car back (a catch, a reset): stop
		# dragging it about.
		if not _respawned and car._last_respawn_ms != _stamp:
			_respawned = true
			done.emit()
		match kind:
			"hand": _play_hand()
			"head": _play_head()
			_: _play_hook()

	func _finish_at(t_end: float, respawn_at: float) -> void:
		if not _respawned and _t >= respawn_at:
			_respawned = true
			car.respawn()
			done.emit()
		if _t >= t_end:
			queue_free()

	func _play_hand() -> void:
		var t := _t
		if t < 0.45:
			# Up out of the mud beside the car, palm down, fingers out.
			var k := smoothstep(0.0, 1.0, t / 0.45)
			_a.position = Vector3(0, lerpf(-9.0, 7.0, k), lerpf(2.0, 0.5, k))
			_a.rotation.x = lerpf(-1.2, -0.25, k)
		elif t < 0.62:
			# Down flat on top of it.
			var k := smoothstep(0.0, 1.0, (t - 0.45) / 0.17)
			_a.position = Vector3(0, lerpf(7.0, 1.7, k), 0.5)
			_a.rotation.x = lerpf(-0.25, 0.0, k)
		else:
			if not _hit:
				_hit = true
				_play("hand_slam", 3.0)
				car.squish(0.75)
			# Push it down into the mud.
			var k := clampf((t - 0.75) / 0.9, 0.0, 1.0)
			_a.position = Vector3(0, 1.7 - k * 4.0, 0.5)
			if not _respawned:
				car.global_position = _start + Vector3(0, -k * 3.0, 0)
		_finish_at(2.2, 1.5)

	func _play_head() -> void:
		var t := _t
		if t < 0.55:
			# Up round the car, mouth wide.
			_rig.position = Vector3(0, lerpf(-9.0, 0.2, smoothstep(0.0, 1.0, t / 0.55)), 2.5)
		elif t < 0.71:
			_a.rotation.x = lerpf(-1.15, 0.0, (t - 0.55) / 0.16)   # SNAP
		else:
			if not _hit:
				_hit = true
				_play("chomp", 3.0)
				car.visible = false
			var k := clampf((t - 0.85) / 0.8, 0.0, 1.0)
			_rig.position = Vector3(0, 0.2 - k * 10.0, 2.5)
			_rig.rotation.x = -k * 0.4
		_finish_at(2.0, 1.4)

	func _play_hook() -> void:
		var t := _t
		if t < 0.45:
			# Up out of the mud just ahead of the car.
			var k := smoothstep(0.0, 1.0, t / 0.45)
			_a.position = Vector3(0, lerpf(-8.0, 1.0, k), -5.0)
			_a.rotation.x = 0.0
		elif t < 0.7:
			# Lean over and hook it.
			var k := smoothstep(0.0, 1.0, (t - 0.45) / 0.25)
			_a.rotation.x = lerpf(0.0, 0.9, k)
			_a.position = Vector3(0, 1.0, lerpf(-5.0, -3.2, k))
		else:
			if not _hit:
				_hit = true
				_play("hook_drag", 3.0)
			# Drag it forward and under.
			var k := clampf((t - 0.7) / 0.9, 0.0, 1.0)
			_a.position = Vector3(0, 1.0 - k * 6.0, -3.2 - k * 3.0)
			if not _respawned:
				car.global_position = _start + _rig.global_basis * Vector3(0, -k * 3.5, -k * 4.0)
				if k > 0.6 and not _snd.playing:
					_snd.stream = load("res://assets/sfx/splash.wav")
					_snd.play()
		_finish_at(2.0, 1.6)


# --- The look (Dec 8, Rauel's quick-job answers Q5-Q13, Q33-Q38) -----------------

## Draws the mud where this mud is: the banks beside the road (MudBanks*
## meshes: real churned mud instead of the flat glossy brown) and, on the
## ground (Terrain), a strip along every road from road_margin to reach past
## its edge (within `areas`, outside `exclude_areas`), painted once into a
## top-down mask the terrain shader reads. Entry Phone keeps the old look.
## Looks only: the bogging down and the grabber are unchanged (Q40).
var dressed := false
var mask: ImageTexture


func _dress_ground() -> void:
	if dressed:
		return
	dressed = true
	var S := get_node_or_null("/root/Settings")
	if S and S.has_method("entry") and bool(S.call("entry")):
		return
	# (RC 2, ground-and-walls Q14) tuning.cfg's [ground_look] mud_roads = false:
	# the banks and the ground keep today's flat mud.
	if not GroundLook.on("mud_roads"):
		return
	var root: Node = owner if owner else get_parent()
	while root and root.get_parent() and root.get_parent() != get_tree().root:
		root = root.get_parent()
	if root == null:
		return
	for n in root.find_children("MudBanks*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var old := mi.material_override as StandardMaterial3D
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/mud_banks.gdshader")
		if old:
			m.set_shader_parameter("base_color", old.albedo_color)
		mi.material_override = m
	var terrain := root.get_node_or_null("Terrain")
	if terrain == null:
		return
	var mats: Array[ShaderMaterial] = []
	for n in terrain.find_children("*", "MeshInstance3D", true, false):
		var sm := (n as MeshInstance3D).material_override as ShaderMaterial
		if sm and sm.shader and sm.shader.resource_path.ends_with("terrain.gdshader"):
			mats.append(sm)
	if mats.is_empty():
		return
	_paint_mask()
	if mask == null:
		return
	for sm in mats:
		sm.set_shader_parameter("mud_on", true)
		sm.set_shader_parameter("mud_mask", mask)
		sm.set_shader_parameter("mud_rect", _rect)


var _rect := Vector4.ZERO


func _paint_mask() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r in _roads:
		if not r.is_visible_in_tree() or r.curve == null:
			continue
		for i in r.curve.point_count:
			var g := r.to_global(r.curve.get_point_position(i))
			lo = Vector2(minf(lo.x, g.x), minf(lo.y, g.z))
			hi = Vector2(maxf(hi.x, g.x), maxf(hi.y, g.z))
	if lo.x == INF:
		return
	var pad := reach + 30.0
	lo -= Vector2(pad, pad)
	hi += Vector2(pad, pad)
	var size := maxf(hi.x - lo.x, hi.y - lo.y)
	var res := 512
	var px := maxf(size / res, 1.0)
	res = mini(512, ceili(size / px))
	size = px * res
	_rect = Vector4(lo.x, lo.y, size, size)
	var buf := PackedByteArray()
	buf.resize(res * res)
	buf.fill(0)
	for r in _roads:
		if not r.is_visible_in_tree() or r.curve == null:
			continue
		var L := r.curve.get_baked_length()
		var d := 0.0
		var step := maxf(2.0, reach * 0.25)
		while d <= L:
			var g := r.to_global(r.curve.sample_baked(d))
			var half := r.width_at(d) * 0.5
			var r_out := half + reach
			var cx := (g.x - lo.x) / px
			var cy := (g.z - lo.y) / px
			var R := ceili(r_out / px)
			for iy in range(maxi(0, floori(cy) - R), mini(res, floori(cy) + R + 1)):
				var wz := lo.y + (iy + 0.5) * px
				for ix in range(maxi(0, floori(cx) - R), mini(res, floori(cx) + R + 1)):
					var wx := lo.x + (ix + 0.5) * px
					var dist := Vector2(wx - g.x, wz - g.z).length()
					if dist > r_out:
						continue
					var v := clampf((r_out - dist) / 3.0, 0.0, 1.0)
					var k := iy * res + ix
					var b := int(v * 255.0)
					if b <= buf[k]:
						continue
					if not _mud_allowed(Vector2(wx, wz)):
						continue
					buf[k] = b
			d += step
	var img := Image.create_from_data(res, res, false, Image.FORMAT_L8, buf)
	mask = ImageTexture.create_from_image(img)


func _mud_allowed(p: Vector2) -> bool:
	if not areas.is_empty():
		var inside := false
		for r in areas:
			if r.has_point(p):
				inside = true
				break
		if not inside:
			return false
	for r in exclude_areas:
		if r.has_point(p):
			return false
	return true
