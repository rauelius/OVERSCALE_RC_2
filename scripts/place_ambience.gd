class_name PlaceAmbience
extends RefCounted
## Background loops for places that had none of their own (Rauel's field
## recordings, Oct 15), looked up by the level's scene file ("tracks/<id>",
## "basher/<id>"), so a place gets its ambience without rebuilding its scene.
## TrackAmbience (race tracks) and StuntManager (Basher Park) call add_loops().
##
##   "wind"  - the sound TrackAmbience plays instead of wind_loop (race tracks)
##   "loops" - [sound, db]                  everywhere in the level (not 3D)
##             [sound, db, position, unit]  a 3D loop at that spot (world
##                                          position; unit = unit_size, heard
##                                          out to unit * 6 like the builders'
##                                          _sfx_loop)
## Sounds are assets/sfx/<sound>.wav on the Ambience bus. The new loops are
## all -24 LUFS, so db -8 puts a bed at about -32 LUFS, under the engines.

const PLACES := {
	# The park recording (birds, a light breeze) over the tracks' wind.
	"tracks/hubbard_park": {"loops": [["park_loop", -8.0]]},
	"tracks/backyard_canyon": {"loops": [["park_loop", -8.0]]},
	# Wind in the trees instead of the open-air wind, and the woods at dusk.
	"tracks/dudleytown": {"wind": "trees_loop", "loops": [["woods_night_loop", -8.0]]},
	# Shoppers inside the mall (the department store, the concourse, center
	# court, the food court, the upper level); the parking lot stays quiet.
	"tracks/meriden_square": {"loops": [
		["mall_loop", -3.0, Vector3(-151, 4, 12), 14.0],
		["mall_loop", -3.0, Vector3(-90, 6, -72), 14.0],
		["mall_loop", -3.0, Vector3(10, 6, -72), 14.0],
		["mall_loop", -2.0, Vector3(102, 8, -72), 20.0],
		["mall_loop", -2.0, Vector3(195, 5, -82), 18.0],
		["mall_loop", -4.0, Vector3(-20, 18, -150), 16.0],
		["mall_loop", -4.0, Vector3(140, 18, -150), 16.0]]},
	# Parking-garage room tone in the garage climbs (Wolf Forest's garage has
	# its own hum already).
	"tracks/i84_waterbury": {"loops": [["garage_loop", 0.0, Vector3(-216, 6, 228.5), 16.0]]},
	"tracks/elm_city_spiral": {"loops": [
		["garage_loop", 0.0, Vector3(215, 68, -338), 12.0],
		["garage_loop", 0.0, Vector3(215, 92, -338), 12.0]]},
	# Basher Park.
	"basher/mall": {"loops": [["mall_loop", -9.0], ["fountain_loop", -2.0, Vector3(33, 3, -16), 10.0]]},
	"basher/meriden_skatepark": {"loops": [["skatepark_loop", -8.0]]},
	"basher/cheshire_skatepark": {"loops": [["skatepark_loop", -11.0]]},
	"basher/high_school": {"loops": [
		["school_loop", -2.0, Vector3(-32, 10, -73), 18.0],    # the gym
		["school_loop", -4.0, Vector3(33, 5, -62), 8.0],       # the locker hall
		["school_loop", -3.0, Vector3(90, 6, -50), 12.0],      # the cafeteria
		["field_loop", -8.0, Vector3(-10, 6, 150), 40.0]]},    # the field
	"basher/daffodil": {"loops": [["park_loop", -12.0]]},      # Hubbard Park
}


## "tracks/hubbard_park" for res://scenes/tracks/hubbard_park.tscn.
static func key_for(n: Node) -> String:
	var root: Node = n.owner
	if root == null and n.is_inside_tree():
		root = n.get_tree().current_scene
	if root == null or root.scene_file_path == "":
		return ""
	var p := root.scene_file_path
	return p.get_base_dir().get_file() + "/" + p.get_file().get_basename()


## The wind TrackAmbience plays on this track.
static func wind_for(n: Node) -> String:
	return String((PLACES.get(key_for(n), {}) as Dictionary).get("wind", "wind_loop"))


## Adds this level's loops as children of `n` (which must be in the tree).
static func add_loops(n: Node) -> void:
	var loops: Array = (PLACES.get(key_for(n), {}) as Dictionary).get("loops", [])
	for i in loops.size():
		var e: Array = loops[i]
		var stream: AudioStream = load("res://assets/sfx/%s.wav" % e[0])
		if stream == null:
			continue
		var p: Node
		if e.size() >= 4:
			var p3 := AudioStreamPlayer3D.new()
			p3.top_level = true
			p3.position = e[2]
			p3.unit_size = float(e[3])
			p3.max_distance = float(e[3]) * 6.0
			p3.stream = stream
			p3.bus = "Ambience"
			p3.volume_db = float(e[1])
			p = p3
		else:
			var p2 := AudioStreamPlayer.new()
			p2.stream = stream
			p2.bus = "Ambience"
			p2.volume_db = float(e[1])
			p = p2
		p.name = "Place_%s_%d" % [e[0], i]
		n.add_child(p)
		# Copies of one loop start at different points so they never comb.
		if p.is_inside_tree():
			p.call("play", fmod(i * 7.7, maxf(stream.get_length(), 1.0)))
		else:
			p.set("autoplay", true)
