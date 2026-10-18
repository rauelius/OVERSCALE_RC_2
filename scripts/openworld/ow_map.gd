class_name OWMap
extends RefCounted
## The Story Mode test map's data (open-world job 1, Oct 14, 2026): Connecticut's
## ground, highways, towns and water, made by tools/openworld/build_ct_data.py
## from public-domain USGS and Census data (assets/openworld/ct/SOURCES.md).
##
## The data is in real metres from the middle of the state (x east, z south).
## A SCALE turns it into game units. The car (1.9 units long) is a 1/18 toy,
## so a 1/18 world is 1.9 / 4.5 = 0.422 units per real metre:
##   "full"  : true 1/18 distances (Meriden to Hartford about 7 minutes flat out)
##   "short" : the gaps between towns ten times shorter, the hills a fifth as
##             tall (so slopes are only twice as steep), roads still full width
## Road widths are in game units and the same at both scales.

const DIR := "res://assets/openworld/ct/"
const UNITS_PER_METRE := 1.9 / 4.5
const SCALES := {
	# Story Mode's map (Oct 14, Rauel: "cut the distance between cities by
	# 70%" from full size; mountains wanted): distances 30% of true 1/18,
	# hills at their true 1/18 height (so about 3.3x steeper).
	"story": {"h": UNITS_PER_METRE * 0.3, "v": UNITS_PER_METRE, "label": "Experiment Mode map (distances 30% of full)"},
	# The two first test scales (kept for the tests and for comparing).
	"full": {"h": UNITS_PER_METRE, "v": UNITS_PER_METRE, "label": "Full 1/18 distances"},
	"short": {"h": UNITS_PER_METRE * 0.1, "v": UNITS_PER_METRE * 0.2, "label": "Gaps between towns ÷10"},
}
## Road widths (game units) by class: I limited-access highway, S other
## highway or state route, R ramp, L local street. Doubled and more on Oct 14
## (Rauel: "widen the roads by at least 2x"; were 9, 7, 5, 6).
const ROAD_WIDTH := {"I": 20.0, "S": 15.0, "R": 10.0, "L": 13.0}

var scale_name := "story"
var h := 0.1      ## game units per metre, across
var v := 0.1      ## game units per metre, up
var synthetic := false
var sources: Array = []
# The height grid (metres): x0, z0 of sample [0, 0], spacing, size.
var gx0 := 0.0
var gz0 := 0.0
var gstep := 45.0
var gnx := 0
var gnz := 0
var _heights := PackedByteArray()   # int16 quarter-metres, row by row
var roads: Array = []      ## [{k, n, p: PackedVector2Array (metres)}]
var towns: Array = []      ## [{n, c: Vector2 (metres), ring: PackedVector2Array}]
var water: Array = []      ## [{n, a, ring: PackedVector2Array}]
var meriden: Dictionary = {}


static func open(scale: String) -> OWMap:
	var m := OWMap.new()
	m.scale_name = scale if SCALES.has(scale) else "story"
	m.h = float(SCALES[m.scale_name].h)
	m.v = float(SCALES[m.scale_name].v)
	var meta: Dictionary = _json("meta.json")
	m.synthetic = bool(meta.get("synthetic", false))
	m.sources = meta.get("sources", [])
	var g: Dictionary = meta.grid
	m.gx0 = float(g.x0)
	m.gz0 = float(g.z0)
	m.gstep = float(g.step)
	m.gnx = int(g.nx)
	m.gnz = int(g.nz)
	var packed := FileAccess.get_file_as_bytes(DIR + "heights.zst")
	m._heights = packed.decompress(int(g.bytes), FileAccess.COMPRESSION_ZSTD)
	if m._heights.size() != m.gnx * m.gnz * 2:
		push_error("OWMap: heights.zst didn't unpack to the grid size")
	for r in _json("roads.json").roads:
		m.roads.append({"k": str(r.k), "n": str(r.n), "p": _pts(r.p)})
	for t in _json("towns.json").towns:
		m.towns.append({"n": str(t.n), "c": Vector2(t.c[0], t.c[1]), "ring": _pts(t.ring)})
	for w in _json("water.json").water:
		m.water.append({"n": str(w.n), "a": float(w.a), "ring": _pts(w.ring)})
	var mer: Dictionary = _json("meriden.json")
	var streets: Array = []
	for s in mer.streets:
		streets.append({"k": str(s.k), "n": str(s.n), "p": _pts(s.p)})
	m.meriden = {"streets": streets, "bounds": mer.bounds, "ring": _pts(mer.get("ring", []))}
	return m


static func _json(file: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + file))
	return d if d is Dictionary else {}


static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(a.size() / 2)
	for i in out.size():
		out[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return out


## Ground height in real metres at (x, z) metres (bilinear; clamped at the edge).
func metres_at(x: float, z: float) -> float:
	var fx := clampf((x - gx0) / gstep, 0.0, gnx - 1.001)
	var fz := clampf((z - gz0) / gstep, 0.0, gnz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := (iz * gnx + ix) * 2
	var a := _heights.decode_s16(i)
	var b := _heights.decode_s16(i + 2)
	var c := _heights.decode_s16(i + gnx * 2)
	var d := _heights.decode_s16(i + gnx * 2 + 2)
	return (lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)) * 0.25


## Ground height in game units under game point (X, Z).
func height_at(gx: float, gz: float) -> float:
	return metres_at(gx / h, gz / h) * v


## Real metres (x, z) to game (X, Z).
func to_game(p: Vector2) -> Vector2:
	return p * h


## The map's edges in game units: Rect2(x, z, w, d).
func bounds() -> Rect2:
	return Rect2(gx0 * h, gz0 * h, (gnx - 1) * gstep * h, (gnz - 1) * gstep * h)


## A town's centre in game units (Vector2(x, z)); Vector2.INF if unknown.
func town_at(name: String) -> Vector2:
	for t in towns:
		if t.n == name:
			return (t.c as Vector2) * h
	return Vector2.INF
