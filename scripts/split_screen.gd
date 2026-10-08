class_name SplitScreen
extends CanvasLayer
## Local split screen: one view per player, all looking at the same world.
##
##   2 players: one above the other (full width, half height each).
##   3 players: four quarters; the fourth shows the map and the standings.
##   4 players: four quarters.
##
## Each view is a SubViewport (sharing the track's 3D world) rendered at the
## screen's real pixel size and drawn into its part of the screen. Inside
## it: that player's chase camera, their HUD (boost meter, mini-map, tricks)
## and a "player" RaceHUD (laps, place, item, portrait, warnings), laid out
## at a smaller UI scale so the views don't drown in HUD. Player 1's camera
## and HUD are the track's own, moved in; the others are copies.
##
## The track's RaceHUD stays full screen ("shared" role) on top: countdown,
## results, pause menu.

## UI scale inside a view (1 = the solo HUD's size).
const UI_SCALE_2P := 0.62
const UI_SCALE_4P := 0.5
const GAP := 4.0

var views: Array[SubViewport] = []
var _rects: Array[TextureRect] = []
var _frames: Array[Control] = []
var _spare: Control
var _root3d: Node
var _cars: Array[RCCar] = []


func _init() -> void:
	layer = -1   # under every full-screen HUD


## Sets up one view per car. `shared_hud` is the track's RaceHUD (it stays
## full screen). Returns each player's own RaceHUD, in player order.
func build(track_root: Node, cars: Array[RCCar], shared_hud: RaceHUD) -> Array[RaceHUD]:
	_root3d = track_root
	_cars = cars
	var out: Array[RaceHUD] = []
	var root_vp := get_tree().root
	var p1_cam := track_root.get_node_or_null("ChaseCamera") as Camera3D
	var p1_hud := track_root.get_node_or_null("HUD") as CanvasLayer
	var hud_scene: PackedScene = load("res://scenes/hud.tscn")
	RCRig.cameras.clear()
	for i in cars.size():
		var vp := SubViewport.new()
		vp.name = "View%d" % (i + 1)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.handle_input_locally = false
		vp.audio_listener_enable_3d = true
		vp.size_2d_override_stretch = true
		# The same picture quality as the main screen.
		vp.msaa_3d = root_vp.msaa_3d
		vp.screen_space_aa = root_vp.screen_space_aa
		vp.use_taa = root_vp.use_taa
		vp.use_debanding = root_vp.use_debanding
		vp.scaling_3d_mode = root_vp.scaling_3d_mode
		vp.scaling_3d_scale = root_vp.scaling_3d_scale
		vp.mesh_lod_threshold = root_vp.mesh_lod_threshold
		vp.positional_shadow_atlas_size = mini(root_vp.positional_shadow_atlas_size, 2048)
		vp.anisotropic_filtering_level = root_vp.anisotropic_filtering_level
		vp.use_occlusion_culling = root_vp.use_occlusion_culling
		add_child(vp)
		views.append(vp)
		var rect := TextureRect.new()
		rect.name = "Screen%d" % (i + 1)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture = vp.get_texture()
		add_child(rect)
		_rects.append(rect)

		# The camera.
		var cam: Camera3D
		if i == 0 and p1_cam:
			cam = p1_cam
			cam.reparent(vp, false)
		else:
			cam = (p1_cam.duplicate() if p1_cam else Camera3D.new()) as Camera3D
			cam.name = "ChaseCamera%d" % (i + 1)
			cam.set("target", cars[i])
			vp.add_child(cam)
			cam.owner = track_root   # (it looks for things to see through under here)
		cam.make_current()
		if cam.has_method("snap_to_target"):
			cam.call("snap_to_target")
		RCRig.cameras.append(cam)

		# The HUD (boost meter, mini-map, trick text).
		var h: CanvasLayer
		if i == 0 and p1_hud:
			h = p1_hud
			h.reparent(vp, false)
		else:
			h = hud_scene.instantiate() as CanvasLayer
			h.name = "HUD%d" % (i + 1)
			h.set("car", cars[i])
			vp.add_child(h)
		# Laps, place, item, portrait.
		var rh := RaceHUD.new()
		rh.name = "PlayerHUD%d" % (i + 1)
		vp.add_child(rh)
		rh.set_role("player")
		out.append(rh)
		# A tag in the player's colour in the corner of their view.
		var tag := PRUI.label(rh, "P%d" % (i + 1), 54, "display", _P().COLORS[i % _P().COLORS.size()], HORIZONTAL_ALIGNMENT_RIGHT)
		tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		tag.offset_left = -200
		tag.offset_right = -30
		tag.offset_top = 104
		tag.offset_bottom = 168

	# A thin frame in each player's colour, and the spare quarter for three.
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
		_spare = _spare_quarter(track_root, cars[0])
		add_child(_spare)
	_layout()
	root_vp.size_changed.connect(_layout)
	return out


## Where each view goes, in the main screen's (canvas) units, plus each
## view's pixel size and HUD scale.
func _layout() -> void:
	var root_vp := get_tree().root
	var screen := root_vp.get_visible_rect().size
	var px_per_unit := float(root_vp.size.x) / maxf(screen.x, 1.0)
	var n := views.size()
	var cells: Array[Rect2] = []
	var g := GAP * 0.5
	if n == 2:
		var hh := screen.y * 0.5
		cells = [Rect2(0, 0, screen.x, hh - g), Rect2(0, hh + g, screen.x, hh - g)]
	else:
		var hw := screen.x * 0.5
		var hh := screen.y * 0.5
		cells = [Rect2(0, 0, hw - g, hh - g), Rect2(hw + g, 0, hw - g, hh - g),
			Rect2(0, hh + g, hw - g, hh - g), Rect2(hw + g, hh + g, hw - g, hh - g)]
	var ui := UI_SCALE_2P if n == 2 else UI_SCALE_4P
	for i in n:
		var r := cells[i]
		_rects[i].position = r.position
		_rects[i].size = r.size
		_frames[i].position = r.position
		_frames[i].size = r.size
		views[i].size = Vector2i(maxi(int(r.size.x * px_per_unit), 16), maxi(int(r.size.y * px_per_unit), 16))
		# The HUD is laid out as if on a bigger screen, then shrunk to fit.
		views[i].size_2d_override = Vector2i(roundi(r.size.x / ui), roundi(r.size.y / ui))
	if _spare:
		_spare.position = cells[3].position
		_spare.size = cells[3].size


## Off while the intro plays full screen (saves drawing views nobody sees).
func set_rendering(on: bool) -> void:
	for v in views:
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## Three players: the empty quarter shows the whole track with everyone on it.
func _spare_quarter(track_root: Node, p1: RCCar) -> Control:
	var box := Control.new()
	box.name = "Spare"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bg)
	var map := MiniMap.new()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.offset_left = 30
	map.offset_top = 30
	map.offset_right = -30
	map.offset_bottom = -30
	box.add_child(map)
	map.setup.call_deferred(track_root, p1)
	return box


## The Players autoload (looked up rather than named, so the track builders,
## which run before autoloads exist, can still load this script).
func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")
