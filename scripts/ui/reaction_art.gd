class_name ReactionArt
extends RefCounted
## Where each driver's reaction portraits are (Rauel's "Drivers and
## Reactions" sheets, Oct 7). Every sheet holds all the drivers in Roster.ALL
## order (12, and since Oct 29 18: 5 rows), 4 across, in 362 x 362 cells. One state = one sheet.
##
## PORTRAIT is the part of a cell shown inside the HUD frame (it matches the
## frame window's shape). Fine-tune one driver with OVERRIDES:
## {"<driver id>": {"<state>": Vector2(x, y)}} moves that crop (in pixels
## inside the cell).

const DIR := "res://assets/ui/reactions/"
const CELL := 362
const COLUMNS := 4
## Sheet file per state.
const SHEETS := {
	"normal": "normal.jpg",
	"happy": "happy.jpg",
	"hit": "hit.jpg",
	"triple": "triple.jpg",
	"invincible": "invincible.jpg",
	"defeat": "defeat.jpg",
	# (Oct 24, art pack 1: the same 12 drivers in the same places.)
	"talking": "talking.jpg",
	"smug": "smug.jpg",
	"worried": "worried.jpg",
	"angry": "angry.jpg",
	"laughing": "laughing.jpg",
	# (Nov 21, Rauel) Basher Park's trick poses: dramatic hero poses, one
	# sheet each (art session; until they're in, BasherFace uses happy and
	# laughing).
	"pose_1": "pose_1.jpg",
	"pose_2": "pose_2.jpg",
	"pose_3": "pose_3.jpg",
	"pose_4": "pose_4.jpg",
	"pose_5": "pose_5.jpg",
}
const POSES := ["pose_1", "pose_2", "pose_3", "pose_4", "pose_5"]
## (Nov 21, art studio) The square full-body frame (Basher Park): the whole
## 362 cell, head to feet, scaled into FULL_WINDOW (it overlaps the window
## by ~6 px; the mask, cut to that rect, trims it to the window).
const FULL_FRAME := "frame_fullbody.png"
const FULL_MASK := "portrait_mask_fullbody_window.png"
const FULL_FRAME_SIZE := Vector2(1254, 1254)
const FULL_WINDOW := Rect2(228, 225, 797, 785)
## Crop size (same shape as the frame window, 883 x 612) and where it sits
## in the cell for each state (characters stand at different heights).
const PORTRAIT := Vector2(270, 187)
const OFFSET := {
	"normal": Vector2(46, 8),
	"happy": Vector2(46, 0),
	"hit": Vector2(46, 8),
	"triple": Vector2(46, 26),
	"invincible": Vector2(46, 4),
	"defeat": Vector2(46, 40),
	"talking": Vector2(46, 8),
	"smug": Vector2(46, 8),
	"worried": Vector2(46, 8),
	"angry": Vector2(46, 8),
	"laughing": Vector2(46, 8),
}
## (Oct 26) Amelia's bee art: her triple-boost lunge leans right, so the
## crop moves right to keep her face clear of the frame.
## (Oct 29) The new drivers stand lower in their boost cells, so their crops
## move down and right to keep their heads inside the frame. A Vector3 is
## (x, y, crop width): Lucius & Jozi get a wider crop (zoomed out) so both fit.
const OVERRIDES := {
	"amelia": {"triple": Vector2(92, 26)},
	"thenny": {"triple": Vector2(92, 50)},
	"eliza": {"triple": Vector2(80, 30)},
	"shen": {"triple": Vector2(85, 50)},
	"saint_germain": {"triple": Vector2(92, 25)},
	"vice_dean": {"triple": Vector2(92, 35)},
	# (Nov 1) Wilson is drawn with his head at the very top of his cells:
	# his crop starts at the top in every mood (his defeat box showed only
	# his chest).
	"wilson": {
		"normal": Vector2(46, 0), "happy": Vector2(46, 0), "hit": Vector2(46, 0), "triple": Vector2(46, 0),
		"invincible": Vector2(46, 0), "defeat": Vector2(46, 0), "talking": Vector2(46, 0), "smug": Vector2(46, 0),
		"worried": Vector2(46, 0), "angry": Vector2(46, 0), "laughing": Vector2(46, 0),
	},
	# (Nov 11, Rauel: Snakes' head out of the box in one picture) He kneels
	# low in his defeat cell with his head at the very top: that crop starts
	# at the top and zooms out a little.
	"snakes": {"defeat": Vector3(40, 0, 310)},
	# (Nov 27, Rauel: Lucius's head out of the frame when they boost) The
	# triple crop starts at the top of the cell and takes its full width.
	"lucius_jozi": {
		"normal": Vector3(11, 10, 340), "happy": Vector3(11, 0, 340), "hit": Vector3(11, 20, 340),
		"triple": Vector3(16, 0, 346), "invincible": Vector3(11, 0, 340),
		"talking": Vector3(11, 10, 340), "smug": Vector3(11, 10, 340), "worried": Vector3(11, 10, 340),
		"angry": Vector3(11, 10, 340), "laughing": Vector3(11, 10, 340),
	},
	# (Nov 8, Rauel: "Grey, Winona, and Mr. E all have their heads off a
	# little in racing mode.") Mr. E and Grey stand lower in their cells,
	# under a dark band at the top, so their crops move down; Winona is
	# drawn full length and smaller, so hers zoom in on her head and
	# shoulders like everyone else's.
	"winona": {
		"normal": Vector3(58, 0, 205), "happy": Vector3(78, 5, 205), "hit": Vector3(0, 10, 220),
		"triple": Vector3(140, 85, 220), "invincible": Vector3(44, 0, 220), "defeat": Vector3(75, 75, 205),
		"talking": Vector3(78, 0, 205), "smug": Vector3(66, 0, 205), "worried": Vector3(77, 0, 205),
		"angry": Vector3(68, 5, 205), "laughing": Vector3(68, 0, 205),
	},
	"mr_e": {
		"normal": Vector2(46, 45), "happy": Vector2(46, 25), "hit": Vector2(30, 45), "triple": Vector2(70, 30),
		"invincible": Vector2(46, 30), "defeat": Vector2(46, 5), "talking": Vector2(46, 20), "smug": Vector2(46, 25),
		"worried": Vector3(0, 10, 330), "angry": Vector2(46, 30), "laughing": Vector2(46, 35),
	},
	"grey": {
		"normal": Vector2(46, 45), "happy": Vector2(46, 40), "hit": Vector2(46, 45), "triple": Vector2(70, 55),
		"invincible": Vector2(46, 50), "defeat": Vector2(66, 15), "talking": Vector2(46, 45), "smug": Vector2(46, 35),
		"worried": Vector2(46, 45), "angry": Vector2(46, 55), "laughing": Vector2(46, 45),
	},
}
## The HUD frame and the window inside it (frame pixels).
const FRAME := "frame.png"
const FRAME_SIZE := Vector2(1448, 1086)
const WINDOW := Rect2(193, 186, 883, 612)
const MASK := "portrait_mask.png"

static var _cache := {}


## (Nov 21) A sheet that's actually in the game (the poses may not be yet).
static func has_sheet(state: String) -> bool:
	return SHEETS.has(state) and ResourceLoader.exists(DIR + str(SHEETS[state]))


static func sheet(state: String) -> Texture2D:
	if not _cache.has(state):
		_cache[state] = load(DIR + str(SHEETS.get(state, SHEETS["normal"])))
	return _cache[state]


## The driver's whole cell on a sheet (pixels).
static func cell(driver_id: String, state: String) -> Rect2:
	var i := maxi(index_of(driver_id), 0)
	return Rect2((i % COLUMNS) * CELL, (i / COLUMNS) * CELL, CELL, CELL)


## The part of the cell shown in the HUD portrait (pixels).
static func portrait(driver_id: String, state: String) -> Rect2:
	var c := cell(driver_id, state)
	var off: Vector2 = OFFSET.get(state, OFFSET["normal"])
	var size := PORTRAIT
	var per: Dictionary = OVERRIDES.get(driver_id, {})
	var o = per.get(state, off)
	if o is Vector3:
		off = Vector2(o.x, o.y)
		size = PORTRAIT * (o.z / PORTRAIT.x)
	else:
		off = o
	return Rect2(c.position + off, size)


## The whole cell as its own texture (results screen: the defeat pose).
static func full(driver_id: String, state: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet(state)
	t.region = cell(driver_id, state)
	return t


static func index_of(driver_id: String) -> int:
	return Roster.art_index(driver_id)   # (Oct 29: the sheets hold Roster.ALL, 18, 4 across)
