class_name QuakeRipple
extends Node3D
## (Nov 21, Rauel's answers, design/nov21-batch3.md) A landed 25,000+ combo
## in Basher Park: the ground itself ripples out from where the car landed,
## like the Hammer of Tyrone's rolling road but round. One big ripple (1 m
## high) and two smaller ones 0.2 s apart roll out to 15 m in about 1 s,
## sinking as they go. They hug the ground (ramps, slopes), skip drops and
## walls, and wear the ground's own material (the parks' ground shaders and
## textures are laid in world space, so the pattern carries on up the hump).
## A little dust along the ripple, the hammer's rumble, a camera shake.
## Look only: nothing is moved.
##   QuakeRipple.spawn(parent, at, camera)

const REACH := 15.0          ## metres from the middle
const TIME := 1.0            ## seconds to roll out
const HEIGHTS := [1.0, 0.6, 0.35]
const DELAY := 0.2           ## seconds between the ripples
const BAND := 1.6            ## half the hump's width (m)
const START_R := 1.5
const STEP_R := 0.75         ## the ground's sampling, radially (m)
const DROP := 2.5            ## ground this far off the middle's: a drop or a wall, skipped
const SHAKE := 0.4

var angles := 72
var _rings := 0
var _h := PackedFloat32Array()      # ground heights, [ring * angles + a] (NAN: none)
var _mat_of := PackedInt32Array()   # which material, same index (-1: none)
var _mats: Array[Material] = []
var _mesh: MeshInstance3D
var _t := 0.0
var _center := Vector3.ZERO
var _dust: CPUParticles3D


static func spawn(parent: Node, at: Vector3, camera: Node = null, light := false) -> QuakeRipple:
	var q := QuakeRipple.new()
	q.name = "QuakeRipple"
	if light:
		q.angles = 40
	parent.add_child(q)
	q.global_position = Vector3.ZERO
	q._start(at, camera)
	return q


func _start(at: Vector3, camera: Node) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_center = at
	_sample()
	_mesh = MeshInstance3D.new()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	# The rumble (the hammer's) and the shake.
	var r := AudioStreamPlayer3D.new()
	r.stream = load("res://assets/sfx/rumble.wav")
	r.bus = &"SFX"
	r.volume_db = 4.0
	r.unit_size = 14.0
	add_child(r)
	r.global_position = at
	r.play()
	get_tree().create_timer(TIME + DELAY * 2.0 + 0.4).timeout.connect(func(): if is_instance_valid(r): r.stop())
	if camera and camera.has_method("shake"):
		camera.call("shake", SHAKE)
	# A little dust, thrown up round the ring.
	_dust = Weapons.puffs(Color(0.62, 0.56, 0.48, 0.55), 36, 0.9, 0.7)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_height = 0.2
	_dust.emission_ring_radius = START_R
	_dust.emission_ring_inner_radius = START_R - 0.5
	_dust.direction = Vector3.UP
	_dust.spread = 35.0
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 3.0
	_dust.gravity = Vector3(0, -2.0, 0)
	_dust.scale_amount_min = 0.8
	_dust.scale_amount_max = 1.6
	add_child(_dust)
	_dust.global_position = at + Vector3.UP * 0.2
	_dust.emitting = true
	_update()


## The ground round the middle, once: heights and materials on a polar grid.
func _sample() -> void:
	_rings = int(ceil((REACH + BAND) / STEP_R)) + 1
	_h.resize(_rings * angles)
	_mat_of.resize(_rings * angles)
	var space := get_world_3d().direct_space_state
	for ri in _rings:
		var rad := ri * STEP_R
		for a in angles:
			var ang := TAU * a / angles
			var p := _center + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 6.0, 1)
			q.collide_with_areas = false
			var hit := space.intersect_ray(q)
			var i := ri * angles + a
			if hit.is_empty() or (hit.normal as Vector3).y < 0.6 or absf((hit.position as Vector3).y - _center.y) > DROP:
				_h[i] = NAN
				_mat_of[i] = -1
				continue
			_h[i] = (hit.position as Vector3).y
			_mat_of[i] = _material_index(hit.collider)
	# A wall or drop cuts off what's beyond it along that line.
	for a in angles:
		var cut := false
		for ri in _rings:
			var i := ri * angles + a
			if cut:
				_h[i] = NAN
			elif is_nan(_h[i]) and ri > 0:
				cut = true


func _material_index(col: Object) -> int:
	var mat: Material = null
	var n := col as Node
	if n:
		for c in [n] + n.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				mat = mi.material_override if mi.material_override else mi.get_active_material(0)
				if mat:
					break
	if mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5, 0.47, 0.42)
		m.roughness = 1.0
		mat = m
	var k := _mats.find(mat)
	if k < 0:
		_mats.append(mat)
		k = _mats.size() - 1
	return k


func _ground(rad: float, a: int) -> float:
	var f := rad / STEP_R
	var r0 := clampi(int(f), 0, _rings - 1)
	var r1 := mini(r0 + 1, _rings - 1)
	var h0 := _h[r0 * angles + a]
	var h1 := _h[r1 * angles + a]
	if is_nan(h0) or is_nan(h1):
		return NAN
	return lerpf(h0, h1, f - r0)


func _process(delta: float) -> void:
	_t += delta
	_update()
	if _t > TIME + DELAY * (HEIGHTS.size() - 1) + 0.1:
		_mesh.mesh = null
		if _t > TIME + DELAY * 2.0 + 1.2:
			queue_free()


## The ripples now: one mesh, a surface per ground material.
func _update() -> void:
	var tools := {}
	var lead_r := START_R
	for w in HEIGHTS.size():
		var k := (_t - DELAY * w) / TIME
		if k < 0.0 or k > 1.0:
			continue
		var e := 1.0 - pow(1.0 - k, 2.0)            # rolls out, easing
		var r := lerpf(START_R, REACH, e)
		var h: float = HEIGHTS[w] * minf(k / 0.08, 1.0) * pow(1.0 - k, 0.8)
		if w == 0:
			lead_r = r
		if h < 0.01:
			continue
		var cuts := 6
		for a in angles:
			var a2 := (a + 1) % angles
			for c in cuts:
				var d0 := -BAND + 2.0 * BAND * c / cuts
				var d1 := -BAND + 2.0 * BAND * (c + 1) / cuts
				var r0 := r + d0
				var r1 := r + d1
				if r0 < 0.3:
					continue
				var mi := _mat_of[clampi(int(round(r / STEP_R)), 0, _rings - 1) * angles + a]
				if mi < 0:
					continue
				var q := [_vtx(r0, a, d0, h), _vtx(r1, a, d1, h), _vtx(r1, a2, d1, h), _vtx(r0, a2, d0, h)]
				if q.any(func(v): return v == null):
					continue
				if not tools.has(mi):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[mi] = st
				var st: SurfaceTool = tools[mi]
				for v in [q[0], q[2], q[1], q[0], q[3], q[2]]:
					st.add_vertex(v)
	if tools.is_empty():
		_mesh.mesh = null
	else:
		var am := ArrayMesh.new()
		for mi in tools:
			var st: SurfaceTool = tools[mi]
			st.generate_normals()
			st.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, _mats[mi])
		_mesh.mesh = am
	if _dust:
		_dust.emission_ring_radius = lead_r
		_dust.emission_ring_inner_radius = maxf(lead_r - 0.6, 0.0)
		if _t > TIME * 0.7:
			_dust.emitting = false


func _vtx(rad: float, a: int, d: float, h: float) -> Variant:
	var g := _ground(rad, a)
	if is_nan(g):
		return null
	var ang := TAU * a / angles
	var bump := 0.5 * (1.0 + cos(PI * clampf(d / BAND, -1.0, 1.0)))
	return Vector3(_center.x + cos(ang) * rad, g + 0.03 + h * bump, _center.z + sin(ang) * rad)
