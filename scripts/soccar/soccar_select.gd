extends ModeSelect
## The WheelBall menu (Soc-Car until Oct 15): the arena (the twelve from Rauel's doc with his arena
## logos and thumbnails; ModeSelect; Trinity Stadium built so far), the
## match (LB/RB: 1v1, 2v2, 3v3 against the AI, or Practice) and how good
## the AI is (X: rookie, pro, all-star). You drive the driver and car
## chosen before this.

const ARENAS := [
	["Trinity Stadium", "res://scenes/soccar/trinity.tscn"],
	["Butternut Hollow Park", ""], ["Spartan's Field", ""], ["Middletown Industrial", ""],
	["Cresponia Coliseum", ""], ["Neo Canada", ""], ["Meriden Transfer Station", ""],
	["Mystic Aquarium", ""], ["VanDrek Observatory", ""], ["Wallingford Farm", ""],
	["Secret Temple", ""], ["East Haven Beaches", ""],
]
const SKILLS := [["ROOKIE", 0.35], ["PRO", 0.6], ["ALL-STAR", 0.9]]
const MATCHES := [["1 V 1", 1, false], ["2 V 2", 2, false], ["3 V 3", 3, false], ["PRACTICE", 1, true]]

static var _match_i := 0
var _skill_i := 1


func setup() -> void:
	title = "WHEELBALL"
	tagline = "RC CAR SOCCER. FIVE MINUTES. HIT THE BALL INTO THEIR GOAL; THE ONE ABOVE IT IS WORTH 3."
	art = "soccar"                 # (the arena logos and thumbnails' folder)
	title_art = "wheelball"        # (no picture yet: the name in text; soccar.png says SOC-CAR)
	hints = [PRUI.A + ["Start"], ["LB", Color(0.85, 0.85, 0.9), "Match"], PRUI.X + ["AI level"], PRUI.B + ["Back"]]
	for i in SKILLS.size():
		if is_equal_approx(float(SKILLS[i][1]), SocManager.skill):
			_skill_i = i
	SocManager.skill = float(SKILLS[_skill_i][1])
	for a: Array in ARENAS:
		var id := str(a[0]).to_lower().replace("'", "").replace(" ", "_")
		var song := String(Music.CREDITS.get("sc_" + id, "")).trim_prefix("Music: ")
		entries.append({"id": id, "name": a[0], "sub": "ARENA", "scene": a[1],
			"info": "Five minutes, overtime on a tie.\n%s" % song})


func extra_text() -> String:
	var m: Array = MATCHES[_match_i]
	return "MATCH: %s  (LB / RB)    AI: %s  (X)" % [m[0], SKILLS[_skill_i][0]]


func extra_input(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			_match_i = posmod(_match_i + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), MATCHES.size())
			return true
		if event.button_index == JOY_BUTTON_X:
			_cycle_skill()
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_match_i = (_match_i + 1) % MATCHES.size()
			return true
		if event.keycode == KEY_X:
			_cycle_skill()
			return true
	return false


func _cycle_skill() -> void:
	_skill_i = (_skill_i + 1) % SKILLS.size()
	SocManager.skill = float(SKILLS[_skill_i][1])


func start(index: int) -> void:
	var m: Array = MATCHES[_match_i]
	SocManager.team_size = int(m[1])
	SocManager.practice = bool(m[2])
	get_tree().change_scene_to_file(str(entries[index].scene))
