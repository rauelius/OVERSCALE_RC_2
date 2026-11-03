class_name WinonaJoin
extends RefCounted
## Winona White joins (Nov 3, 2026, Rauel): once the Wheel-Ball story is won
## and any Music Lounge song has 5 stars, a short scene plays (Winona says
## she's good at music and joins the race) and she's unlocked. Checked when
## the Music Lounge's song list or the main menu opens (check()).
## Plays through StoryPlayer like the story modes (the same calls: queue,
## scene, still, next). The lines are Claude's, approved for now (Rauel:
## "we can always change them later"); the picture is Summers Brew from
## Tabitha's Racing ending (reused, no new art).

const STILL := "res://assets/story/racing/r_end_tabitha_02.jpg"
const SCENES := {
	"winona_join": {"title": "Good at music", "lines": [
		["WINONA", "smug", "Five stars? I've been listening from behind the counter. You're good."],
		["WINONA", "laughing", "But I'm better. Next race, save me a spot on the grid."],
	]},
}

static var active := false
static var queue: Array = []
static var _back := ""


## The Wheel-Ball story won (by any driver), a song with 5 stars, and Winona's
## unlock not saved yet. (The developer build shows every driver anyway, but
## the scene still plays there once, so it can be tested.)
static func due() -> bool:
	if Edition.is_demo():
		return false
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	if bool(cfg.get_value("drivers", "winona", false)):
		return false
	var won := false
	for r in (SocStory.save_data().get("runs", {}) as Dictionary).values():
		if r is Dictionary and bool(r.get("done", false)):
			won = true
	if not won:
		return false
	for id in RhythmSession.song_ids():
		if RhythmSave.best_stars(str(id)) >= 5:
			return true
	return false


## Plays the scene if it's due, then comes back to `back` (a scene path).
## True if it started.
static func check(back: String) -> bool:
	if not due():
		return false
	_back = back
	active = true
	Roster.unlock("winona")
	queue = [{"scene": "winona_join"}, {"card": "WINONA UNLOCKED", "sub": "Winona White and the Brew Bruiser join the race."}]
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://scenes/story.tscn")
	return true


static func scene(id: String) -> Dictionary:
	return SCENES.get(id, {})


static func still(_id: String) -> Texture2D:
	return load(STILL) if ResourceLoader.exists(STILL) else null


## StoryPlayer is done: back where we came from.
static func next(_pick := "") -> void:
	active = false
	queue = []
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(_back if _back != "" else "res://scenes/menu.tscn")
