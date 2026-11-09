extends Control
## Garage → Drivers: all twelve drivers. Left/right through them; each with
## their portrait, archetype, skill level, stats, their car, their
## Battlesville special and their bio (BIOS, scrolling). A makes them your
## driver.

## Bios, by driver id: Rauel's stories for each driver (Oct 18 write-up,
## "Racing Mode - Story Idea"), cleaned up, without the story mode endings.
## (Olivia S. and Wilson F., as in the game.) They scroll when long.
const BIOS := {
	"anthony": "Anthony wants to do a coast-to-coast cannonball run. His father, owner of El Viento Heavy Industries, said yes, but first Anthony has to prove he can hold a smaller competition. So he built RC car tracks all over Connecticut and invited everyone who works for El Viento, the best of the best, and let them invite their friends. Whoever wins the Elite Cup gets $1 Billion.",
	"vincenzo": "Vincenzo runs VIM, Viento Influencer Media. When he heard his brother Anthony got the go-ahead from their dad to run a race, he wanted to see what's what, and he saw a way to boost views by streaming the races on his platform. He even lent Anthony the drones that film the replays and rescue stuck cars. He bought the best RC parts he could find and hired a local RC expert kid to build his car.",
	"olivia": "Olivia was relaxing at Flurry Ridge (Ernesto gave her the week off) when an RC car race came tearing through. Infuriated, she entered Anthony's stupid little competition with her Cresponium-powered RC truck. A heavy, precise driver, she saves her attacks for the most opportune moment.",
	"casandra": "Casandra is a 5,000-year-old Tartarian Synthezoid who runs an underground mansion beneath the abandoned Grand Horizon amusement park. Her invite came from Jeff (Dogman), who found it while chasing a mailman. She could use $1 Billion to upgrade her mansion and the living quarters of those who serve her. She is at war with the Vientos, though she doesn't know why.",
	"snakes": "Snakes is a janitor. He was cleaning up at the hospital when a pack of RC cars burst through and messed up his work. So he got out his custom-built RC truck to get some revenge. He just wants to do his thing.",
	"chase": "Chase and his girlfriend Amelia stream for VIM, Vincenzo's platform. They're friends with Vincenzo, but working for your friends is weird, and they want to be more than streamers. With a billion dollars they could start their own streaming service. He helped Amelia and Tabitha build their cars, too.",
	"amelia": "Amelia and her boyfriend Chase stream for VIM, Vincenzo's platform. They're friends, but working for your friends is weird, and they want to be more than streamers: with a billion dollars they could start their own streaming service. Her car started as a little toy RC car that Chase helped her turn into a racer. Her big brother Noah joined too, to keep an eye on her.",
	"noah": "Noah joined the race after his little sister Amelia did. He's sorry for playing paintball with his friends instead of being a good big brother growing up. To make it up to her, he's here to keep an eye on Amelia and make sure she's safe.",
	"tabitha": "Tabitha never cared about the race or RC cars, but her friends Amelia and Chase pressured her into joining. She's a barista at Summer's Brew, working for Winona White.",
	"samantha": "Samantha is a low-key RC mastermind. She and Chase raced RC cars in high school; she mostly does RC rally, usually on the beach. She wants the $1 Billion to build a sports center with every kind of sport.",
	"tyrone": "Tyrone is a college friend of Amelia and Chase from Orangeside Community College, and already a multi-millionaire after inheriting $300 Million from Wilson F. He came to Connecticut to see his friends, found out they were in the race, and joined.",
	"wilson": "Wilson secretly faked his death, with Tyrone listed as an inheritor. Now he needs to become rich again. He still has his old RC car from racing Chase and Tyrone back in the Orangeside days, and he's joining to win the money and to show his friends he's still alive.",
}

var _i := 0
var _cards: Array[Button] = []
var _pic: PixelActor   ## their cute pixel sprite, playing and dancing (Oct 20)
var _face: TextureRect
var _name: Label
var _arch: Label
var _skill: Label
var _stats: VBoxContainer
var _cars: Label
var _special: Label
var _bio: ScrollText
var _yours: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.045, 0.05)
	add_child(bg)
	PRUI.logo(self, Vector2(40, 26), 0.6)
	PRUI.label(self, "DRIVERS", 60, "display", PRUI.ORANGE).position = Vector2(44, 128)
	# (Nov 9, Rauel) The page starts on Amelia, not the last driver picked
	# (YOUR DRIVER still marks yours).
	_i = maxi(Roster.index_of("amelia"), 0)

	var big := PRUI.panel(self, Rect2(40, 210, 520, 380), PRUI.PANEL, Color(1, 0.5, 0.1, 0.4))
	# (Oct 11, Rauel: the full-body art filling this box cropped to the
	# middle - now the face portrait big and the full figure uncropped.)
	_face = PRUI.picture(big, null, Rect2(10, 20, 340, 340))
	# (Oct 20, Rauel: the cut-up full-body still becomes their cute pixel
	# sprite playing an instrument or dancing. No drums here: the kit is
	# wider than this slot.)
	_pic = PixelActor.new()
	_pic.position = Vector2(352, 20)
	_pic.size = Vector2(158, 340)
	_pic.pixel_scale = 4
	big.add_child(_pic)
	var info := PRUI.panel(self, Rect2(590, 210, 970, 380), PRUI.PANEL, Color(1, 0.5, 0.1, 0.3))
	_name = PRUI.label(info, "", 46, "display")
	_name.position = Vector2(24, 12)
	_arch = PRUI.label(info, "", 22, "heavy", PRUI.AMBER)
	_arch.position = Vector2(26, 70)
	_skill = PRUI.label(info, "", 18, "heavy", PRUI.DIM)
	_skill.position = Vector2(26, 100)
	_yours = PRUI.label(info, "", 18, "heavy", Color(0.5, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	_yours.position = Vector2(700, 24)
	_yours.size = Vector2(240, 24)
	_stats = VBoxContainer.new()
	_stats.position = Vector2(26, 134)
	_stats.add_theme_constant_override("separation", 2)
	info.add_child(_stats)
	PRUI.label(info, "BIO", 18, "heavy", PRUI.AMBER).position = Vector2(420, 130)
	_bio = ScrollText.make(info, Rect2(420, 156, 520, 118), 19, "medium", Color(1, 1, 1, 0.88))
	_special = PRUI.label(info, "", 19, "heavy", Color(0.85, 0.6, 1.0))
	_special.position = Vector2(420, 282)
	_cars = PRUI.label(info, "", 18, "medium", Color(1, 1, 1, 0.75))
	_cars.position = Vector2(26, 312)
	_cars.size = Vector2(920, 60)
	_cars.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# The row of portraits.
	var row := HBoxContainer.new()
	row.position = Vector2(40, 620)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	# (Oct 29) More than 12 drivers (the new ones): narrower cards in the row.
	var n_d := Roster.DRIVERS.size()
	var cw := 119.0 if n_d <= 12 else floorf((119.0 * 12 + 8 * 11 - 8 * (n_d - 1)) / n_d)
	for k in Roster.DRIVERS.size():
		var d: Dictionary = Roster.DRIVERS[k]
		var b := PRUI.card(row, Vector2(cw, 170))
		PRUI.picture(b, Roster.art(d, "portrait"), Rect2(4, 4, cw - 8, 128))
		var label_text := (str(d.first) if str(d.first) != "" else str(d.last)).to_upper()
		var fs := 17
		var hf := PRUI.font("heavy")
		while fs > 10 and hf and hf.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > cw - 6:
			fs -= 1
		var n := PRUI.label(b, label_text, fs, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(0, 136)
		n.size = Vector2(cw, 24)
		var idx := k
		b.focus_entered.connect(func(): _show(idx))
		b.pressed.connect(func(): _pick(idx))
		_cards.append(b)
	PRUI.hint_bar(self, [PRUI.A + ["Drive as them"], PRUI.B + ["Back"]])
	_cards[_i].grab_focus()
	_show(_i)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)


func _show(k: int) -> void:
	_i = k
	var d: Dictionary = Roster.DRIVERS[k]
	if _pic.set_driver(str(d.id)):
		var moves: Array = ["guitar_strum", "dance_groove", "bass_groove", "dance_signature", "mic_sing", "victory_dance", "guitar_solo", "dance_spin"]
		# (Oct 26) Only moves in their current look (Amelia: her bee victories).
		moves = moves.filter(func(m: String) -> bool: return _pic.current_look(m))
		if moves.size() < 2:
			moves = ["victory_2", "victory_dance", "victory_2", "talk"]
		var j := randi() % moves.size()
		_pic.playlist(moves.slice(j) + moves.slice(0, j), 4.0)
	_face.texture = Roster.art(d, "portrait")
	_name.text = Roster.full_name(d).to_upper()
	_arch.text = str(d.archetype).to_upper()
	_skill.text = "SKILL: %s   ·   %s" % [str(d.skill).to_upper(), str(d.bias).to_upper()]
	for c in _stats.get_children():
		c.queue_free()
	for s in [["Control", d.control], ["Drift", d.drift], ["Boost", d.boost], ["Speed", d.speed]]:
		PRUI.stat_row(_stats, s[0], s[1], 360)
	var bio := str(BIOS.get(d.id, ""))
	_bio.set_text(bio if bio != "" else str(d.blurb))
	_special.text = "BATTLESVILLE SPECIAL: " + BattleSpecials.name_of(str(d.id))
	var names: Array[String] = []
	for id in d.cars:
		names.append(str(Garage.car(id).name))
	_cars.text = ("CAR: " if names.size() == 1 else "CARS: ") + ", ".join(names)
	_yours.text = "YOUR DRIVER" if k == Roster.selected else ""


func _pick(k: int) -> void:
	Roster.choose(k)
	var pool := Garage.pool_for(Roster.DRIVERS[k])
	if Garage.selected < 0 or not Garage.selected in pool:
		Garage.choose(pool[0])
		Garage.set_paint(Color(0, 0, 0, 0))
	Music.play_sfx("car_select")
	_show(k)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
