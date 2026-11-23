class_name RhythmSession
extends RefCounted
## Shared state and helpers for the rhythm mode (dev test, Oct 13, 2026;
## working title, Rauel names it). The mode only *reads* the rest of the
## game: the song list in scripts/music.gd, the roster and the driver models.
## Until it's merged it's reached only from the dev launcher,
## scenes/rhythm/rhythm_dev.tscn (run it from the editor with F6).

const MUSIC := preload("res://scripts/music.gd")

const DEV_SCENE := "res://scenes/rhythm/rhythm_dev.tscn"
const GAME_SCENE := "res://scenes/rhythm/rhythm_game.tscn"
const CALIBRATION_SCENE := "res://scenes/rhythm/rhythm_calibration.tscn"
const EDITOR_SCENE := "res://scenes/rhythm/rhythm_chart_editor.tscn"
const MAIN_MENU := "res://scenes/menu.tscn"
## Music Lounge's first screen (Oct 18): who leads the band.
const BAND_SELECT_SCENE := "res://scenes/rhythm/rhythm_band_select.tscn"
## (Nov 6) Music Battles: the split-screen battle, and who sits where
## ([{driver, cpu, device}]; device -2 = any controller or the keyboard).
const BATTLE_SCENE := "res://scenes/rhythm/rhythm_battle.tscn"
## (Nov 22, Rauel) The stage picker, before each song and each Music Battle.
const STAGE_SCENE := "res://scenes/rhythm/rhythm_stage_select.tscn"
## The stage the next song plays on (RhythmVenue.LIST id; "" = the last pick).
static var stage_id := ""
## Where the stage picker goes on to (GAME_SCENE or BATTLE_SCENE).
static var after_stage := GAME_SCENE
static var battle_mode := false
static var battle_seats: Array = []
## (Nov 6, Rauel) Music Battles: how many play in all (2-4); the seats nobody
## joins for are computer players.
static var battle_total := 2
## Who's playing, one per person who joined (Players.slots), picked in turn
## on the band screen: [{device, driver, difficulty}]. Empty: one person.
static var people: Array = []


## The people playing: from the join screen, or just you.
static func people_now() -> Array:
	if people.size() > 1:
		return people
	return [{"device": -2, "driver": lead_id, "difficulty": difficulty}]

## Lane colours, left to right (our own palette, not another game's).
const LANE_COLORS: Array[Color] = [
	Color(0.25, 0.82, 1.0),    # cyan
	Color(0.62, 0.45, 1.0),    # violet
	Color(1.0, 0.46, 0.07),    # Pocket Racing orange
	Color(1.0, 0.33, 0.62),    # pink
	Color(0.5, 0.9, 0.36),     # lime
]

## The song to play (a key of Music.TRACKS).
static var song_id := "race"
## Where play starts, in seconds (the charting tool's play-test from the playhead).
static var start_time := 0.0
## An unsaved chart from the charting tool to play-test instead of the file.
static var test_chart: RhythmChart = null
## Where the game's Back / Quit go.
static var return_scene := DEV_SCENE
## Who leads the band (a driver id with performer art; "" = the player's
## driver), picked on the band select screen (Oct 18).
static var lead_id := ""
## Easy, normal or hard (RhythmDifficulty).
static var difficulty := "normal"
## (Nov 5, Rauel) Set Up Playlist: up to PLAYLIST_MAX songs played in a row.
## The song list builds `playlist`; the game plays playlist[playlist_at] and
## offers the next one on its results.
const PLAYLIST_MAX := 5
static var playlist_mode := false
static var playlist: Array = []
static var playlist_at := 0
## Scenes the menu loaded in the background, kept so the play screen finds
## them already loaded (path -> PackedScene; only the latest is kept).
static var preloaded := {}


## Dev builds only: the editor, or an exported build run with `-- --dev`
## (the same rule as the Test Arena in scripts/settings_menu.gd).
static func is_dev() -> bool:
	if "--no-dev" in OS.get_cmdline_user_args():
		return false
	return not OS.has_feature("template") or "--dev" in OS.get_cmdline_user_args()


static func song_ids() -> Array:
	# (The Finale's songs open once Ernesto is beaten: RhythmUnlocks.)
	return MUSIC.TRACKS.keys()


static func audio_path(id: String) -> String:
	return str(MUSIC.TRACKS.get(id, ""))


## "Good Disasters", from the credit line in scripts/music.gd.
static func title(id: String) -> String:
	var credit := str(MUSIC.CREDITS.get(id, ""))
	var a := credit.find("\"")
	var b := credit.rfind("\"")
	if a >= 0 and b > a:
		return credit.substr(a + 1, b - a - 1)
	return id


static func credit(id: String) -> String:
	return str(MUSIC.CREDITS.get(id, ""))


## Stop the menu / race music while the rhythm mode plays its own copy of a
## song. The menu starts its own track again when we go back to it.
static func silence_game_music(tree: SceneTree) -> void:
	var music := tree.root.get_node_or_null("Music")
	if music == null:
		return
	for c in music.get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).bus == "Music":
			(c as AudioStreamPlayer).stop()
	music.set("current", "")


## Load a song for the rhythm mode: our own copy, set not to loop (the
## Music autoload shares the cached stream and loops it).
static func load_song(id: String) -> AudioStream:
	var path := audio_path(id)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var stream := (load(path) as AudioStream).duplicate() as AudioStream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


## "1:05.250"
static func clock_text(t: float, millis := true) -> String:
	var sign := "-" if t < 0.0 else ""
	t = absf(t)
	var m := int(t / 60.0)
	var s := fmod(t, 60.0)
	return sign + ("%d:%06.3f" % [m, s] if millis else "%d:%02d" % [m, int(s)])


## Music Lounge's logo (Rauel's art, Oct 20) at the top left of its screens,
## with the screen's subtitle beside it; the name in text without the picture.
## (Nov 23) A full-screen painted background for a Lounge menu, dimmed so
## the panels read over it.
static func backdrop(parent: Control, path: String, dim := 0.55) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.modulate = Color(dim, dim, dim * 1.05)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


static func lounge_header(parent: Control, subtitle: String) -> void:
	var p := "res://assets/ui/logos/music_lounge_logo_320.png"
	if ResourceLoader.exists(p):
		PRUI.picture(parent, load(p), Rect2(44, 6, 200, 133), false)
		PRUI.label(parent, subtitle, 22, "heavy", PRUI.ORANGE).position = Vector2(256, 104)
	else:
		PRUI.label(parent, "MUSIC LOUNGE", 64, "display", Color.WHITE).position = Vector2(60, 28)
		PRUI.label(parent, subtitle, 22, "heavy", PRUI.ORANGE).position = Vector2(64, 104)


static func set_playlist_mode(on: bool) -> void:
	playlist_mode = on
	playlist = []
	playlist_at = 0


## Back to the Music Lounge's own menu on the main menu.
static func to_lounge_menu(tree: SceneTree) -> void:
	battle_mode = false   # (Music Battles' open songs only count inside it)
	var mm = load("res://scripts/menu.gd")
	mm.set("_open_sub", "music")
	mm.set("back_to_sub", true)
	tree.change_scene_to_file(MAIN_MENU)
