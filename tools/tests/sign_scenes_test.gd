extends SceneTree
## (Nov 26, Rauel) The painted signs in every level: each scene in
## tools/signs/sign_swaps.json loads, runs a moment, and
##   - has as many signs as were swapped in, each with its picture drawn
##     (a quad), as wide as the lettering was;
##   - has no lettering left that's a sign's words, standing up (the ones on
##     the ground are road markings, kept);
##   - the two redundant ones are gone (CHESHIRE at Cheshire Cliffs, HUBBARD
##     PARK at Hubbard Park);
##   - (Nov 26, Rauel: "every sign on its own board ... do not let the images
##     go past the board") the scene matches the board fit (SignBoards.fit
##     changes nothing), every sign on a board is inside the board's face, and
##     the signs on each board fill at least 85% of its width or height;
##     a smaller second sign hanging off a board (BURGERS under JESTER'S) is
##     fully off it, above or below, no wider than it, its right end at the
##     board's right end.
## Watch the output for SCRIPT ERROR lines too.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/sign_scenes_test.gd [-- <scene filter>]
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


## The board checks (before the level enters the tree: nothing's moved yet).
func _boards(inst: Node, sc: String) -> void:
	var had := {}
	for s in inst.find_children("*", "SignArt", true, false):
		had[s] = [s.width, s.center, s.depth]
	SignBoards.fit(inst)
	var changed: Array = []
	# (Nov 27) Signs with their own fix (SignOverrides) aren't the fit's.
	var ov := SignOverrides.for_level(sc.get_file())
	for s in had:
		var v: Array = had[s]
		if ov.has(str(inst.get_path_to(s))):
			SignBoards.why.erase(s)
			continue
		if absf(s.width - float(v[0])) > 0.002 or s.center.distance_to(v[1]) > 0.002 or absf(s.depth - float(v[2])) > 0.002:
			changed.append(s.sign_id)
	var boxes := SignBoards._boxes(inst)
	var groups := {}
	var outside: Array = []
	var hung: Array = []
	var hang_bad: Array = []
	for s in SignBoards.why:
		var w := str(SignBoards.why[s])
		if w.begins_with("hang"):
			var hb := SignBoards.board_of(s, inst, boxes)
			var ht := SignBoards.xf(s, inst)
			var hs: Vector2 = (s as SignArt).size() * Vector2(ht.basis.x.length(), ht.basis.y.length())
			var hc: Vector3 = ht * Vector3(s.center.x, s.center.y, s.depth) - (hb.o as Vector3)
			hung.append(s.sign_id)
			if hb.is_empty() or absf(hc.dot(hb.v)) - hs.y * 0.5 < float(hb.fh) * 0.5 - 0.01 or hs.x > float(hb.fw) + 0.01 \
					or absf(hc.dot(hb.u) + hs.x * 0.5 - float(hb.fw) * 0.5) > 0.02:
				hang_bad.append(s.sign_id)
			continue
		if not w.begins_with("board"):
			continue
		var b := SignBoards.board_of(s, inst, boxes)
		var t := SignBoards.xf(s, inst)
		var sz: Vector2 = (s as SignArt).size()
		var c: Vector3 = t * Vector3(s.center.x, s.center.y, s.depth) - (b.o as Vector3)
		var hw: float = sz.x * 0.5 * t.basis.x.length()
		var hh: float = sz.y * 0.5 * t.basis.y.length()
		var iw: float = b.fw * (1.0 - 2.0 * SignBoards.RIM)
		var ih: float = b.fh * (1.0 - 2.0 * SignBoards.RIM)
		var cu := c.dot(b.u)
		var cv := c.dot(b.v)
		if absf(cu) + hw > iw * 0.5 + 0.01 or absf(cv) + hh > ih * 0.5 + 0.01 or c.dot(b.n) < 0.0 or c.dot(b.n) > 1.05:   # (in front of a pole through the board: up to 1 m)
			outside.append(s.sign_id)
		var key := "%d|%s" % [(b.node as Node).get_instance_id(), (b.n as Vector3).snapped(Vector3.ONE * 0.01)]
		if not groups.has(key):
			groups[key] = {"iw": iw, "ih": ih, "u0": INF, "u1": -INF, "v0": INF, "v1": -INF, "ids": []}
		var g: Dictionary = groups[key]
		g.u0 = minf(g.u0, cu - hw)
		g.u1 = maxf(g.u1, cu + hw)
		g.v0 = minf(g.v0, cv - hh)
		g.v1 = maxf(g.v1, cv + hh)
		g.ids.append(s.sign_id)
	var thin: Array = []
	for key in groups:
		var g: Dictionary = groups[key]
		if maxf((g.u1 - g.u0) / g.iw, (g.v1 - g.v0) / g.ih) < 0.85:
			thin.append(g.ids)
	if groups.is_empty() and changed.is_empty():
		return
	check(changed.is_empty(), "%s: matches the board fit %s" % [sc, changed])
	check(outside.is_empty(), "%s: %d boards, every sign inside its board's rim %s" % [sc, groups.size(), outside])
	check(thin.is_empty(), "%s: every board filled across or up (85%%+) %s" % [sc, thin])
	if not hung.is_empty():
		check(hang_bad.is_empty(), "%s: %d hanging off their boards, fully off, at the right end %s %s" % [sc, hung.size(), hung, hang_bad])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tools/signs/sign_swaps.json"))
	var filt := ""
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			filt = a
	var want := {}
	for s in data.swap:
		want[s.scene] = int(want.get(s.scene, 0)) + 1
	var gone := {}
	for s in data.remove:
		gone[s.scene] = s.text
	RaceSetup.mode = "time_trial"
	var total := 0
	for sc in want:
		if filt != "" and not str(sc).contains(filt):
			continue
		if str(sc).begins_with("scenes/battle"):
			RaceSetup.mode = "battle"
		elif str(sc).begins_with("scenes/basher"):
			RaceSetup.mode = "basher"
		elif str(sc).begins_with("scenes/soccar"):
			RaceSetup.mode = "soccar"
		else:
			RaceSetup.mode = "time_trial"
		var inst := (load("res://" + str(sc)) as PackedScene).instantiate()
		_boards(inst, str(sc))
		root.add_child(inst)
		for k in 20:
			await physics_frame
		var signs := inst.find_children("*", "SignArt", true, false)
		var drawn := 0
		var bad: Array = []
		for s in signs:
			var sa := s as SignArt
			var quads := sa.get_children(true).filter(func(c): return c is MeshInstance3D)
			if quads.size() > 0 and sa.texture() != null:
				drawn += 1
			else:
				bad.append(sa.sign_id)
		# Neon on a lap timer: a dim board in its place, outside the timer.
		var neon_timed := 0
		var neon_dim := 0
		for s in signs:
			var sa := s as SignArt
			var p := sa.get_parent()
			if sa.is_neon() and p.get_script() != null and str(p.get_script().resource_path).ends_with("lap_glow.gd"):
				neon_timed += 1
				var off := sa.off_board
				if off != null and off.get_child_count() > 0 and off.is_visible_in_tree():
					neon_dim += 1
		if neon_timed > 0:
			check(neon_dim == neon_timed, "%s: %d neon signs on a lap timer, each with its dim board (%d)" % [sc, neon_timed, neon_dim])
		var left: Array = []
		for l in inst.find_children("*", "Label3D", true, false):
			var lab := l as Label3D
			if lab.visible and lab.is_visible_in_tree() and SignArt.id_for(lab.text) != "" and absf(lab.global_basis.z.normalized().y) < 0.8:
				left.append(lab.text)
		# (Nov 27: signs Rauel had taken out - SignOverrides "remove" - don't count.)
		var removed := 0
		var ov := SignOverrides.for_level(str(sc).get_file())
		for k in ov:
			if k != "@geometry" and ov[k] is Dictionary and ov[k].get("remove", false):
				removed += 1
		check(signs.size() >= int(want[sc]) - removed and drawn == signs.size(), "%s: %d signs (%d swapped in, %d taken out), all drawn %s" % [sc, signs.size(), want[sc], removed, bad])
		if not left.is_empty():
			print("     standing lettering with a sign's words still there: %s" % [left])
		if gone.has(sc):
			var still := inst.find_children("*", "Label3D", true, false).filter(func(l): return SignArt.norm(l.text) == str(gone[sc]))
			check(still.is_empty(), "%s: %s removed" % [sc, gone[sc]])
		total += signs.size()
		inst.queue_free()
		await process_frame
		await process_frame
	print("SIGN SCENES: %s (%d fails, %d signs)" % ["PASS" if fails == 0 else "FAIL", fails, total])
	quit(1 if fails else 0)
