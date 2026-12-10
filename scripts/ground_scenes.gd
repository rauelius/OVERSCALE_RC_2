class_name GroundScenes
## (Dec 10, 2026; RC 2 ground and walls, Rauel's answers Q9/Q13) The scenes
## that get ORC's new ground and wall looks (grass, stone, brick, tufts), and
## the sky each has, which picks its grass ("kloofendal" = the dry grass, the
## others the green; GroundGrain.DARK, the swampy or shady ones, the dark).
##
## ORC keeps this list in its reflection-sky script (ReflSky.SKIES) and asks
## UltraLook.gameplay(scene); RC 2's Ultra is its own, so the list lives here
## as plain data. The metal-and-reflections job will take the same table.
## Racing, Battle, Basher Park, WheelBall as ORC has them, plus Finale and
## the Test Arena (ORC's EXTRA_SCENES), plus RC 2's Basher boss arena (Twain)
## and the editor-only Open World. Menus and cutscenes get nothing.

const SKIES := {
	# Racing
	"res://scenes/tracks/backyard_canyon.tscn": "kloofendal",
	"res://scenes/tracks/berlin_turnpike.tscn": "meadow",
	"res://scenes/tracks/captain_kidd.tscn": "kloofendal",
	"res://scenes/tracks/cheshire_cliffs.tscn": "kloofendal",
	"res://scenes/tracks/clintons_crossing.tscn": "garden",
	"res://scenes/tracks/dirt_stadium.tscn": "kloofendal",
	"res://scenes/tracks/dudleytown.tscn": "meadow",
	"res://scenes/tracks/elm_city_spiral.tscn": "garden",
	"res://scenes/tracks/falcon_field.tscn": "meadow",
	"res://scenes/tracks/foxwood_casino.tscn": "garden",
	"res://scenes/tracks/gillette_castle.tscn": "garden",
	"res://scenes/tracks/greenwich_pantheon.tscn": "garden",
	"res://scenes/tracks/hammonasset_beach.tscn": "kloofendal",
	"res://scenes/tracks/hubbard_park.tscn": "garden",
	"res://scenes/tracks/i84_waterbury.tscn": "meadow",
	"res://scenes/tracks/intl_silver.tscn": "garden",
	"res://scenes/tracks/jeremy_swamp_road.tscn": "meadow",
	"res://scenes/tracks/jesters_courtyard.tscn": "garden",
	"res://scenes/tracks/meriden_city_hall.tscn": "garden",
	"res://scenes/tracks/meriden_square.tscn": "garden",
	"res://scenes/tracks/mw_hospital.tscn": "garden",
	"res://scenes/tracks/mystic_aquarium.tscn": "garden",
	"res://scenes/tracks/powder_ridge.tscn": "meadow",
	"res://scenes/tracks/wadsworth_museum.tscn": "garden",
	"res://scenes/tracks/zen_leaf.tscn": "meadow",
	# Battle
	"res://scenes/battle/daffodil.tscn": "garden",
	"res://scenes/battle/hartford.tscn": "garden",
	"res://scenes/battle/heitmann.tscn": "meadow",
	"res://scenes/battle/missile_site.tscn": "kloofendal",
	"res://scenes/battle/powder_ridge.tscn": "meadow",
	"res://scenes/battle/rooftop.tscn": "garden",
	"res://scenes/battle/trailer_park.tscn": "kloofendal",
	"res://scenes/battle/washington_park.tscn": "garden",
	# Basher Park
	"res://scenes/basher/airport.tscn": "meadow",
	"res://scenes/basher/cheshire_skatepark.tscn": "garden",
	"res://scenes/basher/daffodil.tscn": "garden",
	"res://scenes/basher/east_haven.tscn": "meadow",
	"res://scenes/basher/high_school.tscn": "garden",
	"res://scenes/basher/mall.tscn": "garden",
	"res://scenes/basher/meriden_skatepark.tscn": "garden",
	"res://scenes/basher/orange.tscn": "garden",
	# (RC 2, ground-and-walls Q9/Q13: not in ORC's list) the boss arena, a dusk
	# sky, so the green grass; the editor-only Open World, a plain day sky.
	"res://scenes/basher/twain.tscn": "garden",
	"res://scenes/openworld/ct_world.tscn": "garden",
	# WheelBall
	"res://scenes/soccar/butternut_hollow_park.tscn": "garden",
	"res://scenes/soccar/cresponia_coliseum.tscn": "kloofendal",
	"res://scenes/soccar/east_haven_beaches.tscn": "kloofendal",
	"res://scenes/soccar/meriden_transfer_station.tscn": "kloofendal",
	"res://scenes/soccar/middletown_industrial.tscn": "kloofendal",
	"res://scenes/soccar/mystic_aquarium.tscn": "garden",
	"res://scenes/soccar/neo_canada.tscn": "meadow",
	"res://scenes/soccar/secret_temple.tscn": "kloofendal",
	"res://scenes/soccar/spartans_field.tscn": "meadow",
	"res://scenes/soccar/trinity.tscn": "garden",
	"res://scenes/soccar/vandrek_observatory.tscn": "meadow",
	"res://scenes/soccar/wallingford_farm.tscn": "meadow",
}

const EXTRA_SCENES := ["res://scenes/tracks/finale.tscn", "res://scenes/test_arena.tscn"]


## A scene the new looks dress up (the gameplay scenes).
static func gameplay(scene: String) -> bool:
	return SKIES.has(scene) or scene in EXTRA_SCENES


## The scene's sky name ("" for Finale and the Test Arena, which have none in
## the table: they get the green grass).
static func sky(scene: String) -> String:
	return String(SKIES.get(scene, ""))


## The scene file a WorldEnvironment belongs to. A scene's own node has an
## owner; one built in code (the Open World's) has none, so its parents are
## asked until one is a scene's root.
static func scene_of(we: Node) -> String:
	if we.owner and we.owner.scene_file_path != "":
		return we.owner.scene_file_path
	var n := we
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path
		n = n.get_parent()
	return ""
