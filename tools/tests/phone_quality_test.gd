extends SceneTree
## (Nov 16) The "phone" quality level: sun shadows off, lamps fade out past
## 40 m, cameras draw to 400 m, glow and volumetric fog off; switching back
## to "high" gives every node its own values back. Also builds the
## frame-rate readout and reads it once. Prints PHONE_QUALITY_OK or FAIL.
##   godot --headless --path . -s res://tools/tests/phone_quality_test.gd
var f := 0
var fails := 0
var S: Node
var sun: DirectionalLight3D
var lamp: OmniLight3D
var faded: SpotLight3D
var cam: Camera3D
var env: Environment


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	S = root.get_node("Settings")


## Built on the first frame, once Settings is ready and has loaded the
## settings file (as in the game).
func _build() -> void:
	S.quality = "phone"
	var world := Node3D.new()
	root.add_child(world)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.glow_enabled = true
	env.volumetric_fog_enabled = true
	we.environment = env
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	world.add_child(sun)
	lamp = OmniLight3D.new()
	world.add_child(lamp)
	faded = SpotLight3D.new()
	faded.distance_fade_enabled = true
	faded.distance_fade_begin = 25.0
	faded.distance_fade_length = 5.0
	world.add_child(faded)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.far = 2500.0   # set after adding, as the game's scripts do


func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		_build()
	if f == 4:
		_check(not sun.shadow_enabled, "phone: sun shadows off")
		_check(lamp.distance_fade_enabled and is_equal_approx(lamp.distance_fade_begin, 40.0), "phone: lamp fades at 40 m")
		_check(is_equal_approx(faded.distance_fade_begin, 25.0), "phone: a lamp that already fades at 25 m keeps 25 m")
		_check(is_equal_approx(cam.far, 400.0), "phone: camera draws to 400 m (was 2500)")
		_check(not env.glow_enabled and not env.volumetric_fog_enabled, "phone: glow and volumetric fog off")
		var ov: Node = load("res://scripts/ui/perf_overlay.gd").new()
		S.add_child(ov)
		var text: String = ov.readout(30.0, 0.05)
		print(text)
		_check(text.contains("fps") and text.contains("draw calls") and text.contains("phone"), "readout text")
		S.quality = "high"
		for n: Node in [we_of(), sun, lamp, faded, cam]:
			S._on_node_added(n)
	if f == 7:
		_check(sun.shadow_enabled, "high: sun shadows back")
		_check(not lamp.distance_fade_enabled, "high: lamp fade back off")
		_check(faded.distance_fade_enabled and is_equal_approx(faded.distance_fade_begin, 25.0) and is_equal_approx(faded.distance_fade_length, 5.0), "high: the 25 m lamp keeps its own fade")
		_check(is_equal_approx(cam.far, 2500.0), "high: camera back to 2500 m")
		_check(env.glow_enabled and env.volumetric_fog_enabled, "high: glow and fog back")
		print("PHONE_QUALITY_OK" if fails == 0 else "PHONE_QUALITY_FAIL %d" % fails)
		quit(1 if fails else 0)
	return false


func we_of() -> Node:
	return root.find_children("*", "WorldEnvironment", true, false)[0]
