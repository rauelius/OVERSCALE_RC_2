class_name RaceDifficulty
extends RefCounted
## (Nov 18, Rauel's Phase 4) Race difficulty for Story racing, Grand Prix and
## Arcade. Picked before each cup / race (DifficultyPicker), remembered,
## locked for the whole cup. AI only: the player's car, item odds and
## records are the same on all three.
##   EZPZ          the AI exactly as before.
##   TUFF-E        the AI stay in a pack near you, use items smarter, drift,
##                 take short cuts and trick more.
##   FREAKIN HARD  the others race as on Tuff-E; one rival races like Ernesto
##                 in the Finale (a few car lengths ahead or right behind you,
##                 catch-up capped on the last stretch) and aims its items at
##                 you. GP / Story cups: the nemesis (and Story's boss);
##                 Arcade: a random AI driver. Marked: a red tag over the
##                 car, a red ring on the minimap.
## The Finale and online races ignore it (online: the host picks, later).

const EZPZ := 0
const TUFF_E := 1
const FREAKIN := 2
const NAMES := ["EZPZ", "TUFF-E", "FREAKIN HARD"]
const BLURBS := ["Chill race", "They fight back", "A rival is out for you"]
const COLORS := [Color(0.25, 0.6, 1.0), Color(1.0, 0.55, 0.12), Color(0.95, 0.18, 0.15)]
const FILE := "user://difficulty.cfg"
## (Nov 27, Rauel) The most honeycombs a car can hold, by difficulty: each
## is still +1% top speed (EZPZ +10%, TUFF-E +25%, FREAKIN HARD +50%), for
## everyone in the race, the AI included. Online: the host's pick.
const COMB_CAPS := [10, 25, 50]

static var _level := -1
## Set before a scene change to the picker scene: what to do once picked.
static var pending := Callable()


## (Nov 23) A level for one race that isn't saved (-1: none): the
## Penultimate Challenge is always FREAKIN HARD.
static var forced := -1


static func level() -> int:
	if forced >= 0:
		return forced
	if _level < 0:
		var cfg := ConfigFile.new()
		cfg.load(FILE)
		_level = clampi(int(cfg.get_value("race", "level", EZPZ)), EZPZ, FREAKIN)
	return _level


static func set_level(v: int) -> void:
	_level = clampi(v, EZPZ, FREAKIN)
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("race", "level", _level)
	cfg.save(FILE)


static func label() -> String:
	return NAMES[level()]


## Open the picker scene, then run `then` (it changes the scene itself).
static func pick_then(tree: SceneTree, then: Callable) -> void:
	pending = then
	tree.change_scene_to_file("res://scenes/difficulty_select.tscn")
