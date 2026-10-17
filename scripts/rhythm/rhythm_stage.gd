class_name RhythmStage
extends RefCounted
## Which place a song's footage is filmed in, and loading it (Oct 16, 2026).
##
## Racing songs: their own track (from assets/rhythm/surfaces.json, which
## knows each track's song). Basher Park and menu songs: a racing track
## picked from the song's name (the same one every time). Battlesville and
## WheelBall songs use a racing track too until their arenas get footage
## (job 3).
##
## The track scene loads without its race: the race manager, the player's
## car, ghost, chase camera, HUDs and ambience sounds are taken out before
## it enters the tree, so only the place itself is left.

const STRIP := ["RaceManager", "Car", "Ghost", "ChaseCamera", "HUD", "RaceHUD", "Ambience"]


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
