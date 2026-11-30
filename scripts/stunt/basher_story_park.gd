class_name BasherStoryPark
extends Node
## (Nov 25, 2026) The Basher Park Story inside a park (BasherStory.attach
## puts it under the StuntManager). The park's 3D cast (StoryActor) stand at
## their spots; drive up close and their lines play (Rauel Q7) in the
## tutorial's talking box (Q9), each with its voice, moving on when the voice
## ends (Q10; A: next line, B: the rest of the moment, Q11). While they talk
## the car stops and the camera cuts to them (Q8). The next giver has a
## marker over their head and an arrow at the screen's edge (Q12).
## Missions go in order, each the park's own goal: a named gap, a score in a
## 2-minute attempt (Q5), or S-C-A-L-E (the letters show when that mission
## starts). After the last one: the park's ending, then BasherStory.finish_park
## (its comic page, the next park). The optional opens after its mission, when
## its giver isn't busy with the current one.
## Free roam: no run clock (only during a score attempt), nothing goes into
## Free Play's or Career's saves (StuntManager's STORY mode).
## (Nov 26, the new faces) Six bonuses have new givers who aren't busy with
## the main missions (so they open on the first run), under a blue beam;
## they say a miss line when you bail near the gap and stay, once it's done,
## for one "done" line a visit. Every park has a chatter cameo (5 lines, no
## marker, saved as heard). Givers and cameos have their RC cars parked by
## them; Snakes' mop, Vincenzo's phone and Tyrone's flyers are simple shapes
## in the hand.

## Each park: its clip set, its missions in order, the optional and the
## ending. A cast entry: [driver id, spot (ground found below it)]. Clips by
## moment (before / after / end), per character, played in turn as that
## character speaks (the first one at once).
const PARKS := {
	"airport": {
		"clips": "res://assets/animations/story/airport.res",
		"doors": true,
		"props": [["thenny_car", Vector3(-46, 0, 46)]],
		"missions": [
			{"id": "m1", "goal": {"gap": "Loading Dock Gap"}, "cast": [["thenny", Vector3(-50, 0, 40)]],
				"before": {"thenny": ["Bored (Standing Around Bored Idle)", "Pointing (Pointing With Arm Bent)"]},
				"after": {"thenny": ["Cheering (Male Cheering With Two Fists Pump)"]}},
			{"id": "m2", "goal": {"score": 5000}, "cast": [["thenny", Vector3(-50, 0, 40)]],
				"before": {"thenny": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"]},
				"after": {"thenny": ["Excited (Super Excited)"]}},
			{"id": "m3", "goal": {"score": 15000}, "cast": [["thenny", Vector3(-50, 0, 40)]],
				"before": {"thenny": ["Being Cocky (Cocky Lean Back)"]},
				"after": {"thenny": ["Wiping Sweat (Wiping Sweat Idle)", "Male Dynamic Pose (Floating, Legs Raised, Arms Extended Upwards)"]},
				"opens_doors": true},
			{"id": "m4", "goal": {"letters": true}, "cast": [["thenny", Vector3(-14, 0, 40)]],
				"before": {"thenny": ["Talking (General Conversation)", "Pointing (Pointing With Arm Bent)"]}},
		],
		"opt": {"opens_after": "m3", "goal": {"gap": "Jet Fuel Jump"}, "cast": [["noah", Vector3(104, 0, -20)]], "cars": true,
			"before": {"noah": ["Excited (Super Excited)", "Pointing (Pointing With Arm Bent)", "Being Cocky (Cocky Lean Back)"]},
			"after": {"noah": ["Cheering (Male Cheering With Two Fists Pump)", "Taunt (Flexing Muscles)"]},
			"miss": ["Disappointed (Disappointed \"Awe-Shucks\")", "Standing Thumbs Up (Giving Thumbs Up While Standing)"], "done": {"noah": ["Waving (Waving With Both Hands)"]}},
		# (Nov 29, Rauel Q15) No mop and no shovel clip: Snakes just talks.
		"cameo": {"cast": [["snakes", Vector3(-60, 0, -20)]], "face": Vector3(-60, 0, -8),
			"clips": {"snakes": ["Talking (General Conversation)", "Shrugging (Shoulder Shrug)", "Pointing Forward (Looking Down Then Pointing Forward)", "Telling A Secret", "Talking (General Conversation)"]}},
		"end": {"cast": [["thenny", Vector3(-14, 0, 40)]],
			"clips": {"thenny": ["Cheering (Male Cheering With Two Fists Pump)", "Talking (General Conversation)", "Hip Hop Dancing (Female Hip Hop 'Raise The Roof' Dancing)"]}},
	},
	"high_school": {
		"clips": "res://assets/animations/story/high_school.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Fountain Gap"}, "cast": [["vice_dean", Vector3(-38, 0.6, -5)], ["thenny", Vector3(-38, 0.6, 3)]],
				"before": {"vice_dean": ["Standing Arguing (Standing And Arguing With Another Person)", "Pointing (Pointing With Arm Bent)"],
					"thenny": ["Being Cocky (Cocky Lean Back)", "Laughing (Laughing Standing)"]},
				"after": {"vice_dean": ["Thinking (Thinking While Standing)"], "thenny": ["Angry Gesture (Angrily Pumping Fists Forward)"]}},
			{"id": "m2", "goal": {"gap": "Bus Roof Transfer"}, "cast": [["vice_dean", Vector3(136, 0, -88)], ["thenny", Vector3(136, 0, -82)]],
				"before": {"vice_dean": ["Pointing (Pointing With Arm Bent)", "Threatening (Being Threatening While Standing)"], "thenny": ["Telling A Secret"]},
				"after": {"vice_dean": ["Reacting (Being Surprised And Looking Right)", "Look Away Gesture (Sarcastically Looking Away)"], "thenny": ["Laughing (Laughing Standing)"]}},
			{"id": "m3", "goal": {"score": 15000}, "cast": [["vice_dean", Vector3(-11, 0, -15)], ["thenny", Vector3(-23, 0, -13)]],
				"before": {"vice_dean": ["Taunt (Taunting Pointing At Wrist)"], "thenny": ["Terrified (Being Terrified While Standing)", "Rallying (Rallying The Crowd To Make Them Cheer)"]},
				"after": {"vice_dean": ["Look Away Gesture (Sarcastically Looking Away)"], "thenny": ["Male Dynamic Pose (Floating, Left Leg Bent, Hands Spread)"]}},
			{"id": "m4", "goal": {"letters": true}, "cast": [["vice_dean", Vector3(-11, 0, -15)]],
				"before": {"vice_dean": ["Dismissing Gesture (Dismissing With Back Hand)"]}},
		],
		"opt": {"opens_after": "m3", "goal": {"gap": "Field Goal"}, "cast": [["thenny", Vector3(36, 0, 134)]],
			"before": {"thenny": ["Pointing Forward (Looking Down Then Pointing Forward)"]},
			"after": {"thenny": ["Cheering (Male Cheering With Two Fists Pump)", "Silly Dancing (Silly Dancing The Cabbage Patch)"]}},
		"cameo": {"cast": [["tyrone", Vector3(151, 0, -16)]], "face": Vector3(160, 0, -16), "props": {"tyrone": "flyers@high_school_cameo_05"},
			"clips": {"tyrone": ["Waving (Waving With Both Hands)", "Hiding (Crouched Hiding To Ducking)", "Talking (General Conversation)", "Being Cocky (Cocky Lean Back)", "Happy (Standing Happily)"]}},
		"end": {"cast": [["vice_dean", Vector3(-43, 6, -108)], ["thenny", Vector3(-35, 6, -108)]],
			"clips": {"vice_dean": ["Acknowledging (Acknowledging Gesture)", "Annoyed Head Shake (Shaking Head No Annoyed)", "Thinking (Thinking While Standing)"],
				"thenny": ["Catwalk Sequence 01 (Male Sequence - Turn Left, Turn Right)"]}},
	},
	"mall": {
		"clips": "res://assets/animations/story/mall.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Glass Elevator Leap"}, "cast": [["vincenzo", Vector3(-46, 0.6, -1)], ["samantha", Vector3(-40, 0.6, 2)]],
				"before": {"vincenzo": ["Being Cocky (Cocky Lean Back)", "Angry Gesture (Angry Forward Gesture)"], "samantha": ["Taunt Gesture (Sporty Granny Taunting Gesture)"]},
				"after": {"vincenzo": ["Cheering (Male Cheering With Two Fists Pump)"], "samantha": ["Standing Clap (Sitting To Standing Wide Clap)"]}},
			{"id": "m2", "goal": {"gap": "South Balcony Gap"}, "cast": [["samantha", Vector3(-18, 14.6, 40)], ["vincenzo", Vector3(-24, 14.6, 40)]],
				"before": {"samantha": ["Strong Gesture (Sporty Granny Strong Gesture)"], "vincenzo": ["Angry Gesture (Angry Forward Gesture)"]},
				"after": {"samantha": ["Laughing (Laughing Standing)"], "vincenzo": ["Disappointed (Disappointed \"Awe-Shucks\")"]}},
			{"id": "m3", "goal": {"score": 20000}, "cast": [["vincenzo", Vector3(20, 0.6, -2)], ["samantha", Vector3(25, 0.6, 2)]],
				"before": {"vincenzo": ["Talking (General Conversation)", "Cocky Head Turn (Turning Head To The Side In A Cocky Manner)"], "samantha": ["Head Gesture (Gesturing Head Side To Side)"]},
				"after": {"vincenzo": ["Excited (Super Excited)"], "samantha": ["Happy (Standing Happily)"]}},
			{"id": "m4", "goal": {"letters": true}, "cast": [["vincenzo", Vector3(20, 0.6, -2)], ["samantha", Vector3(25, 0.6, 2)]],
				"before": {"vincenzo": ["Arm Gesture (Gesturing With Arm To The Side)"], "samantha": ["Pointing (Pointing With Arm Bent)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"gap": "Pretzel Stand Drop"}, "cast": [["chase", Vector3(-28, 14.6, -35)], ["amelia", Vector3(-23, 14.6, -35)]],
			"before": {"amelia": ["Happy (Standing Happily)"], "chase": ["Nervously Look Around (Nervously Looking Around Left To Right -  Loop)"]},
			"after": {"chase": ["Bashful (Being Bashful While Standing)"], "amelia": ["Laughing (Laughing Standing)"]}},
		"cameo": {"cast": [["noah", Vector3(-17.6, 14.6, -41.5)]], "face": Vector3(-28, 14, -35),
			"clips": {"noah": ["Hiding (Crouched Hiding To Ducking)", "Crouch Idle", "Crouch Idle", "Nervously Look Around (Nervously Looking Around Left To Right -  Loop)", "Standing Thumbs Up (Giving Thumbs Up While Standing)"]}},
		"end": {"cast": [["vincenzo", Vector3(20, 0.6, -2)], ["samantha", Vector3(25, 0.6, 2)]],
			"clips": {"vincenzo": ["Victory Idle (Big Vegas Victory Idle)"], "samantha": ["Laughing (Laughing Standing)"]}},
	},
	# ---------------------------------------------------- stage 2 (Nov 25)
	"meriden_skatepark": {
		"clips": "res://assets/animations/story/meriden_skatepark.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Meriden Five-Stair"}, "cast": [["thenny", Vector3(80, 2.4, 70)]],
				"before": {"thenny": ["Look Around (Look Around Nervously)", "Being Cocky (Cocky Lean Back)"]},
				"after": {"thenny": ["Wiping Sweat (Wiping Sweat Idle)"]}},
			{"id": "m2", "goal": {"gap": "Love Seat Leap"}, "cast": [["thenny", Vector3(-18, 0, 36)]],
				"before": {"thenny": ["Male Dance Pose (Legs Spread Leaning Left)"]},
				"after": {"thenny": ["Wiping Sweat (Wiping Sweat Idle)"]}},
			{"id": "m3", "goal": {"gap": "El Viento Gap"}, "cast": [["thenny", Vector3(-24, 0, 4)]],
				"before": {"thenny": ["Male Standing Pose (Left Leg On Object, Left Hand On Knee, Right Hand On Hip)"]},
				"after": {"thenny": ["Terrified (Being Terrified While Standing)", "Pointing (Pointing With Arm Bent)"]}},
			{"id": "boss", "goal": {"comp": true}, "cast": [["thenny", Vector3(73, 4.5, -74)]],
				"before": {"thenny": ["Rallying (Rallying The Crowd To Make Them Cheer)", "Male Dynamic Pose (Floating, Legs Raised, Arms Extended Upwards)"]},
				"after": {"thenny": ["Defeat (Covering Face In Shame After Defeat)", "Standing Thumbs Up (Giving Thumbs Up While Standing)"]},
				"lost": {"thenny": ["Victory (Celebrating After A Win)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"gap": "Office Hours"}, "cast": [["shen", Vector3(-26, 0, -46)], ["eliza", Vector3(-22, 0, -46)]], "cars": true,
			"before": {"shen": ["Being Cocky (Cocky Lean Back)", "Pointing (Pointing With Arm Bent)"], "eliza": ["Annoyed Head Shake (Shaking Head No Annoyed)", "Female Standing Pose (Hands On Hips Looking Over Shoulder)"]},
			"after": {"shen": ["Clapping (Clap While Standing)", "Thinking (Thinking While Standing)"], "eliza": ["Happy (Standing Happily)", "Look Away Gesture (Sarcastically Looking Away)"]},
			"miss": ["Laughing (Laughing Standing)", "Dismissing Gesture (Dismissing With Hand Forward)"], "done": {"shen": ["Dismissing Gesture (Dismissing With Hand Forward)"]}},
		"cameo": {"cast": [["vincenzo", Vector3(-33, 0, 36)]], "face": Vector3(-18, 0, 36), "props": {"vincenzo": "phone"},
			"clips": {"vincenzo": ["Texting (Standing Texting On Phone)", "Being Cocky (Cocky Lean Back)", "Look Around (Look Around Nervously)", "Shrugging (Shoulder Shrug)", "Pointing (Pointing With Arm Bent)"]}},
		"end": {"cast": [["thenny", Vector3(73, 4.5, -74)]],
			"clips": {"thenny": ["Shrugging (Shoulder Shrug)", "Pointing (Pointing Behind With Thumb)"]}},
	},
	"east_haven": {
		"clips": "res://assets/animations/story/east_haven.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Diner Hop"}, "cast": [["mr_e", Vector3(-45, 0, -58)], ["rob_e", Vector3(-41, 0, -61)]],
				"before": {"mr_e": ["Bored (Standing Around Bored Idle)", "Pointing (Pointing With Arm Bent)"]},
				"after": {"mr_e": ["Dismissing Gesture (Dismissing With Hand Forward)"]}},
			{"id": "m2", "goal": {"objects": 5}, "cast": [["mr_e", Vector3(-45, 0, -58)], ["rob_e", Vector3(-41, 0, -61)]],
				"before": {"mr_e": ["Annoyed Head Shake (Shaking Head No Annoyed)"]},
				"after": {"mr_e": ["Thinking (Thinking While Standing)"]}},
			{"id": "m3", "goal": {"gap": "East Haven Gap"}, "cast": [["mr_e", Vector3(-92, 0, 28)], ["rob_e", Vector3(-88, 0, 30)]],
				"before": {"mr_e": ["Pointing Forward (Looking Down Then Pointing Forward)"]},
				"after": {"mr_e": ["Reacting (Being Surprised And Looking Right)", "Defeated (Showing Frustration After A Loss)"]}},
			{"id": "m4", "goal": {"letters": true}, "cast": [["mr_e", Vector3(-92, 0, 28)], ["rob_e", Vector3(-88, 0, 30)]],
				"before": {"mr_e": ["Talking (General Conversation)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"gap": "Seafood Alley Gap"}, "cast": [["wilson", Vector3(70, 0, 66)]], "cars": true,
			"before": {"wilson": ["Standing Greeting (Greeting While Standing)", "Shrugging (Shoulder Shrug)", "Pointing Forward (Looking Down Then Pointing Forward)"]},
			"after": {"wilson": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)", "Telling A Secret"]},
			"miss": ["Thinking (Thinking While Standing)", "Shrugging (Shoulder Shrug)"], "done": {"wilson": ["Neutral Idle"]}},
		"cameo": {"cast": [["casandra", Vector3(-102.6, 0, 17.4)]], "face": Vector3(-100, 0, 24.6),
			"clips": {"casandra": ["Female Standing Pose (Hands On Hips Looking Over Shoulder)", "Cocky Head Turn (Turning Head To The Side In A Cocky Manner)", "Talking (General Conversation)", "Happy (Standing Happily)", "Dismissing Gesture (Dismissing With Hand Forward)"]}},
		"end": {"cast": [["mr_e", Vector3(-45, 0, -58)], ["rob_e", Vector3(-41, 0, -61)]],
			"clips": {"mr_e": ["Shrugging (Shoulder Shrug)", "Waving"]}},
	},
	"daffodil": {
		"clips": "res://assets/animations/story/daffodil.res",
		"missions": [
			{"id": "m1", "goal": {"objects": 5}, "cast": [["winona", Vector3(-14, 12, -80)], ["tabitha", Vector3(-10, 12, -78)]],
				"before": {"winona": ["Bartending (Pouring And Serving Drinks)", "Happy Idle (Happy Idle Variation 2)"], "tabitha": ["Bored (Standing Around Bored Idle)"]},
				"after": {"tabitha": ["Look Around (Look Around Nervously)"], "winona": ["Happy Idle (Happy Idle Variation 2)"]}},
			{"id": "m2", "goal": {"gap": "Ring Toss Drop"}, "cast": [["tabitha", Vector3(-34, 5, 124)]],
				"before": {"tabitha": ["Pointing (Pointing With Arm Bent)"]},
				"after": {"tabitha": ["Happy (Standing Happily)", "Look Away Gesture (Sarcastically Looking Away)"]}},
			{"id": "m3", "goal": {"gap": "Ferris Fling"}, "cast": [["winona", Vector3(-46, 5, 112)], ["tabitha", Vector3(-42, 5, 112)]],
				"before": {"winona": ["Arm Gesture (Gesturing With Arm To The Side)"], "tabitha": ["Look Around (Look Around Nervously)"]},
				"after": {"winona": ["Clapping (Clap While Standing)"], "tabitha": ["Reacting (Being Surprised And Looking Right)"]}},
			{"id": "m4", "goal": {"letters": true}, "cast": [["tabitha", Vector3(-10, 12, -78)], ["winona", Vector3(-14, 12, -80)]],
				"before": {"tabitha": ["Shrugging (Shoulder Shrug)"], "winona": ["Bartending (Pouring And Serving Drinks)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"gap": "Mirror Lake Dock Gap"}, "cast": [["thenny", Vector3(-30, 0.6, 176)]],
			"before": {"thenny": ["Angry Point (Quickly Pointing Angrily Forward)", "Male Standing Pose (Left Hand On Hip)"]},
			"after": {"thenny": ["Male Dynamic Pose (Floating, Left Leg Bent, Hands Spread)"]}},
		"cameo": {"cast": [["amelia", Vector3(-59.9, 5, 106.3)]], "face": Vector3(-62, 5, 91),
			"clips": {"amelia": ["Joyful Jump (Ecstatic Jumping With Both Legs And Arms)", "Laughing (Laughing Standing)", "Telling A Secret", "Look Around (Look Around Nervously)", "Waving (Waving With Both Hands)"]}},
		"end": {"cast": [["winona", Vector3(-14, 12, -80)], ["tabitha", Vector3(-10, 12, -78)]],
			"clips": {"winona": ["Waving (Waving With Both Hands)"], "tabitha": ["Thinking (Thinking While Standing)"]}},
	},
	"cheshire_skatepark": {
		"clips": "res://assets/animations/story/cheshire_skatepark.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Spine Transfer"}, "cast": [["lucius", Vector3(-96, 7, -40)], ["jozi", Vector3(-92, 7, -40)]],
				"before": {"lucius": ["Talking (Asking A Question With One Hand)"], "jozi": ["Pointing Gesture (Aj Pointing Gesture)"]},
				"after": {"jozi": ["Happy (Standing Happily)"], "lucius": ["Shrugging (Shoulder Shrug)"]}},
			{"id": "m2", "goal": {"gap": "Mind the Gap"}, "cast": [["anthony", Vector3(76, 0, 40)]],
				"before": {"anthony": ["Excited (Super Excited)", "Pointing (Pointing With Arm Bent)"]},
				"after": {"anthony": ["Joyful Jump (Ecstatic Jumping With Both Legs And Arms)"]}},
			{"id": "m3", "goal": {"gap": "Bridge Skid Slide"}, "cast": [["lucius", Vector3(66, 9.5, -20)], ["jozi", Vector3(70, 9.5, -22)]],
				"before": {"lucius": ["Pointing Forward (Looking Down Then Pointing Forward)"], "jozi": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"]},
				"after": {"jozi": ["Laughing (Laughing Standing)"], "lucius": ["Happy (Standing Happily)"]}},
			# (Nov 25, Rauel: Grey is the second boss) Anthony's mission 4 is
			# the competition with Grey on the board: Anthony's lines, then
			# Grey's; won: Grey's, then Anthony's; lost: Grey's, then retry.
			{"id": "m4", "goal": {"comp": true}, "cast": [["anthony", Vector3(-88, 7, -40)], ["lucius", Vector3(-96, 7, -40)], ["jozi", Vector3(-92, 7, -40)], ["grey", Vector3(-108, 7, -40)]],
				"before_moments": ["cheshire_skatepark_m4_before", "cheshire_skatepark_boss_before"],
				"after_moments": ["cheshire_skatepark_boss_after", "cheshire_skatepark_m4_after"],
				"lost_moment": "cheshire_skatepark_boss_lost",
				"before": {"anthony": ["Rallying (Rallying The Crowd To Make Them Cheer)"], "grey": ["Texting (Standing Texting On Phone)", "Talking (General Conversation)"]},
				"after": {"anthony": ["Cheering (Male Cheering With Two Fists Pump)"], "jozi": ["Bored (Standing Around Bored Idle)"], "grey": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"]},
				"lost": {"grey": ["Texting (Standing Texting On Phone)"]}},
		],
		# (Nov 29, Rauel Q15/Q16) No mop; Laughing in place of the shovel clip.
		"opt": {"opens_after": "m2", "goal": {"gap": "Corner Bowl Launch Wall"}, "cast": [["snakes", Vector3(-60, 0, -80)]], "cars": true,
			"before": {"snakes": ["Bored (Standing Around Bored Idle)", "Pointing (Pointing With Arm Bent)", "Telling A Secret"]},
			"after": {"snakes": ["Laughing (Laughing Standing)", "Being Cocky (Cocky Lean Back)"]},
			"miss": ["Shrugging (Shoulder Shrug)", "Pointing Forward (Looking Down Then Pointing Forward)"], "done": {"snakes": ["Laughing (Laughing Standing)"]}},
		"cameo": {"cast": [["samantha", Vector3(23, 1.2, 41)]], "face": Vector3(48, 0, -6),
			"clips": {"samantha": ["Taunt Gesture (Sporty Granny Taunting Gesture)", "Female Standing Pose (Hands On Hips Looking Over Shoulder)", "Strong Gesture (Sporty Granny Strong Gesture)", "Laughing (Laughing Standing)", "Pointing (Pointing With Arm Bent)"]}},
		"end": {"cast": [["lucius", Vector3(-96, 7, -40)], ["jozi", Vector3(-92, 7, -40)], ["anthony", Vector3(-88, 7, -40)]],
			"clips": {"lucius": ["Talking (General Conversation)"], "jozi": ["Being Cocky (Cocky Lean Back)"], "anthony": ["Waving (Waving With Both Hands)"]}},
	},
	"orange": {
		"clips": "res://assets/animations/story/orange.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Church Steps"}, "cast": [["grey", Vector3(-138, 16.1, -26)], ["olivia", Vector3(-134, 16.1, -26)]],
				"before": {"grey": ["Texting (Standing Texting On Phone)", "Standing Greeting (Greeting While Standing)"], "olivia": ["Standing Using Touchscreen Tablet (Female Using Touchscreen Tablet)"]},
				"after": {"olivia": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"]}},
			{"id": "m2", "goal": {"gap": "Planter to Gazebo"}, "cast": [["olivia", Vector3(-44, 0.1, 28)], ["grey", Vector3(-40, 0, 30)]],
				"before": {"olivia": ["Hands Forward Gesture (Two Handed Forward Gesture)"], "grey": ["Texting (Standing Texting On Phone)"]},
				"after": {"olivia": ["Excited (Super Excited)"], "grey": ["Sarcastic Head Nod (Sarcastically Nodding Head Yes)"]}},
			{"id": "m3", "goal": {"gap": "Roof to Roof"}, "cast": [["grey", Vector3(110, 0, 80)], ["olivia", Vector3(114, 0, 80)]],
				"before": {"grey": ["Pointing (Pointing With Arm Bent)"], "olivia": ["Look Around (Look Around Nervously)"]},
				"after": {"olivia": ["Clapping (Clap While Standing)"], "grey": ["Texting (Standing Texting On Phone)"]}},
			{"id": "m4", "goal": {"letters": true}, "cast": [["grey", Vector3(24, 0.1, -12)], ["olivia", Vector3(24, 0, -6)]],
				"before": {"grey": ["Neutral Idle"], "olivia": ["Talking (General Conversation)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"objects": 5}, "cast": [["tyrone", Vector3(-24, 0, -64)]], "cars": true,
			"before": {"tyrone": ["Excited (Super Excited)", "Hands Forward Gesture (Two Handed Forward Gesture)", "Being Cocky (Cocky Lean Back)"]},
			"after": {"tyrone": ["Counting (Counting To Five On One Hand)", "Joyful Jump (Ecstatic Jumping With Both Legs And Arms)"]},
			"miss": ["Reacting (Being Surprised And Looking Right)", "Counting (Counting To Five On One Hand)"], "done": {"tyrone": ["Counting (Counting To Five On One Hand)"]}},
		"cameo": {"cast": [["rob_e", Vector3(-149, 19, -9)]], "face": Vector3(-130, 19, -9),
			"clips": {"rob_e": ["car:rock", "car:spin", "car:roll", "car:bounce", "car:turn"]}},
		"end": {"cast": [["olivia", Vector3(24, 0, -6)], ["grey", Vector3(24, 0.1, -12)]],
			"clips": {"olivia": ["Talking (Asking A Question With One Hand)"], "grey": ["Texting (Standing Texting On Phone)"]}},
	},
	"twain": {
		"clips": "res://assets/animations/story/twain.res",
		"missions": [
			{"id": "m1", "goal": {"gap": "Turret to Rooftop"}, "cast": [["vice_dean", Vector3(-86, 0, 4)]],
				"before": {"vice_dean": ["Standing Arguing (Standing And Arguing With Another Person)", "Pointing (Pointing With Arm Bent)"]},
				"after": {"vice_dean": ["Thoughtful Head Nod (Thoughtfully Nodding Head Yes)", "Look Away Gesture (Sarcastically Looking Away)"]}},
			{"id": "m2", "goal": {"gap": "Greenhouse Grab"}, "cast": [["vice_dean", Vector3(64, 0, 38)]],
				"before": {"vice_dean": ["Talking (General Conversation)"]},
				"after": {"vice_dean": ["Clapping (Clap While Standing)"]}},
			{"id": "m3", "goal": {"gap": "Cresponia Skid Slide"}, "cast": [["vice_dean", Vector3(56, 0, -46)]],
				"before": {"vice_dean": ["Arm Gesture (Gesturing With Arm To The Side)"]},
				"after": {"vice_dean": ["Reacting (Being Surprised And Looking Right)", "Threatening (Being Threatening While Standing)"]}},
			# (Rauel Q20-Q24) The final performance: Sliver drives at the same
			# time, chasing in bursts; outscore his 50,000 in 2 minutes.
			{"id": "boss", "goal": {"duel": 50000}, "cast": [["vice_dean", Vector3(-86, 0, -2)]],
				"before": {"vice_dean": ["Threatening (Being Threatening While Standing)", "Charge (Pointing Onward Charge)"]},
				"after": {"vice_dean": ["Defeat (Covering Face In Shame After Defeat)", "Quick Formal Bow"]},
				"lost": {"vice_dean": ["Victory (Celebrating After A Win)"]}},
		],
		"opt": {"opens_after": "m1", "goal": {"gap": "MTMouse Rail"}, "cast": [["saint_germain", Vector3(68, 0, -30)]], "cars": true,
			"before": {"saint_germain": ["Quick Formal Bow", "Arm Gesture (Gesturing With Arm To The Side)", "Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"]},
			"after": {"saint_germain": ["Clapping (Clap While Standing)", "Arm Gesture (Gesturing With Arm To The Side)"]},
			"miss": ["Male Standing Pose (Arms Behind Back)", "Thoughtful Head Nod (Thoughtfully Nodding Head Yes)"], "done": {"saint_germain": ["Neutral Idle"]}},
		"cameo": {"cast": [["thenny", Vector3(19.7, 0, 52.3)]], "face": Vector3(17.8, 0, 56.9),
			"clips": {"thenny": ["Look Around (Look Around Nervously)", "Terrified (Being Terrified While Standing)", "Telling A Secret", "Male Standing Pose (Left Hand On Hip)", "Male Dynamic Pose (Floating, Left Leg Bent, Hands Spread)"]}},
	},
}
## (Rauel Q23) Where each giver stands, shortened from the script's tables,
## for the NEXT line and the pause help.
const WHERE := {
	"airport:m1": "inside the hangar, by the big doors", "airport:m2": "inside the hangar, by the big doors",
	"airport:m3": "inside the hangar, by the big doors", "airport:m4": "on the apron, by the hangar doors",
	"airport:opt": "by the fuel truck on the apron",
	"high_school:m1": "in the courtyard, by the dry fountain", "high_school:m2": "at the bus line behind the cafeteria",
	"high_school:m3": "at the gym's double doors", "high_school:m4": "at the gym's double doors",
	"high_school:opt": "on the running track, by the east goalpost",
	"mall:m1": "on the lower concourse, by the planter launch", "mall:m2": "upstairs on the south side, by the fallen balcony",
	"mall:m3": "in Center Court, by the fountain", "mall:m4": "in Center Court, by the fountain",
	"mall:opt": "upstairs on the north ring, by the pretzel kiosk",
	"meriden_skatepark:m1": "on the raised terrace above the five-stair", "meriden_skatepark:m2": "on the deck between the small and medium bowls",
	"meriden_skatepark:m3": "on the deck by the spine", "meriden_skatepark:boss": "on the roll-in platform",
	"meriden_skatepark:opt": "on the half-pipe's deck, by the kicker",
	"east_haven:m1": "on the Town Green, by the dry fountain", "east_haven:m2": "on the Town Green, by the dry fountain",
	"east_haven:m3": "on Main Street, by the construction site gate", "east_haven:m4": "on Main Street, by the construction site gate",
	"east_haven:opt": "in the alley behind the bakery",
	"daffodil:m1": "at Winona's coffee stand, top of the midway", "daffodil:m2": "by the game booths in the carnival",
	"daffodil:m3": "at the foot of the Ferris wheel", "daffodil:m4": "at Winona's coffee stand, top of the midway",
	"daffodil:opt": "on the Mirror Lake boardwalk, by the dock",
	"cheshire_skatepark:m1": "on the parking terrace, by the drop-in", "cheshire_skatepark:m2": "in the east lane, by the gap decks",
	"cheshire_skatepark:m3": "on the steel half-pipe's deck", "cheshire_skatepark:m4": "on the parking terrace",
	"cheshire_skatepark:opt": "at the foot of the mega ramp's tower",
	"orange:m1": "on the church porch at the top of the hill", "orange:m2": "on the green, by the planter launch",
	"orange:m3": "in the back lane behind the diner", "orange:m4": "on the Orange Oval, by the gazebo",
	"orange:opt": "in the civic plaza, by Town Hall",
	"twain:m1": "on the front lawn, by the porch steps", "twain:m2": "in the back gardens, by the garden cart launch",
	"twain:m3": "in the carriage yard", "twain:boss": "on the front lawn", "twain:opt": "at the carriage house's arched doorway",
}
const NAMES := {"thenny": "T-HENNY", "vice_dean": "THE VICE DEAN", "vincenzo": "VINCENZO", "samantha": "SAMANTHA",
	"chase": "CHASE", "amelia": "AMELIA", "mr_e": "MR. E", "rob_e": "ROB-E", "winona": "WINONA", "tabitha": "TABITHA",
	"lucius": "LUCIUS", "jozi": "JOZI", "anthony": "ANTHONY", "grey": "GREY", "olivia": "OLIVIA",
	"noah": "NOAH", "shen": "SHEN", "eliza": "ELIZA", "wilson": "WILSON", "snakes": "SNAKES", "tyrone": "TYRONE",
	"saint_germain": "ST. GERMAIN", "casandra": "CASANDRA"}
const NICE := {"thenny": "T-Henny", "vice_dean": "the Vice Dean", "mr_e": "Mr. E", "rob_e": "Rob-E", "saint_germain": "St. Germain"}
## (Nov 26, Rauel Q33) The talk box's names that capitalize() gets wrong.
const SAY_NAME := {"T-HENNY": "T-Henny", "ROB-E": "Rob-E"}
## Lines' speaker names -> cast ids.
const WHO := {"ROB-E": "rob_e", "T-HENNY": "thenny", "VICE DEAN": "vice_dean", "VINCENZO": "vincenzo", "SAMANTHA": "samantha",
	"CHASE": "chase", "AMELIA": "amelia", "MR. E": "mr_e", "GREY": "grey", "OLIVIA": "olivia", "WINONA": "winona",
	"TABITHA": "tabitha", "ANTHONY": "anthony", "LUCIUS": "lucius", "JOZI": "jozi",
	"NOAH": "noah", "SHEN": "shen", "ELIZA": "eliza", "WILSON": "wilson", "SNAKES": "snakes", "TYRONE": "tyrone",
	"ST. GERMAIN": "saint_germain", "CASANDRA": "casandra"}
## Speakers with no reaction art (StoryPlayer's own faces).
const FACES := {"ROB-E": "res://assets/story/faces/rob_e.jpg"}
const TALK_RADIUS := 11.0
## (Nov 26) Bonus miss lines: a bail this near the gap (Rauel Q21), one line
## per 20 s at most (Q23).
const MISS_NEAR := 25.0
const MISS_COOLDOWN := 20.0
const ATTEMPT := 120.0
const LINE_GAP := 0.35
const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const BOX := Rect2(400, 12, 750, 126)
const FACE := 100.0
const VOICE := "res://assets/sfx/voice/%s.ogg"
## (Tests) no voices, quick lines.
static var test_fast := false

var sm: Node
var park := ""
var data: Dictionary
var actors := {}           # id -> StoryActor
var state := "idle"        # idle, talk, active, done
var mission := {}          # the mission talked about / being done ("" none)
var mission_id := ""
var attempt_left := 0.0
var lines_played: Array = []   # (tests) every voice id played
var _queue: Array = []
var _line: Array = []
var _line_t := 0.0
var _line_len := 0.0
var _gap_t := 0.0
var _after_talk: Callable
var _clips := {}           # id -> clips still to play this moment
var _talk_focus: Array = []
var _layer: CanvasLayer
var _box: Panel
var _face: TextureRect
var _text: Label
var _marker: Label3D
var _voice: AudioStreamPlayer
var _cam: Camera3D
var _doors: Array = []
var _props: Array = []
var _hooked := false
var objects_done: Array = []
var rival_score := 0.0       # the Estate duel: the Vice Dean's score
var _sliver: RCCar
var _sliver_ai: Node
var _beam: MeshInstance3D
var _next: Label
var _next_panel: Panel
var _arrow_poly: Polygon2D
var _arrow_root: Control
var _away_needed := false  # after a failed attempt: leave the giver first
var _tried := {}
var in_comp := false
var _beam2: MeshInstance3D       # (Nov 26, Rauel Q17-19) the blue bonus beam
var _cars := {}                  # owner id -> their parked RC car (Q12-14)
var _prop_kind := {}             # id -> "mop" / "phone" / "flyers@<line id>" (Q6-10)
var _faces_to := {}              # id -> the spot they look at from afar (Q36)
var _done_said := false          # the bonus giver's "done" line, once a visit (Q25)
var _bark_t := 0.0               # a miss line showing (no talk, no stop: Q24)
var _miss_i := 0
var _hanging := false             # (Nov 27) staying on after the park's ending
var _stay_giver := ""             # who asks "hang out or move on?"
var _stay_away := false           # just said "hang out": drive off before they ask again
var _choice_row: HBoxContainer
var _miss_cool := 0.0           # score missions already explained (retries skip the lines)


func _ready() -> void:
	data = PARKS.get(park, {})
	DriverVoice.muted = true
	_build_ui()
	TourVoice.ensure_buses()
	_voice = AudioStreamPlayer.new()
	_voice.bus = TourVoice.BUS
	add_child(_voice)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_begin.call_deferred()


func _exit_tree() -> void:
	DriverVoice.muted = false


func car() -> RCCar:
	return sm.get("car") as RCCar if sm else null


func _begin() -> void:
	# (A boss's competition run: the story waits; the run ends with
	# StuntManager's results and BasherStory.comp_done.)
	if BasherStory.comp_mission != "":
		in_comp = true
		return
	while car() == null or not bool(sm.get("running")):
		await get_tree().process_frame
	_hook()
	if bool(data.get("doors", false)) and not "m3" in _rec_done():
		_make_doors()
	for p: Array in data.get("props", []):
		_place_prop(str(p[0]), p[1])
	_letters(false)
	_objects(false)
	var hud = sm.get("hud")
	if hud:
		var lap = hud.get("_laptops")
		if lap:
			(lap as Label).visible = false   # (no laptops in the story)
		var lr = hud.get("_laptop_row")
		if lr:
			(lr as Control).visible = false
		hud.call("set_target_text", "BASHER PARK STORY")
	# Back from a boss's competition run: its result.
	if not BasherStory.comp_result.is_empty():
		var res: Dictionary = BasherStory.comp_result
		BasherStory.comp_result = {}
		for m: Dictionary in data.missions:
			if str(m.id) == str(res.mission):
				_comp_back(m, bool(res.won))
				return
	_refresh()


func _rec_done() -> Array:
	return BasherStory.park_rec(park).done


## The main mission up next ({} when they're all done).
func _next_mission() -> Dictionary:
	for m: Dictionary in data.missions:
		if not str(m.id) in _rec_done():
			return m
	return {}


func _opt_open() -> bool:
	var o: Dictionary = data.get("opt", {})
	if o.is_empty() or bool(BasherStory.park_rec(park).get("opt", false)):
		return false
	if not str(o.opens_after) in _rec_done():
		return false
	var busy := _cast_ids(_next_mission())
	for c: Array in o.cast:
		if str(c[0]) in busy:
			return false
	return true


## (Nov 26, Rauel Q26) A done bonus's giver stays, for their "done" line.
func _opt_stays() -> bool:
	return bool(BasherStory.park_rec(park).get("opt", false)) and not BasherStory.lines("%s_opt_done" % park).is_empty()


## The bonus's givers, for the park list (Rauel Q28): "Noah", "Eliza & Shen".
static func opt_givers(park_id: String) -> String:
	var o: Dictionary = PARKS.get(park_id, {}).get("opt", {})
	var ids: Array = []
	for c: Array in o.get("cast", []):
		ids.append(str(c[0]))
	ids.sort_custom(func(a, b): return a == "eliza" and b == "shen")   # (Eliza & Shen)
	return " & ".join(ids.map(func(x): return str(NICE.get(x, str(x).capitalize()))))


func _cast_ids(m: Dictionary) -> Array:
	var out: Array = []
	for c: Array in m.get("cast", []):
		out.append(str(c[0]))
	return out


## Puts the cast where the story is now: the next mission's givers, the
## optional's if it's open. All done (quit during the ending): the ending.
func _refresh() -> void:
	var want := {}
	var nm := _next_mission()
	if nm.is_empty() and not _hanging:
		_play_ending()
		return
	for c: Array in nm.get("cast", []):
		want[str(c[0])] = c[1]
	if _hanging:
		# (Nov 27) Hanging out: the giver stays where they are to ask again.
		var g: Node3D = actors.get(_stay_giver)
		if g:
			want[_stay_giver] = g.global_position
	if _opt_open() or _opt_stays():
		for c: Array in (data.opt as Dictionary).cast:
			want[str(c[0])] = c[1]
	# (Nov 26, Rauel Q26/Q35) The cameo stands there all the time.
	var cam: Dictionary = data.get("cameo", {})
	for c: Array in cam.get("cast", []):
		if not want.has(str(c[0])):
			want[str(c[0])] = c[1]
			_faces_to[str(c[0])] = cam.get("face", Vector3.INF)
	_prop_kind = {}
	for g: Dictionary in [data.get("opt", {}), cam]:
		var pk: Dictionary = g.get("props", {})
		for id in pk:
			_prop_kind[str(id)] = str(pk[id])
	var car_for := {}
	for g: Dictionary in [data.get("opt", {}) if bool(data.get("opt", {}).get("cars", false)) else {}, cam]:
		for c: Array in g.get("cast", []):
			if str(c[0]) != "rob_e":
				car_for[str(c[0])] = true
	for id in actors.keys():
		if not want.has(id):
			(actors[id] as Node).queue_free()
			actors.erase(id)
			_drop_car(str(id))
	for id in want:
		var a := _actor_at(str(id), want[id])
		if a and car_for.has(str(id)) and not _cars.has(str(id)):
			_park_car(str(id), a)
	state = "idle"


func _actor_at(id: String, spot: Vector3) -> Node3D:
	var a: Node3D = actors.get(id)
	if a == null:
		if id == "rob_e":
			# (Rauel Q9) Rob-E is his RC car (Mr. E's), his lines over it.
			a = _car_prop("mr_e_car")
			if a == null:
				return null
			a.name = "RobE"
			actors[id] = a
			a.global_position = _ground(spot)
			_look_far(id, a)
			return a
		a = StoryActor.make(id)
		if a == null:
			return null
		sm.get_parent().add_child(a)
		(a as StoryActor).use(str(data.clips))
		actors[id] = a
		if _prop_kind.has(id):
			_hold_prop(a as StoryActor, str(_prop_kind[id]))
		# (Rauel Q36) Solid: the car bumps off them.
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.9
		sh.height = 3.6
		cs.shape = sh
		cs.position.y = 1.8
		body.add_child(cs)
		a.add_child(body)
		a.global_position = _ground(spot)
		_clear_spot(a)
		_look_far(id, a)
		return a
	a.global_position = _ground(spot)
	_clear_spot(a)
	return a


## (Rauel Q36) A cameo looks at their landmark's action until you're close.
func _look_far(id: String, a: Node3D) -> void:
	var f: Vector3 = _faces_to.get(id, Vector3.INF)
	if f == Vector3.INF:
		return
	var to := f - a.global_position
	to.y = 0.0
	if to.length() > 0.1:
		a.rotation.y = atan2(to.x, to.z)


## The ground under (or just over) `p`: dropped from a little above it.
func _ground(p: Vector3) -> Vector3:
	var space := (sm as Node3D).get_world_3d().direct_space_state if sm is Node3D else car().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2, 0), p + Vector3(0, -12, 0))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return hit.position if hit else p


## (Nov 28, Rauel Q24) A person standing inside the level (a wall, a rail, a
## bench) moves to the nearest open floor, so nobody goes through geometry
## during the talks. Their own body, other people and cars don't count.
const CLEAR_RADIUS := 0.75
const CLEAR_HEIGHT := 3.4
func _clear_spot(a: Node3D) -> void:
	if a == null or not a.is_inside_tree() or not (a is StoryActor):
		return
	if not _blocked_at(a, a.global_position):
		return
	var from := a.global_position
	for ring in range(1, 11):
		var r := ring * 0.75
		for k in 16:
			var ang := TAU * float(k) / 16.0
			var spot := _ground(from + Vector3(cos(ang) * r, 0.5, sin(ang) * r))
			if absf(spot.y - from.y) > 1.5:
				continue
			if not _blocked_at(a, spot):
				a.global_position = spot
				return


func _blocked_at(a: Node3D, at: Vector3) -> bool:
	var space := a.get_world_3d().direct_space_state
	var sh := CapsuleShape3D.new()
	sh.radius = CLEAR_RADIUS
	sh.height = CLEAR_HEIGHT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), at + Vector3(0, 0.6 + CLEAR_HEIGHT * 0.5, 0))   # (clear of ramps underfoot)
	for hit in space.intersect_shape(q, 16):
		var c = hit.get("collider")
		if c is Node and _ignorable(c as Node):
			continue
		return true
	return false


## People's own bodies, props and any car don't block a spot.
func _ignorable(n: Node) -> bool:
	if n is CharacterBody3D or n is VehicleBody3D:
		return true
	var x := n
	while x != null:
		if x is StoryActor or x is RCCar or actors.values().has(x):
			return true
		x = x.get_parent()
	return false


# ------------------------------------------------------------ each frame
func _physics_process(delta: float) -> void:
	if car() == null or in_comp:
		return
	# No run clock in the story (only a score attempt's).
	sm.set("time_left", 300.0)
	var clock = sm.get("hud").get("_clock") if sm.get("hud") else null
	if state == "active" and mission.get("goal", {}).has("score"):
		attempt_left -= delta
		if clock:
			(clock as Label).visible = true
		sm.get("hud").call("set_clock", maxf(attempt_left, 0.0))
		if int(sm.get("score")) >= int(mission.goal.score):
			_complete()
		elif attempt_left <= 0.0:
			_attempt_failed()
	elif clock:
		(clock as Label).visible = false
	if state == "active" and mission.get("goal", {}).has("duel"):
		_duel_tick(delta)
	if state == "active" and mission.get("goal", {}).has("letters"):
		if (sm.get("letters") as Array).size() >= 5:
			_complete()
	_miss_cool = maxf(_miss_cool - delta, 0.0)
	if _bark_t > 0.0:
		_bark_t -= delta
		if _bark_t <= 0.0 and state != "talk":
			_box.visible = false
	if state == "talk":
		_bark_t = 0.0
		car().freeze()
		car().controls_enabled = false
		_tick_lines(delta)
		return
	if state == "choose":
		car().freeze()
		car().controls_enabled = false
		return
	_face_car(delta)
	_check_approach()
	_marker_tick()


func _face_car(delta: float) -> void:
	var cp := car().global_position
	for id in actors:
		var a: Node3D = actors[id]
		var to := cp - a.global_position
		to.y = 0.0
		if to.length() < 0.5 or to.length() > 60.0:
			continue
		var want := atan2(to.x, to.z)
		a.rotation.y = lerp_angle(a.rotation.y, want, minf(1.0, delta * 2.5))
	# (Rauel Q14) Their cars turn their noses to you too.
	for id in _cars:
		var c: Node3D = _cars[id]
		if not is_instance_valid(c):
			continue
		var to := cp - c.global_position
		to.y = 0.0
		if to.length() < 0.5 or to.length() > 60.0:
			continue
		c.rotation.y = lerp_angle(c.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 2.5))


## Driving up to the next giver (or the optional's) starts their lines.
func _check_approach() -> void:
	if state != "idle":
		return
	var cp := car().global_position
	if _away_needed:
		var nm0 := _next_mission()
		if (not nm0.is_empty() and _near(nm0, cp)) or (_opt_open() and _near(data.opt, cp)):
			return
		_away_needed = false
	var nm := _next_mission()
	var cam: Dictionary = data.get("cameo", {})
	# (Rauel Q2) Givers first; then the bonus; then the cameo; then a done
	# bonus giver's line.
	if not nm.is_empty() and _near(nm, cp):
		_start(nm, str(nm.id))
	elif _opt_open() and _near(data.opt, cp):
		_start(data.opt, "opt")
	elif not cam.is_empty() and not BasherStory.cameo_heard(park) and _near(cam, cp):
		_talk("%s_cameo" % park, cam.get("clips", {}), _cast_ids(cam), func(): BasherStory.set_cameo(park))
	elif _opt_stays() and not _done_said and _near(data.opt, cp):
		_done_said = true
		_talk("%s_opt_done" % park, data.opt.get("done", {}), _cast_ids(data.opt), Callable())
	elif _hanging and _stay_giver != "":
		var close := _near({"cast": [[_stay_giver]]}, cp)
		if _stay_away:
			_stay_away = close
		elif close:
			_offer_stay(false)


func _near(m: Dictionary, cp: Vector3) -> bool:
	for c: Array in m.cast:
		var a: Node3D = actors.get(str(c[0]))
		if a and a.global_position.distance_to(cp) < TALK_RADIUS:
			return true
	return false


# ------------------------------------------------------------ missions
func _start(m: Dictionary, id: String) -> void:
	mission = m
	mission_id = id
	if _tried.has(id):
		_go()   # (a retry: straight into the attempt)
		return
	_talk(_moments(m, "before"), m.get("before", {}), _cast_ids(m), _go)


## A mission's lines for "before", "after" or "lost": its own moment, or the
## moments it lists (park 7's mission 4 mixes Anthony's and Grey's).
func _moments(m: Dictionary, kind: String) -> Array:
	var id := str(m.get("id", "opt"))
	match kind:
		"before":
			return m.get("before_moments", ["%s_%s_before" % [park, id]])
		"after":
			return m.get("after_moments", ["%s_%s_after" % [park, id]])
	var boss := "%s_boss_lost" % park if id in ["boss"] else "%s_%s_lost" % [park, id]
	return [str(m.get("lost_moment", boss))]


func _go() -> void:
	state = "active"
	var g: Dictionary = mission.goal
	if g.has("score"):
		_tried[mission_id] = true
		attempt_left = ATTEMPT
		sm.set("score", 0)
		sm.set("target_score", int(g.score))
		sm.get("hud").call("set_score", 0, int(g.score))
		sm.get("hud").call("message", "SCORE %s" % StuntHUD._commas(int(g.score)), "in two minutes", PRUI.ORANGE, 2.0)
	elif g.has("letters"):
		_letters(true)
		sm.get("hud").call("message", "S-C-A-L-E", "find all five letters", PRUI.ORANGE, 2.0)
	elif g.has("gap"):
		sm.get("hud").call("message", str(g.gap).to_upper(), "land the gap", PRUI.ORANGE, 2.0)
	elif g.has("objects"):
		_objects(true)
		sm.get("hud").call("message", _objects_label().to_upper(), "break all five", PRUI.ORANGE, 2.0)
	elif g.has("comp"):
		# (Rauel Q18) The park's judged competition, the boss on its board.
		BasherStory.start_comp(park, mission_id)
	elif g.has("duel"):
		_duel_start()


func _attempt_failed() -> void:
	state = "idle"
	_away_needed = true   # (drive off and back to try again)
	sm.get("hud").call("message", "TIME!", "drive back to try again", Color(1, 0.4, 0.3), 2.4)
	if mission_id == "opt":
		mission = {}
	_refresh()


func _hook() -> void:
	if _hooked:
		return
	_hooked = true
	for g in get_tree().get_nodes_in_group("stunt_gaps"):
		if sm.get_parent().is_ancestor_of(g):
			g.connect("gap_made", _on_gap)
	if car() and not car().bailed.is_connected(_on_bail):
		car().bailed.connect(_on_bail)


## (Nov 26, Rauel Q21-24) A bail during a taken bonus, near its gap (any
## bail for the police cars): the giver's miss line, in turn, no stop.
func _on_bail() -> void:
	if state != "active" or mission_id != "opt" or _miss_cool > 0.0:
		return
	var ls := BasherStory.lines("%s_opt_miss" % park)
	if ls.is_empty():
		return
	if mission.get("goal", {}).has("gap"):
		var cp := car().global_position
		var near := false
		for gp in mission_gaps():
			for w in ["takeoff", "landing"]:
				if BasherHelp.zone_center(gp, w).distance_to(cp) <= MISS_NEAR:
					near = true
		if not near:
			return
	var i := _miss_i % ls.size()
	_miss_i += 1
	_miss_cool = MISS_COOLDOWN
	var l: Array = ls[i]
	var clips: Array = mission.get("miss", [])
	var id := str(WHO.get(str(l[0]), ""))
	var a = actors.get(id)
	if i < clips.size() and a is StoryActor:
		(a as StoryActor).play(str(clips[i]))
	_show_line(l)
	_bark_t = _line_len + 0.4


func _on_gap(by: Node, gap: Node) -> void:
	if by != car() or state != "active":
		return
	var want := str(mission.get("goal", {}).get("gap", ""))
	if want != "" and str(gap.get("gap_name")).to_lower() == want.to_lower():
		_complete()


## The goal is done: saved, the after lines, then on.
func _complete() -> void:
	if state != "active":
		return
	state = "done"
	var id := mission_id
	BasherStory.mission_done(park, id)
	var clock = sm.get("hud").get("_clock") if sm.get("hud") else null
	if clock:
		(clock as Label).visible = false
	sm.get("hud").call("message", "MISSION DONE!", "", PRUI.ORANGE, 2.0)
	if bool(mission.get("opens_doors", false)):
		_open_doors()
	if mission.get("goal", {}).has("duel"):
		_duel_stop()
		var line := BasherCareer.unlock_boss(park)
		if line != "":
			sm.get("hud").call("message", "THE VICE DEAN UNLOCKED", "playable in every mode", PRUI.ORANGE, 3.0)
	var ms := _moments(mission, "after")
	if ms.all(func(x): return BasherStory.lines(str(x)).is_empty()):
		_after_done()
		return
	_talk(ms, mission.get("after", {}), _cast_ids(mission), _after_done)


func _after_done() -> void:
	mission = {}
	mission_id = ""
	_refresh()


func _play_ending() -> void:
	state = "done"
	var e: Dictionary = data.get("end", {})
	if e.is_empty():
		# (the Estate: no ending scene here; its giver asks, then the ending page)
		var ms: Array = data.get("missions", [])
		_stay_giver = str((ms[-1].cast[0] as Array)[0]) if not ms.is_empty() else ""
		_offer_stay(true)
		return
	for id in actors.keys():
		(actors[id] as Node).queue_free()
		_drop_car(str(id))
	actors.clear()
	for c: Array in e.get("cast", []):
		_actor_at(str(c[0]), c[1])
	_stay_giver = str((e.cast[0] as Array)[0])
	_talk("%s_end" % park, e.get("clips", {}), _cast_ids(e), func(): _offer_stay(true))


## (Nov 27, Rauel) After the park's ending, its giver asks: hang out here (to
## look around and talk to everyone) or move on to the next spot. Driving back
## to them asks again.
func _offer_stay(first: bool) -> void:
	var moment := "%s_stay_%s" % [park, "ask" if first else "again"]
	if BasherStory.lines(moment).is_empty():
		BasherStory.finish_park(park)
		return
	_talk(moment, {}, [_stay_giver] if _stay_giver != "" else [], _show_choice)


func _show_choice() -> void:
	state = "choose"
	if car():
		car().controls_enabled = false
	_box.visible = true
	if _choice_row == null:
		_choice_row = HBoxContainer.new()
		_choice_row.add_theme_constant_override("separation", 24)
		_box.get_parent().add_child(_choice_row)
		_choice_row.position = Vector2(BOX.position.x + 40, BOX.end.y + 12)
		var hang := PRUI.menu_button(_choice_row, "HANG OUT HERE", 320.0)
		hang.pressed.connect(func(): _choose_stay(true))
		var go := PRUI.menu_button(_choice_row, "NEXT SPOT" if park != BasherStory.ORDER[-1] else "TAKE A BOW", 320.0)
		go.pressed.connect(func(): _choose_stay(false))
	_choice_row.visible = true
	(_choice_row.get_child(0) as Control).grab_focus.call_deferred()


func _choose_stay(hang: bool) -> void:
	if state != "choose":
		return
	_choice_row.visible = false
	_box.visible = false
	var who := [_stay_giver] if _stay_giver != "" else []
	if hang:
		_hanging = true
		_stay_away = true
		# The park counts as done (the next one opens in the list).
		BasherStory.park_rec(park)["finished"] = true
		BasherStory.write()
		_talk("%s_stay_hang" % park, {}, who, _refresh)
	else:
		_hanging = false
		_talk("%s_stay_next" % park, {}, who, func(): BasherStory.finish_park(park))


## S-C-A-L-E: the letters show only during that mission (and start over).
func _letters(on: bool) -> void:
	if on:
		(sm.get("letters") as Array).clear()
		sm.get("hud").call("set_letters", sm.get("letters"))
	for n in sm.get_parent().find_children("*", "StuntPickup", true, false):
		var pk := n as StuntPickup
		var show: bool = on and pk.kind == "letter"
		pk.taken = not show
		pk.visible = show
		pk.set_deferred("monitoring", show)


# ------------------------------------------------------------ talking
## Plays a moment's lines: the car stops, the camera on the speakers (Q8).
func _talk(moment, clips: Dictionary, cast: Array, then: Callable) -> void:
	_queue = []
	for mo in (moment if moment is Array else [moment]):
		_queue.append_array(BasherStory.lines(str(mo)))
	if _queue.is_empty():
		then.call()
		return
	state = "talk"
	if car():
		car().controls_enabled = false
	_after_talk = then
	_clips = {}
	for id in clips:
		_clips[id] = (clips[id] as Array).duplicate()
	_talk_focus = cast
	_face_each_other()
	# Everyone in the moment starts their first clip at once.
	for id in _clips:
		_next_clip(str(id))
	_line = []
	_gap_t = 0.0
	_cut_camera()
	_marker_tick()


## (Nov 29, Rauel Q19/Q21) Two or more people in a talk turn to each other
## (each to the middle of the others) as the camera cuts in; outside talks
## they still turn to your car.
func _face_each_other() -> void:
	var people: Array[Node3D] = []
	for id in _talk_focus:
		var a = actors.get(str(id))
		if a is StoryActor:
			people.append(a as Node3D)
	if people.size() < 2:
		return
	for a in people:
		var mid := Vector3.ZERO
		for b in people:
			if b != a:
				mid += b.global_position
		mid /= float(people.size() - 1)
		var to := mid - a.global_position
		to.y = 0.0
		if to.length() > 0.1:
			a.rotation.y = atan2(to.x, to.z)


func _next_clip(id: String) -> void:
	var a = actors.get(id)
	var list: Array = _clips.get(id, [])
	if a is StoryActor and not list.is_empty():
		(a as StoryActor).play(str(list.pop_front()))
	elif a is Node3D and id == "rob_e":
		# (Rob-E revs and rocks on his wheels; Nov 26, Rauel Q11: the cameo's
		# own moves, one a line.)
		_car_move(a as Node3D, str(list.pop_front()) if not list.is_empty() else "car:rock")


func _tick_lines(delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		_queue.clear()
		_voice.stop()
		_line = []
	elif not _line.is_empty() and Input.is_action_just_pressed("ui_accept") and _line_t > 0.2:
		_voice.stop()
		_line = []
	if not _line.is_empty():
		_line_t += delta
		var voiced := _voice.stream != null
		if (voiced and not _voice.playing and _line_t > 0.15) or (not voiced and _line_t >= _line_len) or _line_t > 14.0:
			_line = []
			_gap_t = 0.0
		return
	if not _queue.is_empty():
		_gap_t += delta
		if _gap_t >= (0.0 if test_fast else LINE_GAP) or lines_played.is_empty():
			_say(_queue.pop_front())
		return
	# The moment is over.
	_box.visible = false
	_end_talk()


func _say(l: Array) -> void:
	_line = l
	_line_t = 0.0
	_show_line(l)
	var who := str(l[0])
	# The speaker's next clip (their first already started).
	var id := str(WHO.get(who, ""))
	if id != "" and (_spoken.has(id) or id == "rob_e"):
		_next_clip(id)
	_spoken[id] = true
	_cut_camera(id)   # (Nov 28, Rauel Q23: favour whoever is talking)
	# (Rauel Q10) Tyrone's flyers show on "take a flyer".
	for pid in _prop_kind:
		var k := str(_prop_kind[pid])
		if k.begins_with("flyers@") and k.trim_prefix("flyers@") == str(l[3]).get_file():
			var a = actors.get(str(pid))
			if a:
				var p := (a as Node).find_child("StoryProp", true, false) as Node3D
				if p:
					p.visible = true


## A line in the box with its face and voice (talks and miss lines).
func _show_line(l: Array) -> void:
	lines_played.append(str(l[3]))
	var who := str(l[0])
	var did := str(StoryRacing.SPEAKERS.get(who, ""))
	if did != "":
		var at := AtlasTexture.new()
		at.atlas = ReactionArt.sheet(str(l[1]))
		at.region = ReactionArt.portrait(did, str(l[1]))
		_face.texture = at
	elif FACES.has(who):
		_face.texture = load(str(FACES[who]))
	_text.text = "%s: %s" % [str(SAY_NAME.get(who, who.capitalize())), str(l[2])]
	_box.visible = true
	var path := VOICE % str(l[3])
	_voice.stream = load(path) if ResourceLoader.exists(path) and not test_fast else null
	_line_len = _voice.stream.get_length() if _voice.stream else (0.05 if test_fast else 2.0 + str(l[2]).length() * 0.05)
	if _voice.stream:
		_voice.play()
	var music := get_node_or_null("/root/Music")
	if music and music.has_method("duck"):
		music.duck(_line_len + 0.3, -8.0)


var _spoken := {}


func _end_talk() -> void:
	_spoken = {}
	# A looping clip from the scene (bored, nervous) eases back to the idle;
	# a gesture still playing finishes first (StoryActor does that).
	for id in actors:
		if actors[id] is StoryActor:
			(actors[id] as StoryActor).settle()
	state = "idle"
	var cam := sm.get("camera") as Camera3D
	if cam:
		cam.current = true
	if car():
		car().controls_enabled = true
	var then := _after_talk
	_after_talk = Callable()
	if then.is_valid():
		then.call()


## The camera on the speakers: from behind the car if it's near them, else
## a shot of them alone.
## (Nov 28, Rauel Q23) Talk shots are waist-up: the camera stands on the
## player's side of the group, close enough to read faces. On each line it
## favours the speaker (when they're standing there); two or three people
## stay in the shot together. A wall between camera and faces pulls it in.
const TALK_EYE := 3.1        # the look point: chest to head, at park scale
const TALK_NEAR := 3.4       # one person, waist-up (fov 55)
func _cut_camera(speaker := "") -> void:
	var pts: Array = []
	for id in _talk_focus:
		var a: Node3D = actors.get(str(id))
		if a:
			pts.append(a.global_position)
	if pts.is_empty():
		return
	var f := Vector3.ZERO
	for p: Vector3 in pts:
		f += p
	f /= pts.size()
	var spread := 0.0
	for p: Vector3 in pts:
		spread = maxf(spread, Vector2(p.x - f.x, p.z - f.z).length())
	var sp: Node3D = actors.get(speaker) if speaker != "" and _talk_focus.has(speaker) else null
	var centre := f
	if sp and pts.size() > 1:
		centre = f.lerp(sp.global_position, 0.5)
	var eye := TALK_EYE if (sp == null or sp is StoryActor) else 1.4
	var look := centre + Vector3(0, eye, 0)
	# From the front of the speaker (or the group), leaning to the car's side.
	var facing := Vector3.ZERO
	for id in ([speaker] if sp else _talk_focus):
		var a: Node3D = actors.get(str(id))
		if a is StoryActor:
			facing += a.global_transform.basis.z
	var to_car := car().global_position - centre
	to_car.y = 0.0
	facing.y = 0.0
	var dir := facing.normalized() * 0.7 + to_car.normalized() * 0.3 if facing.length() > 0.1 else to_car.normalized()
	if dir.length() < 0.1:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var dist := TALK_NEAR
	if pts.size() > 1:
		# Two or more: side by side in the shot (square on to the line between
		# the outer two), on the side they face; far enough for all of them.
		var line: Vector3 = (pts[pts.size() - 1] as Vector3) - (pts[0] as Vector3)
		line.y = 0.0
		if line.length() > 0.3:
			var n := line.normalized().cross(Vector3.UP)
			# (Nov 29) Turned to each other, they face along the line: then
			# the camera takes the car's side of it.
			var ref := dir
			if facing.length() < 0.1 or absf(facing.normalized().dot(n)) < 0.5:
				ref = to_car
			dir = n if n.dot(ref) >= 0.0 else -n
		centre = f.lerp(sp.global_position, 0.3) if sp else f
		look = centre + Vector3(0, eye, 0)
		dist = TALK_NEAR + spread * 1.5
	var side := dir.cross(Vector3.UP)
	var pos := centre + dir * dist + side * 0.5 + Vector3(0, eye + 0.1, 0)
	# Something solid between the faces and the camera: stand in front of it.
	var space := car().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(look, pos)
	q.collision_mask = 1
	var ex: Array[RID] = [car().get_rid()]
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if hit and not (hit.collider is Node and _ignorable(hit.collider as Node)):
		pos = look + (hit.position - look) * 0.85
	_cam.global_position = pos
	if pos.distance_to(look) > 0.5:
		_cam.look_at(look, Vector3.UP)
	_cam.current = true


# ------------------------------------------------------------ markers
## (Nov 25, Rauel: "It needs to be HUGE and obvious") The guidance: a tall
## orange beam over the next giver, a big drawn arrow at the screen's edge
## when they're off screen, and the NEXT line at the top with the distance.
## While a goal runs, the NEXT line says it in short; with Spark Powers on,
## the beam and arrow lead to the nearest thing the goal needs.
func _marker_tick() -> void:
	var target := Vector3.INF
	var name_ := ""
	var text := ""
	var cp := car().global_position if car() else Vector3.ZERO
	if state == "idle":
		var nm := _next_mission()
		if not nm.is_empty():
			var a: Node3D = actors.get(str((nm.cast[0] as Array)[0]))
			if a:
				target = a.global_position
			var ids := _cast_ids(nm).filter(func(x): return x != "grey" or park != "cheshire_skatepark")
			var who := " AND ".join(ids.slice(0, 2).map(func(x): return str(NAMES.get(x, x))))
			name_ = who
			text = "NEXT: %s, %s" % [who, str(WHERE.get("%s:%s" % [park, nm.id], "")).to_upper()]
		elif _hanging:
			# (Nov 27) The giver keeps a marker, in blue: talk to move on.
			var g: Node3D = actors.get(_stay_giver)
			if g:
				target = g.global_position
			name_ = str(NAMES.get(_stay_giver, _stay_giver))
			text = "NEXT SPOT: TALK TO %s" % name_
	elif state == "active":
		text = goal_line()
		if BasherHelp.spark_on:
			target = _goal_target(cp)
	var talking := state == "talk" or state == "choose" or in_comp
	var tint: Color = Color(0.35, 0.75, 1.0) if _hanging and state == "idle" else PRUI.ORANGE
	_marker.modulate = tint
	_arrow_poly.color = tint
	_marker.visible = target != Vector3.INF and not talking
	if _marker.visible:
		_marker.global_position = target + Vector3(0, 6.5, 0)
		_marker.pixel_size = clampf(cp.distance_to(target) * 0.0006, 0.012, 0.06)
	_beam.visible = target != Vector3.INF and not talking
	if _beam.visible:
		_beam.global_position = target + Vector3(0, 30.0, 0)
	# The bonus: between its givers, while no mission runs (no arrow, Q17).
	var bt := Vector3.ZERO
	var bn := 0
	if state == "idle" and _opt_open():
		for c: Array in (data.opt as Dictionary).cast:
			var a: Node3D = actors.get(str(c[0]))
			if a:
				bt += a.global_position
				bn += 1
	_beam2.visible = bn > 0 and not talking
	if _beam2.visible:
		_beam2.global_position = bt / bn + Vector3(0, 20.0, 0)
	# (Nov 29, Rauel Q17/Q18/Q38) No box in the middle of the play field: the
	# next giver, the running goal and its numbers are on the pause screen,
	# and the beam and edge arrow lead the way.
	_next_panel.visible = false
	_next.text = text
	# The arrow, only when the target's off screen.
	_arrow_root.visible = false
	if target == Vector3.INF or talking:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := target + Vector3(0, 2.5, 0)
	var vr := get_viewport().get_visible_rect().size
	var on := not cam.is_position_behind(p)
	var sp := cam.unproject_position(p) * (Vector2(1600, 900) / vr)
	if on and sp.x > 60 and sp.x < 1540 and sp.y > 60 and sp.y < 840:
		return
	var c := Vector2(800, 450)
	var d := (sp - c) if on else (c - sp)
	if d.length() < 1.0:
		d = Vector2.RIGHT
	d = d.normalized()
	var edge := c + d * minf(700.0 / maxf(absf(d.x), 0.001), 360.0 / maxf(absf(d.y), 0.001))
	_arrow_root.visible = true
	_arrow_root.position = edge
	_arrow_root.rotation = d.angle()
	var _n := name_


## The running goal in short (the NEXT line; the pause help).
func goal_line() -> String:
	var g: Dictionary = mission.get("goal", {})
	if g.has("gap"):
		return "LAND THE %s" % str(g.gap).to_upper()
	if g.has("score"):
		return "SCORE %s  ·  %s  ·  %d:%02d" % [StuntHUD._commas(int(g.score)), StuntHUD._commas(int(sm.get("score"))), int(attempt_left) / 60, int(attempt_left) % 60]
	if g.has("letters"):
		return "S-C-A-L-E: %d OF 5" % (sm.get("letters") as Array).size()
	if g.has("objects"):
		return "%s: %d OF 5" % [_objects_label().to_upper(), objects_done.size()]
	if g.has("duel"):
		return "YOU %s  ·  THE VICE DEAN %s  ·  %d:%02d" % [StuntHUD._commas(int(sm.get("score"))), StuntHUD._commas(int(rival_score)), int(attempt_left) / 60, int(attempt_left) % 60]
	return ""


## With Spark Powers on: the nearest thing the running goal needs.
func _goal_target(cp: Vector3) -> Vector3:
	var best := Vector3.INF
	for p: Vector3 in goal_points():
		if best == Vector3.INF or p.distance_to(cp) < best.distance_to(cp):
			best = p
	return best


## The running goal's things (Spark Powers lights them; BasherHelp asks).
func goal_points() -> Array:
	var out: Array = []
	var g: Dictionary = mission.get("goal", {}) if state == "active" else {}
	if g.has("letters"):
		for n in sm.get_parent().find_children("*", "StuntPickup", true, false):
			if (n as StuntPickup).kind == "letter" and n.visible:
				out.append((n as Node3D).global_position)
	elif g.has("objects"):
		for n in get_tree().get_nodes_in_group("career_object"):
			if sm.get_parent().is_ancestor_of(n) and not str(n.get("object_id")) in objects_done:
				out.append((n as Node3D).global_position)
	elif g.has("gap"):
		for gp in mission_gaps():
			out.append(BasherHelp.zone_center(gp, "takeoff"))
	return out


func mission_gaps() -> Array:
	var out: Array = []
	var want := str(mission.get("goal", {}).get("gap", "")).to_lower()
	if want == "" or state != "active":
		return out
	for g in get_tree().get_nodes_in_group("stunt_gaps"):
		if sm.get_parent().is_ancestor_of(g) and str(g.get("gap_name")).to_lower() == want:
			out.append(g)
	return out


## The pause help's Story text: who to find and where, or the goal and its
## how-to (Rauel Q7, Q8).
func help() -> Dictionary:
	var nm := _next_mission()
	var m: Dictionary = mission if state == "active" else nm
	if m.is_empty():
		return {"title": "THE PARK'S ENDING", "lines": ["The park is done. Its ending is playing."]}
	var id := str(m.get("id", "opt"))
	var g: Dictionary = m.get("goal", {})
	var lines: Array = []
	if state != "active":
		var who := " and ".join(_cast_ids(m).filter(func(x): return x != "grey" or park != "cheshire_skatepark").slice(0, 2).map(func(x): return str(NICE.get(x, str(x).capitalize()))))
		lines.append("Next: find %s %s. Drive up close to talk." % [who, str(WHERE.get("%s:%s" % [park, id], ""))])
	if g.has("gap"):
		var h: Dictionary = BasherHelp.gap_info(str(g.gap))
		lines.append("The goal: land the %s." % str(g.gap))
		for st in h.get("how", []):
			lines.append("• " + str(st))
	elif g.has("score"):
		lines.append("The goal: score %s in one 2-minute run." % StuntHUD._commas(int(g.score)))
		if state == "active":
			lines.append("Time left: %d:%02d. Score so far: %s." % [int(attempt_left) / 60, int(attempt_left) % 60, StuntHUD._commas(int(sm.get("score")))])
		lines.append("• Chain tricks, grinds, manuals and the park's named gaps into long combos.")
		lines.append("• Points only count once you land and the combo banks. A bail loses that combo.")
		lines.append("• Specials and gaps are worth the most. Run out of time? Drive back to try again.")
	elif g.has("letters"):
		lines.append("The goal: find the five letters S, C, A, L and E around the park.")
		lines.append("• They show only during this mission. Found: %d of 5." % (sm.get("letters") as Array).size())
		lines.append("• They're often up high or tucked away: roofs, ledges, inside things.")
		lines.append("• Stuck? Turn on Spark Powers (here, in the pause menu) to see them through walls.")
	elif g.has("objects"):
		lines.append("The goal: break all five %s." % _objects_label())
		lines.append("• Drive into each one hard. Broken: %d of 5." % objects_done.size())
		lines.append("• Spark Powers (in this menu) shows where they are.")
	elif g.has("comp"):
		lines.append("The goal: the park's judged competition. Win Gold and beat the boss's score.")
		lines.append("• Two minutes. Repeating a trick scores less each time, and bails cost points.")
	elif g.has("duel"):
		lines.append("The goal: outscore the Vice Dean in two minutes, while Sliver drives too.")
		lines.append("• He'll come at you every so often. A hard bump ends your combo, so bank often.")
	if state != "active" and id != "opt" and _opt_open():
		# (Rauel Q20/Q30) The open bonus, under the main mission.
		lines.append("Bonus: %s, %s. Drive up close to take it." % [opt_givers(park), str(WHERE.get("%s:opt" % park, ""))])
	return {"title": str(m.get("title", "MISSION")) if m.has("title") else ("BONUS MISSION" if id == "opt" else "MISSION " + id.trim_prefix("m").to_upper()), "lines": lines}


# ------------------------------------------------------------ objects
func _objects_label() -> String:
	return str(BasherCareer.park(park).get("objects", "objects")).to_lower()


## The park's five objects (signs, valves, cop cars): only during that
## mission (they start over each time).
func _objects(on: bool) -> void:
	objects_done.clear()
	for n in get_tree().get_nodes_in_group("career_object"):
		if sm.get_parent().is_ancestor_of(n):
			n.call("set_active", on)


## StuntManager hands the Story its broken objects.
func object_done(id: String) -> void:
	if state != "active" or not mission.get("goal", {}).has("objects") or id in objects_done:
		return
	objects_done.append(id)
	sm.get("hud").call("message", _objects_label().to_upper(), "%d of 5" % objects_done.size(), PRUI.ORANGE, 1.6)
	if objects_done.size() >= int(mission.goal.objects):
		_complete()


# ------------------------------------------------------------ the bosses
## Back from the competition run: the boss's won or lost lines (Rauel Q24:
## lost, then straight into the run again).
func _comp_back(m: Dictionary, won: bool) -> void:
	for c: Array in m.cast:
		_actor_at(str(c[0]), c[1])
	mission = m
	mission_id = str(m.id)
	if won:
		state = "active"
		_complete()
		return
	_talk(_moments(m, "lost"), m.get("lost", {}), _cast_ids(m), func(): BasherStory.start_comp(park, mission_id))


## (Rauel Q20-Q23) The Estate duel: Sliver drives at the same time, chasing
## in bursts every 15-20 s; his score climbs to 50,000 over the 2 minutes.
const DUEL_TIME := 120.0


func _duel_start() -> void:
	_tried[mission_id] = true
	attempt_left = DUEL_TIME
	rival_score = 0.0
	sm.set("score", 0)
	sm.get("hud").call("set_score", 0, int(mission.goal.duel))
	sm.get("hud").call("message", "THE FINAL PERFORMANCE", "outscore the Vice Dean", PRUI.ORANGE, 2.4)
	if _sliver == null or not is_instance_valid(_sliver):
		_sliver = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		_sliver.name = "Sliver"
		_sliver.use_garage = false
		_sliver.player_index = -1
		_sliver.bot = true
		sm.get_parent().add_child(_sliver)
		var gi := Garage.index_of("vice_dean_car")
		if gi >= 0:
			Garage.apply(_sliver, gi)
		_sliver_ai = load("res://scripts/stunt/basher_story_sliver.gd").new()
		_sliver_ai.set("car", _sliver)
		_sliver_ai.set("target", car())
		_sliver_ai.set("rig", sm.get("rig"))
		add_child(_sliver_ai)
	var a: Node3D = actors.get("vice_dean")
	var at := (a.global_position if a else car().global_position) + Vector3(0, 0.6, 6)
	_sliver.global_transform = Transform3D(car().global_transform.basis, at)
	_sliver.velocity = Vector3.ZERO


func _duel_tick(delta: float) -> void:
	attempt_left -= delta
	var target := float(mission.goal.duel)
	# A steady climb with a little life in it (his tricks land in bunches).
	var t := 1.0 - attempt_left / DUEL_TIME
	var want := target * t
	if want - rival_score > 600.0:
		rival_score = want - randf_range(0.0, 300.0)
	sm.get("hud").call("set_clock", maxf(attempt_left, 0.0))
	var clock = sm.get("hud").get("_clock")
	if clock:
		(clock as Label).visible = true
	if attempt_left <= 0.0:
		rival_score = target
		if int(sm.get("score")) > int(target):
			_complete()
		else:
			_duel_lost()


func _duel_lost() -> void:
	state = "done"
	_duel_stop()
	_talk(_moments(mission, "lost"), mission.get("lost", {}), _cast_ids(mission), _duel_start_again)


func _duel_start_again() -> void:
	state = "active"
	_duel_start()


func _duel_stop() -> void:
	if _sliver_ai and is_instance_valid(_sliver_ai):
		_sliver_ai.queue_free()
	_sliver_ai = null
	if _sliver and is_instance_valid(_sliver):
		_sliver.queue_free()
	_sliver = null


# ------------------------------------------------------------ props
## A car model standing still (Rob-E's, T-Henny's parked car), the size of
## the player's car.
func _car_prop(car_id: String) -> Node3D:
	var path := ""
	var entry: Dictionary = {}
	for c in Garage.CARS:
		if str(c.id) == car_id:
			path = str(c.model)
			entry = c
	if path == "" or not ResourceLoader.exists(path):
		return null
	var holder := Node3D.new()
	sm.get_parent().add_child(holder)
	var m := (load(path) as PackedScene).instantiate() as Node3D
	holder.add_child(m)
	# (Nov 27, Rauel: "The cars in basher park seem to be missing wheels")
	# The shells have no wheels of their own: the RC rig (wheels, arms,
	# shocks) goes on like on the cars you drive, standing still.
	var rig := RCRig.attach(m, str(entry.get("class", "medium")), entry.get("paint", Color.WHITE))
	var len := 0.0
	var box := AABB()
	if rig:
		box = RCRig.bounds(m)
		len = maxf(box.size.x, box.size.z)
	else:
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			len = maxf(len, mi.get_aabb().size.z)
	var body := car().get_node_or_null("Body") as Node3D if car() else null
	var want := 2.0
	if body:
		var bl := 0.0
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			bl = maxf(bl, mi.get_aabb().size.z * mi.global_transform.basis.get_scale().z)
		if bl > 0.1:
			want = bl
	if len > 0.01:
		m.scale = Vector3.ONE * (want / len)
		if rig:
			# Tires on the ground, centred on the holder.
			var k := want / len
			var c := box.get_center() * k
			m.position = Vector3(-c.x, -box.position.y * k, -c.z).rotated(Vector3.UP, PI)
	# (Nov 26, Rauel: Rob-E faced away the whole time; CONFIRMED) Car models
	# face -Z and people +Z: turned round, the holder's +Z is the nose, so
	# the turn-to-you code (and a set rotation) points the nose.
	m.rotation.y = PI
	_props.append(holder)
	return holder


## (Nov 26, Rauel Q12-14) A giver's or cameo's RC car, ~3 m to their right.
func _park_car(id: String, a: Node3D) -> void:
	var c := _car_prop("%s_car" % id)
	if c == null:
		return
	var right := a.global_transform.basis.x
	right.y = 0.0
	if right.length() < 0.1:
		right = Vector3.RIGHT
	c.global_position = _ground(a.global_position + right.normalized() * 3.0 + Vector3(0, 0.5, 0))
	c.rotation.y = a.rotation.y
	c.name = "StoryCar_" + id
	_cars[id] = c


func _drop_car(id: String) -> void:
	var c = _cars.get(id)
	if c and is_instance_valid(c):
		(c as Node).queue_free()
		_props.erase(c)
	_cars.erase(id)


## (Nov 26, Rauel Q6-11) Rob-E's cameo moves, on the car model inside his
## holder (it ends back where it started).
func _car_move(n: Node3D, kind: String) -> void:
	var m := n.get_child(0) as Node3D if n.get_child_count() > 0 else n
	var base := m.position
	var tw := m.create_tween()
	match kind:
		"car:spin":
			tw.tween_property(m, "rotation:y", PI + TAU, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func(): m.rotation.y = PI)
		"car:roll":
			for k in 2:
				tw.tween_property(m, "position:z", base.z + 1.4, 0.35).set_trans(Tween.TRANS_SINE)
				tw.tween_property(m, "position:z", base.z - 1.0, 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(m, "position:z", base.z, 0.3)
		"car:bounce":
			for k in 3:
				tw.tween_property(m, "position:y", base.y + 0.5, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "position:y", base.y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"car:turn":
			tw.tween_property(m, "rotation:y", TAU, 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.8)
			tw.tween_property(m, "rotation:y", PI, 0.5).set_trans(Tween.TRANS_SINE)
		_:
			tw.kill()
			_rock(n)


## (Rauel Q6-10) Simple held props in the right hand, at park scale: Snakes'
## mop, Vincenzo's phone, Tyrone's flyers (hidden until their line).
func _hold_prop(a: StoryActor, kind: String) -> void:
	var skel := a.get("_skel") as Skeleton3D
	var b := a.bone("RightHand")
	if skel == null or b < 0:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = skel.get_bone_name(b)
	skel.add_child(at)
	var p := Node3D.new()
	p.name = "StoryProp"
	at.add_child(p)
	var gs := at.global_transform.basis.get_scale().x
	p.scale = Vector3.ONE * (StoryActor.PARK_SCALE / maxf(gs, 1e-4))
	var k := kind.get_slice("@", 0)
	match k:
		"mop":
			# A pole down through the fist, the mop head at its end.
			p.rotation = PROP_TUNE.mop_rot
			_prop_mesh(p, _cyl(0.018, 1.25), Vector3(0, -0.45, 0), Color(0.55, 0.38, 0.2))
			_prop_mesh(p, _box3(Vector3(0.28, 0.09, 0.12)), Vector3(0, -1.1, 0), Color(0.82, 0.8, 0.72))
		"phone":
			p.rotation = PROP_TUNE.phone_rot
			_prop_mesh(p, _box3(Vector3(0.075, 0.15, 0.01)), Vector3(0, 0.09, 0.03), Color(0.08, 0.08, 0.1))
		"flyers":
			p.rotation = PROP_TUNE.flyers_rot
			for i in 4:
				_prop_mesh(p, _box3(Vector3(0.21, 0.004, 0.28)), Vector3(0.002 * i, 0.08 + 0.005 * i, 0.06), Color(1.0, 0.97 - 0.05 * i, 0.85))
			p.visible = false
## Hand-space turns for the props (found from stills).
const PROP_TUNE := {"mop_rot": Vector3(PI, 0, 0), "phone_rot": Vector3(0, 0, 0), "flyers_rot": Vector3(0, 0, 0)}


func _prop_mesh(parent: Node3D, mesh: Mesh, at: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)


func _cyl(r: float, h: float) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	return c


func _box3(sz: Vector3) -> Mesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


## Rob-E revs and rocks on his wheels when he speaks.
func _rock(n: Node3D) -> void:
	var m := n.get_child(0) as Node3D if n.get_child_count() > 0 else n
	var tw := m.create_tween()
	for k in 3:
		tw.tween_property(m, "rotation:z", 0.12, 0.08)
		tw.tween_property(m, "rotation:z", -0.12, 0.08)
	tw.tween_property(m, "rotation:z", 0.0, 0.08)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 6
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_box = PRUI.panel(root, BOX, Color(0.03, 0.03, 0.06, 0.82), PRUI.ORANGE)
	_box.visible = false
	var frame := PRUI.panel(_box, Rect2(12, 13, FACE, FACE), Color(0, 0, 0, 0.5), PRUI.AMBER)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.position = Vector2(3, 3)
	_face.size = Vector2(FACE - 6, FACE - 6)
	frame.add_child(_face)
	_text = PRUI.label(_box, "", 23, "medium", Color.WHITE)
	_text.position = Vector2(126, 8)
	_text.size = Vector2(BOX.size.x - 140, BOX.size.y - 16)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# (Nov 25: the "➤" glyph isn't in the font) A drawn arrow, 90 px.
	_arrow_root = Control.new()
	_arrow_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow_root.visible = false
	root.add_child(_arrow_root)
	var outline := Polygon2D.new()
	outline.polygon = PackedVector2Array([Vector2(52, 0), Vector2(-34, -44), Vector2(-16, 0), Vector2(-34, 44)])
	outline.color = Color(0.15, 0.05, 0.0, 0.85)
	_arrow_root.add_child(outline)
	_arrow_poly = Polygon2D.new()
	_arrow_poly.polygon = PackedVector2Array([Vector2(44, 0), Vector2(-28, -36), Vector2(-12, 0), Vector2(-28, 36)])
	_arrow_poly.color = PRUI.ORANGE
	_arrow_root.add_child(_arrow_poly)
	# The NEXT line: top centre, under the talking box's spot.
	_next_panel = PRUI.panel(root, Rect2(440, 150, 720, 58), Color(0.03, 0.03, 0.06, 0.82), PRUI.ORANGE)
	_next_panel.visible = false
	_next = PRUI.label(_next_panel, "", 26, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_next.position = Vector2(10, 6)
	_next.size = Vector2(700, 46)
	_next.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_next.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_next.autowrap_mode = TextServer.AUTOWRAP_OFF
	# The beam over the next giver: tall, orange, seen across the park.
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 2.2
	cyl.height = 60.0
	cyl.radial_segments = 12
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	_beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.42, 0.02, 0.55)
	_beam.material_override = bm
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)
	# (Nov 26, Rauel Q17-19) The bonus's beam: blue, thinner and shorter.
	_beam2 = MeshInstance3D.new()
	var cyl2 := CylinderMesh.new()
	cyl2.top_radius = 1.05
	cyl2.bottom_radius = 1.45
	cyl2.height = 40.0
	cyl2.radial_segments = 12
	cyl2.rings = 1
	cyl2.cap_top = false
	cyl2.cap_bottom = false
	_beam2.mesh = cyl2
	var bm2 := bm.duplicate() as StandardMaterial3D
	bm2.albedo_color = Color(0.15, 0.5, 1.0, 0.55)
	_beam2.material_override = bm2
	_beam2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam2.visible = false
	add_child(_beam2)
	_marker = Label3D.new()
	_marker.text = "!"
	_marker.font_size = 240
	_marker.pixel_size = 0.01
	_marker.outline_size = 40
	_marker.modulate = PRUI.ORANGE
	_marker.outline_modulate = Color(0.2, 0.07, 0.0)
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.no_depth_test = true
	_marker.visible = false
	add_child(_marker)


# ------------------------------------------------------------ the airport's doors
## (Rauel Q6) The hangar's big doorway (the east wall, x -35, z -54..54 in the
## scene) gets two sliding doors from the hangar's own wall material, shut
## until mission 3 (15,000) is done.
const DOOR_X := -34.0
const DOOR_HALF := 55.0
const DOOR_H := 36.0


func _make_doors() -> void:
	var mat: Material = null
	var header := sm.get_parent().find_child("DoorHeader", true, false)
	if header is MeshInstance3D:
		mat = (header as MeshInstance3D).get_active_material(0)
	elif header:
		for m in header.find_children("*", "MeshInstance3D", true, false):
			mat = (m as MeshInstance3D).get_active_material(0)
			break
	for k in [-1, 1]:
		var body := StaticBody3D.new()
		body.name = "StoryHangarDoor%s" % ("N" if k < 0 else "S")
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.4, DOOR_H, DOOR_HALF)
		mi.mesh = bm
		if mat:
			mi.material_override = mat
		else:
			var sm3 := StandardMaterial3D.new()
			sm3.albedo_color = Color(0.62, 0.64, 0.66)
			sm3.metallic = 0.5
			sm3.roughness = 0.5
			mi.material_override = sm3
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bm.size
		cs.shape = sh
		body.add_child(cs)
		sm.get_parent().add_child(body)
		body.global_position = Vector3(DOOR_X, DOOR_H * 0.5, k * DOOR_HALF * 0.5)
		body.set_meta("side", k)
		_doors.append(body)


func _open_doors() -> void:
	for d: Node3D in _doors:
		var k := int(d.get_meta("side"))
		var tw := d.create_tween()
		tw.tween_property(d, "global_position:z", d.global_position.z + k * DOOR_HALF, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_sfx("go")


func _play_sfx(n: String) -> void:
	if sm.has_method("_play"):
		sm.call("_play", n, -4.0)


## A character's RC car parked by them (T-Henny's Six-Seven Xpress).
func _place_prop(car_id: String, spot: Vector3) -> void:
	var m := _car_prop(car_id)
	if m:
		m.global_position = _ground(spot)
		m.rotation.y = PI * 0.5
