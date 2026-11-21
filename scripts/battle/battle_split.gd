class_name BattleSplit
extends CanvasLayer
## Battlesville's split screen (2-4 players on one computer): one view per
## player, each a SubViewport on the arena's world with that player's own
## chase camera and BattleHUD (role "player"), laid out like the racing
## split screen: two one above the other, three or four in quarters (the
## spare quarter for three shows the whole arena from above).

const UI_SCALE_2P := 0.62
const UI_SCALE_4P := 0.5
const GAP := 4.0

var views: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var huds: Array[BattleHUD] = []
var _rects: Array[TextureRect] = []
var _frames: Array[Control] = []
var _spare: SubViewport
var _spare_rect: TextureRect


func _init() -> void:
	layer = -1


func build(arena_root: Node, cars: Array[RCCar]) -> void:
	var root_vp := get_tree().root
	for i in cars.size():
		var vp := SubViewport.new()
		vp.name = "View%d" % (i + 1)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.handle_input_locally = false
		vp.audio_listener_enable_3d = i == 0
		vp.size_2d_override_stretch = true
		vp.msaa_3d = root_vp.msaa_3d
		vp.screen_space_aa = root_vp.screen_space_aa
		vp.scaling_3d_mode = root_vp.scaling_3d_mode
		vp.scaling_3d_scale = root_vp.scaling_3d_scale
		vp.positional_shadow_atlas_size = mini(root_vp.positional_shadow_atlas_size, 2048)
		add_child(vp)
		views.append(vp)
		var rect := TextureRect.new()
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture = vp.get_texture()
		add_child(rect)
		_rects.append(rect)
		var cam := Camera3D.new()
		cam.name = "ChaseCamera%d" % (i + 1)
		cam.set_script(load("res://scripts/chase_camera.gd"))
		cam.set("target", cars[i])
		cam.far = 2500.0
		cam.set("distance", BattleManager.CAM_DISTANCE)
		cam.set("height", BattleManager.CAM_HEIGHT)
		vp.add_child(cam)
		cam.owner = arena_root
		cam.make_current()
		if cam.has_method("snap_to_target"):
			cam.call_deferred("snap_to_target")
		cameras.append(cam)
		var h := BattleHUD.new()
		h.role = "player"
		h.name = "PlayerHUD%d" % (i + 1)
		vp.add_child(h)
		h.watch(cars[i].battle as BattleRig)
		huds.append(h)
		var tag := PRUI.label(h, "P%d" % (i + 1), 54, "display", _P().COLORS[i % _P().COLORS.size()], HORIZONTAL_ALIGNMENT_RIGHT)
		tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		tag.offset_left = -200
		tag.offset_right = -30
		tag.offset_top = -90
		tag.offset_bottom = -26
	for i in cars.size():
		var f := Panel.new()
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = _P().COLORS[i % _P().COLORS.size()].darkened(0.15)
		sb.set_border_width_all(3)
		f.add_theme_stylebox_override("panel", sb)
		add_child(f)
		_frames.append(f)
	if cars.size() == 3:
		# The spare quarter: the arena from above.
		_spare = SubViewport.new()
		_spare.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_spare)
		var top := Camera3D.new()
		top.far = 2500.0
		_spare.add_child(top)
		top.look_at_from_position(Vector3(0, 270, 190), Vector3.ZERO, Vector3.UP)
		top.make_current()
		_spare_rect = TextureRect.new()
		_spare_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_spare_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_spare_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_spare_rect.texture = _spare.get_texture()
		add_child(_spare_rect)
	_layout()
	root_vp.size_changed.connect(_layout)


func _layout() -> void:
	var root_vp := get_tree().root
	var screen := root_vp.get_visible_rect().size
	var px := float(root_vp.size.x) / maxf(screen.x, 1.0)
	var n := views.size()
	var g := GAP * 0.5
	var cells: Array[Rect2] = []
	if n == 2:
		var hh := screen.y * 0.5
		cells = [Rect2(0, 0, screen.x, hh - g), Rect2(0, hh + g, screen.x, hh - g)]
	else:
		var hw := screen.x * 0.5
		var hh := screen.y * 0.5
		cells = [Rect2(0, 0, hw - g, hh - g), Rect2(hw + g, 0, hw - g, hh - g), Rect2(0, hh + g, hw - g, hh - g), Rect2(hw + g, hh + g, hw - g, hh - g)]
	var ui := UI_SCALE_2P if n == 2 else UI_SCALE_4P
	for i in n:
		var r := cells[i]
		_rects[i].position = r.position
		_rects[i].size = r.size
		_frames[i].position = r.position
		_frames[i].size = r.size
		views[i].size = Vector2i(maxi(int(r.size.x * px), 16), maxi(int(r.size.y * px), 16))
		views[i].size_2d_override = Vector2i(roundi(r.size.x / ui), roundi(r.size.y / ui))
	if _spare:
		var r := cells[3]
		_spare_rect.position = r.position
		_spare_rect.size = r.size
		_spare.size = Vector2i(maxi(int(r.size.x * px), 16), maxi(int(r.size.y * px), 16))


func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
