extends Node
## (Nov 17, Rauel: "Godot-Hang". Once per launch, somewhere in a race, the
## game locks for a moment, then runs fine until the game is restarted.
## Worse on the Ryzen 5650U laptop than the 5700X3D. It has been there since
## the start, on Vulkan as well as DX12.)
## A hitch log: whenever one frame takes longer than LIMIT_MS, one line goes
## into hitch_log.txt next to the game's .exe (or the user folder if that
## can't be written), saying what the game was doing in that frame.
## Runs only while "Performance info" is on (it lives under the readout).

const LIMIT_MS := 80.0
const FILE := "hitch_log.txt"

var _path := ""
var _last := 0
var _phys := 0
var _mon := {}
var _added := []          # [frame, text] for nodes added in the last frames
var _frame := 0
var _hitches := 0

const MONITORS := {
	"shaders.draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"shaders.mesh": Performance.PIPELINE_COMPILATIONS_MESH,
	"shaders.surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
	"shaders.canvas": Performance.PIPELINE_COMPILATIONS_CANVAS,
	"shaders.special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
	"resources": Performance.OBJECT_RESOURCE_COUNT,
	"nodes": Performance.OBJECT_NODE_COUNT,
	"objects": Performance.OBJECT_COUNT,
	"tex_mb": Performance.RENDER_TEXTURE_MEM_USED,
	"buf_mb": Performance.RENDER_BUFFER_MEM_USED,
	"mem_mb": Performance.MEMORY_STATIC,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000   # first in the frame, so the gap is the whole frame
	_path = _pick_path()
	_write(_header())
	_last = Time.get_ticks_usec()
	_phys = Engine.get_physics_frames()
	_mon = _read()
	get_tree().node_added.connect(_on_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_added):
		get_tree().node_added.disconnect(_on_added)
	_write("%s  log closed, %d hitches\n" % [_clock(), _hitches])


func _process(_d: float) -> void:
	_frame += 1
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	var phys := Engine.get_physics_frames()
	var mon := _read()
	if ms >= LIMIT_MS and _frame > 2:
		_hitches += 1
		_write(_line(ms, phys - _phys, mon))
	_phys = phys
	_mon = mon
	# Keep only what was added in the last 3 frames.
	while _added.size() > 0 and _added[0][0] < _frame - 3:
		_added.pop_front()


func _on_added(n: Node) -> void:
	if _added.size() > 400:
		return
	var what := n.get_class()
	if n.scene_file_path != "":
		what = n.scene_file_path.get_file().get_basename()
	elif n.get_script():
		what = (n.get_script() as Script).resource_path.get_file().get_basename()
	var p := n.get_parent()
	if p:
		what += " in " + str(p.name)
	_added.append([_frame, what])


func _read() -> Dictionary:
	var d := {}
	for k in MONITORS:
		d[k] = Performance.get_monitor(MONITORS[k])
	return d


func _line(ms: float, steps: int, mon: Dictionary) -> String:
	var s := "%s  HITCH %.0f ms  (physics steps %d)\n" % [_clock(), ms, steps]
	var scene := get_tree().current_scene
	s += "  scene %s" % (scene.name if scene else "-")
	var rm := _race_manager(scene)
	if rm:
		s += "   race time %.1f s   lap %s   state %s" % [rm.get("race_time"), str(rm.get("lap")), str(rm.get("state"))]
	s += "\n"
	var ch := []
	for k in MONITORS:
		var a: float = _mon.get(k, 0.0)
		var b: float = mon[k]
		if k.ends_with("_mb"):
			if absf(b - a) >= 1024.0 * 1024.0:
				ch.append("%s %+.1f" % [k, (b - a) / 1048576.0])
		elif b != a:
			ch.append("%s %+d (now %d)" % [k, int(b - a), int(b)])
	s += "  changed: %s\n" % (", ".join(ch) if ch.size() > 0 else "nothing")
	s += "  drawing last frame: setup %.1f ms\n" % RenderingServer.get_frame_setup_time_cpu()
	if _added.size() > 0:
		var count := {}
		for e in _added:
			count[e[1]] = int(count.get(e[1], 0)) + 1
		var parts := []
		for k in count:
			parts.append("%s x%d" % [k, count[k]] if count[k] > 1 else str(k))
		s += "  just added: %s\n" % ", ".join(parts.slice(0, 25))
	return s


func _race_manager(scene: Node) -> Node:
	if scene == null:
		return null
	var rm := scene.get_node_or_null("RaceManager")
	if rm == null:
		var found := scene.find_children("*", "RaceManager", true, false)
		if found.size() > 0:
			rm = found[0]
	return rm


func _header() -> String:
	var size := DisplayServer.window_get_size()
	return "\n=== Overscale RC 2 %s  %s ===\n%s\n  CPU %s (%d threads)\n  GPU %s  (%s, %s)\n  OS %s   window %dx%d   quality %s   vsync %s   frame cap %s\n" % [
		Edition.version(), Edition.tag(), Time.get_datetime_string_from_system(false, true),
		OS.get_processor_name(), OS.get_processor_count(),
		RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_current_rendering_method(),
		OS.get_name(), size.x, size.y, str(Settings.quality),
		str(DisplayServer.window_get_vsync_mode()), str(Settings.frame_cap)]


func _clock() -> String:
	var t := Time.get_ticks_msec() / 1000.0
	return "[%02d:%04.1f]" % [int(t / 60.0), fmod(t, 60.0)]


func _pick_path() -> String:
	if not OS.has_feature("editor") and not OS.has_feature("mobile"):
		var p := OS.get_executable_path().get_base_dir().path_join(FILE)
		var f := FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE)
		if f:
			f.close()
			return p
	return "user://" + FILE


func _write(text: String) -> void:
	var f := FileAccess.open(_path, FileAccess.READ_WRITE if FileAccess.file_exists(_path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_string(text)
	f.close()


## Where the log goes (shown in the readout).
func path() -> String:
	return ProjectSettings.globalize_path(_path)
