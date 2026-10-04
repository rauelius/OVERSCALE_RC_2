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
	{"id": "meriden_square", "name": "Meriden Square", "place": "Meriden, CT",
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
]


static func scene_path(t: Dictionary) -> String:
	return "res://scenes/tracks/%s.tscn" % t.id


static func is_built(t: Dictionary) -> bool:
	return ResourceLoader.exists(scene_path(t))


static func thumbnail(t: Dictionary) -> Texture2D:
	var p := "res://assets/ui/tracks/%s.png" % t.id
	return load(p) if ResourceLoader.exists(p) else null


static func find(id: String) -> Dictionary:
	for t in TRACKS:
		if t.id == id:
			return t
	return {}


static func laps_text(t: Dictionary) -> String:
	return "Point to point" if int(t.laps) == 0 else "%d laps" % int(t.laps)


static func stars_text(t: Dictionary) -> String:
	return "★".repeat(int(t.stars)) + "☆".repeat(5 - int(t.stars))
