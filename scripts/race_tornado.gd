class_name RaceTornado
extends Node3D
## Tornado as a racing item (Oct 8, Rauel: try Olivia's battle special in
## racing). A twister set loose down the track ahead of you. It weaves
## across the road and picks up every car it meets (once each): up in the
## air, spun out, dropped back down. A shield blocks it. It overtakes
## slowly, so it's a pack-breaker for the back of the field. Made by
## Weapons.use().

@export var life := 7.0
@export var catch_radius := 4.6
@export var spin_seconds := 1.4

var owner_car: RCCar
var _age := 0.0
var _d := 0.0
var _lat := 0.0
var _route: Path3D
var _len := 0.0
var _speed := 36.0
var _caught: Array = []
var _model: Node3D
var _wind: AudioStreamPlayer3D


func launch(car: RCCar) -> void:
	owner_car = car
	var rm := car.get_tree().get_first_node_in_group("race_manager")
	_route = rm.get("main_route") if rm else null
	global_position = car.global_position - car.global_basis.z * 4.0
	if _route:
		_len = _route.curve.get_baked_length()
		_d = _route.curve.get_closest_offset(_route.to_local(global_position))
		var f := _frame(_d)
		_lat = (global_position - f[0]).dot(f[2])
	_speed = maxf(36.0, car.speed + 8.0)
	_caught.append(car)
	_build()


func _frame(d: float) -> Array:
	var c := _route.curve
	var a := _route.to_global(c.sample_baked(fposmod(d, _len)))
	var b := _route.to_global(c.sample_baked(fposmod(d + 1.5, _len)))
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	return [a, fwd, right]


func _physics_process(delta: float) -> void:
	_age += delta
	if _model:
		_model.rotate_y(delta * 8.0)
		for w in _model.get_children():
			if w.has_meta("spin"):
				(w as Node3D).rotation.y += float(w.get_meta("spin")) * delta
		var k := clampf(minf(_age / 0.5, (life - _age) / 0.6), 0.0, 1.0)
		_model.scale = Vector3.ONE * lerpf(0.2, 1.0, k)
	if _age > life:
		queue_free()
		return
	if _route:
		_d += _speed * delta
		var f := _frame(_d)
		var want := sin(_age * 1.3) * 5.0
		_lat = lerpf(_lat, want, 1.0 - exp(-1.2 * delta))
		global_position = (f[0] as Vector3) + (f[2] as Vector3) * _lat
	else:
		global_position += -owner_car.global_basis.z * _speed * delta if is_instance_valid(owner_car) else Vector3.ZERO
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o in _caught:
			continue
		var rel := o.global_position - global_position
		if Vector2(rel.x, rel.z).length() < catch_radius and rel.y > -2.0 and rel.y < 9.0:
			_caught.append(o)
			if o.take_hit(spin_seconds, true, false, owner_car if is_instance_valid(owner_car) else null):
				o.velocity = o.velocity * 0.3 + Vector3.UP * 12.0
				o.floor_snap_length = 0.0
				o.set("_launch_left", 0.5)
				Weapons.play_at(get_parent(), o.global_position, "hammer_wind", 0.0)
				if is_instance_valid(owner_car):
					owner_car.scored_hit.emit()


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	# (Oct 23, Rauel: the look of Battlesville's whirlwind: kamionero's
	# whirlwind rings, wider and faster toward the top, as in the battle
	# Tornado. The old stacked rings if the model's missing.)
	var wind := Weapons.lit(Color(0.78, 0.8, 0.84, 0.55), 0.8, 0.6)
	wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wind.cull_mode = BaseMaterial3D.CULL_DISABLED
	var grow := 1.15   # (a little bigger than the battle one: as wide as it catches)
	for i in 5:
		var w := SpecialModels.make("whirl", (2.6 + i * 1.5) * grow)
		if w == null:
			break
		SpecialModels.tint(w, wind)
		w.position.y = (0.2 + i * 1.7 + 0.44 * (2.6 + i * 1.5) * 0.5) * grow
		w.rotation = Vector3(PI, i * 1.3, 0.0)   # each ring flipped to widen upward, like the funnel
		w.set_meta("spin", 6.0 + i * 2.5)
		for mi: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_model.add_child(w)
	if _model.get_child_count() == 0:
		for k in 8:
			var t := TorusMesh.new()
			var r := 0.7 + k * 0.55
			t.inner_radius = r
			t.outer_radius = r + 0.5 + k * 0.08
			t.rings = 20
			t.ring_segments = 6
			var mi := MeshInstance3D.new()
			mi.mesh = t
			var m := Weapons.lit(Color(0.72, 0.76, 0.82, 0.55), 0.8)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mi.material_override = m
			mi.position = Vector3(sin(k * 0.9) * 0.3, 0.5 + k * 1.15, cos(k * 0.9) * 0.3)
			mi.scale = Vector3(1, 0.6, 1)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_model.add_child(mi)
	var dust := Weapons.puffs(Color(0.65, 0.58, 0.48, 0.7), 40, 1.2, 0.5)
	dust.direction = Vector3.UP
	dust.spread = 30.0
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 8.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 2.5
	add_child(dust)
	dust.emitting = true
	var path := "res://assets/sfx/wind_rush_loop.wav"
	if ResourceLoader.exists(path):
		_wind = AudioStreamPlayer3D.new()
		_wind.stream = load(path)
		_wind.bus = "SFX"
		_wind.unit_size = 14.0
		add_child(_wind)
		_wind.play()
