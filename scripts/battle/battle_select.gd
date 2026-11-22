extends ModeSelect
## Battlesville's arena select: the eight-arena tournament in the doc's
## order with Rauel's arena logos and thumbnails (ModeSelect), your wins in
## each, and the match type (X: free for all / team battle). You drive the
## driver and car chosen before this; your driver's special is shown.

const ARENAS := [
	{"id": "rooftop", "name": "Merry Den Mall Rooftop", "title": "Condemned", "scene": "res://scenes/battle/rooftop.tscn"},
	{"id": "missile_site", "name": "Meshomasic Missile Site", "title": "Riverside Slide", "scene": "res://scenes/battle/missile_site.tscn"},
	{"id": "washington_park", "name": "Washington Park", "title": "Monumental Disaster", "scene": "res://scenes/battle/washington_park.tscn"},
	{"id": "trailer_park", "name": "Groton Trailer Park", "title": "Fire Walk", "scene": "res://scenes/battle/trailer_park.tscn"},
	{"id": "hartford", "name": "Hartford", "title": "The Big Leap", "scene": "res://scenes/battle/hartford.tscn"},
	{"id": "powder_ridge", "name": "Flurry Ridge", "title": "The Drop Zone", "scene": "res://scenes/battle/powder_ridge.tscn"},
	{"id": "daffodil", "name": "Meriden Daffodil Festival", "title": "Field of Screams", "scene": "res://scenes/battle/daffodil.tscn"},
	{"id": "heitmann", "name": "Lord Hightmein Museum", "title": "Hong Kong Krunch", "scene": "res://scenes/battle/heitmann.tscn"},
]


func setup() -> void:
	CTTour.stop()   # (Arenas: never a tour level)
	title = "BATTLESVILLE"
	tagline = "FOUR CARS. NO RESPAWNS. LAST ONE RUNNING WINS."
	art = "battle"
	music_key = "theme_battlesville"   # (Nov 21: Wreckage Run; Snap / Push stays in the Lounge)
	hints = [PRUI.A + ["Fight"], PRUI.X + ["Free for all / team battle"], PRUI.B + ["Back"]]
	for a: Dictionary in ARENAS:
		var rec := BattleManager.progress(a.id)
		var song := String(Music.CREDITS.get("bv_" + str(a.id), "")).trim_prefix("Music: ")
		entries.append({"id": a.id, "name": a.name, "sub": "\"%s\"" % a.title, "scene": a.scene,
			"info": "Wins %d   ·   best %d wrecks in a round\n%s\n%s" % [int(rec.get("wins", 0)), int(rec.get("best_kills", 0)),
				"Your special: " + BattleSpecials.name_of(str(Roster.current().get("id", ""))), song]})


func extra_text() -> String:
	return "MATCH: " + ("TEAM BATTLE (2 v 2)" if BattleManager.match_mode == "teams" else "FREE FOR ALL") + "   (X)"


func extra_input(event: InputEvent) -> bool:
	if event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		BattleManager.match_mode = "ffa" if BattleManager.match_mode == "teams" else "teams"
		return true
	return false
