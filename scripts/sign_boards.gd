class_name SignBoards
extends RefCounted
## (Nov 26, Rauel: "the image I provided should fill up as much as possible"
## the board it's on; never past it.) Fits the painted signs (SignArt) in a
## level to the boards they hang on.
##
## A sign is on a board when a box mesh's face is right behind it (facing
## the same way, its centre over the face, up to 1.3 m behind) and that face
## is at most about twice the size of the old words on it (Q8; bigger is a
## wall or a shop front, Q6: those keep the words' size). The signs on one
## board share it by the old words' sizes (Q10): stacked ones by height,
## side-by-side ones by width (Q37, Q38), each keeping its art's shape (Q11),
## centred (Q22), inside a 5% rim (Q2, Q28), a few cm off the face (Q12).
## Signs not on a board keep their words' size (Q21); where two of them
## overlap, the smaller moves up or down just clear (Q39). Vehicle paint and
## the small decals are left alone (Q15).

const RIM := 0.0             # of the board's size, each side (Nov 26: none, Rauel)
const OFF_FACE := 0.03       # metres in front of the face
const BOARD_MAX := 2.0       # a board is at most this x the words (+ BOARD_SLACK m)
const BOARD_SLACK := 0.5
## A face wider or taller than this is a building's (a hangar front, a
## tower), not a board: its signs keep their words' size (Rauel, Nov 26).
const BUILDING := Vector2(60.0, 20.0)
## Two signs on a board about the same size (the smaller's words at least
## this x the bigger's, each way) share it; otherwise the bigger fills it and
## the smaller hangs off (Rauel, Nov 26).
const SAME_SIZE := 0.8
## Old lettering often stood out past its board (the painted sign is then
## shrunk to fit it, Q7), but a face much smaller than the letters (a strip
## or a post behind them) isn't their board: narrower than this x the words,
## or lower than this x the letters.
const LEDGE_W := 0.4
const LEDGE_H := 0.6
## The letters themselves fill about this much of the words' box's height
## (the rest is the font's line spacing).
const INK := 0.75

## (For the report) how the last fit() sorted the signs.
static var stats := {}
## (For the report) sign -> how it was sorted.
static var why := {}
const SKIP := ["cargo", "falcon_1", "med_6", "race_5", "45_mph_is_plenty", "chestnut_air",
	"generator_1", "generator_2", "generator_3", "prototype_01", "prototype_02", "prototype_03",
	"prototype_04", "prototype_05", "prototype_06", "a_pewterman", "danger_high_voltage",
	"e_clockworth", "j_hubbard_ish", "m_silverton", "the_britannia_band", "the_crescent",
	"the_tinsmiths", "the_trolley_men"]


## A node's transform in `root`'s space (works outside the tree too).
static func xf(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p := n
	while p != null and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


static func _aspect(s: SignArt) -> float:
	var t := s.texture()
	return float(t.get_width()) / float(maxi(t.get_height(), 1)) if t else 3.0


## The words' box of a sign: centre (root space), width and height (metres).
static func _words(s: SignArt, root: Node) -> Dictionary:
	var t := xf(s, root)
	var w: Vector2 = s.words.size if s.words.size != Vector2.ZERO else Vector2(s.width, s.width / _aspect(s))
	var at: Vector2 = s.words.position if s.words.size != Vector2.ZERO else s.center
	return {"c": t * Vector3(at.x, at.y, 0.0), "w": w.x * t.basis.x.length(), "h": w.y * t.basis.y.length(), "t": t}


## Every box, quad and plane in the level: its centre, axes and half sizes
## (root space); board_of() looks at their faces.
static func _boxes(root: Node) -> Array:
	var out: Array = []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.get_parent() is SignArt or str(mi.get_parent().name).begins_with("SignOff_"):
			continue
		var aabb := mi.mesh.get_aabb()
		var flat := mi.mesh is BoxMesh or mi.mesh is QuadMesh or mi.mesh is PlaneMesh
		var t := xf(mi, root)
		var o := t * aabb.get_center()
		var ax := [t.basis.x, t.basis.y, t.basis.z]
		var half := [aabb.size.x * 0.5 * ax[0].length(), aabb.size.y * 0.5 * ax[1].length(), aabb.size.z * 0.5 * ax[2].length()]
		out.append({"o": o, "ax": [ax[0].normalized(), ax[1].normalized(), ax[2].normalized()], "half": half, "node": mi, "flat": flat})
	return out


## The board behind sign `s` (its face: o centre, u across, v up, n out,
## fw/fh size), or {} if it's on none.
static func board_of(s: SignArt, root: Node, boxes: Array) -> Dictionary:
	var wd := _words(s, root)
	var t: Transform3D = wd.t
	var z := t.basis.z.normalized()
	var y := t.basis.y.normalized()
	var c: Vector3 = wd.c
	var best := {}
	var best_d := INF
	for b in boxes:
		if not b.flat:
			continue   # (round things, prisms: not boards)
		var ax: Array = b.ax
		var half: Array = b.half
		for k in 3:
			var a: Vector3 = ax[k]
			var dz := a.dot(z)
			if absf(dz) < 0.95:
				continue
			var n := a * signf(dz)
			var face: Vector3 = b.o + n * float(half[k])
			var dist := (c - face).dot(n)
			if dist < -0.3 or dist > 1.3:
				continue
			var ok := true
			var u_i := -1
			var v_i := -1
			for i in 3:
				if i == k:
					continue
				if absf((c - (b.o as Vector3)).dot(ax[i])) > float(half[i]) + 0.1:
					ok = false
				if absf((ax[i] as Vector3).dot(y)) > 0.7:
					v_i = i
				else:
					u_i = i
			if not ok or u_i < 0 or v_i < 0:
				continue
			var area := float(half[u_i]) * float(half[v_i])
			var score := absf(dist) * 10.0 + area * 0.001
			if score < best_d:
				best_d = score
				var u: Vector3 = ax[u_i]
				if u.dot(t.basis.x) < 0.0:
					u = -u
				var v: Vector3 = ax[v_i]
				if v.dot(y) < 0.0:
					v = -v
				best = {"o": face, "u": u, "v": v, "n": n, "fw": float(half[u_i]) * 2.0, "fh": float(half[v_i]) * 2.0, "node": b.node}
	return best


## Fits every sign under `root`. Returns a report: [{sign, board (w x h),
## before, after}] for the ones that changed.
static func fit(root: Node) -> Array:
	stats = {"board": 0, "wall": 0, "ledge": 0, "none": 0}
	why = {}
	var boxes := _boxes(root)
	var signs: Array = []
	for n in root.find_children("*", "SignArt", true, false):
		if not (n as SignArt).sign_id in SKIP:
			signs.append(n)
	# Group by board.
	var groups := {}
	var loose: Array = []
	for s in signs:
		var b := board_of(s, root, boxes)
		if b.is_empty():
			stats.none += 1
			why[s] = "none"
			loose.append(s)
			continue
		var key: int = (b.node as Node).get_instance_id() * 8 + int(roundf(b.n.x * 2.0 + b.n.y * 3.0 + b.n.z))
		if not groups.has(key):
			groups[key] = {"b": b, "signs": []}
		groups[key].signs.append(s)
	var report: Array = []
	for key in groups:
		var g: Dictionary = groups[key]
		var b: Dictionary = g.b
		# The words' spread on the face.
		var u0 := INF
		var u1 := -INF
		var v0 := INF
		var v1 := -INF
		var items: Array = []
		for s in g.signs:
			var wd := _words(s, root)
			var rel: Vector3 = wd.c - (b.o as Vector3)
			var cu := rel.dot(b.u)
			var cv := rel.dot(b.v)
			u0 = minf(u0, cu - wd.w * 0.5)
			u1 = maxf(u1, cu + wd.w * 0.5)
			v0 = minf(v0, cv - wd.h * 0.5)
			v1 = maxf(v1, cv + wd.h * 0.5)
			items.append({"s": s, "cu": cu, "cv": cv, "w": wd.w, "h": wd.h, "a": _aspect(s)})
		if _has_lettering(b, root):
			stats.wall += g.signs.size()
			for s in g.signs:
				why[s] = "lettering %.1fx%.1f" % [b.fw, b.fh]
			loose.append_array(g.signs)   # (other words still on it, a scoreboard's digits, say: filling it would hide them)
			continue
		if not _one_cluster(items):
			stats.wall += g.signs.size()
			for s in g.signs:
				why[s] = "apart %.1fx%.1f" % [b.fw, b.fh]
			loose.append_array(g.signs)   # (separate signs on one face, e.g. a name up top and a door sign: a wall)
			continue
		if b.fw > BOARD_MAX * (u1 - u0) + BOARD_SLACK or b.fh > BOARD_MAX * (v1 - v0) + BOARD_SLACK:
			stats.wall += g.signs.size()
			for s in g.signs:
				why[s] = "wall %.1fx%.1f" % [b.fw, b.fh]
			loose.append_array(g.signs)   # (a wall or a shop front)
			continue
		if b.fw < (u1 - u0) * LEDGE_W or b.fh < (v1 - v0) * INK * LEDGE_H:
			stats.ledge += g.signs.size()
			for s in g.signs:
				why[s] = "ledge %.1fx%.1f (words %.1fx%.1f)" % [b.fw, b.fh, u1 - u0, v1 - v0]
			loose.append_array(g.signs)   # (the words stood out past it: a ledge or a rail behind them, not their board)
			continue
		if b.fw > BUILDING.x or b.fh > BUILDING.y:
			stats.wall += g.signs.size()
			for s in g.signs:
				why[s] = "building %.1fx%.1f" % [b.fw, b.fh]
			loose.append_array(g.signs)   # (a hangar front, a tower's face: a wall, Rauel)
			continue
		stats.board += g.signs.size()
		for s in g.signs:
			why[s] = "board %.1fx%.1f" % [b.fw, b.fh]
		var iw: float = b.fw * (1.0 - 2.0 * RIM)
		var ih: float = b.fh * (1.0 - 2.0 * RIM)
		var spread_u := 0.0
		var spread_v := 0.0
		for it in items:
			spread_u = maxf(spread_u, absf(it.cu - items[0].cu))
			spread_v = maxf(spread_v, absf(it.cv - items[0].cv))
		var stacked := items.size() == 1 or spread_v >= spread_u
		var place: Array = []
		var hang = null   # (the place of the sign hanging off, if one does)
		var big: Dictionary = items[0]
		var small: Dictionary = items[-1]
		if items.size() == 2 and stacked:
			if float(items[1].w) * float(items[1].h) > float(items[0].w) * float(items[0].h):
				big = items[1]
				small = items[0]
		if items.size() == 2 and stacked and small.w * small.h < big.w * big.h * SAME_SIZE * SAME_SIZE:
			# (Rauel, Nov 26, Jester's) The main sign fills the board; the
			# smaller one sits just off it on the side it was on (above or
			# below), as wide as its old words (no wider than the board), its
			# right end at the board's right end; one below a low board
			# shrinks to stay off the ground.
			var bw: float = minf(iw, ih * float(big.a))
			place.append([big, Vector2.ZERO, Vector2(bw, bw / float(big.a))])
			var side := 1.0 if small.cv > big.cv else -1.0
			var w: float = minf(float(small.w), b.fw)
			var h: float = w / float(small.a)
			if side < 0.0:
				var room := _room_below(b, b.fw * 0.5 - w, b.fw * 0.5, h, boxes)
				if room < h:
					h = maxf(room, 0.05)
					w = h * float(small.a)
			hang = [small, Vector2(b.fw * 0.5 - w * 0.5, side * (b.fh * 0.5 + h * 0.5)), Vector2(w, h)]
			why[small.s] = "hang %.1fx%.1f" % [b.fw, b.fh]
		elif stacked:
			items.sort_custom(func(p, q): return p.cv > q.cv)
			var tot := 0.0
			for it in items:
				tot += float(it.h)
			var sizes: Array = []
			var used := 0.0
			for it in items:
				var share := ih * float(it.h) / tot
				var w: float = minf(iw, share * float(it.a))
				sizes.append(Vector2(w, w / float(it.a)))
				used += w / float(it.a)
			var top := used * 0.5
			for i in items.size():
				var sz: Vector2 = sizes[i]
				place.append([items[i], Vector2(0.0, top - sz.y * 0.5), sz])
				top -= sz.y
		else:
			items.sort_custom(func(p, q): return p.cu < q.cu)
			var tot := 0.0
			for it in items:
				tot += float(it.w)
			var sizes: Array = []
			var used := 0.0
			for it in items:
				var share := iw * float(it.w) / tot
				var h: float = minf(ih, share / float(it.a))
				sizes.append(Vector2(h * float(it.a), h))
				used += h * float(it.a)
			var left := -used * 0.5
			for i in items.size():
				var sz: Vector2 = sizes[i]
				place.append([items[i], Vector2(left + sz.x * 0.5, 0.0), sz])
				left += sz.x
		var area := 0.0
		var g0 := Vector2(INF, INF)
		var g1 := Vector2(-INF, -INF)
		for p in place:
			area += (p[2] as Vector2).x * (p[2] as Vector2).y
			g0 = g0.min((p[1] as Vector2) - (p[2] as Vector2) * 0.5)
			g1 = g1.max((p[1] as Vector2) + (p[2] as Vector2) * 0.5)
		var off := OFF_FACE + _poking(b, g0, g1, boxes)
		if hang != null:
			place.append(hang)
		for p in place:
			var s: SignArt = p[0].s
			var at: Vector2 = p[1]
			var sz: Vector2 = p[2]
			var t := xf(s, root)
			var target: Vector3 = (b.o as Vector3) + (b.u as Vector3) * at.x + (b.v as Vector3) * at.y + (b.n as Vector3) * off
			var l := t.affine_inverse() * target
			var before := s.width
			s.width = sz.x / t.basis.x.length()
			s.center = Vector2(l.x, l.y)
			s.depth = l.z
			report.append({"sign": s, "board": Vector2(b.fw, b.fh), "before": before, "after": s.width, "fill": area / (iw * ih)})
	_nudge(loose, root, report)
	return report


## How far anything passing through the board's face (a pole into its
## middle, a bracket) stands out in front of it where the signs go (g0..g1
## on the face), so they sit in front of it.
static func _poking(b: Dictionary, g0: Vector2, g1: Vector2, boxes: Array) -> float:
	var most := 0.0
	for m in boxes:
		if m.node == b.node:
			continue
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for k in 8:
			var corner: Vector3 = m.o
			for a in 3:
				corner += (m.ax[a] as Vector3) * float(m.half[a]) * (1.0 if k & (1 << a) else -1.0)
			var r := corner - (b.o as Vector3)
			var q := Vector3(r.dot(b.u), r.dot(b.v), r.dot(b.n))
			lo = lo.min(q)
			hi = hi.max(q)
		if lo.z < 0.0 and hi.z > 0.0 and hi.z < 1.0 and lo.x < g1.x and hi.x > g0.x and lo.y < g1.y and hi.y > g0.y:
			most = maxf(most, hi.z)
	return most


## How far below the board's bottom edge is clear (to the top of the ground,
## a roof, anything under it) between u0 and u1 on the face, looking down
## as far as `want`.
static func _room_below(b: Dictionary, u0: float, u1: float, want: float, boxes: Array) -> float:
	var edge: float = -b.fh * 0.5
	var room := want
	for m in boxes:
		if m.node == b.node:
			continue
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for k in 8:
			var corner: Vector3 = m.o
			for a in 3:
				corner += (m.ax[a] as Vector3) * float(m.half[a]) * (1.0 if k & (1 << a) else -1.0)
			var r := corner - (b.o as Vector3)
			var q := Vector3(r.dot(b.u), r.dot(b.v), r.dot(b.n))
			lo = lo.min(q)
			hi = hi.max(q)
		if hi.y <= edge + 0.01 and hi.y > edge - want and lo.x < u1 and hi.x > u0 and lo.z < 0.3 and hi.z > -0.3:
			room = minf(room, edge - hi.y - 0.05)
	return room


## Whether plain lettering (not a sign: scores, names, numbers) is on the
## face too.
static func _has_lettering(b: Dictionary, root: Node) -> bool:
	for l in root.find_children("*", "Label3D", true, false):
		var c: Vector3 = xf(l, root).origin - (b.o as Vector3)
		if absf(c.dot(b.n)) < 1.3 and absf(c.dot(b.u)) < b.fw * 0.5 and absf(c.dot(b.v)) < b.fh * 0.5:
			return true
	return false


## Whether the words on one face make one sign group (each near another:
## their boxes, grown by half the taller one's height, touch).
static func _one_cluster(items: Array) -> bool:
	if items.size() < 2:
		return true
	var seen := [0]
	var i := 0
	while i < seen.size():
		var a: Dictionary = items[seen[i]]
		for j in items.size():
			if j in seen:
				continue
			var b: Dictionary = items[j]
			var pad := maxf(a.h, b.h) * 0.5
			if absf(a.cu - b.cu) <= (a.w + b.w) * 0.5 + pad and absf(a.cv - b.cv) <= (a.h + b.h) * 0.5 + pad:
				seen.append(j)
		i += 1
	return seen.size() == items.size()


## Signs off boards that overlap on the same wall: the smaller moves up or
## down (the side it was on) just clear of the bigger; sizes kept.
static func _nudge(loose: Array, root: Node, report: Array) -> void:
	var info: Array = []
	for s in loose:
		var t := xf(s, root)
		var a := _aspect(s)
		var w: float = s.width * t.basis.x.length()
		info.append({"s": s, "t": t, "c": t * Vector3(s.center.x, s.center.y, s.depth), "w": w, "h": s.width / a * t.basis.y.length()})
	for i in info.size():
		for j in range(i + 1, info.size()):
			var a: Dictionary = info[i]
			var b: Dictionary = info[j]
			var za: Vector3 = (a.t as Transform3D).basis.z.normalized()
			var zb: Vector3 = (b.t as Transform3D).basis.z.normalized()
			if za.dot(zb) < 0.95:
				continue
			var d: Vector3 = b.c - a.c
			if absf(d.dot(za)) > 0.6:
				continue
			var xa: Vector3 = (a.t as Transform3D).basis.x.normalized()
			var ya: Vector3 = (a.t as Transform3D).basis.y.normalized()
			var dx := absf(d.dot(xa))
			var dy := absf(d.dot(ya))
			if dx >= (a.w + b.w) * 0.5 - 0.05 or dy >= (a.h + b.h) * 0.5 - 0.05:
				continue
			var big: Dictionary = a if a.w * a.h >= b.w * b.h else b
			var small: Dictionary = b if big == a else a
			var side := 1.0 if ((small.c as Vector3) - (big.c as Vector3)).dot(ya) >= 0.0 else -1.0
			var gap: float = (a.h + b.h) * 0.5 + 0.1 - dy
			var s: SignArt = small.s
			var sy := (small.t as Transform3D).basis.y.length()
			s.center.y += side * gap / sy
			small.c = (small.c as Vector3) + ya * side * gap
			report.append({"sign": s, "board": Vector2.ZERO, "before": s.width, "after": s.width, "moved": side * gap})
