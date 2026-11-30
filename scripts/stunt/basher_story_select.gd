extends ModeSelect
## (Nov 25, 2026) Basher Park Story's park list (Rauel Q26): the nine parks
## in story order for the driver picked at driver select. Open parks (the
## first, and each after a finished one) can be played, finished ones
## replayed; the card shows the missions done and the optional. The story's
## park comes up selected.

func setup() -> void:
	BasherStory.active = true
	title = "BASHER PARK STORY"
	music_key = "theme_basher"
	tagline = "NINE PARKS. THE VICE DEAN. T-HENNY. AND YOU, SUPERSTAR."
	art = "basher"
	hints = [PRUI.A + ["Play"], PRUI.B + ["Back"]]
	back_scene = "res://scenes/menu.tscn"
	var cur := BasherStory.current_park()
	_last[art] = maxi(BasherStory.ORDER.find(cur), 0)
	for i in BasherStory.ORDER.size():
		var id := str(BasherStory.ORDER[i])
		var r := BasherStory.park_rec(id)
		var built := BasherStory.built(id)
		if not built and not CTTour.PROMISES:
			continue   # (Nov 30, Rauel Q14: no story, no entry; no "coming" promise)
		var n := (BasherStory.load_missions(id) as Array).size()
		var done := (r.done as Array).size()
		var sub := "PARK %d" % (i + 1)
		if bool(r.get("finished", false)):
			sub += "  ·  FINISHED"
		elif BasherStory.is_open(id):
			sub += "  ·  MISSIONS %d / %d" % [done, n] if built else "  ·  COMING SOON"
		entries.append({"id": id, "name": BasherStory.name_of(id), "sub": sub,
			"scene": str(BasherStory.SCENES[id]) if built else "",
			"info": _park_info(id, built)})


func _park_info(id: String, built: bool) -> String:
	if not built:
		return "This park's story is coming in the next update."
	var r := BasherStory.park_rec(id)
	var out: Array[String] = []
	out.append("Missions done: %d / %d" % [(r.done as Array).size(), (BasherStory.load_missions(id) as Array).size()])
	# (Nov 26, Rauel Q28) With the giver's name: "Bonus (Noah): done".
	out.append("Bonus (%s): %s" % [BasherStoryPark.opt_givers(id), "done" if bool(r.get("opt", false)) else "not yet"])
	if bool(r.get("finished", false)):
		out.append("Finished. Play it again any time.")
	return "\n".join(out)


func is_locked(index: int) -> bool:
	var id := str(entries[index].id)
	return not BasherStory.is_open(id) or not Edition.level_allowed(art, id)


func lock_text(index: int) -> String:
	var id := str(entries[index].id)
	if not Edition.level_allowed(art, id):
		return "FULL GAME"
	return "LOCKED"


func lock_info(index: int) -> String:
	var id := str(entries[index].id)
	if not Edition.level_allowed(art, id):
		return "In the full game."
	var i := BasherStory.ORDER.find(id)
	return "Finish %s first." % BasherStory.name_of(str(BasherStory.ORDER[i - 1])) if i > 0 else ""


func start(index: int) -> void:
	BasherStory.play_park(str(entries[index].id))
