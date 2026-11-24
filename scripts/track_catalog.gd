class_name TrackCatalog
extends RefCounted
## Every track in the game, in the order the level select shows them.
## A track whose scene doesn't exist yet shows as "coming soon".
##   id      - also the records/ghost key and the thumbnail name
##   music   - key in Music.TRACKS
##   stars   - difficulty, 1..5
##   laps    - 0 = point-to-point

const TRACKS := [
	{"id": "backyard_canyon", "name": "Backyard Canyon", "place": "A backyard, 1/18 scale",
		"music": "race", "stars": 2, "laps": 3,
		"blurb": "Climb to the balloon crest, pick the main road, the plank high road or the grind cable, then the party zone, the bucket tunnel and the big jump."},
	{"id": "dirt_stadium", "name": "Dirt Stadium", "place": "Indoor RC dirt arena",
		"music": "stadium", "stars": 3, "laps": 3,
		"blurb": "Rollers, tabletops, a mogul field and whoops under the floodlights, finished off by the crossover jump."},
	{"id": "hubbard_park", "name": "Hubbard Park", "place": "Meriden, CT",
		"music": "park", "stars": 4, "laps": 3,
		"blurb": "Up the mountain past boulders, rope bridges and a volcano, round the spiral inside Castle Craig, then launched across the lake."},
	{"id": "cheshire_cliffs", "name": "Cheshire Cliffs", "place": "Cheshire, CT",
		"music": "cheshire", "stars": 5, "laps": 3,
		"blurb": "Ordinary suburbia turns into a severe mountain road: the Sleeping Giant climb, ravine bridges, cliffside switchbacks and the quarry."},
	{"id": "elm_city_spiral", "name": "Elm City Spiral", "place": "New Haven, CT",
		"music": "elm_city", "stars": 5, "laps": 0,
		"blurb": "Point to point from Long Wharf through downtown and up the campus hill, inside, up the parking helix and onto the roof."},
	{"id": "meriden_square", "name": "The Merry Den Mall", "place": "Meriden, CT",
		"music": "mall", "stars": 4, "laps": 3,
		"blurb": "A fading mall: the department store, the concourse, the food court, up the dead escalator and down the service spiral."},
	{"id": "meriden_city_hall", "name": "Meriden City Hall", "place": "Meriden, CT",
		"music": "city_hall", "stars": 4, "laps": 3,
		"blurb": "Through the lobby and up the hollow tower (or across the catwalk), the library, the donut shop and the old cemetery."},
	{"id": "hammonasset_beach", "name": "Hammonasset Beach", "place": "Madison, CT",
		"music": "beach", "stars": 3, "laps": 3,
		"blurb": "Hold the wet sand at the waterline, cross the salt marsh, slalom Meigs Point's boulders and race the boardwalk."},
	{"id": "gillette_castle", "name": "Gillette Castle", "place": "East Haddam, CT",
		"music": "castle", "stars": 5, "laps": 3,
		"blurb": "River road, the castle reveal, a grand hall of hammers and fire, the tower, the conservatory and the old railway tunnel."},
	{"id": "dudleytown", "name": "Dudleytown", "place": "Cornwall, CT",
		"music": "dudleytown", "stars": 5, "laps": 3,
		"blurb": "An abandoned village under the canopy: foundations, a rotting boardwalk, the manor ruins and the flooded cellar. Something is watching."},
	{"id": "jesters_courtyard", "name": "Jester's Courtyard 2001", "place": "Meriden, CT",
		"music": "jester", "stars": 4, "laps": 3,
		"blurb": "A dead family fun center after dark: the arcade, the ball pit, the back lot, a giant pinball machine and the animatronic stage."},
	{"id": "falcon_field", "name": "Falcon Field", "place": "Meriden, CT",
		"music": "falcon", "stars": 5, "laps": 3,
		"blurb": "Off the runway and into the sky: drone to drone on floating decks, through a flying airliner, down to the rooftop."},
	{"id": "i84_waterbury", "name": "I-84 Waterbury", "place": "Waterbury, CT",
		"music": "i84", "stars": 6, "laps": 3,
		"blurb": "The hardest road course: interstate traffic, downtown streets, a crumbling mall, the parking garage and back onto the highway."},
	{"id": "jeremy_swamp_road", "name": "Jeremy Swamp Road", "place": "Southbury, CT",
		"music": "swamp", "stars": 4, "laps": 3,
		"blurb": "A backwoods road the swamp is taking back: rickety bridges, the old mill, flooded stretches and something in the water."},
	{"id": "foxwood_casino", "name": "Wolf Forest Casino", "place": "Mashantucket, CT",
		"music": "casino", "stars": 4, "laps": 3,
		"blurb": "Quiet forest roads into total sensory overload: the casino floor, the bingo hall, the hotel atrium, the roof and the garage."},
	{"id": "mystic_aquarium", "name": "Mythic Bay Aquarium", "place": "Mystic, CT",
		"music": "aquarium", "stars": 3, "laps": 3,
		"blurb": "A flowing scenic run: the coast road, under the tanks, past the belugas and the sea lions, the river walk and the drawbridge."},
	{"id": "wadsworth_museum", "short": "GumsWorth Museum", "name": "GumsWorth Museum of Art", "place": "Hartford, CT",
		"music": "wadsworth", "stars": 4, "laps": 3,
		"blurb": "Marble halls, old masters and the sculpture court, until a door in the modern wing opens onto the void."},
	{"id": "berlin_turnpike", "name": "67 Berlin Turnpike", "place": "Berlin, CT",
		"music": "berlin", "stars": 2, "laps": 3,
		"blurb": "The easy speed course: wide commercial highway, parking lots, roadside attractions and the interchange."},
	{"id": "zen_leaf", "name": "Inda-Zone Shop", "place": "Meriden, CT",
		"music": "zenleaf", "stars": 3, "laps": 3,
		"blurb": "A clean retail store that turns into giant leaf platforms and glowing organic tunnels."},
	{"id": "mw_hospital", "short": "Merry Wall Hospital", "name": "Merry Wall Hospital", "place": "Meriden, CT",
		"music": "hospital", "stars": 5, "laps": 3,
		"blurb": "A deserted hospital coming apart around you: the ER, the corridors, the flooded basement, the service shaft and the fire escape."},
	{"id": "powder_ridge", "name": "Flurry Ridge", "place": "Middlefield, CT",
		"music": "powder", "stars": 4, "laps": 3,
		"blurb": "Downhill momentum and tricks: summit, snow tunnel, half-pipe, terrain park and night skiing."},
	{"id": "intl_silver", "short": "Continental Silver", "name": "Continental Silver Company", "place": "Meriden, CT",
		"music": "silver", "stars": 4, "laps": 3,
		"blurb": "A factory that never stopped: conveyors, the giant presses, the foundry and the polishing wing. Time it right."},
	{"id": "captain_kidd", "short": "Captain Kidd's Lane", "name": "Captain Kidd's Treasure Lane", "place": "Milford, CT",
		"music": "kidd", "stars": 4, "laps": 3,
		"blurb": "Across the tidal causeway to Charles Island: ruins in the woods, the sea cave and a pirate ship. Mind the tide."},
	{"id": "greenwich_pantheon", "name": "Greenwich Pantheon", "place": "Greenwich, CT",
		"music": "pantheon", "stars": 4, "laps": 3,
		"blurb": "Old money at speed: Greenwich Avenue, the backcountry, the polo grounds, the marina and an impossible private rotunda."},
	{"id": "clintons_crossing", "name": "Seagull Crossing", "place": "Clinton, CT",
		"music": "clinton", "stars": 3, "laps": 3,
		"blurb": "A relaxed seaside run: the old town center, the outlets, the harbor and the beach."},
]


static func scene_path(t: Dictionary) -> String:
	return "res://scenes/tracks/%s.tscn" % t.id


static func is_built(t: Dictionary) -> bool:
	return ResourceLoader.exists(scene_path(t))


static func thumbnail(t: Dictionary) -> Texture2D:
	# (Nov 23) The card picture cut from the painting is a .jpg; older ones .png.
	for ext in ["jpg", "png"]:
		var p := "res://assets/ui/tracks/%s.%s" % [t.id, ext]
		if ResourceLoader.exists(p):
			return load(p)
	return null


## (Nov 23, Rauel Q5-Q12) The track's big painted picture (1920 x 1080,
## assets/ui/tracks/big/<id>.jpg) for full-screen backgrounds; the small card
## picture is cut from the same painting by tools/ui/make_track_cards.py.
## Until a track has its painting, the small picture.
static func background(t: Dictionary) -> Texture2D:
	# (Nov 24, Rauel) The full-screen background: the no-logo picture
	# (bg/<id>.jpg, bigger than the screen, panned by PanBackground). The
	# logo picture (big/<id>.jpg) is only for the small cards now.
	for p in ["res://assets/ui/tracks/bg/%s.jpg" % t.get("id", ""), "res://assets/ui/tracks/big/%s.jpg" % t.get("id", "")]:
		if ResourceLoader.exists(p):
			return load(p)
	return thumbnail(t)


static func find(id: String) -> Dictionary:
	for t in TRACKS:
		if t.id == id:
			return t
	return {}


static func laps_text(t: Dictionary) -> String:
	return "Point to point" if int(t.laps) == 0 else "%d laps" % int(t.laps)


## The name on a track card (long names have a shorter one).
static func card_name(t: Dictionary) -> String:
	return String(t.get("short", t.name))


static func stars_text(t: Dictionary) -> String:
	# Out of five; a few tracks are off the scale and get a sixth star.
	return "★".repeat(int(t.stars)) + "☆".repeat(maxi(0, 5 - int(t.stars)))
