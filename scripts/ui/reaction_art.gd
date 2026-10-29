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
}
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
const OVERRIDES := {"amelia": {"triple": Vector2(92, 26)}}
## The HUD frame and the window inside it (frame pixels).
const FRAME := "frame.png"
const FRAME_SIZE := Vector2(1448, 1086)
const WINDOW := Rect2(193, 186, 883, 612)
const MASK := "portrait_mask.png"

static var _cache := {}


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
	var per: Dictionary = OVERRIDES.get(driver_id, {})
	off = per.get(state, off)
	return Rect2(c.position + off, PORTRAIT)


## The whole cell as its own texture (results screen: the defeat pose).
static func full(driver_id: String, state: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet(state)
	t.region = cell(driver_id, state)
	return t


static func index_of(driver_id: String) -> int:
	return Roster.art_index(driver_id)   # (Oct 29: the sheets hold Roster.ALL, 18, 4 across)
