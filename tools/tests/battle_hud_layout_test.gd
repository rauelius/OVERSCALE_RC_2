extends SceneTree
## (Nov 21, Rauel, design/nov21-battle-hud-questions.md) The BattlesVille HUD
## with Shen's transmission up (Connecticut Tour, Hartford): nothing runs
## over anything. Measures each piece's rect (1600 x 900):
##   LIVES just above the portrait, lined up with its frame's left edge
##   no health number; HEALTH and BOOST 4 px under their meters' frames
##   Shen's box clear of the health and boost meters
##   no text over Shen's box, the portrait, the meters, the weapon panel
##   xvfb-run -a -s "-screen 0 960x540x24" $G --path . --resolution 960x540 --rendering-driver opengl3 -s tools/tests/battle_hud_layout_test.gd
##   (needs a display: headless sizes the HUD differently)
## Ends "BATTLE_HUD_LAYOUT_RESULT failed=n".
var fails := 0
var main: Node


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _text(l: Label) -> Rect2:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var sz := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	return Rect2(l.get_global_rect().position, sz)


func _frame(g: BoostHUD) -> Rect2:
	var k := g.width / BoostHUD.ART.x
	var p := g.get_global_rect().position
	return Rect2(p + Vector2(15, 58) * k, Vector2(702, 138) * k)


func _initialize() -> void:
	CTTour.reset("user://ct_tour_layout.json")
	CTTour.begin(4)   # (Hartford)
	BattleManager.autopilot = true
	main = load(CTTour.scene_of(CTTour.level)).instantiate()
	root.add_child(main)
	var mgr: BattleManager = null
	var n := 0
	while n < 60 * 60:
		await process_frame
		n += 1
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		if mgr and mgr.tour and mgr.tour._tx.visible and mgr.hud and mgr.hud.face and mgr.hud.face.has_face():
			break
	for k in 10:
		await process_frame
	var hud: BattleHUD = mgr.hud
	var td := mgr.tour
	_ok(td._tx.visible, "Shen's box is up")
	var tx := td._tx.get_global_rect()
	var face := hud.face.get_global_rect()
	var lives := _text(hud._lives)
	var health_lbl: Label = null
	var boost_lbl: Label = null
	for l in hud.find_children("*", "Label", true, false):
		if (l as Label).text == "HEALTH":
			health_lbl = l
		elif (l as Label).text == "BOOST":
			boost_lbl = l
	var hf := _frame(hud._health_g)
	var bf := _frame(hud._turbo_g)
	var hl := _text(health_lbl)
	var bl := _text(boost_lbl)
	var weapons := Rect2(hud._weapons.get_global_rect().position, Vector2(380, 106))
	print("rects: tx %s face %s lives %s health frame %s HEALTH %s boost frame %s BOOST %s" % [tx, face, lives, hf, hl, bf, bl])
	_ok(hud._lives.text != "", "LIVES shows (%s)" % hud._lives.text)
	_ok(lives.end.y <= face.position.y and face.position.y - lives.end.y <= 12.0, "LIVES sits just above the portrait (gap %.0f)" % (face.position.y - lives.end.y))
	_ok(absf(lives.position.x - (face.position.x + BattleHUD.LABEL_IN)) < 2.0, "...lined up with its left edge (x %.0f, frame %.0f)" % [lives.position.x, face.position.x])
	_ok(not hud._health_txt.visible, "no health number")
	_ok(health_lbl != null and absf(hl.position.y - (hf.end.y + BattleHUD.LABEL_GAP)) < 1.0 and absf(hl.position.x - hf.position.x - BattleHUD.LABEL_IN) < 1.0, "HEALTH 4 px under its meter's left end")
	_ok(boost_lbl != null and absf(bl.position.y - (bf.end.y + BattleHUD.LABEL_GAP)) < 1.0 and absf(bl.position.x - bf.position.x - BattleHUD.LABEL_IN) < 1.0, "BOOST 4 px under its meter's left end")
	_ok(hl.end.y <= 900.0 and bl.end.y <= 900.0, "both on screen (HEALTH to %.0f, BOOST to %.0f)" % [hl.end.y, bl.end.y])
	var pieces := {"Shen's box": tx, "the portrait": face, "the health meter": hf, "the boost meter": bf, "the weapon panel": weapons}
	var texts := {"LIVES": lives, "HEALTH": hl, "BOOST": bl}
	for tn in texts:
		for pn in pieces:
			_ok(not (texts[tn] as Rect2).intersects(pieces[pn]), "%s clear of %s" % [tn, pn])
	_ok(not tx.intersects(hf), "Shen's box clear of the health meter (box to %.0f, meter from %.0f)" % [tx.end.y, hf.position.y])
	_ok(not tx.intersects(bf), "Shen's box clear of the boost meter")
	_ok(not lives.intersects(hl) and not hl.intersects(bl), "the labels clear of each other")
	print("BATTLE_HUD_LAYOUT_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
