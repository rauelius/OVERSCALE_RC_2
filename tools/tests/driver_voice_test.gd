extends SceneTree
## Driver lines (Nov 6, Rauel's recordings; scripts/driver_voice.gd):
## - every file in assets/sfx/voice/chr/ is chr_<real driver>_<moment>_<NN>
##   with no gaps in the numbers, and every driver (all recorded by Nov 7)
##   has all seven moments; an id with none stays quiet;
## - never two at once: a smaller line waits, a line can't cut one as big;
##   select / win / lose may cut a smaller one short;
## - after a line, nothing small for GAP seconds;
## - the hooks are in place (driver select, races, BattlesVille, Wheel-Ball).
##   godot --headless --path . -s res://tools/tests/driver_voice_test.gd
## Prints DRIVER_VOICE_RESULT failed=<n>.

const MOMENTS := ["select", "start", "overtake", "hit", "attack", "special", "win", "lose"]   # (Nov 21: attack)
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _init() -> void:
	await process_frame
	var dv: GDScript = load("res://scripts/driver_voice.gd")
	var roster: GDScript = load("res://scripts/roster.gd")
	var ids := []
	for d in roster.get("DRIVERS"):
		ids.append(str(d.id))
	# Files.
	var bad := []
	var n := 0
	for f in DirAccess.get_files_at(dv.DIR):
		if not f.ends_with(".ogg") or f.contains("_to_"):
			continue   # (Nov 25: relationship lines: relationship_lines_test)
		n += 1
		var stem := f.get_basename()
		var m := RegEx.create_from_string("^chr_(.+)_(%s)_(\\d\\d)$" % "|".join(MOMENTS)).search(stem)
		# (Nov 21) Wheel-Ball story opponents who aren't drivers: wb_<name>, goal cheers only.
		var wb := m != null and m.get_string(1).begins_with("wb_") and m.get_string(2) == "win"
		if m == null or not (ids.has(m.get_string(1)) or wb) or int(m.get_string(3)) > dv.lines_of(m.get_string(1), m.get_string(2)).size():
			bad.append(f)
	_ok(n >= 357, "the driver lines are in (%d)" % n)
	_ok(bad.is_empty(), "every file is a real driver, moment and number in a row %s" % [bad])
	for who in roster.get("DRIVERS").map(func(d): return str(d.id)):
		var miss := MOMENTS.filter(func(mo): return dv.lines_of(who, mo).is_empty())
		_ok(miss.is_empty(), "%s has every moment %s" % [who, miss])
	_ok(dv.lines_of("nobody", "win").is_empty(), "a driver with no recordings stays quiet")

	# The rules.
	dv.say("nobody", "win")
	await _frames(3)
	_ok(root.get_node_or_null("DriverVoice") == null, "no recordings: nothing made")
	dv.say("shen", "hit")
	await _frames(3)
	var me: Node = root.get_node_or_null("DriverVoice")
	_ok(me != null, "the voice is made on the first line")
	if me == null:
		_end()
		return
	var pl: AudioStreamPlayer = me.get("_player")
	_ok(pl.playing and str(pl.stream.resource_path).contains("chr_shen_hit_"), "Shen's hit line plays")
	_ok(pl.bus == "Voice", "on the Voice bus")
	var was := str(pl.stream.resource_path)
	dv.say("eliza", "overtake")
	dv.say("eliza", "start")
	await _frames(2)
	_ok(str(pl.stream.resource_path) == was, "a line doesn't cut one as big or nearly (overtake, start)")
	dv.say("eliza", "win")
	await _frames(2)
	_ok(str(pl.stream.resource_path).contains("chr_eliza_win_"), "a win cuts a smaller line short")
	was = str(pl.stream.resource_path)
	dv.say("shen", "lose")
	await _frames(2)
	_ok(str(pl.stream.resource_path) == was, "never two big ones over each other (win, then lose)")
	pl.stop()
	await _frames(2)
	dv.say("shen", "overtake")
	await _frames(2)
	_ok(not pl.playing, "nothing small right after a line (the gap)")
	dv.say("lucius_jozi", "select")
	await _frames(2)
	_ok(pl.playing and str(pl.stream.resource_path).contains("chr_lucius_jozi_select_"), "select goes even in the gap")
	pl.stop()
	me.set("_next_ok", 0.0)
	var seen := {}
	for i in 6:
		dv.say("shen", "win")
		await _frames(2)
		seen[str(pl.stream.resource_path)] = true
		var last := str(pl.stream.resource_path)
		pl.stop()
		me.set("_next_ok", 0.0)
		dv.say("shen", "win")
		await _frames(2)
		_ok(str(pl.stream.resource_path) != last, "no line twice in a row")
		pl.stop()
		me.set("_next_ok", 0.0)
	_ok(seen.size() >= 2, "the lines vary (%d)" % seen.size())

	# The hooks.
	var hooks := {
		"res://scripts/ui/driver_select.gd": ["\"select\""],
		"res://scripts/race_manager.gd": ["\"start\"", "\"overtake\"", "\"win\"", "\"lose\""],
		"res://scripts/car.gd": ["\"hit\""],
		"res://scripts/battle/battle_rig.gd": ["\"hit\"", "\"overtake\""],
		"res://scripts/battle/battle_specials.gd": ["\"special\""],
		"res://scripts/battle/battle_manager.gd": ["\"start\"", "\"win\" if"],
		"res://scripts/soccar/soc_manager.gd": ["_bark(\"start\")", "_bark(\"overtake\"", "_bark(\"win\" if"],
	}
	for path in hooks:
		var src := FileAccess.get_file_as_string(path)
		for h in hooks[path]:
			_ok(src.contains("DriverVoice") and src.contains(h), "%s speaks: %s" % [path.get_file(), h])
	_end()


func _end() -> void:
	print("DRIVER_VOICE_RESULT failed=%d" % fails)
	quit(fails)
