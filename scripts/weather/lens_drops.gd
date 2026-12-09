class_name LensDrops
extends CanvasLayer
## (Dec 8, Rauel Q28) In the rain, a few drops land on the camera when it's
## close behind a car, then slide off. PC only. One per camera (drawn into
## that camera's view, so split screen gets its own).

const NEAR := 7.0           # metres behind a car
const MIN_SPEED := 10.0
const RATE := 2.2           # drops a second, at most
const MAX_DROPS := 6

var camera: Camera3D
var _drops: Array[TextureRect] = []
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 0   # (under the HUD, and under its full-screen lens shader, which copies the screen)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/lens_drop.gdshader")


func _process(delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		queue_free()
		return
	var size := camera.get_viewport().get_visible_rect().size
	if _close_behind() and _drops.size() < MAX_DROPS and randf() < RATE * delta:
		_spawn(size)
	for d in _drops.duplicate():
		var t := float(d.get_meta("t")) + delta
		d.set_meta("t", t)
		var life := float(d.get_meta("life"))
		d.position.y += float(d.get_meta("v")) * delta * clampf(t / 0.4, 0.0, 1.0)
		d.modulate.a = 1.0 - clampf((t - life * 0.6) / (life * 0.4), 0.0, 1.0)
		if t >= life or d.position.y > size.y:
			_drops.erase(d)
			d.queue_free()


func _close_behind() -> bool:
	if RaceWeather.current == null or RaceWeather.current._phone:
		return false
	var at := camera.global_position
	var fwd := -camera.global_basis.z
	# (Behind ANOTHER car: not the one this camera follows.)
	var own: Variant = camera.get("target")
	for c in get_tree().get_nodes_in_group("cars"):
		var car := c as RCCar
		if car == null or car == own or absf(car.speed) < MIN_SPEED or RaceWeather.sheltered(car):
			continue
		var to := car.global_position - at
		var dist := to.length()
		if dist < NEAR and dist > 0.5 and to.normalized().dot(fwd) > 0.6:
			return true
	return false


func _spawn(size: Vector2) -> void:
	var d := TextureRect.new()
	d.texture = VFX.tex("kenney/circle_05")
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.stretch_mode = TextureRect.STRETCH_SCALE
	d.material = _mat
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := randf_range(0.14, 0.26) * size.y   # (the drop is the middle of the texture)
	d.size = Vector2(s, s * randf_range(1.0, 1.25))
	d.position = Vector2(randf_range(0.05, 0.95) * size.x, randf_range(0.0, 0.55) * size.y)
	d.set_meta("t", 0.0)
	d.set_meta("life", randf_range(1.4, 2.6))
	d.set_meta("v", randf_range(0.04, 0.14) * size.y)
	add_child(d)
	_drops.append(d)
