class_name Tutorial
extends RefCounted
## (Nov 25, Rauel) Amelia & Jozi's tutorials, one per mode: Racing (Backyard
## Canyon), BattlesVille (Merry Den Mall Rooftop), Basher Park (the Airport)
## and Wheel-Ball (Trinity Stadium). The player picks a driver and car, then
## plays a real level while Amelia and Jozi talk from a box at the top of
## the screen, a step at a time (TutorialRunner). A TUTORIAL button sits last
## in each mode's menu, with a checkmark once done; the first visit to a
## mode's menu offers it once. One player. SKIP TUTORIAL is in the pause menu
## (no checkmark). Script: claude/story-tutorials-script-nov25.md (lines in
## design/story/tutorial_lines.tsv -> assets/story/tutorials.json).

const DATA := "res://assets/story/tutorials.json"
const SAVE := "user://tutorials.cfg"
const VOICE := "res://assets/sfx/voice/tut/%s.ogg"
const MODES := ["racing", "battle", "basher", "wheelball"]
## The menu's list for each tutorial (menu.gd's sub names).
const MENU_SUB := {"racing": "racing", "battle": "battle", "basher": "basher", "wheelball": "soccar"}
const LEVELS := {
	"racing": "res://scenes/tracks/backyard_canyon.tscn",
	"battle": "res://scenes/battle/rooftop.tscn",
	"basher": "res://scenes/basher/airport.tscn",
	"wheelball": "res://scenes/soccar/trinity.tscn",
}

## The tutorial being played ("" = none).
static var mode := ""
## (Racing) Start at this step after the level is loaded again (the final
## lap is a fresh one-lap race against the dummies).
static var resume := ""
## (Racing) The countdown waits while this is on (the intro, the grid lines).
static var hold_start := false
static var _data := {}
static var _cfg: ConfigFile


static func active() -> bool:
	return mode != ""


static func data(m: String) -> Dictionary:
	if _data.is_empty():
		var t := FileAccess.get_file_as_string(DATA)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data.get(m, {})


# ------------------------------------------------------------ the save
static func _save() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(SAVE)
	return _cfg


## (After a save slot switch: SaveSlots.reset_memory.)
static func reload_save() -> void:
	_cfg = null


static func done(m: String) -> bool:
	return bool(_save().get_value("done", m, false))


static func mark_done(m: String) -> void:
	_save().set_value("done", m, true)
	_save().save(SAVE)


## (Nov 26, Rauel) Started at least once (the level loaded; finishing isn't
## needed): until then the mode menu's "Tutorial" shines in rainbow colours.
## Saves from before this count a finished tutorial as started.
static func started(m: String) -> bool:
	return done(m) or bool(_save().get_value("started", m, false))


static func mark_started(m: String) -> void:
	if bool(_save().get_value("started", m, false)):
		return
	_save().set_value("started", m, true)
	_save().save(SAVE)


## (Old: the first visit to a mode's menu offered its tutorial once; the
## pop-up is gone since Nov 26, the key is only read by old saves' tools.)
static func offered(m: String) -> bool:
	return bool(_save().get_value("offered", m, false))


static func mark_offered(m: String) -> void:
	_save().set_value("offered", m, true)
	_save().save(SAVE)


# ------------------------------------------------------------ the flow
## TUTORIAL in a mode's menu: one player picks a driver and car first.
static func start(tree: SceneTree, m: String) -> void:
	mode = m
	resume = ""
	RaceSetup.mode = "tutorial"
	var P := tree.root.get_node_or_null("Players")   # (an autoload: by path, so this compiles in tests)
	if P:
		P.call("solo")
	tree.change_scene_to_file("res://scenes/driver_select.tscn")


## After the driver and car: the level, set up as the mode's own.
static func launch(tree: SceneTree) -> void:
	match mode:
		"racing":
			RaceSetup.mode = "race"
			RaceSetup.opponents = 3 if resume == "final" else 0
			RaceManager.skip_intro_once = true
		"battle":
			RaceSetup.mode = "battle"
			BattleManager.match_mode = "ffa"
		"basher":
			RaceSetup.mode = "basher"
		"wheelball":
			RaceSetup.mode = "soccar"
			SocManager.practice = true
			SocManager.team_size = 1
			SocManager.lineup = {}
	mark_started(mode)
	tree.change_scene_to_file(str(LEVELS[mode]))


## Called by each mode's manager as it starts: the talking box and the steps.
static func attach(manager: Node) -> void:
	if not active():
		return
	# Only in the tutorial's own level (left another way, e.g. the pause
	# menu's level select: it's over).
	var root := manager.owner if manager.owner else manager.get_parent()
	if root == null or root.scene_file_path != str(LEVELS.get(mode, "")):
		mode = ""
		resume = ""
		hold_start = false
		DriverVoice.muted = false
		return
	var r := TutorialRunner.new()
	r.name = "TutorialRunner"
	r.manager = manager
	r.mode = mode
	manager.add_child(r)


## (Rauel, Nov 25) Pause > "Restart this step": the level again, straight
## into the step on show (in the intro: from the start, Q38).
static func restart_step(tree: SceneTree) -> void:
	tree.paused = false
	var r := tree.current_scene.find_child("TutorialRunner", true, false) as TutorialRunner if tree.current_scene else null
	resume = r.step_id() if r and r.phase == "step" else ""
	if resume == "final" and mode == "racing":
		load("res://scripts/tutorial/tutorial_racing.gd").set("retry_lap", true)   # (Q32: like losing it, no reminder)
	launch(tree)


## Done (the goodbye lines played) or skipped: back to the mode's menu.
static func leave(tree: SceneTree, completed: bool) -> void:
	var m := mode
	if completed and m != "":
		mark_done(m)
	mode = ""
	resume = ""
	hold_start = false
	RaceSetup.opponents = RaceSetup.DEFAULT_OPPONENTS
	SocManager.practice = false
	DriverVoice.muted = false
	tree.paused = false
	var menu = load("res://scripts/menu.gd")
	menu.set("_open_sub", str(MENU_SUB.get(m, "")))
	menu.set("back_to_sub", true)
	menu.set("focus_label", "Tutorial ✓" if done(m) else "Tutorial")
	tree.change_scene_to_file("res://scenes/menu.tscn")


## The button's text in a mode's menu.
static func button_text(m: String) -> String:
	return "Tutorial ✓" if done(m) else "Tutorial"


## (Nov 26, Rauel) The "Try the tutorial?" pop-up (Q36) is gone: its "Not now"
## left the menu without focus. The button shines instead (menu.gd).
