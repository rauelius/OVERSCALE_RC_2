extends Control
## Main menu: pick a mode, see your best times.

const TRACKS := [
	{"id": "backyard_canyon", "name": "Backyard Canyon", "scene": "res://scenes/tracks/backyard_canyon.tscn"},
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	center.add_theme_constant_override("separation", 16)
	add_child(center)

	var title := _label(center, "POCKET RACING", 96)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	var sub := _label(center, "working title  ·  1/18 scale arcade racing", 22)
	sub.modulate = Color(1, 1, 1, 0.8)
	center.add_child(_spacer(24))

	var first: Button = null
	for t in TRACKS:
		var rec := Records.load_track(t.id)
		var b := _button(center, "Time Trial  —  %s" % t.name, func(): get_tree().change_scene_to_file(t.scene))
		var info := _label(center, "best lap %s   ·   best 3 laps %s" % [Records.format_time(rec.best_lap), Records.format_time(rec.best_total)], 18)
		info.modulate = Color(1, 1, 1, 0.75)
		if first == null:
			first = b
	_button(center, "Test Arena", func(): get_tree().change_scene_to_file("res://scenes/test_arena.tscn"))
	_button(center, "Quit", func(): get_tree().quit())

	var credit := _label(self, "Music: \"Good Disasters\" by Rauel Crespo", 16)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	credit.offset_left = -480
	credit.offset_top = -40
	credit.offset_right = -20
	credit.offset_bottom = -12
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credit.modulate = Color(1, 1, 1, 0.7)

	if first:
		first.grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)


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
	b.custom_minimum_size = Vector2(520, 64)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
