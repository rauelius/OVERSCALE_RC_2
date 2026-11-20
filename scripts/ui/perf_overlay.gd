extends CanvasLayer
## (Nov 16, Rauel: the Android Demo ran at 15-20 fps on a Galaxy A54.)
## A small readout in the top-left corner: the frame rate and where each
## frame's time goes, so we can tell whether the phone's processor (physics,
## preparing the drawing) or its graphics chip is the limit.
## (Nov 17) Switched on or off in Settings ("Performance info"), off to
## start, on every version; `-- --perf` shows it from the start on PC.
## Added by Settings (not an autoload of its own).

const EVERY := 0.5   # seconds between updates

var _label: Label
var _t := 0.0
var _frames := 0
var _worst := 0.0
var _measured := {}   # viewport RID -> true, once render timing is on


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(8, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_label)
	# (Nov 17) The hitch log: long frames go to hitch_log.txt by the .exe.
	var log := preload("res://scripts/ui/hitch_log.gd").new()
	log.name = "HitchLog"
	add_child(log)


func _process(delta: float) -> void:
	_t += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if _t < EVERY:
		return
	_label.text = readout(_frames / _t, _worst)
	_t = 0.0
	_frames = 0
	_worst = 0.0


## The text, also used by the test.
func readout(fps: float, worst: float) -> String:
	# (TIME_PROCESS is the whole frame, not only the game's own scripts.)
	var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draw := _render_times()
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var tris := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var scene := ""
	if get_tree().current_scene:
		scene = str(get_tree().current_scene.name)
	var quality := str(Settings.quality)
	var mode := GraphicsMode.label(GraphicsMode.running())   # (Nov 20, Q14)
	if mode != "":
		quality += ", " + mode
	return "%d fps   worst frame %.0f ms\nFrame %.1f ms   Physics %.1f ms\nDrawing: CPU %.1f ms   GPU %.1f ms\n%d draw calls   %d objects   %dk triangles\n%s   (%s)" % [
		roundi(fps), worst * 1000.0, frame_ms, phys_ms, draw.x, draw.y,
		calls, objects, tris / 1000, scene, quality]


## Drawing time this frame, summed over the main screen and every split
## screen / picture-in-picture viewport: x = processor, y = graphics chip (ms).
func _render_times() -> Vector2:
	var vps: Array = [get_tree().root]
	vps.append_array(get_tree().root.find_children("*", "SubViewport", true, false))
	var cpu := RenderingServer.get_frame_setup_time_cpu()
	var gpu := 0.0
	for v in vps:
		var rid: RID = (v as Viewport).get_viewport_rid()
		if not _measured.has(rid):
			RenderingServer.viewport_set_measure_render_time(rid, true)
			_measured[rid] = true
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return Vector2(cpu, gpu)
