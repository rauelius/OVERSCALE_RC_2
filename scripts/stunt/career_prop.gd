extends StaticBody3D
## Basher Park career: one of a park's FIVE OBJECTS that breaks (Oct 15:
## the mall's directories, East Haven's NO RC DRIVING signs, Daffodil's
## valves, Orange's cop cars). There's no ramming or shooting in Basher:
## DRIVE INTO IT fast enough (break_speed) or LAND ON IT and it goes. Then
## it tells the StuntManager (object_done(object_id, self)), which keeps
## the id in the driver's career save (cumulative across runs: once broken
## it stays broken in later runs, like a letter).
##
## Career runs only: in Free Play and in a competition it's hidden, with no
## collision (the manager calls set_active(false)), so those modes play
## exactly as before.
##
## No class_name (see basher_career.gd). A builder makes it like this:
##   var p := StaticBody3D.new()
##   p.name = "Directory1"
##   p.set_script(load("res://scripts/stunt/career_prop.gd"))
##   p.set("object_id", "directory_1"); p.set("look", "directory")
##   p.position = <on the floor>; p.rotation.y = yaw
##   _own(p, parent)
## With no CollisionShape3D child it gets a box of `size` standing on its
## origin; with no MeshInstance3D child it draws the `look` (a stand-in
## until a model exists). Give it your own meshes / shape as children (owned)
## to replace either. Group "career_object".

@export var object_id := ""
## The stand-in look: "box", "directory" (a mall directory board),
## "sign" (a NO RC DRIVING sign on a post), "valve" (a pipe stand with a
## wheel), "cop_car" (a black-and-white police-style car, no names).
@export_enum("box", "directory", "sign", "valve", "cop_car") var look := "box"
## The collision box (and the look's size), standing on the origin.
@export var size := Vector3(1.6, 2.4, 0.5)
## Driving into it at least this fast (m/s) breaks it.
@export var break_speed := 8.0
## Landing on it (coming down onto its top) breaks it at any speed.
@export var land_breaks := true
## "smash": debris, it's gone (the car carries on through). "keep": it
## stays, still solid (a valve - always "keep" - opens: the wheel spins and
## it vents steam; anything else is left wrecked: squashed and dark).
@export_enum("smash", "keep") var effect := "smash"
@export var color := Color(0.25, 0.3, 0.4)

var done := false
var active := true
var _sensor: Area3D
var _inside := {}
var _look_root: Node3D
var _layer := 1
var _mask := 1

signal broken(prop: Node, by: Node)


func _ready() -> void:
	add_to_group("career_object")
	_layer = collision_layer
	_mask = collision_mask
	if object_id == "":
		object_id = str(name).to_lower()
	if look == "valve":
		effect = "keep"   # (a valve opens, it doesn't break)
	var has_shape := false
	var has_mesh := false
	for c in get_children():
		if c is CollisionShape3D:
			has_shape = true
		if c is MeshInstance3D or (c is Node3D and c.get_child_count() > 0):
			has_mesh = true
	if not has_shape:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position.y = size.y * 0.5
		add_child(cs)
	_look_root = Node3D.new()
	_look_root.name = "StandIn"
	add_child(_look_root)
	if not has_mesh:
		_build_look()
	# The sensor: the box grown a little (so a fast car is caught before it
	# hits) and taller (a car coming down onto it).
	_sensor = Area3D.new()
	_sensor.name = "Sensor"
	_sensor.collision_layer = 0
	_sensor.collision_mask = 1
	_sensor.monitorable = false
	var ss := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = size + Vector3(1.6, 2.0, 1.6)
	ss.shape = sb
	ss.position.y = size.y * 0.5 + 0.6
	_sensor.add_child(ss)
	add_child(_sensor)
	_sensor.body_entered.connect(_on_enter)
	_sensor.body_exited.connect(_on_exit)


func _on_enter(b: Node) -> void:
	if b is RCCar and not (b as RCCar).bot:
		_inside[b] = true


func _on_exit(b: Node) -> void:
	_inside.erase(b)


## On in a career run; off (hidden, no collision) in Free Play / competitions.
func set_active(on: bool) -> void:
	active = on
	visible = on
	collision_layer = _layer if on and not (done and effect == "smash") else 0
	collision_mask = _mask if on else 0
	if _sensor:
		_sensor.set_deferred("monitoring", on and not done)


## Already broken in an earlier career run: show it broken (no effects).
func set_done() -> void:
	done = true
	if effect == "smash":
		visible = false
		collision_layer = 0
	else:
		_kept_look(false)
	if _sensor:
		_sensor.set_deferred("monitoring", false)


func _physics_process(_delta: float) -> void:
	if done or not active or _inside.is_empty():
		return
	for c in _inside.keys():
		if not is_instance_valid(c):
			_inside.erase(c)
			continue
		var car := c as RCCar
		var v := car.velocity
		var top := global_position.y + size.y * global_basis.get_scale().y
		var above := car.global_position.y > top - 0.4
		var fast := Vector3(v.x, 0.0, v.z).length() >= break_speed or v.length() >= break_speed * 1.2
		var landed := land_breaks and above and (v.y < -2.0 or car.is_on_floor())
		if fast or landed:
			smash(car)
			return


## Break it now (tests, scripted moments).
func smash(by: Node = null) -> void:
	if done:
		return
	done = true
	if _sensor:
		_sensor.set_deferred("monitoring", false)
	var at := global_position + Vector3.UP * size.y * 0.5
	Weapons.play_at(get_parent(), at, "item_pickup", 0.0)
	_debris(at)
	if effect == "smash":
		collision_layer = 0
		visible = false
	else:
		_kept_look(true)
	broken.emit(self, by)
	var mgr := get_tree().get_first_node_in_group("stunt_manager")
	if mgr and mgr.has_method("object_done"):
		mgr.call("object_done", object_id, self)


func _kept_look(fresh: bool) -> void:
	if look == "valve":
		var wheel := _look_root.get_node_or_null("Wheel") as Node3D
		if wheel and fresh:
			var tw := create_tween()
			tw.tween_property(wheel, "rotation:z", wheel.rotation.z + TAU * 2.0, 1.2).set_ease(Tween.EASE_OUT)
		elif wheel:
			wheel.rotation.z += TAU * 0.25
		var s := Weapons.puffs(Color(0.92, 0.94, 0.96, 0.7), 40, 3.0, 1.6)
		s.direction = Vector3.UP
		s.spread = 20.0
		s.initial_velocity_min = 3.0
		s.initial_velocity_max = 6.0
		add_child(s)
		s.position = Vector3(0, size.y + 0.2, 0)
		s.emitting = true
	else:
		# Wrecked: squashed, dark, a little tipped.
		_look_root.scale = Vector3(1.0, 0.7, 1.0)
		_look_root.rotation.z = 0.12
		for mi in _look_root.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if m:
				var d := m.duplicate() as StandardMaterial3D
				d.albedo_color = d.albedo_color.darkened(0.55)
				d.emission_enabled = false
				(mi as MeshInstance3D).material_override = d
			elif (mi as MeshInstance3D).mesh:
				# (a model with its own materials, surface by surface)
				var mesh := (mi as MeshInstance3D).mesh
				for si in mesh.get_surface_count():
					var sm := mesh.surface_get_material(si) as StandardMaterial3D
					if sm:
						var d := sm.duplicate() as StandardMaterial3D
						d.albedo_color = d.albedo_color.darkened(0.55)
						d.emission_enabled = false
						(mi as MeshInstance3D).set_surface_override_material(si, d)


func _debris(at: Vector3) -> void:
	var world := get_tree().current_scene if get_tree().current_scene else get_parent()
	for k in 7:
		var s := randf_range(0.18, 0.45)
		var rb := RigidBody3D.new()
		rb.collision_layer = 1 << 7   # (TourProp's debris layer: the world rolls it, cars don't hit it)
		rb.collision_mask = 1
		rb.mass = 0.3
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(s, s * 0.6, s)
		cs.shape = bs
		rb.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bs.size
		mi.mesh = bm
		mi.material_override = Weapons.lit(color.lightened(randf() * 0.3), 0.7)
		rb.add_child(mi)
		world.add_child(rb)
		rb.global_position = at + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.8), randf_range(-0.6, 0.6))
		rb.linear_velocity = Vector3(randf_range(-6, 6), randf_range(3, 8), randf_range(-6, 6))
		rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		var tm := Timer.new()
		tm.wait_time = randf_range(3.0, 5.0)
		tm.one_shot = true
		tm.autostart = true
		tm.timeout.connect(rb.queue_free)
		rb.add_child(tm)


# ------------------------------------------------------------ stand-in looks
func _box(c: Vector3, s: Vector3, col: Color, glow := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.material_override = Weapons.lit(col, 0.6, glow)
	mi.position = c
	(parent if parent else _look_root).add_child(mi)
	return mi


func _label(text: String, c: Vector3, px: float, col: Color, out: Color, half_depth: float) -> void:
	for side in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = text
		l.font_size = 96
		l.pixel_size = px
		l.outline_size = 12
		l.modulate = col
		l.outline_modulate = out
		l.position = c + Vector3(0, 0, side * (half_depth + 0.02))
		l.rotation.y = 0.0 if side > 0.0 else PI
		# (Nov 26, Rauel) The painted sign instead of the words, when there's one.
		var sa := SignArt.from_label(l)
		if sa != null:
			sa.two_sided = false   # (each side has its own)
			if look == "sign":
				sa.width = size.x * 0.95   # (the whole board)
			l.free()
			_look_root.add_child(sa)
			continue
		_look_root.add_child(l)


func _build_look() -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	match look:
		"directory":
			# A mall directory: a dark plinth, a lit map panel, a "YOU ARE HERE" header.
			_box(Vector3(0, 0.25, 0), Vector3(w, 0.5, d), Color(0.15, 0.15, 0.17))
			_box(Vector3(0, 0.5 + (h - 0.5) * 0.5, 0), Vector3(w, h - 0.5, d * 0.7), Color(0.2, 0.22, 0.26))
			_box(Vector3(0, 0.5 + (h - 0.5) * 0.45, 0), Vector3(w * 0.86, (h - 0.5) * 0.7, d * 0.74), Color(0.55, 0.8, 1.0), 1.2)
			_label("DIRECTORY", Vector3(0, h - 0.25, 0), w * 0.0016, Color.WHITE, Color(0.1, 0.1, 0.12), d * 0.37)
		"sign":
			# A NO RC DRIVING sign: a post and a white board with a red border.
			_box(Vector3(0, h * 0.4, 0), Vector3(0.12, h * 0.8, 0.12), Color(0.55, 0.57, 0.6))
			_box(Vector3(0, h * 0.78, 0), Vector3(w, h * 0.38, 0.08), Color(0.85, 0.12, 0.1))
			_box(Vector3(0, h * 0.78, 0), Vector3(w * 0.88, h * 0.3, 0.1), Color(0.96, 0.96, 0.94))
			_label("NO RC\nDRIVING", Vector3(0, h * 0.78, 0), w * 0.0022, Color(0.75, 0.05, 0.05), Color(1, 1, 1, 0), 0.05)
		"valve":
			# A pipe stand with a red hand wheel on top.
			_box(Vector3(0, h * 0.35, 0), Vector3(w * 0.35, h * 0.7, w * 0.35), Color(0.35, 0.42, 0.38))
			_box(Vector3(0, h * 0.72, 0), Vector3(w * 0.5, 0.12, w * 0.5), Color(0.3, 0.3, 0.32))
			var wheel := Node3D.new()
			wheel.name = "Wheel"
			wheel.position = Vector3(0, h * 0.86, 0)
			wheel.rotation.x = PI * 0.5
			_look_root.add_child(wheel)
			var tm := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = w * 0.34
			tor.outer_radius = w * 0.46
			tm.mesh = tor
			tm.material_override = Weapons.lit(Color(0.85, 0.1, 0.08), 0.4)
			wheel.add_child(tm)
			_box(Vector3.ZERO, Vector3(w * 0.8, 0.07, 0.07), Color(0.85, 0.1, 0.08), 0.0, wheel)
			_box(Vector3.ZERO, Vector3(0.07, 0.07, w * 0.8), Color(0.85, 0.1, 0.08), 0.0, wheel)
		"cop_car":
			# A black-and-white police-style car, no department names (Oct 22:
			# Rgsdev's police sedan, CC0, fitted to the box; was built from boxes).
			var car := MeshInstance3D.new()
			car.mesh = load("res://assets/models/rgsdev/police_static.res") as Mesh
			var bb := car.mesh.get_aabb()
			var k := d / bb.size.z
			car.scale = Vector3(k, minf(k, h * 1.15 / bb.size.y), k)   # (a little lower: its roof near the box's top)
			car.position = Vector3(-bb.get_center().x * car.scale.x, -bb.position.y * car.scale.y, -bb.get_center().z * car.scale.z)
			_look_root.add_child(car)
		_:
			_box(Vector3(0, h * 0.5, 0), size, color)
