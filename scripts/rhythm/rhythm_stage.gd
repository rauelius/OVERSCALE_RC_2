class_name RhythmStage
extends RefCounted
## Which place a song's footage is filmed in, and loading it (Oct 16, 2026).
##
## Racing songs: their own track (from assets/rhythm/surfaces.json, which
## knows each track's song). Basher Park and menu songs: a racing track
## picked from the song's name (the same one every time). WheelBall songs:
## a recorded match in Trinity Stadium (Oct 17: scenes/rhythm/
## record_wheelball.tscn, Rauel playing or the AI), when there is one.
## Battlesville songs (bv_<arena id>): a recorded AI battle in that arena
## (tools/rhythm/record_battle.gd), when it's in this build; bv_menu gets
## one of them.
##
## The track scene loads without its race: the race manager, the player's
## car, ghost, chase camera, HUDs and ambience sounds are taken out before
## it enters the tree, so only the place itself is left.

const STRIP := ["RaceManager", "Car", "Ghost", "ChaseCamera", "HUD", "RaceHUD", "Ambience"]
## WheelBall: recorded matches (assets/rhythm/footage/wheelball_*.footage,
## next to the tracks' so the exports already take them; no track is called
## that) and the arena they're played back in (without its match manager,
## which would start a real match).
const WHEELBALL_PREFIX := "wheelball_"
const WHEELBALL_ARENA := "res://scenes/soccar/trinity.tscn"


## Tracks that have recorded footage and are in this build, sorted.
static func tracks_with_footage() -> Array:
	var out := []
	if DirAccess.dir_exists_absolute(RhythmFootage.DIR):
		for f in DirAccess.get_files_at(RhythmFootage.DIR):
			# (Only tracks in this build: the Demo leaves most of them out.)
			if f.ends_with(".footage") and ResourceLoader.exists("res://scenes/tracks/%s.tscn" % f.get_basename()):
				out.append(f.get_basename())
	out.sort()
	return out


## The track to film a song on, or "" if there's no footage at all.
static func track_for(song_id: String) -> String:
	var have := tracks_with_footage()
	if have.is_empty():
		return ""
	var own := str(RhythmSurface.for_song(song_id).get("from", ""))
	if own != "" and own in have:
		return own
	return str(have[absi(song_id.hash()) % have.size()])


## The track scene with its race taken out (null if it won't load).
static func load_world(track_id: String) -> Node3D:
	var path := "res://scenes/tracks/%s.tscn" % track_id
	if not ResourceLoader.exists(path):
		return null
	var world := (load(path) as PackedScene).instantiate() as Node3D
	for n in STRIP:
		var node := world.get_node_or_null(n)
		if node:
			world.remove_child(node)
			node.free()
	return world


## Recorded WheelBall matches in this build, sorted (paths). Matches
## played by a person come first: the AI-only ones (wheelball_ai_*) are
## used only when there are none.
static func wheelball_matches() -> Array:
	var out := []
	var ai := []
	if DirAccess.dir_exists_absolute(RhythmFootage.DIR) and ResourceLoader.exists(WHEELBALL_ARENA):
		for f in DirAccess.get_files_at(RhythmFootage.DIR):
			if f.begins_with(WHEELBALL_PREFIX) and f.ends_with(".footage"):
				(ai if f.begins_with(WHEELBALL_PREFIX + "ai_") else out).append(RhythmFootage.DIR + f)
	out.sort()
	ai.sort()
	return out if not out.is_empty() else ai


## The recorded match for a WheelBall song ("" if it isn't one, or there's
## none): the same one every time for a song.
static func wheelball_match_for(song_id: String) -> String:
	if not song_id.begins_with("sc_"):
		return ""
	var have := wheelball_matches()
	if have.is_empty():
		return ""
	return str(have[absi(song_id.hash()) % have.size()])


## Trinity Stadium without its match (null if it won't load). The goals'
## rounded insides and the upper goals are built here, as the match manager
## builds them when a real match starts.
static func load_wheelball_arena() -> Node3D:
	if not ResourceLoader.exists(WHEELBALL_ARENA):
		return null
	var world := (load(WHEELBALL_ARENA) as PackedScene).instantiate() as Node3D
	var m := world.get_node_or_null("SocManager")
	if m:
		world.remove_child(m)
		m.free()
	SocField.add_goal_transitions(world)
	SocField.round_goal_interiors(world)
	SocField.add_upper_goals(world)
	return world


## Battlesville: recorded battles (assets/rhythm/footage/battle_<arena
## id>.footage) whose arena is in this build (the Demo has two), sorted
## (arena ids).
static func battle_arenas() -> Array:
	var out := []
	if DirAccess.dir_exists_absolute(RhythmFootage.DIR):
		for f in DirAccess.get_files_at(RhythmFootage.DIR):
			if f.begins_with("battle_") and f.ends_with(".footage"):
				var id := f.get_basename().trim_prefix("battle_")
				if ResourceLoader.exists("res://scenes/battle/%s.tscn" % id):
					out.append(id)
	out.sort()
	return out


## The arena whose recorded battle films a Battlesville song ("" if it
## isn't one, or there's none): its own, else one picked by its name.
static func battle_arena_for(song_id: String) -> String:
	if not song_id.begins_with("bv_"):
		return ""
	var have := battle_arenas()
	if have.is_empty():
		return ""
	var own := song_id.trim_prefix("bv_")
	if own in have:
		return own
	return str(have[absi(song_id.hash()) % have.size()])


## A Battlesville arena without its battle (no cars, HUD, camera or music).
static func load_battle_arena(arena_id: String) -> Node3D:
	var path := "res://scenes/battle/%s.tscn" % arena_id
	if not ResourceLoader.exists(path):
		return null
	var world := (load(path) as PackedScene).instantiate() as Node3D
	var m := world.get_node_or_null("BattleManager")
	if m:
		world.remove_child(m)
		m.free()
	return world
