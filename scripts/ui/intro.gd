extends Node3D
## The game's opening (Rauel, Oct 11: "my logo shows up in 3D form, then the
## sound of a car whizzing by shows up and the logo spins with it. Then the
## screen fades and goes into the 'Powered By Godot' screen"):
##   0.0 - 0.8   the Cresponia Story Works badge (a thick gold coin, the logo
##               on both faces, a bevelled rim) comes up out of the dark
##   0.8 - 1.9   it holds, turning a little, a glint sweeping across it
##   1.45        the whiz (assets/sfx/intro_whiz.wav) ...
##   1.85 - 2.4  ... a toy car tears across in front of it and the badge
##               spins round with it (three turns), settling by ~3.6
##   3.75 - 4.15 fade to black
##   4.2 - 6.2   "Powered by Godot" (assets/ui/logos/powered_by_godot.png
##               when it's there: Godot's press-kit logo, CC BY 4.0, Andrea
##               Calabró; otherwise the words in the game's font)
## then the main menu. Any button (A / Start / Enter / a click) skips
## straight to the menu. The project's boot splash is off, so this is the
## first thing on screen.

const MENU := "res://scenes/menu.tscn"
const LOGO := "res://assets/ui/logos/cresponia_story_works.png"
const GODOT_LOGO := "res://assets/ui/logos/powered_by_godot.png"
const WHIZ := "res://assets/sfx/intro_whiz.wav"
const HDRI := "res://assets/ui/garage_hdri.exr"

const T_IN := 0.8
const T_WHIZ := 1.45
const T_CAR := 1.85
const CAR_TIME := 0.55
const T_SPIN := 2.0
const SPIN_TIME := 1.6
const SPIN_TURNS := 3.0
const T_OUT := 3.75
const T_GODOT := 4.2
const GODOT_TIME := 2.0
const R := 1.0            # badge radius
const THICK := 0.15

var t := 0.0
var _done := false
var _badge: Node3D
var _glint: OmniLight3D
var _car: Node3D
var _streak: MeshInstance3D
var _fade: ColorRect
var _godot: Control
var _whiz: AudioStreamPlayer
var _whiz_played := false


func _ready() -> void:
	# (Dec 8, Rauel) Bench.bat / bench.sh start the game with `-- --bench`: the
	# graphics bench instead of the opening (PC Early Access only).
	if BenchRunner.allowed():
		get_tree().change_scene_to_file.call_deferred("res://scenes/bench.tscn")
		return
	_build_world()
	_build_badge()
	_build_car()
	_build_overlays()
	_apply(0.0)


## A texture from the project, or straight from the file if the editor
## hasn't imported it yet (new art); null if there's nothing.
static func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.26, 0.2)
	env.ambient_light_energy = 0.35
	if ResourceLoader.exists(HDRI):
		# The garage HDRI, for something warm for the gold to reflect.
		var sky := Sky.new()
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load(HDRI)
		pano.energy_multiplier = 0.9
		sky.sky_material = pano
		env.sky = sky
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 0.05, 4.0)
	add_child(cam)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	cam.make_current()
	# A warm key from the upper left, a cool rim from behind, a soft fill.
	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.84, 0.6)
	key.light_energy = 7.0
	key.spot_range = 14.0
	key.spot_angle = 30.0
	key.position = Vector3(-3.0, 2.6, 4.2)
	add_child(key)
	key.look_at(Vector3.ZERO, Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.65, 1.0)
	rim.light_energy = 1.4
	add_child(rim)
	rim.look_at_from_position(Vector3(2.5, 1.5, -3.0), Vector3.ZERO, Vector3.UP)
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.7, 0.45)
	fill.light_energy = 0.8
	fill.omni_range = 8.0
	fill.position = Vector3(2.4, -1.2, 3.0)
	add_child(fill)
	# The glint: a small bright light sweeping across in front.
	_glint = OmniLight3D.new()
	_glint.light_color = Color(1.0, 0.95, 0.85)
	_glint.light_energy = 0.0
	_glint.light_specular = 2.0
	_glint.omni_range = 4.5
	add_child(_glint)


func _gold(rough := 0.26) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.74, 0.3)
	m.metallic = 1.0
	m.roughness = rough
	m.metallic_specular = 0.7
	return m


func _build_badge() -> void:
	_badge = Node3D.new()
	_badge.name = "Badge"
	add_child(_badge)
	var face_axis := Basis(Vector3.RIGHT, PI * 0.5)   # (cylinders and tori stand on Y; the coin faces Z)
	# The body: dark enamel behind the gold lettering.
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = R * 0.96
	cm.bottom_radius = R * 0.96
	cm.height = THICK
	cm.radial_segments = 96
	body.mesh = cm
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.05, 0.035, 0.022)
	enamel.metallic = 0.55
	enamel.roughness = 0.38
	body.material_override = enamel
	body.basis = face_axis
	_badge.add_child(body)
	# The edge band (no caps) and a rounded, raised rim each side.
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = R
	bm.bottom_radius = R
	bm.height = THICK * 0.85
	bm.radial_segments = 96
	bm.cap_top = false
	bm.cap_bottom = false
	band.mesh = bm
	band.material_override = _gold(0.3)
	band.basis = face_axis
	_badge.add_child(band)
	for side: float in [1.0, -1.0]:
		var torus := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = R * 0.9
		tm.outer_radius = R * 1.04
		tm.rings = 96
		tm.ring_segments = 20
		torus.mesh = tm
		torus.material_override = _gold(0.22)
		torus.basis = face_axis
		torus.position = Vector3(0, 0, side * THICK * 0.4)
		_badge.add_child(torus)
	# The logo on both faces.
	var tex := _tex(LOGO)
	if tex == null:
		return
	# Imported as a plain 2D image it has no mipmaps: give it some, or it
	# shimmers as the badge spins and shrinks on screen.
	var src := tex.get_image()
	if src and not src.is_empty() and not src.has_mipmaps():
		src = src.duplicate() as Image
		if src.is_compressed():
			src.decompress()
		src.generate_mipmaps()
		tex = ImageTexture.create_from_image(src)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat.metallic = 0.9
	mat.roughness = 0.3
	mat.metallic_specular = 0.6
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.07
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Embossed: a normal map from the artwork (gold raised, the dark sunk).
	var img := tex.get_image()
	if img and not img.is_empty():
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		img.bump_map_to_normal_map(5.0)
		img.generate_mipmaps()
		mat.normal_enabled = true
		mat.normal_texture = ImageTexture.create_from_image(img)
		mat.normal_scale = 0.7
	for side: float in [1.0, -1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		# (The art's outer ring sits at 600 of its 627-px half width: just
		# inside the raised rim.)
		qm.size = Vector2.ONE * R * 1.88
		q.mesh = qm
		q.material_override = mat
		q.position = Vector3(0, 0, side * (THICK * 0.5 + 0.004))
		if side < 0.0:
			q.basis = Basis(Vector3.UP, PI)
		_badge.add_child(q)


func _build_car() -> void:
	var c: Dictionary = Garage.CARS[posmod(Garage.load_choice(), Garage.CARS.size())]
	if not ResourceLoader.exists(str(c.model)):
		return
	var model := (load(str(c.model)) as PackedScene).instantiate() as Node3D
	var paint: Color = Garage.paint if Garage.paint.a > 0.0 else c.paint
	RCRig.attach(model, c.get("class", "medium"), paint)
	RCCar.make_paintable(model, paint)
	var box := RCRig.bounds(model)
	var k := 0.9 / maxf(maxf(box.size.x, box.size.z), 0.001)
	model.scale = Vector3.ONE * k
	model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	_car = Node3D.new()
	_car.name = "WhizCar"
	_car.add_child(model)
	_car.visible = false
	add_child(_car)
	# Facing along +X (the cars' noses are -Z), left to right.
	_car.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	# The blur behind it: a long soft streak.
	_streak = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 0.22)
	_streak.mesh = qm
	# Soft along its length and across it: brightest just behind the car.
	var si := Image.create(128, 16, false, Image.FORMAT_RGBA8)
	for x in 128:
		for y in 16:
			var across := 1.0 - absf((y + 0.5) / 8.0 - 1.0)
			var along := pow(x / 127.0, 1.6)
			si.set_pixel(x, y, Color(1.0, 0.9, 0.75, 0.42 * along * across * across))
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ImageTexture.create_from_image(si)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_streak.material_override = sm
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.visible = false
	add_child(_streak)
	if ResourceLoader.exists(WHIZ):
		_whiz = AudioStreamPlayer.new()
		_whiz.stream = load(WHIZ)
		_whiz.bus = "SFX"
		add_child(_whiz)


func _build_overlays() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_godot = Control.new()
	_godot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_godot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_godot.modulate.a = 0.0
	layer.add_child(_godot)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_godot.add_child(bg)
	var tex := _tex(GODOT_LOGO)
	if tex:
		var top := PRUI.label(_godot, "POWERED BY", 30, "heavy", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		top.set_anchors_preset(Control.PRESET_CENTER)
		top.offset_left = -300
		top.offset_right = 300
		top.offset_top = -190
		top.offset_bottom = -150
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_preset(Control.PRESET_CENTER)
		tr.offset_left = -330
		tr.offset_right = 330
		tr.offset_top = -135
		tr.offset_bottom = 135
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_godot.add_child(tr)
	else:
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_CENTER)
		box.offset_left = -400
		box.offset_right = 400
		box.offset_top = -90
		box.offset_bottom = 90
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_godot.add_child(box)
		var a := PRUI.label(box, "POWERED BY", 34, "heavy", Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := PRUI.label(box, "GODOT ENGINE", 92, "display", Color(0.28, 0.55, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	_apply(t)
	if t >= T_GODOT + GODOT_TIME:
		_to_menu()


static func _smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Everything at time `at` (also used by the render test).
func _apply(at: float) -> void:
	# The badge: rises out of the dark, holds turning gently, spins with
	# the car and settles.
	var come := _smooth(0.0, T_IN + 0.3, at)
	var idle := 0.22 * sin(at * 1.1 - 0.6) * (1.0 - _smooth(T_SPIN - 0.3, T_SPIN, at))
	var spin := 0.0
	if at > T_SPIN:
		var s := clampf((at - T_SPIN) / SPIN_TIME, 0.0, 1.0)
		spin = TAU * SPIN_TURNS * (1.0 - pow(1.0 - s, 4.0))
		# A little wobble as it comes to rest.
		spin += 0.09 * sin((at - T_SPIN) * 9.0) * s * (1.0 - s) * 4.0
	var tilt := 0.07 * sin(at * 0.8) + 0.12 * sin(clampf((at - T_SPIN) / SPIN_TIME, 0.0, 1.0) * PI) * (1.0 if at > T_SPIN else 0.0)
	_badge.basis = Basis.from_euler(Vector3(tilt, lerpf(-0.9, 0.0, come) + idle + spin, 0.0))
	_badge.position = Vector3(0, 0.06, lerpf(-2.2, 0.0, come))
	# The glint: across during the hold, and again as the spin settles.
	var g1 := clampf((at - 0.55) / 1.25, 0.0, 1.0)
	var g2 := clampf((at - 2.55) / 1.0, 0.0, 1.0)
	if g1 > 0.0 and g1 < 1.0:
		_glint.position = Vector3(lerpf(-2.4, 2.4, g1), lerpf(0.9, -0.4, g1), 2.3)
		_glint.light_energy = 1.6 * sin(g1 * PI)
	elif g2 > 0.0 and g2 < 1.0:
		_glint.position = Vector3(lerpf(2.2, -2.2, g2), 0.7, 2.3)
		_glint.light_energy = 1.2 * sin(g2 * PI)
	else:
		_glint.light_energy = 0.0
	# The car tearing across low in front, its blur behind it.
	if _car:
		var c := (at - T_CAR) / CAR_TIME
		var on := c >= 0.0 and c <= 1.0
		_car.visible = on
		_streak.visible = on
		if on:
			var x := lerpf(-4.2, 4.2, c)
			_car.position = Vector3(x, -0.66, 1.55)
			_streak.position = Vector3(x - 1.45, -0.53, 1.5)
	if _whiz and not _whiz_played and at >= T_WHIZ:
		_whiz_played = true
		_whiz.play()
	# Fade in, fade out, the Godot screen.
	var black := 1.0 - _smooth(0.0, T_IN, at)
	black = maxf(black, _smooth(T_OUT, T_OUT + 0.4, at))
	_fade.color.a = black
	var gi := _smooth(T_GODOT, T_GODOT + 0.25, at)
	var go := 1.0 - _smooth(T_GODOT + GODOT_TIME - 0.3, T_GODOT + GODOT_TIME, at)
	_godot.modulate.a = minf(gi, go)


func _input(event: InputEvent) -> void:
	if _done or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		_to_menu()


func _to_menu() -> void:
	if _done:
		return
	_done = true
	if OS.has_environment("INTRO_STAY"):
		return   # (the render test keeps it on screen)
	# (Nov 20) The "Preparing graphics" screen first when shaders need it.
	get_tree().change_scene_to_file.call_deferred(GraphicsPrep.SCENE if GraphicsPrep.needed() else SaveScreen.after_boot())   # (Nov 22: the save screen when no save is loaded)
