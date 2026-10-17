class_name RhythmFootage
extends RefCounted
## Recorded AI races for Music Mode's background (motion data, not video):
## assets/rhythm/footage/<track id>.footage, written by
## tools/rhythm/record_laps.gd at 15 samples a second. Loading resamples
## each car to the race replay's rate and layout (RaceReplay.RATE,
## RaceReplay.STRIDE: position, rotation, body lean, speed, flags,
## steering), so RhythmCoverage can hand it to the replay's cameras.

const DIR := "res://assets/rhythm/footage/"
const FORMAT := 2
const STRIDE := RaceReplay.STRIDE

var track := ""
## Samples a second after loading (RaceReplay.RATE).
var rate := RaceReplay.RATE
var frames := 0
## Per car: {"garage": id, "paint": Color, "driver": id, "respawns": [seconds, ...]}.
var cars: Array[Dictionary] = []
## Per car, RaceReplay layout at RaceReplay.RATE.
var data: Array[PackedFloat32Array] = []
## The rest of the file's header (WheelBall: "mode", "goals" and "kickoffs"
## in seconds, "score").
var meta := {}


static func path_for(track_id: String) -> String:
	return DIR + track_id + ".footage"


static func exists(track_id: String) -> bool:
	return FileAccess.file_exists(path_for(track_id))


static func load_track(track_id: String) -> RhythmFootage:
	return load_file(path_for(track_id))


static func load_file(path: String) -> RhythmFootage:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var meta = JSON.parse_string(f.get_pascal_string())
	if typeof(meta) != TYPE_DICTIONARY:
		return null
	var size := f.get_32()
	var body := StreamPeerBuffer.new()
	body.data_array = f.get_buffer(size)
	f.close()
	if int(meta.get("format", 0)) != FORMAT:
		push_warning("Old footage format in %s; record it again" % path)
		return null
	var r := RhythmFootage.new()
	r.track = str(meta.track)
	r.meta = meta
	var src_rate := float(meta.rate)
	var n := int(meta.frames)
	var lo := Vector3(meta.lo[0], meta.lo[1], meta.lo[2])
	var span := Vector3(meta.span[0], meta.span[1], meta.span[2])
	r.frames = int(floor((n - 1) * r.rate / src_rate)) + 1
	for c in meta.cars:
		var times := []
		for fr in c.respawns:
			times.append(float(fr) / src_rate)
		r.cars.append({"garage": str(c.garage), "paint": Color.html(str(c.paint)), "driver": str(c.driver), "respawns": times,
			"team": int(c.get("team", -1)), "ball": bool(c.get("ball", false)), "human": bool(c.get("human", false))})
		# Decode this car's samples.
		var src := PackedFloat32Array()
		src.resize(n * STRIDE)
		for i in n:
			var o := i * STRIDE
			for a in 3:
				src[o + a] = lo[a] + span[a] * body.get_u16() / 65535.0
			for a in 8:
				src[o + 3 + a] = body.get_16() / 32767.0
			src[o + 11] = body.get_16() / 100.0
			src[o + 12] = body.get_u8()
			src[o + 13] = body.get_8() / 127.0
		# Resample to the replay's rate (blend positions, slerp rotations).
		var d := PackedFloat32Array()
		d.resize(r.frames * STRIDE)
		for j in r.frames:
			var fi := minf(j * src_rate / r.rate, n - 1.0)
			var i0 := int(fi)
			var i1 := mini(i0 + 1, n - 1)
			var k := fi - i0
			var a0 := i0 * STRIDE
			var a1 := i1 * STRIDE
			var o := j * STRIDE
			for a in 3:
				d[o + a] = lerpf(src[a0 + a], src[a1 + a], k)
			for qi in [3, 7]:
				var q := Quaternion(src[a0 + qi], src[a0 + qi + 1], src[a0 + qi + 2], src[a0 + qi + 3]).normalized().slerp(
					Quaternion(src[a1 + qi], src[a1 + qi + 1], src[a1 + qi + 2], src[a1 + qi + 3]).normalized(), k)
				d[o + qi] = q.x
				d[o + qi + 1] = q.y
				d[o + qi + 2] = q.z
				d[o + qi + 3] = q.w
			d[o + 11] = lerpf(src[a0 + 11], src[a1 + 11], k)
			d[o + 12] = src[(i0 if k < 0.5 else i1) * STRIDE + 12]
			d[o + 13] = lerpf(src[a0 + 13], src[a1 + 13], k)
		r.data.append(d)
	return r


func length() -> float:
	return (frames - 1) / rate


## True if car `i` respawns within `margin` seconds of `t` (a teleport the
## camera shouldn't be watching).
func near_respawn(i: int, t: float, margin := 3.0) -> bool:
	for rt in cars[i].respawns:
		if absf(float(rt) - t) < margin:
			return true
	return false
