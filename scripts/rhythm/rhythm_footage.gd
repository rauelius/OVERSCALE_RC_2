class_name RhythmFootage
extends RefCounted
## Recorded AI races for Music Mode's background (motion data, not video):
## assets/rhythm/footage/<track id>.footage, written by
## tools/rhythm/record_laps.gd. Each car has RATE samples a second of
## position, rotation, body lean, speed and flags; sample() blends between
## them like the race replay does.

const DIR := "res://assets/rhythm/footage/"
const STRIDE := 13   # pos 3, rotation 4, body rotation 4, speed 1, flags 1
const BOOST := 1
const DRIFT := 2
const GRIND := 4
const AIR := 8

var track := ""
var rate := 20.0
var frames := 0
## Per car: {"garage": id, "paint": Color, "driver": id, "respawns": [frame, ...]}.
var cars: Array[Dictionary] = []
var _data: Array[PackedFloat32Array] = []


static func path_for(track_id: String) -> String:
	return DIR + track_id + ".footage"


static func exists(track_id: String) -> bool:
	return FileAccess.file_exists(path_for(track_id))


static func load_track(track_id: String) -> RhythmFootage:
	var f := FileAccess.open_compressed(path_for(track_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var meta = JSON.parse_string(f.get_pascal_string())
	if typeof(meta) != TYPE_DICTIONARY:
		return null
	var size := f.get_32()
	var body := StreamPeerBuffer.new()
	body.data_array = f.get_buffer(size)
	f.close()
	var r := RhythmFootage.new()
	r.track = str(meta.track)
	r.rate = float(meta.rate)
	r.frames = int(meta.frames)
	var lo := Vector3(meta.lo[0], meta.lo[1], meta.lo[2])
	var span := Vector3(meta.span[0], meta.span[1], meta.span[2])
	for c in meta.cars:
		r.cars.append({"garage": str(c.garage), "paint": Color.html(str(c.paint)), "driver": str(c.driver), "respawns": c.respawns})
		var d := PackedFloat32Array()
		d.resize(r.frames * STRIDE)
		for i in r.frames:
			var o := i * STRIDE
			for a in 3:
				d[o + a] = lo[a] + span[a] * body.get_u16() / 65535.0
			for a in 8:
				d[o + 3 + a] = body.get_16() / 32767.0
			d[o + 11] = body.get_16() / 100.0
			d[o + 12] = body.get_u8()
		r._data.append(d)
	return r


func length() -> float:
	return (frames - 1) / rate


## Car `i` at `t` seconds: [position, rotation, body rotation, speed, flags].
func sample(i: int, t: float) -> Array:
	var d := _data[i]
	var f := clampf(t * rate, 0.0, frames - 1.001)
	var a := int(f)
	var k := f - a
	var o0 := a * STRIDE
	var o1 := mini(a + 1, frames - 1) * STRIDE
	var p := Vector3(d[o0], d[o0 + 1], d[o0 + 2]).lerp(Vector3(d[o1], d[o1 + 1], d[o1 + 2]), k)
	var q := Quaternion(d[o0 + 3], d[o0 + 4], d[o0 + 5], d[o0 + 6]).normalized().slerp(Quaternion(d[o1 + 3], d[o1 + 4], d[o1 + 5], d[o1 + 6]).normalized(), k)
	var bq := Quaternion(d[o0 + 7], d[o0 + 8], d[o0 + 9], d[o0 + 10]).normalized().slerp(Quaternion(d[o1 + 7], d[o1 + 8], d[o1 + 9], d[o1 + 10]).normalized(), k)
	return [p, q, bq, lerpf(d[o0 + 11], d[o1 + 11], k), int(d[o0 + 12])]


func position(i: int, t: float) -> Vector3:
	var d := _data[i]
	var f := clampf(t * rate, 0.0, frames - 1.001)
	var a := int(f)
	var k := f - a
	var o0 := a * STRIDE
	var o1 := mini(a + 1, frames - 1) * STRIDE
	return Vector3(d[o0], d[o0 + 1], d[o0 + 2]).lerp(Vector3(d[o1], d[o1 + 1], d[o1 + 2]), k)


func flags(i: int, t: float) -> int:
	var f := clampi(int(t * rate), 0, frames - 1)
	return int(_data[i][f * STRIDE + 12])


## True if car `i` respawns within `margin` seconds of `t` (a teleport the
## camera shouldn't be watching).
func near_respawn(i: int, t: float, margin := 3.0) -> bool:
	for fr in cars[i].respawns:
		if absf(float(fr) / rate - t) < margin:
			return true
	return false
