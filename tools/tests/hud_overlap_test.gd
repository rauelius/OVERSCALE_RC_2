extends SceneTree
## (Nov 19, after the lap art sat on the boost meter) No race HUD piece may
## cover another: in each player's view, the rectangles of the lap, place,
## item slots and their text, combs, portrait, boost meter, minimap and the
## split-screen P tag must not overlap. Run once per player count:
##   PLAYERS=1..4 [DRIVER=chase] godot --headless -s tools/tests/hud_overlap_test.gd
## (PLAYERS is read by the Players autoload; 1 = a normal race.)
var main: Node
var rm: Node
var f := 0
var go_f := -1
var fails := 0

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	if OS.get_environment("DRIVER") != "":   # (a driver with a portrait, or without)
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _rect(c: Control) -> Rect2:
	return c.get_global_rect()

func _visible(c: Control) -> bool:
	return c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.size.x > 1.0

## The text's own width in a Label (a label's box can be wider than its text).
func _text_rect(l: Label) -> Rect2:
	var r := l.get_global_rect()
	var w := minf(l.get_minimum_size().x, r.size.x)
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_RIGHT:
			r.position.x = r.end.x - w
		HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += (r.size.x - w) * 0.5
	r.size.x = w
	return r

func _process(_d: float) -> bool:
	f += 1
	if int(rm.get("state")) != RaceManager.State.RACING:
		return f > 3000 and _end()
	if go_f < 0:
		go_f = f
		# Something in both slots, combs, a place: the full HUD.
		for h in rm.get("humans"):
			var c: RCCar = h.car
			c.give_item("dart")
			c.give_item("shield")
			c.add_combs(4)
		return false
	if f < go_f + 200:   # (the slot rolls end)
		return false
	var by_view := {}
	for rh in root.find_children("*", "RaceHUD", true, false):
		var hud := rh as RaceHUD
		if hud.role == "shared":
			continue
		var parts := {}
		var lap_art: HBoxContainer = hud.get("_lap_art")
		var lap := Rect2()
		for c in lap_art.get_children():
			if c is Control and _visible(c):
				lap = _rect(c) if lap.size == Vector2.ZERO else lap.merge(_rect(c))
		if lap.size != Vector2.ZERO:
			parts["lap"] = lap
		elif _visible(hud.get("_lap_label")):
			parts["lap"] = _text_rect(hud.get("_lap_label"))
		for k in ["_place_art", "_slot", "_slot2", "_combs_box"]:
			var c: Control = hud.get(k)
			if _visible(c):
				parts[k.trim_prefix("_")] = _rect(c)
		for k in ["_item", "_item_hint"]:
			var l: Label = hud.get(k)
			if _visible(l) and l.text != "":
				parts[k.trim_prefix("_")] = _text_rect(l)
		if hud.reaction and _visible(hud.reaction):
			parts["portrait"] = _rect(hud.reaction)
		for c in hud.get_children():
			if c is Label and str((c as Label).text).begins_with("P") and str((c as Label).text).length() == 2:
				parts["p_tag"] = _text_rect(c)
		var vp := hud.get_viewport()
		var e: Dictionary = by_view.get(vp, {})
		e.merge(parts)
		by_view[vp] = e
	for h in root.find_children("*", "CanvasLayer", true, false):
		if h.get_script() == null or not str(h.get_script().resource_path).ends_with("/hud.gd"):
			continue
		var vp := h.get_viewport()
		var e: Dictionary = by_view.get(vp, {})
		var bm: Control = h.get("boost_meter")
		if _visible(bm):
			e["boost_meter"] = _rect(bm)
		var mp: Control = h.get("_map")
		if _visible(mp):
			e["minimap"] = _rect(mp)
		by_view[vp] = e
	var n := 0
	for vp in by_view:
		n += 1
		var parts: Dictionary = by_view[vp]
		print("view %d: %s" % [n, ", ".join(parts.keys())])
		var keys := parts.keys()
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				var a: Rect2 = parts[keys[i]]
				var b: Rect2 = parts[keys[j]]
				var hit := a.grow(-2.0).intersects(b.grow(-2.0))
				# (The boost meter is drawn touching the portrait's frame:
				# Rauel's approved layout.)
				if (keys[i] == "portrait" and keys[j] == "boost_meter") or (keys[j] == "portrait" and keys[i] == "boost_meter"):
					hit = a.grow(-24.0).intersects(b)
				if hit:
					print("   %s %s  x  %s %s" % [keys[i], a, keys[j], b])
				check(not hit, "view %d: %s clear of %s" % [n, keys[i], keys[j]])
		check(parts.has("lap") and parts.has("boost_meter") and parts.has("place_art"), "view %d: lap, boost meter and place all found" % n)
	return _end()

func _end() -> bool:
	print("HUD_OVERLAP %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
	return true
