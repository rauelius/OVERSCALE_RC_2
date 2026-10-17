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
	return build_world({"kind": "track", "id": track_id, "scene": "res://scenes/tracks/%s.tscn" % track_id})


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
	return build_world({"kind": "wheelball", "id": "trinity", "scene": WHEELBALL_ARENA})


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
	return build_world({"kind": "battle", "id": arena_id, "scene": "res://scenes/battle/%s.tscn" % arena_id})


# --- One place per song (Oct 17: the menu loads it in the background) -------

## Where a song's footage is filmed: {"kind": "wheelball" / "battle" /
## "track", "id", "scene": the scene's path, "footage": the recording's
## path}, or {} for none (a plain backdrop).
static func place_for(song_id: String) -> Dictionary:
	var m := wheelball_match_for(song_id)
	if m != "":
		return {"kind": "wheelball", "id": "trinity", "scene": WHEELBALL_ARENA, "footage": m}
	var a := battle_arena_for(song_id)
	if a != "":
		return {"kind": "battle", "id": a, "scene": "res://scenes/battle/%s.tscn" % a, "footage": RhythmFootage.DIR + "battle_" + a + ".footage"}
	var t := track_for(song_id)
	if t != "":
		return {"kind": "track", "id": t, "scene": "res://scenes/tracks/%s.tscn" % t, "footage": RhythmFootage.path_for(t)}
	return {}


## The place's scene, without its race / match / battle. `packed`: the
## scene if it's already loaded (else it's loaded now).
static func build_world(place: Dictionary, packed: PackedScene = null) -> Node3D:
	if place.is_empty():
		return null
	if packed == null:
		if not ResourceLoader.exists(str(place.scene)):
			return null
		packed = load(str(place.scene)) as PackedScene
	var world := packed.instantiate() as Node3D
	match str(place.kind):
		"wheelball":
			_strip(world, ["SocManager"])
			SocField.add_goal_transitions(world)
			SocField.round_goal_interiors(world)
			SocField.add_upper_goals(world)
		"battle":
			_strip(world, ["BattleManager"])
		_:
			_strip(world, STRIP)
	return world


## The camera director for a place's footage.
static func make_coverage(place: Dictionary) -> RhythmCoverage:
	match str(place.get("kind", "")):
		"wheelball":
			return RhythmBallCoverage.new()
		"battle":
			return RhythmBattleCoverage.new()
	return RhythmCoverage.new()


static func _strip(world: Node, names: Array) -> void:
	for n in names:
		var node := world.get_node_or_null(str(n))
		if node:
			world.remove_child(node)
			node.free()
