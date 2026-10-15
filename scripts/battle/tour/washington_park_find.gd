extends Area3D
## A one-time find in Washington Park (Connecticut Tour, level 3), for you
## only (the AI drives past), like TourItem but this level's own kinds:
##   token          a souvenir token (number 1-3: the bandstand, the model
##                  train's last carriage, the tower's observation platform)
##   power_missiles three Power Missiles (Tokyo Drift)
##   remote_bombs   the Remote Bomb cache (the drain tunnel's end)
##   mega_health    Mega Health (the fallen tower)
##   weapon_cache   the weapon cache (the tower's foundation)
##   turbo_motor    the prototype turbo motor (the underground raceway)
## It spins and glows; drive through it to take it. `picked` goes out and
## the level's script (washington_park_tour.gd) does the rest. Hidden ones
## (`hidden_until_shown`) appear when the level's script calls reveal().

signal picked(find: Area3D, car: RCCar)

@export var kind := "token"
@export var number := 1
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"token": Color(1.0, 0.8, 0.25), "power_missiles": Color(1.0, 0.3, 0.15), "remote_bombs": Color(0.95, 0.2, 0.5),
	"mega_health": Color(0.3, 1.0, 0.75), "weapon_cache": Color(1.0, 0.7, 0.15), "turbo_motor": Color(0.35, 0.75, 1.0)}


func _ready() -> void:
	add_to_group("tour_finds")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	cs.shape = sh
	cs.position.y = 0.8
	add_child(cs)
	_model = Node3D.new()
	_model.position.y = 1.1
	add_child(_model)
	var col: Color = COLORS.get(kind, Color.WHITE)
	match kind:
		"token":
			# A big souvenir coin with a little tower stamped on it.
			var c := _part(_disc(0.55, 0.12), col, Vector3.ZERO, 1.0)
			c.rotation.x = PI * 0.5
			_part(_box(Vector3(0.12, 0.6, 0.14)), Color(0.85, 0.25, 0.1), Vector3(0, 0, 0.07), 0.6)
			_part(_box(Vector3(0.4, 0.08, 0.14)), Color(0.85, 0.25, 0.1), Vector3(0, -0.12, 0.07), 0.6)
			var l := Label3D.new()
			l.text = "%d" % number
			l.font_size = 48
			l.pixel_size = 0.006
			l.position = Vector3(0, 0.36, 0.08)
			l.modulate = Color(0.3, 0.15, 0.05)
			_model.add_child(l)
		"power_missiles":
			for k in 3:
				_part(_box(Vector3(0.22, 0.22, 1.2)), Color(0.85, 0.85, 0.88), Vector3((k - 1) * 0.32, 0, 0), 0.2)
				_part(_box(Vector3(0.24, 0.24, 0.3)), col, Vector3((k - 1) * 0.32, 0, -0.6), 1.4)
		"remote_bombs":
			for k in 3:
				_part(_sphere(0.3), Color(0.15, 0.15, 0.17), Vector3((k - 1) * 0.55, 0, 0), 0.1)
				_part(_box(Vector3(0.1, 0.12, 0.1)), col, Vector3((k - 1) * 0.55, 0.32, 0), 1.6)
		"mega_health":
			_part(_box(Vector3(1.5, 0.5, 0.5)), col, Vector3.ZERO, 1.8)
			_part(_box(Vector3(0.5, 1.5, 0.5)), col, Vector3.ZERO, 1.8)
			_part(_box(Vector3(0.5, 0.5, 1.5)), col, Vector3.ZERO, 1.8)
		"weapon_cache":
			_part(_box(Vector3(1.4, 0.7, 0.8)), Color(0.3, 0.35, 0.25), Vector3.ZERO, 0.1)
			_part(_box(Vector3(1.42, 0.12, 0.82)), col, Vector3(0, 0.2, 0), 1.2)
		"turbo_motor":
			var m := _part(_disc(0.4, 0.8), Color(0.75, 0.77, 0.8), Vector3.ZERO, 0.2)
			m.rotation.z = PI * 0.5
			for k in 4:
				_part(_box(Vector3(0.82, 0.06, 0.9)), col, Vector3(0, -0.3 + k * 0.2, 0), 1.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.35
	ring.mesh = tm
	ring.material_override = Weapons.lit(col, 0.4, 1.4)
	ring.position.y = 0.08
	add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position.y = 1.4
	add_child(light)
	body_entered.connect(_on_body)
	if hidden_until_shown:
		_set_shown(false)


func _part(mesh: Mesh, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.position = pos
	_model.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _disc(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func reveal() -> void:
	_set_shown(true)
	for b in get_overlapping_bodies():
		_on_body(b)


func _set_shown(on: bool) -> void:
	visible = on
	monitoring = on


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 1.6
	_model.position.y = 1.1 + sin(_t * 2.2) * 0.15


func _on_body(b: Node) -> void:
	if taken or not visible or not (b is RCCar) or not (b as Node).is_in_group("human_cars"):
		return
	var rig: Node = (b as RCCar).battle
	if rig == null or bool(rig.get("wrecked")):
		return
	take(b as RCCar)


## Taken by `car` (the level's script applies what it does).
func take(car: RCCar) -> void:
	if taken:
		return
	taken = true
	Weapons.play_at(get_tree().current_scene if get_tree().current_scene else get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, car)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
