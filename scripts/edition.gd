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

## (Nov 9, Rauel's Demo update) The Initiate Cup from the start; the
## Aspirant Cup once all eight of the Demo's drivers are unlocked
## (demo_all_unlocked: the four starters, Samantha from Racing's story, and
## Vincenzo, Tyrone and Anthony earned in the other modes). The levels each
## mode opens in order by playing its story (demo_level_open): BattlesVille's
## first three tour levels, Basher Park's first three Career parks (both
## score tiers and S-C-A-L-E), and Wheel-Ball's first three story arenas.
const DEMO_CUPS := ["initiate", "aspirant"]
## The Aspirant Cup's tracks (in the Demo's build; open with the cup).
const DEMO_LATER_TRACKS := ["dirt_stadium", "mystic_aquarium", "meriden_city_hall", "captain_kidd", "powder_ridge"]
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
## Every track in the Demo's build (tools/release/demo_trim.py reads it).
const DEMO_TRACKS := ["berlin_turnpike", "backyard_canyon", "clintons_crossing", "hammonasset_beach", "meriden_square",
	"dirt_stadium", "mystic_aquarium", "meriden_city_hall", "captain_kidd", "powder_ridge"]
## The levels in the Demo's build, in the order they open (demo_trim reads it).
const DEMO_LEVELS := {
	"battle": ["rooftop", "missile_site", "washington_park"],
	"basher": ["airport", "high_school", "mall"],
	"soccar": ["trinity_stadium", "butternut_hollow_park", "spartans_field"],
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
		return dev_unlocked()   # (as a player: only the player's own unlock)
	return OS.has_feature("editor") or "--dev" in OS.get_cmdline_user_args() or dev_unlocked()


## (Nov 17, Rauel: "for the phone release, I will need some sort of unlock
## for my self so the game is completely opened up") The developer unlock,
## saved on the device: on the main menu, hold LB and RB and press Back
## three times (the same again turns it off). It counts as the developer
## build (is_dev): everything locked opens. In the Demo it opens everything
## the Demo has (its full-game content still isn't in its build).
const DEV_FILE := "user://dev_unlock.cfg"
static var _dev_saved := -1


static func dev_unlocked() -> bool:
	if _dev_saved < 0:
		var cfg := ConfigFile.new()
		_dev_saved = 1 if cfg.load(DEV_FILE) == OK and bool(cfg.get_value("dev", "on", false)) else 0
	return _dev_saved == 1


static func set_dev_unlocked(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("dev", "on", on)
	cfg.save(DEV_FILE)
	_dev_saved = 1 if on else 0
	Roster.refresh()


static func is_demo() -> bool:
	return OS.has_feature("demo") or "--demo" in OS.get_cmdline_user_args()


## "DEMO" or "EARLY ACCESS": the tag on the logo.
static func tag() -> String:
	return "DEMO" if is_demo() else "EARLY ACCESS"


static func track_allowed(id: String) -> bool:
	if not is_demo():
		return true
	if id in DEMO_LATER_TRACKS:
		return demo_all_unlocked()
	return id in DEMO_TRACKS


static func driver_allowed(id: String) -> bool:
	return not is_demo() or id in DEMO_DRIVERS or id in DEMO_UNLOCKS or demo_earned(id)


## (Nov 6) Whether the Demo's player has earned `id` (DEMO_EARNED).
static func demo_earned(id: String) -> bool:
	if not id in DEMO_EARNED.values():
		return false
	if is_dev():
		return true   # (Nov 17: the developer unlock)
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
	var t := "%s UNLOCKED!" % str(Roster.driver(id).get("first", id)).to_upper()
	if is_demo() and demo_all_unlocked():
		t += "  ASPIRANT CUP OPEN!"   # (Nov 9: the eighth driver)
	return t


static func cup_allowed(id: String) -> bool:
	if not is_demo():
		return true
	if id == "aspirant":
		return demo_all_unlocked()
	return id in DEMO_CUPS


## (Nov 9) All eight of the Demo's drivers are playable: the Aspirant Cup.
static func demo_all_unlocked() -> bool:
	for id in DEMO_UNLOCKS:
		if not Roster.is_available(str(id)):
			return false
	for id in DEMO_EARNED.values():
		if not demo_earned(str(id)):
			return false
	return true


## The Demo's drivers still to unlock, and how ("VINCENZO: WIN A
## BATTLESVILLE MATCH"), for the Aspirant Cup's message.
static func demo_still_locked() -> Array[String]:
	var out: Array[String] = []
	for id in DEMO_UNLOCKS:
		if not Roster.is_available(str(id)):
			out.append("%s: BEAT HER IN RACING'S STORY MODE" % str(Roster.driver(str(id)).get("first", id)).to_upper())
	for id in DEMO_EARNED.values():
		if not demo_earned(str(id)):
			out.append("%s: %s" % [str(Roster.driver(str(id)).get("first", id)).to_upper(), str(DEMO_HOW.get(id, ""))])
	return out


## art: "battle", "basher" or "soccar" (ModeSelect.art). In the Demo: in its
## build and opened by playing (demo_level_open).
static func level_allowed(art: String, id: String) -> bool:
	return not is_demo() or (id in DEMO_LEVELS.get(art, []) and demo_level_open(art, id))


## How a Demo level not open yet opens (its card's line).
static func demo_open_how(art: String) -> String:
	match art:
		"battle":
			return "Opens when you win the level before it in BattlesVille's Story Mode or the Connecticut Tour."
		"basher":
			return "Opens when the park before it gets both score tiers and S-C-A-L-E in Basher Park Career."
		"soccar":
			return "Opens when you win the match before it in Wheel-Ball's Story Mode."
	return "Opens as you play."


## In the Demo's build at all (shown, maybe still locked).
static func level_in_demo(art: String, id: String) -> bool:
	return not is_demo() or id in DEMO_LEVELS.get(art, [])


## (Nov 9, Rauel) The Demo's levels open in order, each by playing the one
## before in its mode's story:
## - BattlesVille: winning the tour level before (story or tour; CTTour);
## - Basher Park: the Career park before with both score tiers and S-C-A-L-E
##   (any driver; BasherCareer.gate_done);
## - Wheel-Ball: the story match before won (any driver; SocStory).
static func demo_level_open(art: String, id: String) -> bool:
	var order: Array = DEMO_LEVELS.get(art, [])
	var i := order.find(id)
	if i <= 0:
		return i == 0
	if is_dev():
		return true   # (Nov 17: the developer unlock)
	match art:
		"battle":
			return CTTour.is_unlocked(CTTour.index_of(id))
		"basher":
			var bc: Script = load("res://scripts/stunt/basher_career.gd")
			var park := int(bc.call("index_of", id))
			for driver in (bc.call("data") as Dictionary).keys():
				if bool(bc.call("gate_done", park - 1, str(driver))):
					return true
			return false
		"soccar":
			return SocStory.matches_won() >= i
	return false
