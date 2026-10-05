class_name Drawbridge
extends AnimatableBody3D
## The bascule leaf of the drawbridge. It goes up on a steady, visible
## cycle - bells and red lights first - but only partway, so it's never a
## wall: cross early while it's flat, or hit it while it's rising and use
## it as a ramp to jump the gap. The node sits at the hinge; the leaf runs
## along local -Z (`length`). Shape and mesh children are built by the
## track generator.

@export var length := 24.0
@export var max_deg := 22.0
@export var period := 16.0
@export var down_time := 8.0
@export var warn := 1.6
@export var rise := 2.6
@export var hold := 1.2
@export var phase := 0.0
@export var lights: NodePath

var _t := 0.0
var _rest: Transform3D
var _bell := false
var _lights: Node3D


func _ready() -> void:
	sync_to_physics = true
	_rest = transform
	_t = phase * period
	_lights = get_node_or_null(lights) as Node3D


func angle_at(t: float) -> float:
	var u := fposmod(t, period)
	if u < down_time:
		return 0.0
	u -= down_time
	if u < warn:
		return 0.0
	u -= warn
	if u < rise:
		return max_deg * smoothstep(0.0, 1.0, u / rise)
	u -= rise
	if u < hold:
		return max_deg
	u -= hold
	var fall := period - down_time - warn - rise - hold
	return max_deg * (1.0 - smoothstep(0.0, 1.0, u / maxf(fall, 0.1)))


func _physics_process(delta: float) -> void:
	_t += delta
	var a := deg_to_rad(angle_at(_t))
	transform = _rest * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)
	var u := fposmod(_t, period)
	var warning := u > down_time and u < down_time + warn + rise + hold + 0.5
	if _lights:
		_lights.visible = warning and fposmod(_t * 2.0, 1.0) < 0.6
	if warning and not _bell:
		_bell = true
		if _player_near(90.0):
			Weapons.play_at(self, global_position, "bridge_bell", 0.0)
	elif not warning:
		_bell = false


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
