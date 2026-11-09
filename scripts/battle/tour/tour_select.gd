extends ModeSelect
## The Connecticut Tour's map (Battlesville → Connecticut Tour): its eight
## levels in order with the arenas' logos and thumbnails (ModeSelect). A
## level opens when you beat the one before it. Each card's details: the
## level's numbers, the boss, what you've found there (the plate, the
## no-death paint). X: the difficulty. You drive the driver and car chosen
## before this.


func setup() -> void:
	title = "CONNECTICUT TOUR"
	tagline = "CONNECTICUT TOUR  ·  EIGHT BATTLEGROUNDS. ONE CHAMPION. THE KEYS TO THE KINGDOM."
	art = "battle"
	music_key = "bv_menu"
	hints = [PRUI.A + ["Fight"], PRUI.X + ["Difficulty"], PRUI.B + ["Back"]]
	CTTour.stop()
	for i in CTTour.LEVELS.size():
		var l: Dictionary = CTTour.LEVELS[i]
		var r := CTTour.record(str(l.id))
		var lines: Array[String] = []
		lines.append("%s  ·  %d opponents (%d at the start, %d at once)%s" % [str(l.difficulty), int(l.total), int(l.start), int(l.max_active),
			("  ·  boss: %s" % str(CTTour.BOSSES[l.boss].name)) if str(l.boss) != "" else ""])
		var done: Array[String] = []
		if bool(r.get("done", false)):
			var bt := float(r.get("best_time", 0.0))
			done.append("BEATEN (best %d:%02d)" % [int(bt) / 60, int(bt) % 60])
		if bool(r.get("plate", false)):
			done.append("PLATE %d/8 FOUND" % (i + 1))
		if bool(r.get("no_death", false)):
			done.append("%s PAINT" % str(CTTour.PAINTS[l.paint].name).to_upper())
		lines.append("   ".join(done) if not done.is_empty() else "Not beaten yet.")
		if str(l.get("tour_scene", "")) == "" or not ResourceLoader.exists(str(l.tour_scene)):
			lines.append("Its secrets and events are on the way; for now it's the arena as it is.")
		entries.append({"id": l.id, "name": l.name, "sub": "Level %d  ·  \"%s\"" % [i + 1, str(l.title)], "scene": CTTour.scene_of(i), "info": "\n".join(lines)})


## Open in the menu: won your way to it, or Rauel's developer build (Oct 29:
## "I should have EVERYTHING unlocked when I run this in GODOT"). The save
## itself still keeps the real progress.
func _open(index: int) -> bool:
	return Edition.is_dev() or CTTour.is_unlocked(index)


func is_locked(index: int) -> bool:
	return not _open(index) or super.is_locked(index)


func lock_text(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "FULL GAME"   # (Nov 9: the Demo's three levels)
	return "LOCKED" if not _open(index) else super.lock_text(index)


func lock_info(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "In the full game."
	if not _open(index):
		return "Beat %s to open this one." % str(CTTour.LEVELS[maxi(index - 1, 0)].name)
	return super.lock_info(index)


func extra_text() -> String:
	return "DIFFICULTY: %s   (X)   ·   PLATES %d/8" % [CTTour.difficulty().to_upper(), CTTour.plates()]


func extra_input(event: InputEvent) -> bool:
	if event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		var i := CTTour.DIFFICULTIES.find(CTTour.difficulty())
		CTTour.set_difficulty(CTTour.DIFFICULTIES[(i + 1) % CTTour.DIFFICULTIES.size()])
		return true
	return false


func start(index: int) -> void:
	CTTour.begin(index)
	get_tree().change_scene_to_file(CTTour.scene_of(index))
