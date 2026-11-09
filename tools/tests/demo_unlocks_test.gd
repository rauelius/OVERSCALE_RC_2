extends SceneTree
## (Nov 9, Rauel's Demo update) The Demo's levels open in order by playing,
## and each story stops at the Demo's last level. Run as the Demo, with a
## fresh save (HOME set to an empty folder):
##   HOME=$(mktemp -d) godot --headless --path . -s res://tools/tests/demo_unlocks_test.gd -- --demo --no-dev
var failed := 0
const BC := preload("res://scripts/stunt/basher_career.gd")


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		failed += 1


func _cards(q: Array) -> Array:
	return q.map(func(x): return str(x.get("card", x.get("scene", ""))))


func _initialize() -> void:
	_ok(Edition.is_demo() and not Edition.is_dev(), "run as the Demo, as a player")
	# Basher Park: both score tiers and S-C-A-L-E open the next park.
	_ok(Edition.level_allowed("basher", "airport") and not Edition.level_allowed("basher", "high_school"), "Basher: the airport open, School Grounds not")
	var g: Dictionary = BC.record("airport", "amelia").goals
	g["score1"] = true
	g["score2"] = true
	_ok(not Edition.level_allowed("basher", "high_school"), "Basher: both scores without S-C-A-L-E don't open School Grounds")
	g["letters"] = true
	_ok(Edition.level_allowed("basher", "high_school") and not Edition.level_allowed("basher", "mall"), "Basher: with S-C-A-L-E, School Grounds opens (the mall not yet)")
	_ok(BC.unlocked_count("amelia") == 2, "Basher Career: two parks open for that driver")
	var h: Dictionary = BC.record("high_school", "amelia").goals
	for k in ["score1", "score2", "letters"]:
		h[k] = true
	var m: Dictionary = BC.record("mall", "amelia").goals
	for k in ["score1", "score2", "letters"]:
		m[k] = true
	_ok(Edition.level_allowed("basher", "mall") and BC.unlocked_count("amelia") == 3, "Basher: the mall opens; Career stops at the Demo's three parks")
	_ok(not Edition.level_allowed("basher", "meriden_skatepark"), "Basher: the fourth park stays in the full game")
	_ok(str(BC.unlock_lines(2)[0]).contains("FULL GAME"), "Basher: the mall's gate says the rest are in the full game: %s" % [BC.unlock_lines(2)])
	# BattlesVille: a tour win opens the next level; the story stops after three.
	_ok(Edition.level_allowed("battle", "rooftop") and not Edition.level_allowed("battle", "missile_site"), "BattlesVille: the mall open, Meshomasic not")
	CTTour.data().unlocked = 2
	_ok(Edition.level_allowed("battle", "missile_site") and not Edition.level_allowed("battle", "washington_park"), "BattlesVille: after the mall, Meshomasic opens")
	CTTour.data().unlocked = 4
	_ok(Edition.level_allowed("battle", "washington_park") and not Edition.level_allowed("battle", "trailer_park"), "BattlesVille: Washington Park opens; Groton stays in the full game")
	StoryBattle.driver = "amelia"
	StoryBattle.run().level = 3
	StoryBattle.queue = []
	StoryBattle.carry_on()
	_ok(_cards(StoryBattle.queue).back() == "THREE LEVELS OPEN", "BattlesVille story: after Washington Park, the Demo's end card: %s" % [_cards(StoryBattle.queue)])
	# Wheel-Ball: each story win opens the next arena; the story stops after three.
	_ok(Edition.level_allowed("soccar", "trinity_stadium") and not Edition.level_allowed("soccar", "butternut_hollow_park"), "Wheel-Ball: VIM Stadium open, Butternut not")
	SocStory.driver = "amelia"
	SocStory.run().match = 0
	SocStory.after_match(true)
	_ok(Edition.level_allowed("soccar", "butternut_hollow_park") and not Edition.level_allowed("soccar", "spartans_field"), "Wheel-Ball: a story win opens Butternut Hollow Park")
	SocStory.queue = []
	SocStory.carry_on()
	_ok(_cards(SocStory.queue).has("ARENA OPEN: BUTTERNUT HOLLOW PARK"), "Wheel-Ball story: the arena-open card: %s" % [_cards(SocStory.queue)])
	SocStory.after_match(true)
	SocStory.after_match(true)
	_ok(Edition.level_allowed("soccar", "spartans_field") and not Edition.level_allowed("soccar", "middletown_industrial"), "Wheel-Ball: Spartan's Field opens; Middletown stays in the full game")
	SocStory.queue = []
	SocStory.carry_on()
	_ok(_cards(SocStory.queue).back() == "THREE ARENAS OPEN", "Wheel-Ball story: after Spartan's Field, the Demo's end card: %s" % [_cards(SocStory.queue)])
	SocStory.run().match = 0
	_ok(Edition.level_allowed("soccar", "spartans_field"), "Wheel-Ball: a new story run keeps the arenas open")
	print("DEMO_UNLOCKS_RESULT failed=%d" % failed)
	quit(failed)
