class_name PinballFlipper
extends Node3D
## A giant pinball flipper lying flat on the playfield. It fires on a
## steady beat: its lamps blink and the solenoid clicks first, then it snaps
## round. Any car on the paddle (or in its sweep) when it fires is flung up
## the table to `target` - a timed shortcut. Miss the timing and you just
## drive over it.
##
## The node sits at the pivot, its -Z pointing up the table. At rest the
## paddle points along local +X (side 1) or -X (side -1); firing swings
## the tip `swing_deg` round toward -Z.

@export var length := 8.0
@export var paddle_width := 2.6
@export var swing_deg := 55.0
@export var side := 1.0
@export var period := 3.2
@export var warn := 0.9
@export var phase := 0.0
@export var target := Vector3.ZERO
@export var flight_time := 2.2
@export var land_speed := 36.0

var _t := 0.0
var _arm: Node3D
var _lamp_mat: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _lamps: Array[MeshInstance3D] = []
var _clicked := false
var _fired := false


func _ready() -> void:
	_t = phase * period
	_arm = Node3D.new()
	add_child(_arm)
	var body := Weapons.lit(Color(0.95, 0.95, 0.92), 0.25)
	var rubber := Weapons.lit(Color(0.85, 0.12, 0.1), 0.6)
	# A tapered paddle: wide at the pivot, narrow at the tip, low enough
	# to drive over.
	for i in 6:
		var k := float(i) / 6.0
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := lerpf(paddle_width, paddle_width * 0.45, k)
		bm.size = Vector3(length / 6.0 + 0.1, 0.35, w)
		seg.mesh = bm
		seg.material_override = body
		seg.position = Vector3(side * (k + 0.5 / 6.0) * length, 0.17, 0)
		_arm.add_child(seg)
		var band := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(length / 6.0 + 0.1, 0.4, 0.25)
		band.mesh = rb
		band.material_override = rubber
		band.position = seg.position + Vector3(0, 0.02, -w * 0.5)
		_arm.add_child(band)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = paddle_width * 0.55
	hm.bottom_radius = paddle_width * 0.55
	hm.height = 0.5
	hub.mesh = hm
	hub.material_override = Weapons.lit(Color(0.75, 0.75, 0.78), 0.3)
	hub.position.y = 0.25
	_arm.add_child(hub)
	_lamp_off = Weapons.lit(Color(0.4, 0.25, 0.05), 0.5)
	_lamp_mat = Weapons.lit(Color(1.0, 0.75, 0.15), 0.4, 4.0)
	for k in 3:
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.5
		lamp.mesh = sm
		lamp.position = Vector3(side * length * (0.3 + k * 0.25), 0.4, 0)
		lamp.material_override = _lamp_off
		_arm.add_child(lamp)
		_lamps.append(lamp)


## 0 at rest .. 1 fully up.
func _lift(u: float) -> float:
	var fire_at := period - 0.5
	if u < fire_at:
		return 0.0
	var s := u - fire_at
	if s < 0.08:
		return s / 0.08
	if s < 0.3:
		return 1.0
	return clampf(1.0 - (s - 0.3) / 0.2, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var u := fposmod(_t, period)
	var fire_at := period - 0.5
	var warning := u > fire_at - warn and u < fire_at
	var on := warning and fposmod(u * 6.0, 1.0) < 0.5
	for lamp in _lamps:
		lamp.material_override = _lamp_mat if on else _lamp_off
	if warning and not _clicked:
		_clicked = true
		_fired = false
		if _player_near(60.0):
			Weapons.play_at(self, global_position, "flipper_click", -6.0)
	var lift := _lift(u)
	_arm.rotation.y = side * deg_to_rad(swing_deg) * lift
	if u >= fire_at and not _fired:
		_fired = true
		_clicked = false
		if _player_near(80.0):
			Weapons.play_at(self, global_position, "flipper", 0.0)
		_fling()


## Every car on the paddle or in its sweep gets launched.
func _fling() -> void:
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car.in_cannon_flight():
			continue
		var lp := to_local(car.global_position)
		if absf(lp.y) > 2.5:
			continue
		var r := Vector2(lp.x, lp.z).length()
		if r > length + 1.0:
			continue
		# Angle round from the rest position toward the up position.
		var a := atan2(-lp.z, lp.x * side)   # 0 along the paddle, + toward the swing
		if a < -0.45 or a > deg_to_rad(swing_deg) + 0.35:
			continue
		var p := car.global_position
		var t := flight_time
		var g := Vector3.DOWN * car.gravity
		var v := (target - p - 0.5 * g * t * t) / t
		car.fire_cannon(v, t, land_speed)
		if OS.has_environment("TRACE_FLIPS"):
			print("FLIPPED ", car.name)
		car.pad_boosted.emit()


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
