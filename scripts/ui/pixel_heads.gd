class_name PixelHeads
extends RefCounted
## (Nov 23, Rauel: the save screen, Q22-Q29) The cast's pixel sprites
## (assets/pixel/<id>.png, PixelData) cut into pieces for the save screen:
## a head for each (from their idle stance), and single pose frames from the
## moves they already have.

const DATA := preload("res://scripts/ui/pixel_data.gd")
## (Q23) Everyone with a pixel sprite: the drivers in roster order, then Rob-E.
const EXTRA := ["rob_e"]
## The moves the cube faces pick their poses from (those a character has).
const POSES := ["victory", "victory_2", "victory_dance", "jump", "talk", "idle",
	"good_sport_thumbs", "good_sport_clap", "dance_spin", "dance_jump",
	"dance_signature", "dance_freeze", "guitar_win", "mic_win", "bass_win",
	"drums_win", "guitar_solo", "mic_sing", "run", "walk"]

static var _sheets := {}
static var _heads := {}


static func ids() -> Array:
	var out := []
	# (Nov 27, Rauel: "the entire cast should be available as pixel-art heads"
	# on a new machine too: everyone, unlocked or not, not just the drivers
	# this save has.)
	for d in Roster.ALL:
		# (The Demo leaves some art out: only heads it has.)
		if DATA.DATA.has(str(d.id)) and ResourceLoader.exists("res://assets/pixel/%s.png" % d.id):
			out.append(str(d.id))
	for e in EXTRA:
		if DATA.DATA.has(e):
			out.append(e)
	return out


static func name_of(id: String) -> String:
	if id == "rob_e":
		return "Rob-E"
	var d: Dictionary = Roster.driver(id)
	return Roster.full_name(d) if not d.is_empty() else id


static func _sheet(id: String) -> Image:
	if not _sheets.has(id):
		var p := "res://assets/pixel/%s.png" % id
		var img: Image = null
		if ResourceLoader.exists(p):
			img = (load(p) as Texture2D).get_image()
			if img:
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
		_sheets[id] = img
	return _sheets[id]


## One frame (CELL x CELL) of a move.
static func frame(id: String, move: String, k := 0) -> Image:
	var img := _sheet(id)
	var md: Dictionary = DATA.DATA.get(id, {}).get(move, {})
	if img == null or md.is_empty():
		return null
	var i := int(md.start) + clampi(k, 0, int(md.frames) - 1)
	var c := DATA.CELL
	return img.get_region(Rect2i((i % DATA.COLS) * c, (i / DATA.COLS) * c, c, c))


## A random pose frame from the moves `id` has.
static func pose(id: String, rng: RandomNumberGenerator) -> Image:
	var have := []
	for m in POSES:
		if DATA.DATA.get(id, {}).has(m):
			have.append(m)
	if have.is_empty():
		return frame(id, "idle")
	var m: String = have[rng.randi() % have.size()]
	var md: Dictionary = DATA.DATA[id][m]
	return frame(id, m, rng.randi() % int(md.frames))


## (Q22) The character's head: a square around the top of their idle
## stance (both heads for Lucius & Jozi), as a crisp texture.
static func head(id: String) -> Texture2D:
	if _heads.has(id):
		return _heads[id]
	var f := frame(id, "idle")
	var tex: Texture2D = null
	if f:
		var bb := f.get_used_rect()
		var band := 19 if id != "rob_e" else 24
		var x0 := 999
		var x1 := -1
		for y in range(bb.position.y, mini(bb.position.y + band, bb.end.y)):
			for x in range(bb.position.x, bb.end.x):
				if f.get_pixel(x, y).a > 0.5:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
		if x1 >= x0:
			var side := maxi(x1 - x0 + 3, band + 1)
			var cx := (x0 + x1 + 1) / 2
			var r := Rect2i(cx - side / 2, bb.position.y - 1, side, side)
			var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
			out.blit_rect(f, r, Vector2i.ZERO)
			tex = ImageTexture.create_from_image(out)
	_heads[id] = tex
	return tex
