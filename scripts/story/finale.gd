class_name Finale
extends RefCounted
## The Finale (Rauel, Nov 10; project doc claude/finale-level-plan.md): one
## on one against Ernesto Viento in Doctrine, his real, full-size car, on a
## point-to-point road from a Connecticut country road down into a fire
## realm, through an ocean tube, up into the clouds and down to El Viento
## Estate. Win, and the True Credits roll. Full game only.
##
## How it plays (Nov 10, Rauel's answers): FINALE on the main menu (where
## Experiment Mode was) once it's unlocked (unlocked(): always in Godot) →
## Ernesto's challenge (fin_open_01..04) → the race → won: his blessing
## (fin_win_01..03), then the True Credits; lost: fin_lose_01..02, then
## TRY AGAIN (straight back to the race) or MAIN MENU. Once he's beaten,
## CINEMATICS joins the main menu (his scenes again, the True Credits).
## The scenes play in the StoryPlayer (this class is its story, like
## StoryRacing): stills in assets/story/finale/, lines in
## assets/story/finale_story.json, Ernesto's voice in
## assets/sfx/voice/story/fin_*.ogg.

const SCENE := "res://scenes/tracks/finale.tscn"
const SAVE := "user://finale.cfg"
const DOCTRINE := "res://assets/models/vehicles/doctrine.glb"
## How much bigger Doctrine is than an RC car (a real car against a toy).
## The RC cars are about 2 m in the game; at 4x Doctrine is about 8.4 m
## long and 3.2 m wide, and the Finale's road is built wide for it.
const SCALE := 4.0
## Ernesto's driving: a big, fast car that can't jump, grind or use items,
## so the player's tricks, boosts and short cuts are how you beat him.
const TOP_SPEED := 41.0
const ACCEL := 22.0
const SKILL := 1.0

const DATA := "res://assets/story/finale_story.json"
const STILLS := "res://assets/story/finale/%s.jpg"
const CREDITS := "res://scenes/true_credits.tscn"
const OPENING := ["fin_open_01", "fin_open_02", "fin_open_03", "fin_open_04"]
const WON := ["fin_win_01", "fin_win_02", "fin_win_03"]
const LOST := ["fin_lose_01", "fin_lose_02"]

## True while the Finale race is being played.
static var active := false
## True while the Finale's scenes are playing (the StoryPlayer's story).
static var story := false
## The StoryPlayer's queue, and what comes after it ("race", "credits",
## "menu"; a card's choice can say otherwise).
static var queue: Array = []
static var then := ""
static var _data := {}


# ------------------------------------------------------------ the unlock
## (Nov 10, Rauel) Racing's and BattlesVille's stories finished with every
## driver, and the Wheel-Ball and Basher Park stories finished once. Music
## doesn't count. Never in the Demo; always open when run from Godot.
static func unlocked() -> bool:
	if Edition.is_demo():
		return false
	if OS.has_feature("editor"):
		return true
	return missing().is_empty()


## What's still to do to open the Finale (for tests and a hint later).
static func missing() -> Array:
	var out: Array = []
	for d in Roster.ALL:
		var id := str(d.id)
		if not _done(StoryRacing.save_data(), id):
			out.append("racing:" + id)
		if not _done(StoryBattle.save_data(), id):
			out.append("battle:" + id)
	if not _any_done(SocStory.save_data()):
		out.append("wheelball")
	# The Basher Park Story isn't built yet (Nov 10): its save will be
	# user://story_basher.json, like the others. Until it exists nobody
	# can finish it, so the Finale stays shut for players (Godot: open).
	if not _any_done(_basher_save()):
		out.append("basher")
	return out


static func _done(save: Dictionary, id: String) -> bool:
	return bool(((save.get("runs", {}) as Dictionary).get(id, {}) as Dictionary).get("done", false))


static func _any_done(save: Dictionary) -> bool:
	for r in (save.get("runs", {}) as Dictionary).values():
		if r is Dictionary and bool(r.get("done", false)):
			return true
	return false


static func _basher_save() -> Dictionary:
	const BASHER_SAVE := "user://story_basher.json"
	var t := FileAccess.get_file_as_string(BASHER_SAVE) if FileAccess.file_exists(BASHER_SAVE) else ""
	var d = JSON.parse_string(t) if t != "" else null
	return d if d is Dictionary else {}


# ------------------------------------------------------------ the scenes
## From the main menu: Ernesto's challenge, then the race.
static func begin(tree: SceneTree) -> void:
	_play(OPENING, "race", tree)


## (Cinematics) The scenes again, back to the Cinematics list after.
static func replay(which: String, tree: SceneTree) -> void:
	_play(OPENING if which == "open" else WON, "cinematics", tree)


static func _play(ids: Array, after: String, tree: SceneTree) -> void:
	active = false
	story = true
	queue = []
	for id in ids:
		queue.append({"scene": id})
	then = after
	tree.change_scene_to_file("res://scenes/story.tscn")


## The race is over (race_manager, a moment after the finish).
static func after_race(won: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.paused = false
	if won:
		set_beaten()
		_play(WON, "credits", tree)
		return
	_play(LOST, "", tree)
	queue.append({"card": "ERNESTO WINS", "sub": "Doctrine's waiting at the start.",
		"choices": [["TRY AGAIN", "race"], ["MAIN MENU", "menu"]]})


## StoryPlayer is done with the queue (`pick`: a card's choice).
static func next(pick := "") -> void:
	var tree := Engine.get_main_loop() as SceneTree
	story = false
	match pick if pick != "" else then:
		"race":
			start(tree)
		"credits":
			tree.change_scene_to_file(CREDITS)
		"cinematics":
			# (back to the Cinematics list it was picked from)
			var menu: Script = load("res://scripts/menu.gd")
			menu.set("_open_sub", "cinematics")
			menu.set("back_to_sub", true)
			tree.change_scene_to_file("res://scenes/menu.tscn")
		_:
			tree.change_scene_to_file("res://scenes/menu.tscn")


static func scene(id: String) -> Dictionary:
	if _data.is_empty():
		var t := FileAccess.get_file_as_string(DATA)
		var d = JSON.parse_string(t) if t != "" else null
		_data = (d.get("scenes", {}) if d is Dictionary else {})
	return _data.get(id, {})


static func still(id: String) -> Texture2D:
	var p := STILLS % id
	return load(p) if ResourceLoader.exists(p) else null


# ------------------------------------------------------------ the race
## Start the race itself.
static func start(tree: SceneTree) -> void:
	active = true
	story = false
	RaceSetup.mode = "race"
	RaceSetup.opponents = 1
	tree.change_scene_to_file(SCENE)


## Has the player beaten Ernesto (opens the Finale's song in Music Lounge
## and the Cinematics menu)?
static func beaten() -> bool:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK:
		return false
	return bool(c.get_value("finale", "beaten", false))


static func set_beaten() -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value("finale", "beaten", true)
	c.save(SAVE)


## Ernesto's pace (scripts/story/ernesto_pace.gd): ahead of you, or right
## on your tail.
static func pace(bot: RCCar, player: RCCar, route: Path3D) -> void:
	var p: Node = load("res://scripts/story/ernesto_pace.gd").new()
	p.name = "ErnestoPace"
	p.bot = bot
	p.player = player
	p.route = route
	bot.add_child(p)


## Make an AI car into Ernesto in Doctrine. Called before it's added to the
## tree, so _ready builds the model at Doctrine's size.
static func make_ernesto(bot: RCCar) -> void:
	bot.model = load(DOCTRINE)
	bot.model_length = 2.1 * SCALE
	bot.model_has_wheels = true
	bot.paint_color = Color(0.75, 0.76, 0.78)
	bot.car_class = "real"
	bot.engine_voice = "dodge"
	bot.driver_id = ""
	bot.mass = 8.0
	bot.max_jumps = 0
	bot.max_speed = TOP_SPEED
	bot.boost_speed = TOP_SPEED + 6.0
	bot.acceleration = ACCEL
	bot.ground_probe_length = 1.6 * SCALE * 0.6
	bot.set_meta("finale_boss", true)
	# (Nov 10, Rauel: "barely" heard) A real V8: well over the toys.
	var ca := bot.get_node_or_null("CarAudio")
	if ca:
		ca.set("volume_offset_db", 10.0)
	# The body: the shared capsule, copied and made Doctrine-sized.
	var col := bot.get_node("Collision") as CollisionShape3D
	var cap := (col.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	cap.radius *= SCALE
	cap.height *= SCALE
	col.shape = cap
	col.position *= SCALE
