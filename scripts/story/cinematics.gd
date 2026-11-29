class_name Cinematics
extends RefCounted
## Cinematics (Rauel, Nov 11): every story scene, to watch again. "Per
## character and the list of Cinematics for that character", plus each
## mode's own scenes and the Finale's (Ernesto's Challenge, his Blessing,
## the True Credits). Only scenes the player has seen show up; in Godot,
## everything (for testing).
##
## Seen: StoryPlayer marks every scene it plays (saw()), saved in
## user://cinematics.cfg. Progress from before this was added is read from
## the story saves (_from_saves): intros, endings, boss races, matches.
## The screen is scripts/ui/cinematics_menu.gd; this class is also the
## StoryPlayer's story while a cinematic plays (each scene comes from the
## story it belongs to).

const SAVE := "user://cinematics.cfg"
const MENU := "res://scenes/cinematics.tscn"
const CREDITS := "true_credits"   # (an entry that rolls the True Credits)
## (Nov 28, Rauel Q38) "mode_credits:racing": an entry that rolls that mode's
## credits (ModeCredits), once they've played.
const MODE_CREDITS := "mode_credits:"

## True while a cinematic is playing in the StoryPlayer.
static var active := false
static var queue: Array = []
## The group and entry last picked (the screen comes back to them).
static var group := 0
static var entry := 0
static var _seen := {}
static var _loaded := false


# ------------------------------------------------------------ seen
static func saw(id: String) -> void:
	_load()
	if _seen.has(id):
		return
	_seen[id] = true
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value("seen", id, true)
	c.save(SAVE)


static func seen(id: String) -> bool:
	if id.begins_with(MODE_CREDITS):   # (Nov 28: a mode's credits roll)
		return ModeCredits.ever_seen(id.trim_prefix(MODE_CREDITS))
	_load()
	return _seen.has(id)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_seen = {}
	var c := ConfigFile.new()
	if c.load(SAVE) == OK and c.has_section("seen"):
		for k in c.get_section_keys("seen"):
			_seen[k] = true
	_from_saves()


## For tests: forget everything seen (the file too).
static func reset() -> void:
	DirAccess.remove_absolute(SAVE)
	_seen = {}
	_loaded = false


## Scenes seen before Cinematics kept count, from how far each story got.
static func _from_saves() -> void:
	var add := func(ids: Array) -> void:
		for id in ids:
			_seen[str(id)] = true
	var rs: Dictionary = StoryRacing.save_data()
	for id in (rs.get("runs", {}) as Dictionary):
		var r: Dictionary = rs.runs[id]
		add.call(StoryRacing.OPENING)
		add.call(StoryRacing.intro_of(id))
		var cups := int(r.get("cup", 0))
		for c in StoryRacing.BOSSES.size():
			if c < cups or (c == cups and str(r.get("stage", "")) == "boss"):
				add.call(StoryRacing.BOSSES[c].scenes)
		if bool(r.get("done", false)):
			add.call(StoryRacing.ending_of(str(id)))
	for boss in (rs.get("beaten", {}) as Dictionary):
		add.call(["r_boss_%s_02_won" % boss])
	var bs: Dictionary = StoryBattle.save_data()
	for id in (bs.get("runs", {}) as Dictionary):
		var r: Dictionary = bs.runs[id]
		add.call(StoryBattle.OPENING)
		add.call(StoryBattle.intro_of(str(id)))
		for k in range(1, mini(int(r.get("level", 0)), CTTour.LEVELS.size() - 1) + 1):
			add.call(StoryBattle.interlude_of(k))   # (Nov 22: the levels beaten)
		if bool(r.get("done", false)):
			add.call(StoryBattle.ending_of(str(id)))
	var ws: Dictionary = SocStory.save_data()
	for id in (ws.get("runs", {}) as Dictionary):
		var r: Dictionary = ws.runs[id]
		add.call(["wb_open"])
		var n := int(r.get("match", 0))
		for k in mini(n + 1, SocStory.MATCHES.size()):
			add.call(SocStory.MATCHES[k].before)
			if k < n:
				add.call(SocStory.MATCHES[k].after)
				add.call(["%s_won" % str((SocStory.MATCHES[k].before as Array)[-1])])
		if bool(r.get("done", false)):
			add.call(["wb_ending"])
	if Finale.beaten():
		add.call(Finale.OPENING + Finale.WON + [CREDITS])


# ------------------------------------------------------------ the list
## Every group: {name, entries: [{name, scenes}]}. The Finale, each mode's
## story, then the drivers. `all`: scenes not seen too (Godot shows those).
static func groups(all := false) -> Array:
	var out: Array = []
	var fin: Array = []
	if ResourceLoader.exists(Finale.SCENE):   # (not in the Demo)
		fin = [
			{"name": "Ernesto's Challenge", "scenes": Finale.OPENING},
			{"name": "Ernesto's Blessing", "scenes": Finale.WON},
			{"name": "The True Credits", "scenes": [CREDITS]},
		]
	_group(out, "Finale", fin, all)
	_group(out, "Racing Story", [{"name": "Opening", "scenes": StoryRacing.OPENING}, {"name": "Credits", "scenes": [MODE_CREDITS + "racing"]}], all)
	var bv: Array = [{"name": "Opening", "scenes": StoryBattle.OPENING}]
	for k in range(1, CTTour.LEVELS.size()):   # (Nov 22) Eliza and Shen's interludes
		bv.append({"name": "After Level %d" % k, "scenes": StoryBattle.interlude_of(k)})
	bv.append({"name": "Credits", "scenes": [MODE_CREDITS + "battle"]})
	_group(out, "BattlesVille Story", bv, all)
	var wb: Array = [{"name": "Opening", "scenes": ["wb_open"]}]
	for k in SocStory.MATCHES.size():
		var m: Dictionary = SocStory.MATCHES[k]
		var last := str((m.before as Array)[-1])
		var team := _title(str(m.team))
		wb.append({"name": "Match %d: %s" % [k + 1, team], "scenes": m.before})
		wb.append({"name": "Match %d: Won" % (k + 1), "scenes": ["%s_won" % last] + (m.after as Array)})
		wb.append({"name": "Match %d: Lost" % (k + 1), "scenes": ["%s_lost" % last]})
	wb.append({"name": "Ending", "scenes": ["wb_ending"]})
	wb.append({"name": "Credits", "scenes": [MODE_CREDITS + "soccar"]})
	_group(out, "Wheel-Ball Story", wb, all)
	# (Nov 25, Rauel Q16) The Basher Park Story: the opening and its pages.
	var bp: Array = [{"name": "Opening", "scenes": BasherStory.OPENING}]
	for park in BasherStory.ORDER:
		if BasherStory.PAGES.has(park):
			var pg := str(BasherStory.PAGES[park])
			bp.append({"name": "The Ending" if pg == "bpv_08" else "After %s" % BasherStory.name_of(str(park)), "scenes": [pg]})
	bp.append({"name": "Credits", "scenes": [MODE_CREDITS + "basher"]})
	_group(out, "Basher Park Story", bp, all)
	# (Nov 24, Rauel Q24-Q26) The Racing story's pre-cup vignettes: a group
	# per set, an entry per cup, once seen; then (Nov 24, the BattlesVille
	# job) the set's BattlesVille vignettes. St. Germain's set goes in his own
	# group below (a second "St. Germain" group would be confusing).
	for st in StoryRacing.PRECUP_SETS:
		if str(st) != "stgermain":
			_group(out, str(StoryRacing.PRECUP_SET_NAMES[st]), _precup_entries(str(st)) + _bvg_entries(str(st)), all)
	for d in Roster.ALL:
		var id := str(d.id)
		var list: Array = []
		var boss := StoryRacing.BOSSES.any(func(b): return str(b.id) == id)
		# (Nov 22) A cup boss with their own opening lists it as their intro,
		# and their boss scenes as the boss race.
		var intro := StoryRacing.intro_of(id)
		var boss_scenes: Array = []
		for b in StoryRacing.BOSSES:
			if str(b.id) == id:
				boss_scenes = b.scenes
		if not boss or intro != boss_scenes:
			list.append({"name": "Racing: Intro", "scenes": intro})
		if boss:
			list.append({"name": "Racing: Boss Race", "scenes": boss_scenes})
			list.append({"name": "Racing: Beaten", "scenes": ["r_boss_%s_02_won" % id]})
			list.append({"name": "Racing: Not Beaten", "scenes": ["r_boss_%s_02_lost" % id]})
		# (Nov 23, Rauel Q33) St. Germain's race, the Penultimate Challenge
		# (and its win and loss scenes once they're in).
		if id == StoryRacing.SECRET_BOSS:
			var last := str(StoryRacing.SECRET_SCENES[-1])
			list.append({"name": "The Penultimate Challenge", "scenes": StoryRacing.SECRET_SCENES})
			list.append({"name": "Penultimate Challenge: Beaten", "scenes": [last + "_won"]})
			list.append({"name": "Penultimate Challenge: Not Beaten", "scenes": [last + "_lost"]})
		if id == "saint_germain":
			list.append_array(_precup_entries("stgermain"))
		list.append({"name": "Racing: Ending", "scenes": StoryRacing.ending_of(id)})
		list.append({"name": "BattlesVille: Intro", "scenes": StoryBattle.intro_of(id)})
		if id == "saint_germain":   # (Nov 24, Rauel Q28: in story order)
			list.append_array(_bvg_entries("stgermain"))
		list.append({"name": "BattlesVille: Ending", "scenes": StoryBattle.ending_of(id)})
		if id == "winona":
			list.append({"name": "Joining the Race", "scenes": ["winona_join"]})
		_group(out, Roster.full_name(d), list, all)
	return out


## Adds a group with the entries that exist (and were seen, unless `all`).
## A set's five vignettes, named by cup (Initiate Cup ... Elite Cup).
static func _precup_entries(st: String) -> Array:
	var list: Array = []
	for c in GrandPrix.CUPS.size():
		list.append({"name": str(GrandPrix.CUPS[c].name), "scenes": ["pc_%s_%d" % [st, c + 1]]})
	return list


## (Nov 24, Rauel Q10/Q11) A set's four BattlesVille group vignettes, after
## its Racing ones: "BattlesVille: Level 1/3/5/7".
static func _bvg_entries(st: String) -> Array:
	var list: Array = []
	for k in StoryBattle.VIGNETTE_LEVELS.size():
		var lvl := int(StoryBattle.VIGNETTE_LEVELS[k]) + 1
		list.append({"name": "BattlesVille: Level %d" % lvl, "scenes": ["bvg_%s_%d" % [st, k + 1]]})
	return list


static func _group(out: Array, name: String, entries: Array, all: bool) -> void:
	var keep: Array = []
	for e in entries:
		var ids: Array = (e.scenes as Array).filter(func(s): return _exists(str(s)))
		if ids.is_empty():
			continue
		if all or seen(str(ids[0])):
			keep.append({"name": e.name, "scenes": ids})
	if not keep.is_empty():
		out.append({"name": name, "entries": keep})


static func _exists(id: String) -> bool:
	if id.begins_with(MODE_CREDITS):
		return true
	if id == CREDITS:
		return ResourceLoader.exists(Finale.CREDITS)
	return not (scene(id).get("lines", []) as Array).is_empty()


## Anything to watch (for the main menu's button).
static func any() -> bool:
	return not groups(Edition.is_dev()).is_empty()   # (Nov 17: the developer unlock too)


static func _title(t: String) -> String:
	var words: Array = []
	for w in t.split(" "):
		words.append(w.capitalize() if w.length() > 3 or w == "THE" else w)
	return " ".join(words)


# ------------------------------------------------------------ playing
## Plays an entry, then back to the Cinematics screen.
static func play(e: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if (e.scenes as Array) == [CREDITS]:
		_credits_back = true
		tree.change_scene_to_file(Finale.CREDITS)
		return
	if str((e.scenes as Array)[0]).begins_with(MODE_CREDITS):
		ModeCredits.play(str((e.scenes as Array)[0]).trim_prefix(MODE_CREDITS), MENU)
		return
	queue = []
	for s in e.scenes:
		queue.append({"scene": s})
	active = true
	tree.change_scene_to_file("res://scenes/story.tscn")


## Set while the True Credits roll from here: they come back here after.
static var _credits_back := false


## Where the True Credits go when they end.
static func after_credits() -> String:
	if _credits_back:
		_credits_back = false
		return MENU
	return "res://scenes/menu.tscn"


## StoryPlayer: the song for these scenes ("" = the menu's).
static func music() -> String:
	return Finale.music_for(queue)


## StoryPlayer: the scenes are over.
static func next(_pick := "") -> void:
	active = false
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(MENU)


static func scene(id: String) -> Dictionary:
	if id.begins_with("fin_"):
		return Finale.scene(id)
	if id.begins_with("bp_") or id.begins_with("bpv_"):   # (Nov 25: the Basher Park Story)
		return BasherStory.scene(id)
	if id.begins_with("bv"):   # (bv_ and Nov 24's bvg_)
		return StoryBattle.scene(id)
	if id.begins_with("wb_"):
		return SocStory.scene(id)
	if id == "winona_join":
		return WinonaJoin.scene(id)
	return StoryRacing.scene(id)


static func still(id: String) -> Texture2D:
	if id.begins_with("fin_"):
		return Finale.still(id)
	if id.begins_with("bp_") or id.begins_with("bpv_"):   # (Nov 25: the Basher Park Story)
		return BasherStory.still(id)
	if id.begins_with("bv"):   # (bv_ and Nov 24's bvg_)
		return StoryBattle.still(id)
	if id.begins_with("wb_"):
		return SocStory.still(id)
	if id == "winona_join":
		return WinonaJoin.still(id)
	return StoryRacing.still(id)
