class_name Finale
extends RefCounted
## The Finale (Rauel, Nov 10; project doc claude/finale-level-plan.md): one
## on one against Ernesto Viento in Doctrine, his real, full-size car, on a
## point-to-point road from a Connecticut country road down into a fire
## realm, through an ocean tube, up into the clouds and down to El Viento
## Estate. Win, and the True Credits roll. Full game only.
##
## Built so far (part 1): the race itself on the country road, Ernesto and
## Doctrine. The unlock, the menu button, the cutscenes and the other
## sections come later.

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

## True while the Finale race is being played.
static var active := false


## Start the race (the cutscene comes first, once it's drawn).
static func start(tree: SceneTree) -> void:
	active = true
	RaceSetup.mode = "race"
	RaceSetup.opponents = 1
	tree.change_scene_to_file(SCENE)


## Has the player beaten Ernesto (opens the Finale's song in Music Lounge
## and, later, the Cinematics menu)?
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
