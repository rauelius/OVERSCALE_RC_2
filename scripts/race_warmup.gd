class_name RaceWarmup
extends Node3D
## (Nov 17, Rauel's "Godot-Hang": once per launch, somewhere in a race, the
## game froze for a moment. His hitch log found it: the first Gum Drops of a
## launch, 0.33 s on his 5700X3D (longer on the laptop). Their candy
## material uses subsurface scattering, which nothing else in a race does, so
## the graphics chip has to prepare new shaders and screen-sized buffers the
## first time one is drawn.)
## So while a race is starting, one of each item's look (gum drop, shield
## bubble, foam dart, water balloon, top, drone, the puffs) is drawn for a
## few frames, tiny, just in front of the camera, and then removed. Nothing in
## it plays, moves or touches a car. The tornado's model is loaded in the
## background too (it used to load from disk the first time).

const FRAMES := 4
const AHEAD := 0.6     # metres in front of the camera
const SIZE := 0.0005   # the whole row is a few pixels wide

var _left := FRAMES


## Adds the warm-up to `world` (the race scene). Safe to call more than once
## per race (the second one does nothing).
static func start(world: Node) -> void:
	if not world.get_tree().get_nodes_in_group("race_warmup").is_empty():
		return
	SpecialModels.warm(["whirl", "heart", "hammer", "bee"])   # (Nov 18: Da Bomb, the Hammer, Bees Knees)
	var w := RaceWarmup.new()
	w.name = "RaceWarmup"
	world.add_child.call_deferred(w)


func _ready() -> void:
	add_to_group("race_warmup")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_looks()
	_attach.call_deferred()


func _process(_d: float) -> void:
	_attach()   # (the current camera can change as the race starts)
	_left -= 1
	if _left <= 0:
		queue_free()


## Rides on whatever camera is drawing (the intro camera flies fast), a
## little in front of it.
func _attach() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or get_parent() == cam:
		return
	reparent(cam, false)
	transform = Transform3D(Basis.IDENTITY * SIZE, Vector3(0.0, 0.0, -AHEAD))


func _add_looks() -> void:
	# Each look sits side by side (in its own units: the whole row is tiny).
	var x := -4.0
	# Gum drop: built by its own _ready; switched off so it never moves or
	# sticks to anything, and kept out of the "gum_drops" group.
	var gum := GumDrop.new()
	gum.process_mode = Node.PROCESS_MODE_DISABLED
	_place(gum, x)
	gum.remove_from_group("gum_drops")
	x += 1.5
	# Shield bubble: the same shader as RCCar.raise_shield.
	var bubble := MeshInstance3D.new()
	bubble.mesh = SphereMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shield_bubble.gdshader")
	sm.set_shader_parameter("color", Weapons.COLORS.shield)
	bubble.material_override = sm
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place(bubble, x)
	x += 1.5
	# Water balloon (see-through) and the plain item colours.
	var balloon := MeshInstance3D.new()
	balloon.mesh = SphereMesh.new()
	balloon.material_override = Weapons.flat_material(Weapons.COLORS.balloon, 0.85, 0.3)
	_place(balloon, x)
	x += 1.5
	# Foam dart, top and drone: their own build code, without launching.
	for n: Node3D in [FoamDart.new(), TopOfDoom.new(), DroneAttack.new()]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
		_place(n, x)
		n.call("_build")
		x += 1.5
	# A burst of puffs (hits, pops and the tornado's dust use these).
	var puffs := Weapons.puffs(Color(1, 1, 1, 0.7), 4, 0.3, 0.5)
	_place(puffs, x)
	puffs.emitting = true
	# Nothing here casts shadows or lights the road.
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l: Light3D in find_children("*", "Light3D", true, false):
		l.visible = false


func _place(n: Node3D, x: float) -> void:
	add_child(n)
	n.position = Vector3(x, 0.0, 0.0)
