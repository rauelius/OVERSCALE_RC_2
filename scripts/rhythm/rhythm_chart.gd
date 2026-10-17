class_name RhythmChart
extends RefCounted
## One song's notes for the rhythm mode, as JSON in
## assets/rhythm/charts/<song id>.json:
##
##   {"format": 1, "song": "race", "title": "Good Disasters", "difficulty": "normal",
##    "bpm": 136.38, "first_beat": 0.309, "source": "...",
##    "notes": [{"t": 1.234, "lane": 0}, ...]}
##
## t is seconds from the start of the audio file; lane is 0-4, left to right.
## Optional "boost": [[start, end], ...] marks boost phrases (seconds): hit
## every note in one to fill a quarter of the boost meter. A chart without
## them gets automatic ones (auto_boost()), which aren't saved back.
## bpm and first_beat only draw the beat grid and snap notes in the charting
## tool. The file keeps one note per line so git diffs stay readable.
##
## Saving: from the editor the chart goes straight into the project
## (res://assets/rhythm/charts/). An exported dev build can't write there, so
## it saves to user://rhythm_charts/ and that copy is used instead.

const FORMAT := 1
const LANES := 5
const DIR := "res://assets/rhythm/charts/"
const USER_DIR := "user://rhythm_charts/"

var song := ""
var title := ""
var difficulty := "normal"
var bpm := 120.0
var first_beat := 0.0
var source := ""
## Sorted by t. Each is {"t": float, "lane": int}.
var notes: Array[Dictionary] = []
## Boost phrases, [start, end] in seconds, sorted.
var boost: Array = []
## True when `boost` was made by auto_boost() (then save() leaves it out).
var boost_auto := false
## The file it came from or was last saved to ("" for a new chart).
var path := ""


static func res_path(song_id: String) -> String:
	return DIR + song_id + ".json"


static func user_path(song_id: String) -> String:
	return USER_DIR + song_id + ".json"


## Where this build saves a chart.
static func save_path(song_id: String) -> String:
	return res_path(song_id) if OS.has_feature("editor") else user_path(song_id)


## The chart file to use for a song, or "" if there isn't one.
static func find(song_id: String) -> String:
	if not OS.has_feature("editor") and FileAccess.file_exists(user_path(song_id)):
		return user_path(song_id)
	if FileAccess.file_exists(res_path(song_id)):
		return res_path(song_id)
	return ""


static func has_chart(song_id: String) -> bool:
	return find(song_id) != ""


## Loads the chart for a song; null if there's none or it's unreadable.
static func load_song(song_id: String) -> RhythmChart:
	var p := find(song_id)
	return load_file(p) if p != "" else null


static func load_file(p: String) -> RhythmChart:
	var text := FileAccess.get_file_as_string(p)
	if text == "":
		push_warning("Rhythm chart missing or empty: " + p)
		return null
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Rhythm chart isn't valid JSON: " + p)
		return null
	var c := RhythmChart.new()
	c.path = p
	c.song = str(data.get("song", p.get_file().get_basename()))
	c.title = str(data.get("title", RhythmSession.title(c.song)))
	c.difficulty = str(data.get("difficulty", "normal"))
	c.bpm = float(data.get("bpm", 120.0))
	c.first_beat = float(data.get("first_beat", 0.0))
	c.source = str(data.get("source", ""))
	var list = data.get("notes", [])
	if typeof(list) == TYPE_ARRAY:
		for n in list:
			if typeof(n) != TYPE_DICTIONARY or not n.has("t"):
				continue
			c.notes.append({"t": float(n.t), "lane": clampi(int(n.get("lane", 0)), 0, LANES - 1)})
	c.sort()
	var phrases = data.get("boost", null)
	if typeof(phrases) == TYPE_ARRAY:
		for ph in phrases:
			if typeof(ph) == TYPE_ARRAY and ph.size() >= 2 and float(ph[1]) >= float(ph[0]):
				c.boost.append([float(ph[0]), float(ph[1])])
		c.boost.sort_custom(func(a, b): return a[0] < b[0])
	else:
		c.auto_boost()
	return c


## Automatic boost phrases: about one every 22 seconds, starting near 12 s,
## each covering the next 6 notes (or up to 4 s of them). Deterministic, so
## a song always has the same phrases.
func auto_boost(every := 22.0, first := 12.0, count := 6, max_span := 4.0) -> void:
	boost.clear()
	boost_auto = true
	var target := first
	var i := 0
	while i < notes.size():
		if float(notes[i].t) < target:
			i += 1
			continue
		var start := float(notes[i].t)
		var j := i
		while j + 1 < notes.size() and j + 1 - i < count and float(notes[j + 1].t) - start <= max_span:
			j += 1
		if j - i + 1 >= 3:
			boost.append([start - 0.001, float(notes[j].t) + 0.001])
		target = float(notes[j].t) + every
		i = j + 1


static func blank(song_id: String) -> RhythmChart:
	var c := RhythmChart.new()
	c.song = song_id
	c.title = RhythmSession.title(song_id)
	return c


func sort() -> void:
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.t < b.t if a.t != b.t else a.lane < b.lane)


func duplicate_notes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in notes:
		out.append({"t": n.t, "lane": n.lane})
	return out


func end_time() -> float:
	return float(notes.back().t) if not notes.is_empty() else 0.0


## Seconds between beat-grid lines for a snap of `division` per beat.
func grid_step(division: int) -> float:
	return 60.0 / maxf(bpm, 1.0) / maxi(division, 1)


func snap_time(t: float, division: int) -> float:
	if division <= 0 or bpm <= 0.0:
		return t
	var step := grid_step(division)
	return first_beat + roundf((t - first_beat) / step) * step


func to_json() -> String:
	var head := {"format": FORMAT, "song": song, "title": title, "difficulty": difficulty,
		"bpm": snappedf(bpm, 0.01), "first_beat": snappedf(first_beat, 0.001), "source": source}
	var lines: PackedStringArray = ["{"]
	for k in head:
		lines.append("\t%s: %s," % [JSON.stringify(k), JSON.stringify(head[k])])
	if not boost_auto and not boost.is_empty():
		var ph: PackedStringArray = []
		for b in boost:
			ph.append("[%s, %s]" % [_num(b[0]), _num(b[1])])
		lines.append("\t\"boost\": [%s]," % ", ".join(ph))
	lines.append("\t\"notes\": [")
	var body: PackedStringArray = []
	for n in notes:
		body.append("\t\t{\"t\": %s, \"lane\": %d}" % [_num(n.t), int(n.lane)])
	lines.append(",\n".join(body))
	lines.append("\t]")
	lines.append("}")
	return "\n".join(lines) + "\n"


static func _num(t: float) -> String:
	var s := "%.3f" % t
	s = s.rstrip("0")
	return s + "0" if s.ends_with(".") else s


func save(p := "") -> Error:
	if p == "":
		p = save_path(song)
	sort()
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(to_json())
	f.close()
	path = p
	return OK
