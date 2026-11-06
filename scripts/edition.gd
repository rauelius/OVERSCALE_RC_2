class_name Edition
extends RefCounted
## Which build this is: the Early Access game (everything) or the free Demo.
## The Demo is exported with the "demo" feature tag (export preset
## "Windows Demo"); `-- --demo` previews it from the editor.
##
## Demo content (Rauel, Oct 12): the first Grand Prix (Initiate Cup) and its
## five tracks, the first two Battlesville arenas, the first two Basher
## Parks, and Soc-Car's one arena. Everything else shows on the select
## screens, darkened, with a FULL GAME tag.

const DEMO_CUPS := ["initiate"]
## The Demo's drivers (Oct 18, Rauel: "the Demo should only be Amelia,
## Chase, Tabitha and Noah"). The others show on driver select, darkened,
## with a FULL GAME tag (they still race as AI opponents).
const DEMO_DRIVERS := ["amelia", "chase", "tabitha", "noah"]
## Drivers the Demo's Story Mode can unlock (Oct 31, Rauel: beat Samantha in
## the Initiate Cup and she's playable in the Demo).
const DEMO_UNLOCKS := ["samantha"]
## (Nov 6, Rauel: the Demo's players can earn the first seven) The other
## starters, earned in the Demo by playing a mode: a Battlesville win, a
## Basher Park target score, a Wheel-Ball win. Saved under [demo] in
## Roster.UNLOCKS. (The full game has them from the start.)
const DEMO_EARNED := {"battle": "vincenzo", "basher": "tyrone", "soccar": "anthony"}
## How to earn each, for driver select.
const DEMO_HOW := {"vincenzo": "WIN A BATTLESVILLE MATCH", "tyrone": "BEAT A BASHER PARK TARGET", "anthony": "WIN A WHEEL-BALL MATCH"}
const DEMO_TRACKS := ["berlin_turnpike", "backyard_canyon", "clintons_crossing", "hammonasset_beach", "meriden_square"]
const DEMO_LEVELS := {
	"battle": ["rooftop", "missile_site"],
	"basher": ["airport", "high_school"],
	"soccar": ["trinity_stadium"],
}

## The version (project.godot application/config/version), shown on the menu.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.1.0"))


## Rauel's developer build (Oct 29: "when I run the developer build
## everything should be unlocked for me"): the game run from the Godot
## editor (or `-- --dev`, for tests). Everything locked is open in it.
## `-- --no-dev` plays it as a player would, even from the editor (Oct 30:
## the demo build's smoke test).
static func is_dev() -> bool:
	if "--no-dev" in OS.get_cmdline_user_args():
		return false
	return OS.has_feature("editor") or "--dev" in OS.get_cmdline_user_args()


static func is_demo() -> bool:
	return OS.has_feature("demo") or "--demo" in OS.get_cmdline_user_args()


## "DEMO" or "EARLY ACCESS": the tag on the logo.
static func tag() -> String:
	return "DEMO" if is_demo() else "EARLY ACCESS"


static func track_allowed(id: String) -> bool:
	return not is_demo() or id in DEMO_TRACKS


static func driver_allowed(id: String) -> bool:
	return not is_demo() or id in DEMO_DRIVERS or id in DEMO_UNLOCKS or demo_earned(id)


## (Nov 6) Whether the Demo's player has earned `id` (DEMO_EARNED).
static func demo_earned(id: String) -> bool:
	if not id in DEMO_EARNED.values():
		return false
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	return bool(cfg.get_value("demo", id, false))


## (Nov 6) The Demo's player just did `mode`'s goal ("battle", "basher",
## "soccar"): the driver it earns, if this is the first time ("" if not, or
## not the Demo).
static func earn(mode: String) -> String:
	var id := str(DEMO_EARNED.get(mode, ""))
	if not is_demo() or id == "" or demo_earned(id):
		return ""
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	cfg.set_value("demo", id, true)
	cfg.save(Roster.UNLOCKS)
	return id


## "VINCENZO UNLOCKED!" for `id`.
static func unlocked_line(id: String) -> String:
	return "%s UNLOCKED!" % str(Roster.driver(id).get("first", id)).to_upper()


static func cup_allowed(id: String) -> bool:
	return not is_demo() or id in DEMO_CUPS


## art: "battle", "basher" or "soccar" (ModeSelect.art).
static func level_allowed(art: String, id: String) -> bool:
	return not is_demo() or id in DEMO_LEVELS.get(art, [])
