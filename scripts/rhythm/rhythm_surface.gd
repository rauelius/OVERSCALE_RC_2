class_name RhythmSurface
extends RefCounted
## What each song's note highway looks like. Oct 16, first "option C" (the
## song's own track surface, drawn with the road shader); later the same day
## Rauel found that too busy, so now the neck is calm and dark with only a
## faint tint from the song's place (TINTS, by the track's road style), or a
## picture from assets/rhythm/highways/ if there is one.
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
	"all_roads_back_home": {"style": 35},        # (Nov 20: the Preparing graphics loop)
	"theme_racing": {"style": 35},
	"credits_racing": {"style": 35},         # (Nov 28: the modes' credits songs)
	"credits_battlesville": {"style": 35},
	"credits_basher": {"style": 35},
	"credits_wheelball": {"style": 35},               # (Nov 21: the modes' menu songs)
	"theme_basher": {"style": 35},
	"theme_wheelball": {"style": 35},
	"theme_battlesville": {"style": 35},
	"theme_lounge": {"style": 35},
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
const DEFAULT := {"style": 0}
const IMAGE_DIR := "res://assets/rhythm/highways/"
## The highway's faint tint by surface (Oct 16 redesign: a hint of the
## place, not the road itself).
const TINTS := {
	"asphalt": Color(0.5, 0.52, 0.6), "dirt": Color(0.62, 0.4, 0.22), "sand": Color(0.66, 0.55, 0.33),
	"snow": Color(0.5, 0.66, 0.85), "wood": Color(0.6, 0.4, 0.22), "steel": Color(0.45, 0.5, 0.6),
	"grass": Color(0.3, 0.62, 0.28), "carpet": Color(0.65, 0.2, 0.28), "cosmic": Color(0.55, 0.32, 0.85),
	"pinball": Color(0.8, 0.3, 0.65), "tile": Color(0.62, 0.62, 0.66), "stone": Color(0.55, 0.52, 0.48),
	"water": Color(0.25, 0.58, 0.7),
}


## Which tint family a road shader style belongs to.
static func family(style) -> String:
	if str(style) == "pitch":
		return "grass"
	match int(style):
		4, 5, 7, 9, 16: return "dirt"
		14, 15, 19, 20: return "sand"
		30, 31, 32: return "snow"
		1, 3: return "wood"
		17, 24, 25, 33: return "steel"
		29: return "grass"
		12, 23, 26: return "carpet"
		28: return "cosmic"
		22: return "pinball"
		10, 11, 34: return "tile"
		8: return "stone"
		18, 27: return "water"
	return "asphalt"


## A picture to use as a song's highway: assets/rhythm/highways/<song id>.png,
## else default.png, else null (the plain neck).
static func highway_image(song_id: String) -> Texture2D:
	for name in [song_id, "default"]:
		var p: String = IMAGE_DIR + str(name) + ".png"
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	return null


static var _tracks := {}


## The highway look for a song: {"style": road style or "pitch", "family":
## tint family, "tint": Color, "image": Texture2D or null, "from": track id
## for racing songs}.
static func for_song(song_id: String) -> Dictionary:
	if _tracks.is_empty() and FileAccess.file_exists(DATA):
		var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if typeof(data) == TYPE_DICTIONARY:
			_tracks = data
	var out: Dictionary = DEFAULT.duplicate()
	if song_id.begins_with("sc_"):
		out["style"] = "pitch"
	elif _tracks.has(song_id):
		out["style"] = int(_tracks[song_id].get("style", 0))
		out["from"] = str(_tracks[song_id].get("from", ""))
	elif OTHER.has(song_id):
		out["style"] = int(OTHER[song_id].get("style", 0))
	out["family"] = family(out.style)
	out["tint"] = TINTS[out.family]
	out["image"] = highway_image(song_id)
	return out
