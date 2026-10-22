extends SceneTree
## Screenshots for judging the look of a track: the chase camera at a few
## points round the lap (HUD hidden) and optional fixed cameras.
## Env: TRACK, OUT (file prefix), AT (route fractions, "0.02,0.3"),
## CAMS ("x,y,z>tx,ty,tz;..."). Saves views/<OUT>_<n>.png.
## (OUT_DIR: where to save; the default is an old session's scratchpad.)
var DIR := OS.get_environment("OUT_DIR") if OS.get_environment("OUT_DIR") != "" else "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var go := -1
var shots: Array = []
var i := 0
var t0 := 0
var fixed: Camera3D
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	# CAR=<garage id>: drive that car (default: whatever the garage has saved)
	for k in Garage.CARS.size():
		if Garage.CARS[k].id == OS.get_environment("CAR"):
			Garage.selected = k
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
	_tweak()
	for s in OS.get_environment("AT").split(",", false):
		shots.append(["at", float(s)])
	for c in OS.get_environment("CAMS").split(";", false):
		var parts := c.split(">")
		var p := parts[0].split(",")
		var t := parts[1].split(",")
		shots.append(["cam", Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(t[0]), float(t[1]), float(t[2]))])
func steer() -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + 18.0, c.get_baked_length())))
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var s := clampf((-car.global_basis.z).signed_angle_to(to.normalized(), up) * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
func _physics_process(_d: float) -> bool:
	f += 1
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	if not car.controls_enabled:
		# FAST=1: skip the countdown (screenshots only care about the look)
		var rm := main.get_node_or_null("RaceManager")
		if OS.has_environment("FAST") and f == 4 and rm and rm.has_method("_go"):
			rm.call("_go")
		return false
	if go < 0:
		go = f
		t0 = f
		_start(0)
	if i >= shots.size():
		return true
	# RIGLOG=1: print the RC rig's springs now and then
	if OS.has_environment("RIGLOG") and car.rc_rig and f % 10 == 0:
		var r := car.rc_rig
		var tr := []
		for c in r._corners:
			tr.append(snappedf(float(c.travel) / float(c.r), 0.01))
		print("rig roll %.1f pitch %.1f heave %.3f travel %s acc %s floor %s" % [rad_to_deg(r._roll.x), rad_to_deg(r._pitch.x), r._heave.x / r.radius, tr, r._acc.snappedf(0.1), car.is_on_floor()])
	if shots[i][0] == "at":
		Input.action_press("accelerate")
		steer()
		# CLOSE=1: a camera just off the car's rear quarter instead of the chase cam
		if OS.has_environment("CLOSE"):
			if fixed == null:
				fixed = Camera3D.new()
				fixed.fov = 40
				main.add_child(fixed)
			fixed.current = true
			fixed.look_at_from_position(car.global_transform * Vector3(2.6, 1.0, 3.6), car.global_transform * Vector3(0, 0.45, 0), car.global_basis.y)
	if f - t0 == (40 if OS.has_environment("FAST") else 75):
		root.get_texture().get_image().save_png(DIR + "%s_%d.png" % [OS.get_environment("OUT"), i])
		i += 1
		t0 = f
		if i < shots.size():
			_start(i)
	return false
func _start(k: int) -> void:
	var s: Array = shots[k]
	if s[0] == "at":
		if fixed:
			fixed.current = false
		var c := route.curve
		var d := c.get_baked_length() * float(s[1])
		var p := route.to_global(c.sample_baked(d))
		var q := route.to_global(c.sample_baked(d + 2.0))
		var xf := Transform3D(Basis.looking_at(q - p, Vector3.UP), p + Vector3.UP * 0.5)
		car.warp_to(xf)
		car.velocity = (q - p).normalized() * 25.0
		car.speed = 25.0
	else:
		if fixed == null:
			fixed = Camera3D.new()
			fixed.fov = 50
			fixed.far = 3000
			main.add_child(fixed)
		fixed.look_at_from_position(s[1], s[2])
		fixed.current = true

## TWEAK="ambient=0.6,sun=1.8,tonemap=agx,sat=1.2,exposure=1,white=6,ao=2,haze=0.002,contrast=1.1"
func _tweak() -> void:
	var we := main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun := main.get_node_or_null("Sun") as DirectionalLight3D
	if we == null:
		return
	var e := we.environment
	for kv in OS.get_environment("TWEAK").split(",", false):
		var k := kv.split("=")[0]
		var v := kv.split("=")[1]
		match k:
			"ambient": e.ambient_light_energy = float(v)
			"sun": sun.light_energy = float(v)
			"tonemap": e.tonemap_mode = {"aces": Environment.TONE_MAPPER_ACES, "agx": Environment.TONE_MAPPER_AGX, "filmic": Environment.TONE_MAPPER_FILMIC, "linear": Environment.TONE_MAPPER_LINEAR}[v]
			"sat": e.adjustment_saturation = float(v)
			"contrast": e.adjustment_contrast = float(v)
			"exposure": e.tonemap_exposure = float(v)
			"white": e.tonemap_white = float(v)
			"ao": e.ssao_intensity = float(v)
			"haze": e.fog_density = float(v)
			"skyaffect": e.fog_sky_affect = float(v)
			"skyenergy": e.sky.sky_material.set("energy_multiplier", float(v)) if e.sky.sky_material is PanoramaSkyMaterial else (e.sky.sky_material as ShaderMaterial).set_shader_parameter("exposure", float(v))
