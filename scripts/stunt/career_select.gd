extends ModeSelect
## Basher Park → Career (Oct 15): the career map. The nine parks in order
## (ModeSelect's logo cards) for the driver picked at driver select, who owns
## this career: which are open, each park's goals (done / to do), and the
## competition parks' medals. A park opens with the score tier 2 of the park
## before it, or GOLD in the competition before it. A competition park asks
## "Free roam" (the career run: letters, hard drive, laptops, score tiers)
## or "Competition" (the 2-minute judged run). Data and save:
## basher_career.gd.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")

var _chooser: Control
var _chooser_index := -1


func setup() -> void:
	BasherCareer.stop()
	title = "BASHER PARK CAREER"
	music_key = "theme_basher"
	tagline = "NINE PARKS. THREE COMPETITIONS. ONE DRIVER'S CAREER."
	art = "basher"
	hints = [PRUI.A + ["Go"], PRUI.B + ["Back"]]
	for i in BasherCareer.PARKS.size():
		var p: Dictionary = BasherCareer.PARKS[i]
		var id := str(p.id)
		var comp := BasherCareer.is_competition(id)
		var gc := BasherCareer.goals_count(id)
		entries.append({"id": id, "name": p.name, "scene": p.scene,
			"sub": "PARK %d  ·  %s  ·  GOALS %d / %d" % [i + 1, "COMPETITION" if comp else "CAREER", gc.x, gc.y],
			"info": _park_info(i)})


## The card's details: best run, the goals done and to do, the medals.
func _park_info(i: int) -> String:
	var p: Dictionary = BasherCareer.PARKS[i]
	var id := str(p.id)
	var r := BasherCareer.record(id)
	var lines: Array[String] = []
	var done: Array[String] = []
	var todo: Array[String] = []
	for g in BasherCareer.goals_for(id, int(r.get("laptop_total", 0))):
		var t := str(g.label)
		match str(g.id):
			"letters":
				t = "S-C-A-L-E (%d/5)" % (r.letters as Array).filter(func(l) -> bool: return str(l) in "SCALE").size()
			"laptops":
				t += " (%d)" % (r.laptops as Array).size()
			"objects":
				t += " (%d)" % (r.objects as Array).size()
		if bool(r.goals.get(str(g.id), false)):
			done.append(t)
		else:
			todo.append(t)
	lines.append("Best run %s   ·   runs %d" % [BasherCareer.commas(int(r.get("best", 0))), int(r.get("runs", 0))])
	if not todo.is_empty():
		lines.append("TO DO: " + ",  ".join(todo))
	if not done.is_empty():
		lines.append("DONE: " + ",  ".join(done))
	if BasherCareer.is_competition(id):
		var c: Dictionary = r.comp
		var m: Array = p.medals
		var medal := str(c.get("medal", ""))
		lines.append("COMPETITION: %s   ·   best %s%s   ·   gold %s opens the next park" % [
			("%s MEDAL" % medal.to_upper()) if medal != "" else "no medal yet", BasherCareer.commas(int(c.get("best", 0))),
			("   ·   %s place" % BasherCareer.ordinal(int(c.place)).to_lower()) if int(c.get("place", 0)) > 0 else "",
			BasherCareer.commas(int(m[2]))])
	else:
		lines.append("Score %s opens the next park." % BasherCareer.commas(int(p.tiers[1])))
	return "\n".join(lines)


## Open in the menu: earned, or Rauel's developer build (Oct 29: everything
## open when run from Godot). The save still keeps the real progress.
func _open(index: int) -> bool:
	return Edition.is_dev() or BasherCareer.is_unlocked(index)


func is_locked(index: int) -> bool:
	return not _open(index) or super.is_locked(index)


func lock_text(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "FULL GAME"   # (Nov 9: the Demo's three parks)
	return "LOCKED" if not _open(index) else super.lock_text(index)


func lock_info(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "In the full game."
	if not _open(index):
		var prev: Dictionary = BasherCareer.PARKS[maxi(index - 1, 0)]
		if BasherCareer.is_competition(str(prev.id)):
			return "Win GOLD in the %s competition to open this one." % str(prev.name)
		return "Score %s in one run at %s to open this one." % [BasherCareer.commas(int(prev.tiers[1])), str(prev.name)]
	return super.lock_info(index)


func extra_text() -> String:
	var medals := {"gold": 0, "silver": 0, "bronze": 0}
	for p in BasherCareer.PARKS:
		var m := str(BasherCareer.record(str(p.id)).comp.get("medal", ""))
		if medals.has(m):
			medals[m] += 1
	if BasherCareer.complete():
		return "CAREER COMPLETE!   ·   GOLD %d  SILVER %d  BRONZE %d" % [medals.gold, medals.silver, medals.bronze]
	return "PARKS OPEN %d / %d   ·   GOLD %d  SILVER %d  BRONZE %d" % [BasherCareer.unlocked_count(), BasherCareer.PARKS.size(), medals.gold, medals.silver, medals.bronze]


func start(index: int) -> void:
	var id := str(entries[index].id)
	if BasherCareer.is_competition(id):
		_choose(index)
		return
	_launch(index, BasherCareer.CAREER)


func _launch(index: int, mode: String) -> void:
	BasherCareer.begin(str(entries[index].id), mode)
	get_tree().change_scene_to_file(str(entries[index].scene))


## A competition park: free roam or the competition.
func _choose(index: int) -> void:
	_chooser_index = index
	_chooser = Control.new()
	_chooser.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_chooser)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	_chooser.add_child(dim)
	var p := PRUI.panel(_chooser, Rect2(520, 250, 560, 380), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, str(entries[index].name).to_upper(), 30, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(560, 40)
	t.position = Vector2(0, 18)
	var m: Array = BasherCareer.PARKS[index].medals
	var sub := PRUI.label(p, "Competition: 2 minutes, judged. Gold %s opens the next park." % BasherCareer.commas(int(m[2])), 18, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.size = Vector2(560, 26)
	sub.position = Vector2(0, 66)
	var col := VBoxContainer.new()
	col.position = Vector2(90, 120)
	col.add_theme_constant_override("separation", 12)
	p.add_child(col)
	var a := PRUI.menu_button(col, "Free roam", 380.0)
	a.pressed.connect(func(): _launch(_chooser_index, BasherCareer.CAREER))
	var b := PRUI.menu_button(col, "Competition", 380.0)
	b.pressed.connect(func(): _launch(_chooser_index, BasherCareer.COMPETITION))
	var c := PRUI.menu_button(col, "Back", 380.0)
	c.pressed.connect(_close_chooser)
	var btns: Array[Button] = [a, b, c]
	for k in btns.size():
		var me := btns[k]
		me.focus_neighbor_left = me.get_path()
		me.focus_neighbor_right = me.get_path()
		me.focus_neighbor_top = btns[maxi(k - 1, 0)].get_path()
		me.focus_neighbor_bottom = btns[mini(k + 1, btns.size() - 1)].get_path()
	b.grab_focus()


func _close_chooser() -> void:
	if _chooser:
		_chooser.queue_free()
		_chooser = null
	if _chooser_index >= 0 and _chooser_index < _cards.size():
		_cards[_chooser_index].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _chooser:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_chooser()
		return
	super._unhandled_input(event)
