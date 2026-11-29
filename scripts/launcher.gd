class_name Launcher
extends Area3D
## A launch ramp that fires cars along a set arc to a landing spot: drive
## onto it and you're flying. Every car (and every AI) lands in the same
## place, whatever speed it came in at. In the air, steering nudges you
## sideways a little.
##
## Set `target` (where to land, world position) and `flight_time`. The arc
## is worked out from the car's gravity.

@export var target := Vector3.ZERO
@export var flight_time := 3.0
## The car's speed when it lands.
@export var land_speed := 40.0
## (Nov 18, Rauel) A titan jump: in races the path is locked to the landing.
## MW Hospital's ramp is not one (it keeps the 11/16 feel).
@export var titan := true
## (Nov 26, Rauel) An invisible guard (Hubbard Park's summit jump): a car
## fired from here can't be knocked off the arc (clipping the ramp's edge or
## Castle Craig's wall used to send it into the lake), and for a moment after
## touching down it can't drop off the landing either. The flight itself is
## untouched: a car already on the arc never notices.
@export var guard := false
## (Nov 27, Rauel, Flurry Ridge: "100% chance ... will land. The player should
## NOT be able to come out of that titan jump") With the guard: no steering
## off the arc's line in the air either; the car stays over its path.
@export var lock_line := false
@export var size := Vector3(10.0, 3.0, 8.0)
@export var color := Color(1.0, 0.45, 0.1)

var _recent := {}
var _flights := {}      # (guard) car -> {from, v, t, landed (s since touching down, -1 in the air)}
const GUARD_SLACK := 4.0          # m/s of sudden change in one frame: a knock
const GUARD_AFTER := 2.5          # seconds the landing is watched
const GUARD_WIDE := 8.0           # m beside the landing (sideways to the flight), touching down: missed it
const LAND_AREA := 25.0           # (lock_line) m driven from the touchdown: the landing is made


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5, 0)
	add_child(shape)
	# Glowing chevrons so it reads as "this fires you".
	for k in 3:
		var m := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(size.x * 0.7, 0.08, 1.6)
		m.mesh = prism
		m.rotation_degrees = Vector3(-90, 0, 0)
		m.position = Vector3(0, 0.08, size.z * 0.35 - k * 2.2)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mat
		add_child(m)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	for c in _recent.keys():
		_recent[c] -= delta
		if _recent[c] <= 0.0:
			_recent.erase(c)


func _physics_process(delta: float) -> void:
	if not guard or _flights.is_empty():
		return
	for c in _flights.keys():
		var car := c as RCCar
		var fl: Dictionary = _flights[c]
		if not is_instance_valid(car) or car._last_respawn_ms != int(fl.stamp):
			_flights.erase(c)
			continue
		var g := Vector3.DOWN * car.gravity
		var down_here := car.is_on_floor() and car.global_position.distance_to(target) < 40.0
		if car.cannon_left > 0.0 and float(fl.landed) < 0.0 and not down_here:
			# In the air the flight's speed changes smoothly, frame to frame;
			# a sudden jump means something knocked the car (a wall, the
			# ramp's edge): undo that frame and carry on as if nothing had
			# happened. A car flying freely is never touched.
			if fl.has("good"):
				var k := RCCar.TITAN_BOOST_RATE if car.is_boosting else 1.0
				var want_v: Vector3 = fl.prev_v + g * k * delta
				# (A push along the flight, like a boost ring, is part of the
				# jump: only a hit that slows it or turns it aside counts.)
				var dv := car.velocity - want_v
				var dir := Vector3(fl.prev_v.x, 0.0, fl.prev_v.z).normalized()
				var along := dv.dot(dir)
				var aside := (dv - dir * along).length()
				if along < -GUARD_SLACK or aside > GUARD_SLACK:
					car.global_position = fl.good + fl.prev_v * k * delta
					car.velocity = want_v
			if lock_line:
				var dir := Vector3(fl.v.x, 0.0, fl.v.z).normalized()
				var side := Vector3(-dir.z, 0.0, dir.x)
				var drift := (car.global_position - (fl.from as Vector3)).dot(side)
				if absf(drift) > 0.02:
					car.global_position -= side * drift
				car.velocity -= side * car.velocity.dot(side)
			fl.good = car.global_position
			fl.prev_v = car.velocity
			continue
		# Down: watch the landing for a moment.
		fl.landed = maxf(float(fl.landed), 0.0) + delta
		# (Nov 27, Rauel, Flurry Ridge: "this ledge that the player sometimes
		# [lands on]" - with lock_line, down beside the landing, on a ledge
		# or a roof near it, counts as missing it too. Not Hubbard Park's:
		# its feel stays as it was.)
		# (Sideways to the flight: a car runs on past the arc's end.)
		var d := Vector2(car.global_position.x - target.x, car.global_position.z - target.z)
		var off := absf(d.cross(Vector2(fl.v.x, fl.v.z).normalized()))
		var missed := car.global_position.y < target.y - 2.5 or lock_line and car.is_on_floor() and off > GUARD_WIDE
		if lock_line:
			# (Nov 28, Rauel: Flurry Ridge "I seem to appear ahead and with a
			# weird camera angle") A clean landing is never moved. The car can
			# touch down short of the arc's end, a little lower than it, and
			# then drive on and turn: only touching down beside the landing,
			# or dropping off it soon after, is a miss.
			if not fl.has("land_p"):
				fl.land_p = car.global_position
			var lp: Vector3 = fl.land_p
			var run := Vector2(car.global_position.x - lp.x, car.global_position.z - lp.z).length()
			if run > LAND_AREA:
				_flights.erase(c)
				continue
			missed = car.global_position.y < lp.y - 4.0 or car.global_position.y < target.y - 8.0 \
				or (car.is_on_floor() and off > GUARD_WIDE and float(fl.landed) <= delta * 1.5)
		if missed:
			var flat := Vector3(fl.v.x, 0.0, fl.v.z).normalized()
			car.global_transform = Transform3D(Basis.looking_at(flat, Vector3.UP), target + Vector3.UP * 0.6)
			car.velocity = flat * land_speed
			car.speed = land_speed
			_flights.erase(c)
		elif float(fl.landed) > GUARD_AFTER:
			_flights.erase(c)


func _on_body_entered(body: Node) -> void:
	var car := body as RCCar
	if car == null or _recent.has(car):
		return
	_recent[car] = 1.0
	var p := car.global_position
	var t := flight_time
	var g := Vector3.DOWN * car.gravity
	var v := (target - p - 0.5 * g * t * t) / t
	car.fire_cannon(v, t, land_speed, titan)
	if guard and not car.net_puppet:   # (online: the owner's game guards it)
		_flights[car] = {"from": p, "v": v, "t": t, "landed": -1.0, "stamp": car._last_respawn_ms}
	car.pad_boosted.emit()
	Weapons.play_at(get_parent(), p, "boost_start", 0.0)


## The arc a car fired from `from` follows (for building the AI's route
## through the air, and for checks).
func arc_point(from: Vector3, k: float, gravity := 30.0) -> Vector3:
	var t := flight_time
	var g := Vector3.DOWN * gravity
	var v := (target - from - 0.5 * g * t * t) / t
	var tt := k * t
	return from + v * tt + 0.5 * g * tt * tt
