extends Control
## The credits: they roll up on their own (hold A to speed them up, B to go
## back). Music titles come from Music.CREDITS; outside sounds and art from
## assets/sfx/SOURCES.md (keep the two in step when something's added).

const SPEED := 60.0

var _roll: VBoxContainer
var _y := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.03, 0.04)
	add_child(bg)
	clip_contents = true
	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 6)
	_roll.custom_minimum_size = Vector2(1600, 0)
	add_child(_roll)
	_space(420)
	_title("OVERSCALE RC")
	_line("a game by Rauel Crespo", 30, PRUI.AMBER)
	_space(60)
	for sec in sections():
		_section(str(sec[0]), sec[1])
	_space(500)
	PRUI.hint_bar(self, [PRUI.A + ["Faster (hold)"], PRUI.B + ["Back"]])
	_y = 0.0
	var m := get_node_or_null("/root/Music")
	if m:
		m.play_track("menu")


func _title(t: String) -> void:
	var l := PRUI.label(_roll, t, 96, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(1600, 110)


func _line(t: String, size := 26, col := Color.WHITE) -> void:
	var l := PRUI.label(_roll, t, size, "heavy", col, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(1600, size + 10)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _section(head: String, lines: Array) -> void:
	_line(head.to_upper(), 24, PRUI.AMBER)
	for t in lines:
		_line(str(t), 26)
	_space(40)


func _space(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(10, h)
	_roll.add_child(c)


func _process(delta: float) -> void:
	var fast := Input.is_action_pressed("ui_accept") or Input.is_action_pressed("jump")
	_y += delta * SPEED * (5.0 if fast else 1.0)
	_roll.position.y = -_y
	if _y > _roll.size.y:
		_y = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


## Every credit, in order: [heading, [lines]]. (Nov 10: shared with the True
## Credits, scripts/ui/true_credits.gd.)
static func sections() -> Array:
	var out: Array = []
	out.append(["Created, designed and directed by", ["Rauel Crespo"]])
	out.append(["Tracks, characters, cars and modes", ["Rauel Crespo", "from his Connecticut track bible, Basher Park, Battlesville and WheelBall design docs"]])
	out.append(["Cars", ["Amelia's Bee Mobile, Anthony's Fix-N-Go, Olivia's FaxDuntKare, Tyrone's Childish Typhoon and Wilson's Olfuddud: original models made with ChatGPT, directed by Rauel Crespo", "Casandra's Shot Caller, Chase's Silver Striker, Noah's Bungler, Samantha's Velvet Assassin, Snakes' Sneak Trick, Tabitha's Silent Knight and Vincenzo's Top Dollar: original models made by Claude (Anthropic), directed by Rauel Crespo","RC chassis and suspension: built for the game; wheels and shocks made with Tripo AI"]])
	out.append(["Concept art direction", ["Rauel Crespo"]])
	out.append(["Engine sounds", ["Recorded by Rauel from local cars"]])
	out.append(["Voices", ["Race announcer: Kenney Voiceover Pack (CC0)"]])
	var music: Array[String] = ["All songs written by Rauel Crespo, from chapters of his books.", "Vocals and instruments performed with Suno, to Rauel's direction.", ""]
	for key in Music.CREDITS:
		music.append(str(Music.CREDITS[key]).trim_prefix("Music: "))
	out.append(["Music", music])
	out.append(["Sound effects", [
		"SoundBits (Saro Sahihi), Ford Mustang Mercury and Honda CB500F libraries",
		"Sonic Bat (Francisco Godinho), Fireworks Ambience",
		"Cinematic Sound Design",
		"from the Sonniss GDC 2026 Game Audio Bundle",
		"IndieSFX (Mark Sheeky), S017C Car Sounds",
		"Kenney: Sci-Fi Sounds, Impact Sounds, Interface Sounds, Digital Audio, Music Jingles (CC0)",
		"Everything else synthesized for the game"]])
	out.append(["Art", [
		"Skies, garage backdrop and surface textures: Poly Haven (CC0), including Aerial Mud 1, Dirt Floor and Forest Ground 04, Stone Brick Wall 001, Medieval Blocks 03, Medieval Red Brick, Yellow Bricks, Cobblestone Floor 001 and Grass Bermuda 01",
		"Trees, bushes and rocks: KayKit Forest Nature Pack by Kay Lousberg (CC0)",
		"Pines: Kenney Nature Kit (CC0)",
		"Dust, mud and spray textures: Kenney Particle Pack (CC0)",
		"Dudleytown's stone, wood and pine-branch textures: SuperTuxKart 1.5 media pack by BurningWell, Jean-Manuel Clemencon (SamUncle) and Varivar (CC0)",
		"Dudleytown's falling leaves: leaf by Sebastian \"rubberduck\" Platen and Sven Andreas Belting (CC0); autumn leaf sprigs by Sven Andreas Belting (SuperTuxKart, CC BY 3.0)",
		"Driver animations: Universal Animation Library by Quaternius (CC0)",
		"Downtown buildings: Downtown City Megakit by Quaternius (CC0)",
		"Lorries, coach and emergency vehicles: Low Poly Vehicles by Rgsdev (CC0)",
		"Cones, tyres, tyre rack and oil drums: Low Poly Car Pack by Designersoup (CC0)",
		"Farm animals: Quaternius (CC0)",
		"The Finale's demons: \"Demon\" models by Quaternius (CC0)",
		"The Finale's dragons: \"Red Dragon\" by Tomek Zamojski (poly.pizza, CC BY 3.0)",
		"The Finale's sea: \"Turtle\" and \"Eel\" by Poly by Google, \"Giant Squid\" by S. Paul Michael, \"Plesiomonster\" by Hoai Nguyen, \"Tentacle\" by Bill Baran (poly.pizza, CC BY 3.0); whale, dolphin and manta ray by Quaternius (CC0)",
		"The Finale's mermaids: \"Mermaid\" by Dnicolalde314, from darkside501st's figurehead (Thingiverse, CC BY)",
		"The Finale's sky: \"Diplodocus\", \"Parrot\", \"Bird\" and \"Gate\" by Poly by Google, \"Armored Allosaurus\" by Hoai Nguyen (poly.pizza, CC BY 3.0); T-Rex, Stegosaurus and Velociraptor by Quaternius (CC0)",
		"The Finale's heaven: \"Angels\" by Simonciganda, \"Moroni with Trumpet\" by XCIXdesignllc (from JP1's model), \"Fantasy Throne\" by bendansie (Thingiverse)",
		"Jeremy Swamp Road's alligators: \"Black caiman\", and Flurry Ridge's bulldozers: \"Bulldozer\", by Poly by Google (poly.pizza, CC BY 3.0)",
		"Music Lounge 3D stage instruments (Nov 1): \"Guitar\" by burunduk, \"Bass Guitar\" by Zsky, \"Full Drum Kit\" by Batoski, \"Microphone\" by Poly by Google (poly.pizza, CC BY 3.0)",
		"Driver bodies, clothes and hair: MakeHuman Community (CC0)",
		"Font: Barlow Condensed by Jeremy Tribby (SIL Open Font License)",
		"Pixel font: Press Start 2P by the Press Start 2P Project Authors (SIL Open Font License)"]])
	out.append(["3D models", [
		"From Thingiverse, adapted for the game (reduced, recoloured, reassembled):",
		"Bee by Infalivia (CC BY)",
		"Valentines Day Heart by kiteskitesyay (CC BY)",
		"THWACK by Mr_MegaTronic (CC BY)",
		"Hand by Teak (CC BY)",
		"Whirlwind Effect by kamionero (CC BY)",
		"Ghost Family by mikekavouras (CC BY)",
		"Singing Grasshopper by ESarrey (CC0)",
		"Mosquito Like Model Rocket by albertk836 (CC BY-SA)",
		"1\" potato gun ammo by AikoTheFox (CC BY-SA)",
		"Traffic cars: Car pack for your traffic by Nolen_ (CC BY)",
		"Some 3D models made with Tripo AI (CC BY 4.0), directed by Rauel Crespo: wheels, shocks, missiles, the drivers' special weapons, the laptop, the cargo plane, the fuel truck and the drivers in the garage"]])
	# (Branch open-world, Oct 14: the Story Mode test map's Connecticut.)
	out.append(["Map data", ["Elevation: U.S. Geological Survey, 3D Elevation Program (public domain)", "Roads, towns and water: U.S. Census Bureau, TIGER/Line Shapefiles 2024 (public domain)"]])
	out.append(["Made with AI tools", [
		"Music performance: Suno",
		"Logos, driver portraits, track thumbnails and menu art: ChatGPT image generation, directed by Rauel Crespo",
		"Falcon Field's flying fortress model: ChatGPT",
		"Grass textures and tufts: AI-generated by Rauel (ChatGPT), prepared by Claude",
		"Driver 3D models (in the garage): ChatGPT, built from MakeHuman (CC0), directed by Rauel Crespo",
		"Driver car models: ChatGPT and Claude (Anthropic), from Rauel Crespo's concepts (Bee Mobile, Fix-N-Go, Shot Caller, Silver Striker, Bungler, FaxDuntKare, Velvet Assassin, Sneak Trick, Silent Knight, Childish Typhoon, Top Dollar, Olfuddud)",
		"Visual effects (grind sparks, ground spray, mud, win confetti): shaders and particle code written by Claude (Anthropic), directed by Rauel Crespo",
		"Programming, level building and tools: Claude (Anthropic), directed by Rauel Crespo"]])
	out.append(["Programming, level building and tools", ["Rauel Crespo", "with Claude (Anthropic)"]])
	out.append(["Made with", ["Godot Engine (godotengine.org), MIT licence", "Cinematic Camera Kit by Cresponia Story Works, MIT licence", "© 2014-present Godot Engine contributors, © 2007-2014 Juan Linietsky, Ariel Manzur", "Godot logo © 2017 Andrea Calabró, CC BY 4.0"]])
	out.append(["Licences", ["Full licence texts and attributions, including Godot's third-party components,", "are in THIRD-PARTY NOTICES.txt in the game folder."]])
	out.append(["Thanks for playing", ["Early access build. Tell us what you think!"]])
	return out
