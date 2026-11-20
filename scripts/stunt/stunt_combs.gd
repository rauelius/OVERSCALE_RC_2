class_name StuntCombs
extends RefCounted
## (Nov 20, Rauel: design/basher-big-combo-nov20.md, Q25-Q32) Honeycombs in
## Basher Park: about 40 per park, rows of 5 laid where the tricks are: an
## arc over each gap (take-off to landing), then lines along the rails
## (just above them, so a grind collects the row). They fill the boost gauge
## like racing's, grow back after 20 s, and add +10 to a running combo.

const ROWS := 8
const PER_ROW := 5
const RESPAWN := 20.0
const ARC_UP := 2.4       # how high the arc over a gap rises
const RAIL_UP := 0.75     # above a rail
const RAIL_MIN := 6.0     # rails shorter than this are skipped


## Lays the rows once in `world` (the park scene). Returns how many combs.
static func place(world: Node3D) -> int:
	if world.get_node_or_null("BasherCombs"):
		return 0
	var holder := Node3D.new()
	holder.name = "BasherCombs"
	world.add_child(holder)
	var spots: Array = []   # rows: [p0..p4]
	# Over the gaps first (the biggest first).
	var gaps := world.get_tree().get_nodes_in_group("stunt_gaps")
	gaps.sort_custom(func(a, b): return int(a.get("points")) > int(b.get("points")))
	for g in gaps:
		if spots.size() >= ROWS / 2:
			break
		var n := g as Node3D
		var ta: AABB = n.get("takeoff")
		var la: AABB = n.get("landing")
		var a := n.to_global(ta.get_center())
		var b := n.to_global(la.get_center())
		if a.distance_to(b) < 3.0:
			continue
		var row: Array = []
		for k in PER_ROW:
			var t := (float(k) + 1.0) / (PER_ROW + 1.0)
			row.append(a.lerp(b, t) + Vector3.UP * (1.0 + ARC_UP * 4.0 * t * (1.0 - t)))
		spots.append(row)
	# Then along the longest rails.
	var rails: Array = []
	for r in world.get_tree().get_nodes_in_group("grind_rails"):
		var path := r as Path3D
		if path and path.curve and path.curve.point_count >= 2 and path.curve.get_baked_length() >= RAIL_MIN:
			rails.append(path)
	rails.sort_custom(func(a, b): return a.curve.get_baked_length() > b.curve.get_baked_length())
	for path: Path3D in rails:
		if spots.size() >= ROWS:
			break
		var ln := path.curve.get_baked_length()
		var row: Array = []
		var span := minf(ln - 2.0, PER_ROW * 1.6)
		var start := (ln - span) * 0.5
		for k in PER_ROW:
			var o := start + span * float(k) / (PER_ROW - 1)
			row.append(path.to_global(path.curve.sample_baked(o, true)) + Vector3.UP * RAIL_UP)
		spots.append(row)
	var n := 0
	for row in spots:
		for p in row:
			var c := Honeycomb.new()
			c.name = "Honeycomb"
			c.respawn_time = RESPAWN
			c.speed_combs = false
			holder.add_child(c)
			c.global_position = p
			n += 1
	return n
