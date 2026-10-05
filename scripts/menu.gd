extends Control
## Main menu: pick a car, then Race or Time Trial (which opens the track
## select), the test arena, settings, or quit.



## Demo builds are exported with the "demo" feature tag (or run the game
## with `-- --demo` to preview it).
static func is_demo() -> bool:
	return OS.has_feature("demo") or "--demo" in OS.get_cmdline_user_args()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if is_demo():
		DisplayServer.window_set_title("Pocket Racing - Demo")
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var grad := ShaderMaterial.new()
	grad.shader = load("res://shaders/menu_bg.gdshader")
	bg.material = grad
	add_child(bg)

	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	center.add_theme_constant_override("separation", 12)
	add_child(center)

	var title := _label(center, "POCKET RACING", 84)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	if is_demo():
		var tag := _label(center, "— DEMO —", 30)
		tag.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	else:
		var sub := _label(center, "working title  ·  1/18 scale arcade racing", 22)
		sub.modulate = Color(1, 1, 1, 0.8)
	center.add_child(_spacer(4))

	# Car picker: A (or click) for the next car, left/right to flip through.
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	_car_button = _button(center, "", func(): _pick(Garage.selected + 1))
	_car_button.gui_input.connect(_on_car_input)
	_car_button.set_meta("no_confirm_sound", true)   # it plays the car door instead
	_build_preview()
	_pick(Garage.selected)

	center.add_child(_spacer(6))
	var first := _button(center, "Race", func(): _open_tracks("race"))
	_button(center, "Time Trial", func(): _open_tracks("time_trial"))
	_button(center, "Test Arena", func(): get_tree().change_scene_to_file("res://scenes/test_arena.tscn"))
	var settings_button := _button(center, "Settings", func(): pass)
	settings_button.pressed.connect(func():
		var m := SettingsMenu.open(self)
		m.closed.connect(func(): settings_button.grab_focus()))
	_button(center, "Quit", func(): get_tree().quit())

	var credit := _label(self, Music.CREDITS["menu"], 16)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	credit.offset_left = -480
	credit.offset_top = -40
	credit.offset_right = -20
	credit.offset_bottom = -12
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credit.modulate = Color(1, 1, 1, 0.7)

	if is_demo():
		var note := _label(self, "Demo build. \"Pocket Racing\" is a working title, not the final name of the game.", 16)
		note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		note.offset_left = 20
		note.offset_right = 760
		note.offset_top = -40
		note.offset_bottom = -12
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.modulate = Color(1, 1, 1, 0.65)

	# Menu on the left, car on the right.
	center.offset_left -= 270
	center.offset_right -= 270
	if first:
		first.grab_focus()
	# Controller: up from Race lands on the car picker.
	if first and _car_button:
		first.focus_neighbor_top = first.get_path_to(_car_button)
		_car_button.focus_neighbor_bottom = _car_button.get_path_to(first)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
	# Testing hook for exported builds: `-- --race=<track id>` starts a race.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--race="):
			var t := TrackCatalog.find(arg.trim_prefix("--race="))
			if not t.is_empty() and TrackCatalog.is_built(t):
				RaceSetup.mode = "race"
				get_tree().change_scene_to_file.call_deferred(TrackCatalog.scene_path(t))
		music.add_menu_sounds(self)


var _car_button: Button
var _preview_holder: Node3D
var _preview_car: Node3D


func _open_tracks(mode: String) -> void:
	RaceSetup.mode = mode
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")


func _on_car_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_pick(Garage.selected - 1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		_pick(Garage.selected + 1)
		accept_event()


func _pick(index: int) -> void:
	Garage.choose(index)
	var c: Dictionary = Garage.CARS[Garage.selected]
	_car_button.text = "◂   Car:  %s   ▸" % c.name
	if _preview_car:
		_preview_car.queue_free()
		Music.play_sfx("car_select")   # a car door shutting (not on the first pick)
	var inst := (load(c.model) as PackedScene).instantiate() as Node3D
	RCCar.make_paintable(inst, c.paint)
	inst.position = Vector3(0, 0, 0)
	_preview_holder.add_child(inst)
	_preview_car = inst


func _build_preview() -> void:
	# A slowly turning car on the right side of the menu.
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	box.offset_left = -660
	box.offset_right = -10
	box.offset_top = -230
	box.offset_bottom = 230
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.72, 0.8)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 200, 0)
	fill.light_energy = 0.5
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.6, 2.1), Vector3(0, 0.1, 0))
	var shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.62
	disc.bottom_radius = 0.62
	disc.height = 0.004
	shadow.mesh = disc
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.1, 0.03, 0.05, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = smat
	shadow.scale = Vector3(1.0, 1.0, 0.55)
	vp.add_child(shadow)
	var spin := Node3D.new()
	spin.set_script(load("res://scripts/spinner.gd"))
	spin.set("axis", Vector3.UP)
	spin.set("speed", 0.08)
	spin.rotation_degrees.y = -35
	vp.add_child(spin)
	_preview_holder = spin


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", maxi(4, size / 8))
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 56)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
