extends SceneTree
## (Nov 22) Builds every Music Lounge stage (RhythmVenue.LIST) with a band on
## it and runs it for a while: no script errors, the band's all there, the
## pick is remembered.
##   godot --headless --path . -s res://tools/tests/lounge_stages_test.gd
## Prints LOUNGE STAGES PASS / FAIL.

var _i := -1
var _f := 0
var _st: RhythmStage3D
var _fail := []


func _initialize() -> void:
	RhythmSession.start_time = 0.0


func _process(d: float) -> bool:
	if _st == null or _f >= 40:
		if _st:
			var n: int = _st.performers.size()
			if n < 4:
				_fail.append("%s: %d players" % [RhythmVenue.LIST[_i].id, n])
			if _st.venue == null or _st.venue.get_script().resource_path != str(RhythmVenue.LIST[_i].script):
				_fail.append("%s: wrong venue" % RhythmVenue.LIST[_i].id)
			print("STAGE ", RhythmVenue.LIST[_i].id, " ok, ", n, " players")
			_st.queue_free()
			_st = null
		_i += 1
		if _i >= RhythmVenue.LIST.size():
			_finish()
			return true
		_f = 0
		_st = RhythmStage3D.new()
		_st.venue_id = str(RhythmVenue.LIST[_i].id)
		root.add_child(_st)
		_st.setup(RhythmChart.load_song("race"), "chase", ["lucius_jozi", "tyrone", "amelia"])
		return false
	_f += 1
	_st.update(10.0 + _f * d, d, _f % 10 == 0)
	return false


func _finish() -> void:
	# The pick, remembered (in rhythm.cfg, section "stage").
	var was := RhythmVenue.last_pick()
	RhythmVenue.remember("under_sea")
	if RhythmVenue.last_pick() != "under_sea":
		_fail.append("pick not remembered")
	RhythmVenue.remember(was)
	print("LOUNGE STAGES ", "PASS" if _fail.is_empty() else "FAIL %s" % [_fail])
