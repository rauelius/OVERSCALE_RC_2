extends SceneTree
## Close-ups of the RC rig on one roster car: side, front, low three-quarter
## and the same three-quarter with the springs loaded (lean + droop).
## xvfb-run godot --path . --script res://tools/tests/rig_shot.gd -- <id> <out.png>

var vp: SubViewport
var f := 0
var shots: Array = []
var imgs: Array[Image] = []
var holder: Node3D
var rig: RCRig
var cam: Camera3D
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else "amelia_car"
	out = args[1] if args.size() > 1 else "/tmp/rig_shot.png"
	var c: Dictionary = {}
	for car in Garage.CARS:
		if car.id == id:
			c = car
	vp = SubViewport.new()
	vp.size = Vector2i(640, 400)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	vp.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.42, 0.4)
	floor_mi.material_override = fm
	vp.add_child(floor_mi)
	holder = (load(c.model) as PackedScene).instantiate() as Node3D
	rig = RCRig.attach(holder, c.get("class", "medium"), c.paint)
	RCCar.make_paintable(holder, c.paint)
	var box := RCRig.bounds(holder)
	holder.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	vp.add_child(holder)
	cam = Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	cam.current = true
	shots = [
		[Vector3(-2.6, 0.18, 0.0), Vector3(0, 0.15, 0), false],
		[Vector3(0.0, 0.12, -1.3), Vector3(0, 0.1, 0), false],
		[Vector3(-0.9, 0.1, -0.9), Vector3(0, 0.1, -0.15), false],
		[Vector3(-1.5, 0.35, -1.6), Vector3(0, 0.12, 0), true],
	]


func _process(_d: float) -> bool:
	f += 1
	var i := imgs.size()
	if i >= shots.size():
		var sheet := Image.create(1280, 800, false, Image.FORMAT_RGBA8)
		for k in imgs.size():
			sheet.blit_rect(imgs[k], Rect2i(0, 0, 640, 400), Vector2i((k % 2) * 640, (k / 2) * 400))
		sheet.save_png(out)
		print("saved ", out)
		quit()
		return false
	if f == 1:
		var s: Array = shots[i]
		cam.look_at_from_position(s[0], s[1])
		if s[2]:
			rig._roll.x = deg_to_rad(6.0)
			rig._pitch.x = deg_to_rad(-3.0)
			for c in rig._corners:
				c.travel = -RCRig.DROOP * float(c.r) if str(c.key).begins_with("R") else RCRig.BUMP * float(c.r)
			rig._pose()
	if f == 6:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		imgs.append(img)
		f = 0
	return false
