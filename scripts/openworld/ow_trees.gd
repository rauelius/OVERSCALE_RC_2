class_name OWTrees
extends RefCounted
## The open world's trees (Oct 14, 2026; Rauel: "topography needs trees").
## Connecticut is mostly woods, so the land's covered in forest patches from
## a smooth noise "forest map" (more on high ground, less down by the shore),
## with clearings between. Each near terrain chunk scatters trees on a
## jittered grid where the forest map says (OWTerrain, on its worker
## thread), clear of roads, flat pads (a town's core, the tunnel mouths), the
## sea, lakes and steep rock. Broadleaf trees mostly, more pines up high.
## Meshes: assets/openworld/trees (tools/openworld/build_trees.gd).

const DIR := "res://assets/openworld/trees/"
const KINDS := ["leafy_a", "leafy_b", "pine_tall", "pine_round"]
## The ground under the forests (vertex colour, sRGB), at every distance.
const FOREST_FLOOR := Color(0.2, 0.36, 0.15)


static func _hash(i: int, j: int, salt: int) -> float:
	var h := (i * 73856093) ^ (j * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


static func _vnoise(x: float, z: float, salt: int) -> float:
	var ix := floori(x)
	var iz := floori(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a := _hash(ix, iz, salt)
	var b := _hash(ix + 1, iz, salt)
	var c := _hash(ix, iz + 1, salt)
	var d := _hash(ix + 1, iz + 1, salt)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


## How wooded the land is at map point (x, z) (game units), `hm` metres up:
## 0 open, 1 forest. `scale` is the size of the patches.
static func forest(x: float, z: float, hm: float, scale: float) -> float:
	var f := 1.0 / scale
	var n := _vnoise(x * f, z * f, 1) * 0.65 + _vnoise(x * f * 3.3, z * f * 3.3, 2) * 0.35
	n += clampf((hm - 40.0) / 300.0, -0.25, 0.3)
	return smoothstep(0.4, 0.58, n)


## One chunk's trees (worker thread): [per kind, an instance buffer (12
## floats of transform, 4 of colour, chunk-local); trunk positions (local)].
## `hs` is the chunk's flattened height grid (w x w samples, `s` apart, from
## one sample before the chunk's corner). Far chunks (lod 1) get half.
static func scatter(t: OWTerrain, key: Vector2i, lod: int, hs: PackedFloat32Array, w: int, s: float, holes: Array) -> Array:
	var step := t.trees_step
	var gn := int(round(t.chunk / step))
	var ox := key.x * t.chunk
	var oz := key.y * t.chunk
	var mask := t.roads.near_mask(key, ox, oz, step, gn, 2.5)
	var map := t.map
	var sea := 1.0 * map.v
	var rect := Rect2(ox, oz, t.chunk, t.chunk)
	var lakes: Array = []
	for l in t._lakes:
		if (l[0] as Rect2).intersects(rect):
			lakes.append(l[1])
	# (One variable per kind: a packed array taken out of an Array is a
	# copy, so appending to it there would add to nothing.)
	var b0 := PackedFloat32Array()
	var b1 := PackedFloat32Array()
	var b2 := PackedFloat32Array()
	var b3 := PackedFloat32Array()
	var trunks := PackedVector3Array()
	for j in gn:
		for i in gn:
			if mask[j * gn + i]:
				continue
			var gi := key.x * gn + i
			var gj := key.y * gn + j
			if lod > 0 and _hash(gi, gj, 9) < 0.5:
				continue
			var lx := (i + 0.15 + 0.7 * _hash(gi, gj, 3)) * step
			var lz := (j + 0.15 + 0.7 * _hash(gi, gj, 4)) * step
			# The height (bilinear on the chunk's grid) and the slope.
			var fx := lx / s + 1.0
			var fz := lz / s + 1.0
			var ix := clampi(int(fx), 0, w - 2)
			var iz := clampi(int(fz), 0, w - 2)
			var tx := fx - ix
			var tz := fz - iz
			var h00 := hs[iz * w + ix]
			var h10 := hs[iz * w + ix + 1]
			var h01 := hs[(iz + 1) * w + ix]
			var h11 := hs[(iz + 1) * w + ix + 1]
			var y := lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
			if y < sea:
				continue
			var slope := Vector2(h10 - h00, h01 - h00).length() / s
			if slope > 0.95:
				continue          # bare rock (OWTerrain greys it from about 1.0)
			var x := ox + lx
			var z := oz + lz
			var hm := y / map.v
			if _hash(gi, gj, 5) > forest(x, z, hm, t.forest_scale) * 0.9:
				continue
			var wet := false
			for ring in lakes:
				if Geometry2D.is_point_in_polygon(Vector2(x, z), ring):
					wet = true
					break
			if wet:
				continue
			for hr in holes:
				var l: Vector2 = (hr[0] as Transform2D) * Vector2(x, z)
				if absf(l.x) < hr[1].x + 4.0 and absf(l.y) < hr[1].y + 4.0:
					wet = true
					break
			if wet:
				continue
			# Which tree: more pines up high.
			var pine := _hash(gi, gj, 6) < 0.25 + clampf((hm - 120.0) / 400.0, 0.0, 0.45)
			var r2 := _hash(gi, gj, 7)
			var kind := (2 if r2 < 0.6 else 3) if pine else (0 if r2 < 0.6 else 1)
			var tall := lerpf(6.0, 10.0, _hash(gi, gj, 8)) if pine else lerpf(5.0, 8.5, _hash(gi, gj, 8))
			var wide := tall * lerpf(0.9, 1.2, _hash(gi, gj, 10))
			var b := Basis(Vector3.UP, TAU * _hash(gi, gj, 11)).scaled(Vector3(wide, tall, wide))
			var tint := 0.82 + 0.3 * _hash(gi, gj, 12)
			var col := Color(tint * lerpf(0.92, 1.08, _hash(gi, gj, 13)), tint, tint * 0.95)
			var inst := PackedFloat32Array([b.x.x, b.y.x, b.z.x, lx, b.x.y, b.y.y, b.z.y, y - 0.2, b.x.z, b.y.z, b.z.z, lz, col.r, col.g, col.b, 1.0])
			match kind:
				0: b0.append_array(inst)
				1: b1.append_array(inst)
				2: b2.append_array(inst)
				_: b3.append_array(inst)
			if lod == 0:
				trunks.append(Vector3(lx, y, lz))
	return [[b0, b1, b2, b3], trunks]
