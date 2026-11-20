class_name GraphicsMode
extends RefCounted
## (Nov 20, Rauel: design/graphics-mode-nov20.md) Which graphics mode the
## game runs in. On Rauel's 7900 GRE the card froze every few races in
## DirectX 12 and lasted ~25 races in Vulkan, so Vulkan is the Windows
## default and DirectX 12 is "Experimental" in Settings > Graphics Mode.
## Linux and Android only have Vulkan (the option is hidden there).
##
## The engine picks the mode before any script runs, so the choice lives in
## FILE, which project.godot names as its settings override
## (application/config/project_settings_override): the engine reads it at
## start like part of project.godot. A mode typed on a shortcut
## (`--rendering-driver ...`) still wins (Q12).
##
## Also: after a session that ended with the graphics card freezing (found in
## the previous log), a one-time tip for the main menu (Q10, Q37) and a log
## line with when, which track and which mode (Q38).

const FILE := "user://graphics_mode.cfg"
const KEY := "rendering_device/driver.windows"
const VULKAN := "vulkan"
const D3D12 := "d3d12"
const LABELS := {"vulkan": "Vulkan", "d3d12": "DirectX 12", "opengl3": "OpenGL (basic)", "metal": "Metal"}
## What the previous log says when the card stopped responding.
const FREEZE_MARKS := ["device was lost", "Device lost detected", "0x887a0005", "0x887A0005", "0x887a0006", "0x887A0006", "DXGI_ERROR_DEVICE"]

## Set by startup(): why the running mode is what it is
## ("setting", "shortcut", "fallback" or "only" off Windows).
static var source := ""
## Set by startup() when the last session froze: the main menu's tip.
static var freeze_tip := ""
static var _started := false


## The mode can only be chosen on Windows (Q7, Q8).
static func choosable() -> bool:
	return OS.get_name() == "Windows"


## The mode the player picked (Vulkan unless they picked DirectX 12).
static func chosen() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return VULKAN
	return D3D12 if str(cfg.get_value("rendering", KEY, VULKAN)) == D3D12 else VULKAN


## Saves the pick; used from the next launch on (Q6).
static func choose(mode: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("rendering", KEY, D3D12 if mode == D3D12 else VULKAN)
	cfg.save(FILE)


## The mode running now ("vulkan", "d3d12", "opengl3"; "" headless).
static func running() -> String:
	return RenderingServer.get_current_rendering_driver_name()


static func label(mode: String) -> String:
	return str(LABELS.get(mode, mode.capitalize()))


## A mode typed on the command line / shortcut.
static func from_shortcut() -> bool:
	for a in OS.get_cmdline_args():
		if str(a).begins_with("--rendering-driver"):
			return true
	return false


## Once per launch (Settings._ready): the reason for the mode, the reset if
## DirectX 12 couldn't start (Q11), the log line (Q15) and the freeze check.
static func startup() -> void:
	if _started:
		return
	_started = true
	var now := running()
	if now == "" or DisplayServer.get_name() == "headless":
		return
	if from_shortcut():
		source = "shortcut"
	elif not choosable():
		source = "only"
	elif now != chosen():
		source = "fallback"
		if chosen() == D3D12:
			choose(VULKAN)   # (Q11: DirectX 12 didn't start here)
	else:
		source = "setting"
	print("Overscale RC: graphics mode %s (%s)" % [label(now), source])
	_check_last_session()


## The previous session's log (the engine renames it at each start), or "".
static func previous_log() -> String:
	var dir := "user://logs"
	if not DirAccess.dir_exists_absolute(dir):
		return ""
	var best := ""
	var best_t := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".log") or f == "godot.log":
			continue
		var t := FileAccess.get_modified_time(dir.path_join(f))
		if t > best_t:
			best_t = t
			best = dir.path_join(f)
	return best


## Looks through the previous log for a graphics freeze. Sets freeze_tip
## and prints when, which track and which mode (Q38).
static func _check_last_session() -> void:
	var path := previous_log()
	if path == "":
		return
	var text := FileAccess.get_file_as_string(path)
	var info := freeze_in(text)
	if info.is_empty():
		return
	var when := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path), true)
	print("Overscale RC: last session the graphics card stopped responding (%s, track: %s, mode: %s, log %s)" % [when, info.track, info.mode, path.get_file()])
	freeze_tip = "Last session your graphics card stopped responding. Try a lower Quality, or switch Graphics Mode in Settings." if choosable() \
		else "Last session your graphics card stopped responding. Try a lower Quality in Settings."


## {track, mode} if `text` (a log) shows a graphics freeze, else {}.
static func freeze_in(text: String) -> Dictionary:
	var at := -1
	for m in FREEZE_MARKS:
		var i := text.find(m)
		if i >= 0 and (at < 0 or i < at):
			at = i
	if at < 0:
		return {}
	var track := "?"
	var t := text.rfind("Overscale RC: ", at)
	while t >= 0:
		var line := text.substr(t, text.find("\n", t) - t)
		# (race lines read "Overscale RC: <track>, <mode>")
		if line.contains(",") and not line.contains("graphics"):
			track = line.trim_prefix("Overscale RC: ").get_slice(",", 0)
			break
		t = text.rfind("Overscale RC: ", t - 1) if t > 0 else -1
	var mode := "?"
	var head := text.substr(0, 400)
	if head.contains("D3D12"):
		mode = label(D3D12)
	elif head.contains("Vulkan"):
		mode = label(VULKAN)
	elif head.contains("OpenGL"):
		mode = label("opengl3")
	return {"track": track, "mode": mode}
