extends SceneTree
## Rauel's six new cars (Oct 29) in the RC rig, as the garage shows them:
## a three-quarter view and a side view each, in their own paint and
## repainted, on one sheet per car. env OUT (prefix), IDS (comma list of
## garage ids).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility -s res://tools/tests/new_cars_shots.gd
var f := 0
var ids: PackedStringArray
var i := 0
var holder: Node3D
var cam: Camera3D
var shots: Array = []
const VIEWS := [[Vector3(1.25, 0.55, -1.15), "own"], [Vector3(1.75, 0.18, 0.0), "own"], [Vector3(-1.2, 0.6, 1.2), "alt"]]


func _initialize() -> void:
	ids = (OS.get_environment("IDS") if OS.has_environment("IDS") else
		"thenny_car,eliza_car,shen_car,lucius_jozi_car,saint_germain_car,vice_dean_car").split(",")
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.22, 0.24, 0.27)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.55, 0.58)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	w.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 35, 0)
	l.shadow_enabled = true
	w.add_child(l)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor.mesh = pm
	w.add_child(floor)
	holder = Node3D.new()
	w.add_child(holder)
	cam = Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.make_current()


func _load(id: String, alt: bool) -> void:
	for c in holder.get_children():
		c.free()
	var car: Dictionary = Garage.car(id)
	var inst := (load(car.model) as PackedScene).instantiate() as Node3D
	holder.add_child(inst)
	var paint: Color = car.paints[1] if alt else car.paint
	var mat := RCCar.make_paintable(inst, paint)
	if mat == null:
		push_error("%s: not paintable" % id)
	var rig := RCRig.attach(inst, car.get("class", "medium"), paint)
	if rig == null:
		push_error("%s: no hubs" % id)
	else:
		inst.position.y = -rig.ground_y   # (the tyres on the floor, as in the game)
	if alt and mat:
		RCCar.tint(mat, Color(0.85, 0.1, 0.6))


func _process(_d: float) -> bool:
	f += 1
	if i >= ids.size():
		return true
	var step := f % 6
	var v: int = (f / 6) % VIEWS.size()
	if step == 1:
		_load(ids[i], VIEWS[v][1] == "alt")
		cam.position = VIEWS[v][0]
		cam.look_at(Vector3(0, 0.12, 0))
	elif step == 5:
		var img := root.get_viewport().get_texture().get_image()
		shots.append(img)
		if v == VIEWS.size() - 1:
			var w := img.get_width()
			var h := img.get_height()
			var sheet := Image.create(w * shots.size(), h, false, img.get_format())
			for k in shots.size():
				sheet.blit_rect(shots[k], Rect2i(0, 0, w, h), Vector2i(w * k, 0))
			sheet.save_png("%s_%s.png" % [OS.get_environment("OUT"), ids[i]])
			print("shot ", ids[i])
			shots.clear()
			i += 1
	return false
