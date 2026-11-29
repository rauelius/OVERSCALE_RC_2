class_name RhythmUnlocks
extends RefCounted
## Which Music Mode songs the player has unlocked (Rauel, Oct 17, 2026).
## The mode stays hidden (no main-menu or Settings button) until the first
## one; each song unlocks by beating its level:
## - a racing song: finish (any place) the Grand Prix cup its track is in
##   (GrandPrix.best_rank, user://grand_prix.cfg);
## - a Battlesville song: win a battle in its arena (BattleManager.progress,
##   user://battlesville.json) or beat its Connecticut Tour level
##   (CTTour.record); the Battlesville menu song: any of those;
## - a Basher Park song: find S-C-A-L-E in its park, in Free Play
##   (StuntManager.progress) or by any driver in the Career
##   (user://basher_career.json);
## - a boss's song (Nov 3): beat that boss (Music.beaten: Racing's cup
##   bosses and Battlesville's in their story or tour; T-Henny and Vice Dean
##   by banking the target score at Meriden Skatepark / Cheshire Circuit);
## - a WheelBall song: win a match in its arena (SocManager.progress,
##   user://wheelball.json). The arenas not built yet (every WheelBall
##   song but VIM Stadium's): any WheelBall win (Claude's call, Oct 17,
##   so they aren't locked for good; Rauel can change it);
## - the main menu song: with the mode itself.
## It only reads the other modes' saves; it writes nothing. In the Demo only
## its own levels can be beaten, so only their songs unlock.
## Dev runs (the editor, or `-- --dev`) can play every song; the menu still
## marks the locked ones.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
## (The arena and park lists are read from the select screens' scripts when
## needed, not preloaded: those scripts need the Music autoload.)
const BATTLE_SELECT := "res://scripts/battle/battle_select.gd"
const MUSIC := preload("res://scripts/music.gd")   # (Nov 3: the bosses' songs)
const BASHER_SELECT := "res://scripts/stunt/basher_select.gd"


## Whether the mode shows at all: something's unlocked (or a dev run).
## (Nov 10) The Finale's songs: their own page, open once Ernesto's beaten.
const FINALE_SONGS := ["finale", "true_shift"]
## (Nov 20, Rauel Q35) The "Preparing graphics" loop: in the Lounge, opening like the menu song.
const PREP_SONG := "all_roads_back_home"
## (Nov 21, Rauel) The modes' menu songs: in the Lounge, opening like the
## menu song, in every build.
const THEMES := ["theme_racing", "theme_basher", "theme_wheelball", "theme_battlesville", "theme_lounge"]


static func mode_open() -> bool:
	return RhythmSession.is_dev() or Edition.dev_unlocked() or mode_open_without_menu()   # (Nov 17: the developer unlock opens it; the dev tools stay off)


## (Nov 28, Rauel Q40) Each mode's credits song: once its credits have played.
const CREDITS_SONGS := {"credits_racing": "racing", "credits_battlesville": "battle", "credits_basher": "basher", "credits_wheelball": "soccar"}


static func unlocked(song_id: String) -> bool:
	if CREDITS_SONGS.has(song_id):
		return ModeCredits.ever_seen(str(CREDITS_SONGS[song_id]))
	# (Nov 6, Rauel) Music Battles: the Initiate Cup's songs and the menu song
	# are open from the start; the rest unlock as usual.
	if RhythmSession.battle_mode and initiate_song(song_id):
		return true
	# (Nov 3) A boss's song: once that boss is beaten (Music.beaten).
	if song_id.begins_with("boss_"):
		return MUSIC.beaten(song_id.trim_prefix("boss_"), false)
	# (Nov 10, Rauel) The Finale's race song and the True Credits' song: once
	# Ernesto is beaten.
	if song_id in FINALE_SONGS:
		return Finale.beaten()
	if song_id == "menu" or song_id == PREP_SONG or song_id in THEMES:
		return mode_open_without_menu()
	if song_id == "bv_menu":
		for a in load(BATTLE_SELECT).ARENAS:
			if _battle_won(str(a.id)):
				return true
		return false
	if song_id.begins_with("bv_"):
		return _battle_won(song_id.trim_prefix("bv_"))
	if song_id.begins_with("bp_"):
		return _letters_found(song_id.trim_prefix("bp_"))
	if song_id.begins_with("sc_"):
		var arena := song_id.trim_prefix("sc_")
		if _wheelball_arena_built(arena):
			return int(SocManager.progress(arena).get("wins", 0)) > 0
		return _any_wheelball_win()
	var cup := cup_of(song_id)
	return cup >= 0 and GrandPrix.best_rank(cup) > 0


## Playable now: unlocked, or any song in a dev run.
## A song on the Initiate Cup's page: its racing songs and the menu song
## (not a boss's song).
static func initiate_song(song_id: String) -> bool:
	if song_id == "menu":
		return true
	if song_id.begins_with("boss_") or song_id.begins_with("bv_") or song_id.begins_with("sc_"):
		return false
	var from := str(RhythmSurface.for_song(song_id).get("from", ""))
	return from != "" and (GrandPrix.CUPS[0].tracks as Array).has(from)


static func playable(song_id: String) -> bool:
	return RhythmSession.is_dev() or Edition.dev_unlocked() or unlocked(song_id)   # (Nov 17)


## Whether a song's level is in this build (the Demo has only some): songs
## that can't be unlocked here aren't listed at all.
static func in_build(song_id: String) -> bool:
	if CREDITS_SONGS.has(song_id):
		return true
	if song_id in FINALE_SONGS:
		return ResourceLoader.exists(RhythmSession.audio_path(song_id))   # (not in the Demo)
	# (Nov 3) A boss's song: when the build has it (the Demo leaves some out).
	if song_id.begins_with("boss_"):
		return ResourceLoader.exists(RhythmSession.audio_path(song_id))
	if song_id == "menu" or song_id == "bv_menu" or song_id == PREP_SONG or song_id in THEMES:
		return true
	if song_id.begins_with("bv_"):
		var id := song_id.trim_prefix("bv_")
		return Edition.level_allowed("battle", id) and ResourceLoader.exists("res://scenes/battle/%s.tscn" % id)
	if song_id.begins_with("bp_"):
		var id := song_id.trim_prefix("bp_")
		return Edition.level_allowed("basher", id) and ResourceLoader.exists("res://scenes/basher/%s.tscn" % id)
	if song_id.begins_with("sc_"):
		var arena := song_id.trim_prefix("sc_")
		return not Edition.is_demo() or Edition.level_allowed("soccar", arena)
	var cup := cup_of(song_id)
	return cup >= 0 and Edition.cup_allowed(str(GrandPrix.CUPS[cup].id))


## How to unlock a song, for the menu ("" once it's unlocked).
static func how(song_id: String) -> String:
	if unlocked(song_id):
		return ""
	if CREDITS_SONGS.has(song_id):
		return "Finish %s's story" % {"racing": "Racing", "battle": "BattlesVille", "basher": "the Basher Park", "soccar": "WheelBall"}[CREDITS_SONGS[song_id]]
	if song_id.begins_with("boss_"):
		var boss := song_id.trim_prefix("boss_")
		var lvl: String = MUSIC.level_of(boss)
		var who := Roster.full_name(Roster.driver(boss))
		if lvl.begins_with("bp_"):
			return "Bank the target score in %s" % _park_name(lvl.trim_prefix("bp_"))
		if lvl.begins_with("bv_"):
			return "Beat %s in Battlesville" % who
		return "Beat %s in Racing's Story Mode" % who
	if song_id in FINALE_SONGS:
		return "Beat Ernesto in the Finale"
	if song_id == "menu" or song_id == PREP_SONG or song_id in THEMES:
		return "Unlock any other song"
	if song_id == "bv_menu":
		return "Win any Battlesville battle"
	if song_id.begins_with("bv_"):
		return "Win a Battlesville battle in %s" % _arena_name(song_id.trim_prefix("bv_"))
	if song_id.begins_with("bp_"):
		return "Find S-C-A-L-E in %s" % _park_name(song_id.trim_prefix("bp_"))
	if song_id.begins_with("sc_"):
		return "Win a WheelBall match"
	var cup := cup_of(song_id)
	if cup >= 0:
		return "Finish the %s in Grand Prix" % str(GrandPrix.CUPS[cup].name)
	return "Not available yet"


## The Grand Prix cup (index in GrandPrix.CUPS) with a racing song's track,
## or -1.
static func cup_of(song_id: String) -> int:
	var track := str(RhythmSurface.for_song(song_id).get("from", ""))
	if track == "":
		return -1
	for i in GrandPrix.CUPS.size():
		if track in GrandPrix.CUPS[i].tracks:
			return i
	return -1


# --- The other modes' saves (read only) -------------------------------------------

## Something besides the menu song (and the Preparing graphics loop, which
## opens the same way) is unlocked.
static func mode_open_without_menu() -> bool:
	for id in RhythmSession.song_ids():
		if id != "menu" and id != PREP_SONG and not (id in THEMES) and unlocked(str(id)):
			return true
	return false


static func _battle_won(arena: String) -> bool:
	if int(BattleManager.progress(arena).get("wins", 0)) > 0:
		return true
	return bool(CTTour.record(arena).get("done", false))


static func _letters_found(park: String) -> bool:
	return basher_goal(park, "letters")


## A Basher Park goal done in `park`, in Free Play or anyone's Career
## ("letters": S-C-A-L-E; "score": the park's target score banked).
static func basher_goal(park: String, goal: String) -> bool:
	var free: Dictionary = StuntManager.progress(park).get("goals", {})
	if bool(free.get(goal, false)):
		return true
	for driver in BasherCareer.data():
		var rec = BasherCareer.data()[driver]
		if rec is Dictionary:
			var p: Dictionary = (rec as Dictionary).get("parks", {}).get(park, {})
			var g: Dictionary = p.get("goals", {})
			# (A Career run's score goal is its first tier, "score1".)
			if bool(g.get(goal, false)) or (goal == "score" and bool(g.get("score1", false))):
				return true
	return false


## WheelBall arenas that exist (soccar_select.gd's ARENAS with a scene;
## not read from there: that script needs the menu's autoloads). Add an
## arena here when it's built, and its song unlocks by winning in it.
const WHEELBALL_BUILT := ["trinity_stadium"]


static func _wheelball_arena_built(arena: String) -> bool:
	return arena in WHEELBALL_BUILT


static func _any_wheelball_win() -> bool:
	for k in SocManager._load_all():
		if int(SocManager.progress(str(k)).get("wins", 0)) > 0:
			return true
	return false


static func _arena_name(id: String) -> String:
	for a in load(BATTLE_SELECT).ARENAS:
		if str(a.id) == id:
			return str(a.name)
	return id.capitalize()


static func _park_name(id: String) -> String:
	for l in load(BASHER_SELECT).LEVELS:
		if str(l.id) == id:
			return str(l.name)
	return id.capitalize()
