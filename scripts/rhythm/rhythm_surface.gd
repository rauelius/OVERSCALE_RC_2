class_name RhythmSurface
extends RefCounted
## What each song's note highway looks like (Rauel, Oct 16: "option C", the
## song's own track surface). The highway is drawn with the game's own road
## shader (shaders/road.gdshader), so a racing song's highway is that
## track's road: the same style, asphalt tint and kerb colour.
##
## Racing songs: read from assets/rhythm/surfaces.json, which
## tools/rhythm/make_surfaces.py writes from each track scene's main road.
## Everything else (Battlesville, WheelBall, Basher Park, the menus) is
## picked by hand in OTHER below, after each place.

const DATA := "res://assets/rhythm/surfaces.json"

## Road shader styles (see the list at the top of shaders/road.gdshader).
## "pitch" isn't a road style: WheelBall songs get a mown-grass pitch from
## the highway's own shader.
const OTHER := {
	"menu": {"style": 35},                       # indoor raceway
	"bv_menu": {"style": 35},
	# Battlesville arenas
	"bv_rooftop": {"style": 24, "kerb": [1.0, 0.78, 0.1]},     # steel deck, hazard edges
	"bv_missile_site": {"style": 6, "asphalt_tint": [0.85, 0.85, 0.8]},
	"bv_washington_park": {"style": 9},          # grass and dirt
	"bv_trailer_park": {"style": 4},             # packed dirt
	"bv_hartford": {"style": 0, "asphalt_tint": [0.55, 0.6, 0.9]},
	"bv_powder_ridge": {"style": 30, "kerb": [0.2, 0.5, 1.0]},  # groomed snow
	"bv_daffodil": {"style": 9},
	"bv_heitmann": {"style": 25, "kerb": [1.0, 0.78, 0.1]},     # steel grating
	# Basher Park parks
	"bp_airport": {"style": 0, "asphalt_tint": [0.7, 0.72, 0.78], "kerb": [1.0, 0.78, 0.1]},
	"bp_high_school": {"style": 13},             # concrete
	"bp_mall": {"style": 10},                    # mall tile
	"bp_meriden_skatepark": {"style": 13},
	"bp_east_haven": {"style": 14},              # wet sand
	"bp_daffodil": {"style": 9},
	"bp_cheshire_skatepark": {"style": 13},
	"bp_orange": {"style": 6},                   # cracked asphalt
	"bp_twain": {"style": 1},                    # wooden planks
}
const DEFAULT := {"style": 0, "asphalt_tint": [1, 1, 1], "asphalt_gain": 1.0,
	"hazard": [1.0, 0.78, 0.1], "hazard_b": [0.05, 0.05, 0.05], "kerb": [0.92, 0.32, 0.14]}

static var _tracks := {}


## The surface for a song: {"style": int or "pitch", "asphalt_tint": Color,
## "asphalt_gain": float, "hazard": Color, "hazard_b": Color, "kerb": Color}.
static func for_song(song_id: String) -> Dictionary:
	if _tracks.is_empty() and FileAccess.file_exists(DATA):
		var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if typeof(data) == TYPE_DICTIONARY:
			_tracks = data
	var raw: Dictionary = DEFAULT.duplicate()
	if song_id.begins_with("sc_"):
		raw["style"] = "pitch"
		raw["kerb"] = [0.95, 0.95, 0.95]
	elif _tracks.has(song_id):
		raw.merge(_tracks[song_id], true)
	elif OTHER.has(song_id):
		raw.merge(OTHER[song_id], true)
	var out := {}
	for k in raw:
		var v = raw[k]
		if typeof(v) == TYPE_ARRAY and v.size() >= 3:
			out[k] = Color(float(v[0]), float(v[1]), float(v[2]))
		elif k == "style" and typeof(v) != TYPE_STRING:
			out[k] = int(v)
		else:
			out[k] = v
	return out
