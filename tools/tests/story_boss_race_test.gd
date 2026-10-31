extends SceneTree
## Racing Story Mode's boss race, raced for real (Oct 31): Chase (driven by
## the AI) against Samantha at the Merry Den Mall, to the finish line; the
## race must hand back to the story (a "SAMANTHA BEATEN" or "SAMANTHA WINS"
## card). Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/story_boss_race_test.gd -- --no-dev
var f := 0
var rm: Node
var done := false


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	OS.set_environment("NO_REPLAY", "1")
	StoryRacing.reset()
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	StoryRacing.active = true
	StoryRacing.driver = "chase"
	StoryRacing.start_boss()


func _process(_d: float) -> bool:
	f += 1
	if rm == null:
		rm = get_first_node_in_group("race_manager")
		if rm:
			var ai := AIDriver.new()
			ai.name = "AIDriver"
			ai.car = rm.car
			ai.skill = 1.0
			ai.main_route = rm.main_route
			ai.high_route = rm.high_route
			rm.car.bot = true
			rm.car.add_child(ai)
	if current_scene and current_scene.name == "StoryPlayer" and not done:
		done = true
		var q: Array = StoryRacing.queue
		var card := str(q[0].get("card", ""))
		print("BOSS_RACE_RESULT %s after %.0f s (%s)" % [card, f / 60.0, "unlocked" if Roster.is_available("samantha") else "still locked"])
		quit(0 if card in ["SAMANTHA BEATEN", "SAMANTHA WINS"] else 1)
	if f > 60 * 400:
		print("BOSS_RACE_RESULT timed out")
		quit(2)
	return false
