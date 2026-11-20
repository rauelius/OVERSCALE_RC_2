class_name TrackPrep
extends Node
## (Nov 20, Rauel Q18-Q21) Each race's own safety net for the "Preparing
## graphics" screen (GraphicsPrep): while the race starts, a small hidden
## view looks at the track from spots along the route, so the graphics chip
## prepares the looks a lap will need before they're on screen. At most
## LIMIT seconds (Q19). It runs every race (near-instant once the looks are
## saved, Q20), and "Preparing graphics..." shows only if it takes a while
## (Q18).

const SPOTS := 16
const LIMIT := 5.0
const SHOW_AFTER := 0.6   # seconds before the words appear
const VIEW := Vector2i(480, 270)

var route: Path3D
var _vp: SubViewport
var _cam: Camera3D
var _spots: Array = []
var _i := 0
var _t := 0.0
var _last := -1
var _still := 0
var _label: Label
var _layer: CanvasLayer


## Adds it to the race scene `world`, for `main_route` (once per race).
static func start(world: Node, main_route: Path3D) -> void:
	if main_route == null or main_route.curve == null:
		return
	if world.get_node_or_null("TrackPrep"):
		return
	var p := TrackPrep.new()
	p.name = "TrackPrep"
	p.route = main_route
	world.add_child.call_deferred(p)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var len := route.curve.get_baked_length()
	for i in SPOTS:
		var a := route.to_global(route.curve.sample_baked(len * float(i) / SPOTS))
		var b := route.to_global(route.curve.sample_baked(fmod(len * (float(i) + 0.3) / SPOTS, len)))
		_spots.append([a + Vector3.UP * 1.2, b])
	# A hidden view of the same world, with the screen's drawing settings.
	_vp = SubViewport.new()
	_vp.size = VIEW
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.audio_listener_enable_3d = false
	var root := get_tree().root
	_vp.msaa_3d = root.msaa_3d
	_vp.screen_space_aa = root.screen_space_aa
	_vp.use_taa = root.use_taa
	_vp.use_debanding = root.use_debanding
	_vp.use_hdr_2d = root.use_hdr_2d
	_vp.scaling_3d_mode = root.scaling_3d_mode
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_vp.add_child(_cam)
	_cam.current = true
	_aim(_spots[0])


func _process(delta: float) -> void:
	_t += delta
	if _t >= SHOW_AFTER and _label == null:
		_show_words()
	if _i < _spots.size() - 1:
		_i += 1
		_aim(_spots[_i])
	else:
		# Then until the chip stops preparing new looks.
		var n := _compiles()
		_still = _still + 1 if n == _last else 0
		_last = n
		if _still >= 10:
			_end()
			return
	if _t >= LIMIT:
		_end()


func _aim(s: Array) -> void:
	_cam.global_position = s[0]
	if (s[1] - s[0]).length() > 0.01:
		_cam.look_at(s[1], Vector3.UP)


static func _compiles() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n


## Small words at the bottom middle, only while it's still working.
func _show_words() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_label = PRUI.label(_layer, "Preparing graphics...", 20, "medium", Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	_label.position = Vector2(600, 846)
	_label.size = Vector2(400, 28)


func _end() -> void:
	set_process(false)
	queue_free()
