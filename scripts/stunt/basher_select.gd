extends ModeSelect
## Basher Park's level select: the nine parks in order with Rauel's level
## logos (and thumbnails as they come; ModeSelect), what you've done in each
## (best run, letters, laptops, goals). You drive the driver and car chosen
## before this. This is FREE PLAY (Oct 15); the career map is
## career_select.gd.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")

const LEVELS := [
	{"id": "airport", "name": "Meriden Markham Municipal Airport", "target": 10000, "scene": "res://scenes/basher/airport.tscn"},
	{"id": "high_school", "name": "Meriden Spartans High School", "target": 15000, "scene": "res://scenes/basher/high_school.tscn"},
	{"id": "mall", "name": "The Merry Den Mall", "target": 20000, "scene": "res://scenes/basher/mall.tscn"},
	{"id": "meriden_skatepark", "name": "Meriden Skatepark", "target": 25000, "scene": "res://scenes/basher/meriden_skatepark.tscn"},
	{"id": "east_haven", "name": "East Haven", "target": 30000, "scene": "res://scenes/basher/east_haven.tscn"},
	{"id": "daffodil", "name": "Daffodil Festival", "target": 35000, "scene": "res://scenes/basher/daffodil.tscn"},
	{"id": "cheshire_skatepark", "name": "Cheshire Circuit", "target": 40000, "scene": "res://scenes/basher/cheshire_skatepark.tscn"},
	{"id": "orange", "name": "Orange Oval", "target": 45000, "scene": "res://scenes/basher/orange.tscn"},
	{"id": "twain", "name": "Sam L. Clemens Estate", "target": 50000, "scene": "res://scenes/basher/twain.tscn"},
]


func setup() -> void:
	# Free Play (Oct 15: Basher Park -> Free Play / Career): not a career run.
	BasherCareer.stop()
	title = "BASHER PARK"
	music_key = "theme_basher"   # (Nov 21, Rauel: Concrete Combo)
	tagline = "FIVE MINUTES. FLIPS, SPINS, RAILS AND LIPS. LAND IT TO BANK IT."
	if StuntManager.hanging():
		# (Nov 8) Hang-Out Mode: everyone in the park picked here.
		title = "HANG-OUT"
		tagline = "EVERYONE IN ONE PARK. FIVE MINUTES. TOP SCORE WINS."
	art = "basher"
	hints = [PRUI.A + ["Start the run"], PRUI.B + ["Back"]]
	for i in LEVELS.size():
		var lv: Dictionary = LEVELS[i]
		var rec := StuntManager.progress(lv.id)
		var goals: Dictionary = rec.get("goals", {})
		var song := String(Music.CREDITS.get("bp_" + str(lv.id), "")).trim_prefix("Music: ")
		# (Oct 15: a park's laptops are counted from the park; seen when it's played.)
		var lt := BasherCareer.laptops_seen(str(lv.id))
		var laps := (rec.get("laptops", []) as Array).size()
		if StuntManager.hanging():
			entries.append({"id": lv.id, "name": lv.name, "sub": "HANG-OUT", "scene": lv.scene,
				"info": "Five minutes, Free Play scoring, no letters or laptops. Ghost cars.\n%s" % song})
			continue
		entries.append({"id": lv.id, "name": lv.name, "sub": "TARGET %s" % StuntHUD._commas(int(lv.target)), "scene": lv.scene,
			"info": "Best run %s\nLetters %d / 6   ·   laptops %s   ·   goals %d / %d\n%s" % [
				StuntHUD._commas(int(rec.get("best", 0))), (rec.get("letters", []) as Array).size(),
				("%d / %d" % [laps, lt]) if lt > 0 else str(laps), goals.size(), 3 if i < 2 else 4, song]})
