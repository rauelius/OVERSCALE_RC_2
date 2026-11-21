class_name MenuFootage
extends Node3D
## The main menu's background (Oct 18, Rauel: "replace [the still] with one
## or a cycling selection of the replays that we use in music mode"): the
## recorded races Music Lounge plays behind its songs (RhythmFootage on its
## track, RhythmCoverage's TV cameras), one track after another in a random
## order, CYCLE seconds each, with a dip to black between. Silent. Racing
## tracks only, and only those in this build (the Demo has five).
## `fade`: a full-screen ColorRect the menu puts under its buttons.
## `shown`: emitted when the first footage is on screen.

signal shown
## (Nov 21) A new place is on screen (attract mode's caption).
signal clip_started(place: Dictionary)

const CYCLE := 40.0
## Seconds each place stays (attract mode: 25).
var cycle := CYCLE
## (Nov 21, attract mode) Racing, BattlesVille and WheelBall footage shuffled
## together (places()); otherwise racing only, as on the old menu.
var all_modes := false
var fade: ColorRect
var _order: Array = []
var _next := 0
var _loading := {}
var _world: Node3D
var _cov: RhythmCoverage
var _t := 0.0
var _left := 0.0
var _fade_to := 1.0
var _first := true
## Frames left to keep every sound in the footage's world on the muted bus
## (Oct 18, Rauel heard engines on the menu): the cars build their engine
## sounds a frame late, and the tracks have their own (waves, crowds).
var _quiet_frames := 0


func _ready() -> void:
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order = places(all_modes)
	_order.shuffle()
	_queue_next()


## Every place with footage in this build: racing tracks, and with
## `all_modes` BattlesVille's arenas and the WheelBall matches too.
static func places(all_modes := false) -> Array:
	var out := []
	for id in RhythmStage.tracks_with_footage():
		out.append({"kind": "track", "id": id, "scene": "res://scenes/tracks/%s.tscn" % id, "footage": RhythmFootage.path_for(id)})
	if all_modes:
		for a in RhythmStage.battle_arenas():
			out.append({"kind": "battle", "id": a, "scene": "res://scenes/battle/%s.tscn" % a, "footage": RhythmFootage.DIR + "battle_" + a + ".footage"})
		for m in RhythmStage.wheelball_matches():
			out.append({"kind": "wheelball", "id": "trinity", "scene": RhythmStage.WHEELBALL_ARENA, "footage": m})
	return out


func _queue_next() -> void:
	if _order.is_empty():
		return
	_loading = (_order[_next % _order.size()] as Dictionary).duplicate()
	_next += 1
	ResourceLoader.load_threaded_request(str(_loading.scene), "PackedScene", true)


func _process(delta: float) -> void:
	_poll()
	if _quiet_frames > 0 and _world:
		_quiet_frames -= 1
		for p in _world.find_children("*", "AudioStreamPlayer3D", true, false):
			(p as AudioStreamPlayer3D).bus = RaceReplay.BUS_HIDDEN
		for p in _world.find_children("*", "AudioStreamPlayer", true, false):
			(p as AudioStreamPlayer).bus = RaceReplay.BUS_HIDDEN
	if _cov:
		_t += delta
		_cov.update(_t, delta)
	# Keep retrying even if the first load failed before creating coverage.
	if _loading.is_empty() and not _order.is_empty():
		_left -= delta
		if _left <= 0.0:
			_queue_next()
	if fade:
		fade.color.a = move_toward(fade.color.a, _fade_to, delta * 3.0)


func _poll() -> void:
	if _loading.is_empty():
		return
	var path := str(_loading.scene)
	var st := ResourceLoader.load_threaded_get_status(path)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if st != ResourceLoader.THREAD_LOAD_LOADED:
		_loading = {}
		_left = cycle   # (try the next one later)
		return
	# Dip to black (not before the first one: nothing's showing yet), swap.
	_fade_to = 1.0
	if not _first and fade and fade.color.a < 0.95:
		return
	var place := _loading
	_loading = {}
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	_show(place, packed)
	_fade_to = 1.0 if _first else 0.0


func _show(place: Dictionary, packed: PackedScene) -> void:
	_clear()
	var footage := RhythmFootage.load_file(str(place.footage))
	var world := RhythmStage.build_world(place, packed) if footage else null
	if world == null:
		_left = 1.0
		return
	add_child(world)
	_world = world
	_quiet_frames = 60
	RaceReplay._ensure_bus(RaceReplay.BUS_HIDDEN, true)
	_cov = RhythmStage.make_coverage(place)
	_cov.mute_game = false   # (the menu's own sounds stay on; the footage makes none)
	add_child(_cov)
	_cov.setup(world, footage, null)
	# Start somewhere in the race (not on the grid), different each time.
	var length := footage.length()
	_t = randf_range(minf(15.0, length * 0.2), maxf(length - cycle - 5.0, minf(15.0, length * 0.2)))
	_left = minf(cycle, maxf(length - _t - 3.0, 8.0))
	clip_started.emit(place)
	if _first:
		_first = false
		fade.color.a = 1.0
		shown.emit()


func _clear() -> void:
	if _cov:
		_cov.queue_free()
		_cov = null
	if _world:
		_world.queue_free()
		_world = null
