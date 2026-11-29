extends Control
## Garage → Drivers: all twelve drivers. Left/right through them; each with
## their portrait, archetype, skill level, stats, their car, their
## Battlesville special and their bio (BIOS, scrolling). A makes them your
## driver.

## Bios, by driver id: the story session's rewrite for all 21 (Nov 23,
## claude/story-done-bios-cars-nov23.md), word for word. They scroll when long.
## (Nov 28, Rauel Q41/Q44/Q45) Birthday and age, at the top of the bio.
const BIRTHDAYS := {
	"anthony": ["May 5", "30"], "olivia": ["October 10", "45"], "samantha": ["July 12", "33"],
	"tyrone": ["April 9", "26"], "tabitha": ["January 30", "20"], "casandra": ["July 7", "Older than she looks"],
	"chase": ["February 18", "33"], "amelia": ["March 12", "25"], "vincenzo": ["December 25", "33"],
	"snakes": ["June 6", "Older than he looks"], "wilson": ["September 11", "Older than he looks"],
	"noah": ["June 1", "33"], "thenny": ["June 8", "19"], "eliza": ["December 25", "33"],
	"shen": ["April 11", "27"], "lucius_jozi": ["July 4 / August 9", "38 / 38"],
	"saint_germain": ["January 1", "Older than he looks"], "vice_dean": ["July 4", "47"],
	"winona": ["April 13", "Older than she looks"], "mr_e": ["January 30", "46"], "grey": ["April 1", "29"],
}


## "Born May 5  ·  Age 30" (Lucius & Jozi: both).
static func birthday_line(id: String) -> String:
	if not BIRTHDAYS.has(id):
		return ""
	var b: Array = BIRTHDAYS[id]
	var age := str(b[1])
	var born := "Born %s" % b[0]
	if id == "lucius_jozi":
		born = "Lucius born July 4, Jozi born August 9"
		age = "both 38"
	return "%s  ·  %s" % [born, age if not age.is_valid_int() else "Age %s" % age]


const BIOS := {
	"anthony": "Anthony Viento dreams of a coast-to-coast cannonball run, but Father wants proof first. So he and his brother Vincenzo set up something smaller: an RC race across Connecticut, five cups, streamed live on VIM. Anthony isn't just hosting. He's driving, in a replica of the battle wagon he won in the Concordance realm.",
	"olivia": "Olivia is El Viento's sharpest scientist and the inventor of Cresponium, a glowing new element. Lab tests bored her, so she took her Cresponium truck out to test it against rivals who are actually trying to win. The $500,000? Paper. A heavy, precise driver, she saves her attacks for the perfect moment.",
	"samantha": "Samantha Springer was a four-sport captain at Orangeside High, and she beat Chase and Vincenzo at RC racing back then. Now Milford's old family fun center, where she had every birthday, is closing. With the $500,000 she'd give it a new roof, new batting cages and a soccer dome. Everybody plays.",
	"tyrone": "Tyrone Barrens is part of the old Orangeside Study Crew with Chase and Amelia, and a multi-millionaire since Wilson left him his fortune. He bought the most expensive RC car online, built it himself (with parts left over) and entered to see his friends. Every cent he wins goes to the Wilson Fund for kids who can't do math good.",
	"tabitha": "Tabitha Summers is the deadpan barista at Summers Brew, working for Winona. She never cared about RC cars, but Chase and Amelia entered, and somebody has to keep an eye on those two dummies. Half a million would help the café, too. Her car is her dad's cast-iron model, powered by her sister's hair dryer.",
	"casandra": "Casandra Estlewood is a 5,000-year-old Tartarian Synthezoid who rules an underground mansion of dogmen, a bigfoot and other cryptids. She thought a toy-car race sounded dull, until Mr. E built her the Shot Caller and dared her to race. Now she'll prove that drivers win races, not cars. Nobody hurts one of hers.",
	"chase": "Chase Wright streams as SilverTongue on VIM, ranting about twenty-dollar hats through a thin wall from his girlfriend, Amelia. Vincenzo invited them both, and if they win, half the money goes to Summers Brew. Chase built his own rally car and made Amelia's Bee Mobile race-ready, though he still says it runs on hope.",
	"amelia": "Amelia Winters streams as ABeeWin on VIM, and the race rules say the bee costume stays on at every event. She races in the Bee Mobile, her childhood toy car, which Chase made race-ready. If they win, half goes to Summers Brew for Tabitha. Her big brother Noah entered too, hoping to win and share it with her.",
	"vincenzo": "Vincenzo Viento, the Goldenboy, runs VIM, Viento Influencer Media. He and Anthony set up the race, and VIM streams every second of it. He isn't just hosting, he's driving: a top-of-the-line car with a new motor and new tires by morning, thanks to his assistant Grey. The Goldenboy doesn't come in second.",
	"snakes": "Snakes is not a janitor, yet he mops floors all over Connecticut, from a New Haven hospital to Summers Brew. When racers tracked mud across his polished floor, he wheeled out his old gas truck. He has always seen potential in Tabitha and wants to see what she's got. He tells fables, too. Lovely ones. Mostly about beetles.",
	"wilson": "Wilson F. faked his death, left his fortune to Tyrone and went looking for real life. He found a van by the Connecticut River. When the old Orangeside Study Crew entered the race, he signed up as \"Wilson F.\" to race beside them one more time, in his old college car. Nobody reads past the first initial.",
	"noah": "Noah Winters is Amelia's big brother, a cable repairman at DIX who dreams of acting. He spent his teens playing paintball instead of watching Saturday cartoons with her, and he's sorry. Now he's racing for the $500,000, and if he wins, she gets half. Big brother's back, baby!",
	"thenny": "T-Henny is a college student with infinite aura and zero chill. He skipped the Vice Dean's 9 a.m. class to sign up, and if he wins, his girl Erica gets ten new hair dryers (hers got yoinked). He speaks fluent Gen Alpha, poses constantly and is always LOCKED IN. Six-seven!",
	"eliza": "Eliza Viento runs El Viento Financial and runs on donuts and iced cappuccinos. Shen pays her in donuts to help with BattlesVille, and she entered the race to make Anthony look stupid. Vindictive, loud and never full, she'd buy any café that won't sweeten her coffee. Mr. Lumpy, her baby, goes everywhere with her.",
	"shen": "Shen Viento runs El Viento Technics and BattlesVille, a car-combat tournament with missiles and very few rules. He finds his brothers' toy race adorable, so he entered to win their cups and lure their viewers to the real fun. Theatrical and superior, he has a darker side who keeps what he likes: Lord Shen.",
	"lucius_jozi": "Lucius Viento runs El Viento Power, and his wife, Jozi, comes from the realm of PahVahl. Racing RC cars was Jozi's idea, and Wheel-Ball is their own sport. Her banded hands can't work a remote, so Lucius drives and she navigates. She's never wrong. He finds it very annoying. Left in three, babe.",
	"saint_germain": "St. Germain has studied with masters, dueled champions and raced chariots over a very, very long life. He watches from the shadows, curious how humans grow when they're pushed. A tiny car and a whole state to race across may be the one thing left that can still surprise him.",
	"vice_dean": "Vice Dean James Starmer carries a cane he doesn't need and a top hat he absolutely does. His college theater has one working spotlight and a curtain held up with tape, so he entered to fix it, and to fund his cover band, Lincoln Perk. Waste his time on the track and you'll take Icelandic Folk Music Theory.",
	"winona": "Winona White has run Summers Brew since the late 1980s, and she's far older than she looks. Warm, unhurried and a little bit magic, she calls everyone \"dear.\" When Eliza threatened to buy the café and turn it into a car orphanage, Winona entered to buy the land outright. Everything happens for a reason, dear.",
	"mr_e": "Mr. E is Casandra's partner and the genius who built her car, the Shot Caller, in one bored afternoon. He vapes, he sulks and he insists that cars win races, not drivers. When Casandra teased that he had no car of his own, he offered his rude robot sidekick, Rob-E, half the winnings to race. Bing Bang Wahzoom.",
	"grey": "Grey Elwin is Vincenzo's quiet, loyal assistant. Nobody knows he was once Elvis Santiago of the Orangeside Study Crew, or that he slipped a tracking chip into each of his friends back in college. With Chase, Amelia, Tyrone and Wilson all on one track, he entered to see how they're doing. Up close.",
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
	# (Nov 23) The bios are longer now (up to 329 characters): the box takes
	# the panel's whole right side above the special, so they fit unscrolled.
	PRUI.label(info, "BIO", 18, "heavy", PRUI.AMBER).position = Vector2(420, 60)
	_bio = ScrollText.make(info, Rect2(420, 86, 520, 190), 19, "medium", Color(1, 1, 1, 0.88))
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
	var born := birthday_line(str(d.id))
	_bio.set_text((born + "\n\n" if born != "" else "") + (bio if bio != "" else str(d.blurb)))
	_special.text = "BATTLESVILLE SPECIAL: " + BattleSpecials.name_of(str(d.id))
	var names: Array[String] = []
	for id in d.cars:
		names.append(str(Garage.car(id).name))
	_cars.text = ("CAR: " if names.size() == 1 else "CARS: ") + ", ".join(names)
	_yours.text = "YOUR DRIVER" if k == Roster.selected else ""


func _pick(k: int) -> void:
	Roster.choose(k)
	Garage.choose(maxi(Garage.own_car(Roster.DRIVERS[k]), 0))   # (their one car, in its saved paint)
	Music.play_sfx("car_select")
	_show(k)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
