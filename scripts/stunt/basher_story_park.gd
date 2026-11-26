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
		"opt": {"opens_after": "m3", "goal": {"gap": "Jet Fuel Jump"}, "cast": [["thenny", Vector3(104, 0, -20)]],
			"before": {"thenny": ["Pointing (Pointing With Arm Bent)"]},
			"after": {"thenny": ["Hip Hop Dancing (Female Hip Hop 'Raise The Roof' Dancing)"]}},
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
		"end": {"cast": [["vincenzo", Vector3(20, 0.6, -2)], ["samantha", Vector3(25, 0.6, 2)]],
			"clips": {"vincenzo": ["Victory Idle (Big Vegas Victory Idle)"], "samantha": ["Laughing (Laughing Standing)"]}},
	},
}
## Lines' speaker names -> cast ids.
const WHO := {"T-HENNY": "thenny", "VICE DEAN": "vice_dean", "VINCENZO": "vincenzo", "SAMANTHA": "samantha",
	"CHASE": "chase", "AMELIA": "amelia", "MR. E": "mr_e", "GREY": "grey", "OLIVIA": "olivia", "WINONA": "winona",
	"TABITHA": "tabitha", "ANTHONY": "anthony", "LUCIUS": "lucius", "JOZI": "jozi"}
## Speakers with no reaction art (StoryPlayer's own faces).
const FACES := {"ROB-E": "res://assets/story/faces/rob_e.jpg"}
const TALK_RADIUS := 11.0
const ATTEMPT := 120.0
const LINE_GAP := 0.35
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
var _arrow: Label
var _marker: Label3D
var _voice: AudioStreamPlayer
var _cam: Camera3D
var _doors: Array = []
var _props: Array = []
var _hooked := false
var _away_needed := false  # after a failed attempt: leave the giver first
var _tried := {}           # score missions already explained (retries skip the lines)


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
	while car() == null or not bool(sm.get("running")):
		await get_tree().process_frame
	_hook()
	if bool(data.get("doors", false)) and not "m3" in _rec_done():
		_make_doors()
	for p: Array in data.get("props", []):
		_place_prop(str(p[0]), p[1])
	_letters(false)
	var hud = sm.get("hud")
	if hud:
		var lap = hud.get("_laptops")
		if lap:
			(lap as Label).visible = false   # (no laptops in the story)
		var lr = hud.get("_laptop_row")
		if lr:
			(lr as Control).visible = false
		hud.call("set_target_text", "BASHER PARK STORY")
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
	if nm.is_empty():
		_play_ending()
		return
	for c: Array in nm.cast:
		want[str(c[0])] = c[1]
	if _opt_open():
		for c: Array in (data.opt as Dictionary).cast:
			want[str(c[0])] = c[1]
	for id in actors.keys():
		if not want.has(id):
			(actors[id] as Node).queue_free()
			actors.erase(id)
	for id in want:
		_actor_at(str(id), want[id])
	state = "idle"


func _actor_at(id: String, spot: Vector3) -> StoryActor:
	var a: StoryActor = actors.get(id)
	if a == null:
		a = StoryActor.make(id)
		if a == null:
			return null
		sm.get_parent().add_child(a)
		a.use(str(data.clips))
		actors[id] = a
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
	return a


## The ground under (or just over) `p`: dropped from a little above it.
func _ground(p: Vector3) -> Vector3:
	var space := (sm as Node3D).get_world_3d().direct_space_state if sm is Node3D else car().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2, 0), p + Vector3(0, -12, 0))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return hit.position if hit else p


# ------------------------------------------------------------ each frame
func _physics_process(delta: float) -> void:
	if car() == null:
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
	if state == "active" and mission.get("goal", {}).has("letters"):
		if (sm.get("letters") as Array).size() >= 5:
			_complete()
	if state == "talk":
		car().freeze()
		car().controls_enabled = false
		_tick_lines(delta)
		return
	_face_car(delta)
	_check_approach()
	_marker_tick()


func _face_car(delta: float) -> void:
	var cp := car().global_position
	for id in actors:
		var a: StoryActor = actors[id]
		var to := cp - a.global_position
		to.y = 0.0
		if to.length() < 0.5 or to.length() > 60.0:
			continue
		var want := atan2(to.x, to.z)
		a.rotation.y = lerp_angle(a.rotation.y, want, minf(1.0, delta * 2.5))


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
	if not nm.is_empty() and _near(nm, cp):
		_start(nm, str(nm.id))
	elif _opt_open() and _near(data.opt, cp):
		_start(data.opt, "opt")


func _near(m: Dictionary, cp: Vector3) -> bool:
	for c: Array in m.cast:
		var a: StoryActor = actors.get(str(c[0]))
		if a and a.global_position.distance_to(cp) < TALK_RADIUS:
			return true
	return false


# ------------------------------------------------------------ missions
func _start(m: Dictionary, id: String) -> void:
	mission = m
	mission_id = id
	var moment := "%s_%s_before" % [park, id]
	if _tried.has(id):
		_go()   # (a retry: straight into the attempt)
		return
	_talk(moment, m.get("before", {}), _cast_ids(m), _go)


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
	var moment := "%s_%s_after" % [park, id]
	if BasherStory.lines(moment).is_empty():
		_after_done()
		return
	_talk(moment, mission.get("after", {}), _cast_ids(mission), _after_done)


func _after_done() -> void:
	mission = {}
	mission_id = ""
	_refresh()


func _play_ending() -> void:
	state = "done"
	var e: Dictionary = data.get("end", {})
	for id in actors.keys():
		(actors[id] as Node).queue_free()
	actors.clear()
	for c: Array in e.get("cast", []):
		_actor_at(str(c[0]), c[1])
	_talk("%s_end" % park, e.get("clips", {}), _cast_ids(e), func(): BasherStory.finish_park(park))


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
func _talk(moment: String, clips: Dictionary, cast: Array, then: Callable) -> void:
	_queue = BasherStory.lines(moment).duplicate()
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
	# Everyone in the moment starts their first clip at once.
	for id in _clips:
		_next_clip(str(id))
	_line = []
	_gap_t = 0.0
	_cut_camera()
	_marker_tick()


func _next_clip(id: String) -> void:
	var a: StoryActor = actors.get(id)
	var list: Array = _clips.get(id, [])
	if a and not list.is_empty():
		a.play(str(list.pop_front()))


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
	_text.text = "%s: %s" % [who.capitalize() if who != "T-HENNY" else "T-Henny", str(l[2])]
	_box.visible = true
	var path := VOICE % str(l[3])
	_voice.stream = load(path) if ResourceLoader.exists(path) and not test_fast else null
	_line_len = _voice.stream.get_length() if _voice.stream else (0.05 if test_fast else 2.0 + str(l[2]).length() * 0.05)
	if _voice.stream:
		_voice.play()
	var music := get_node_or_null("/root/Music")
	if music and music.has_method("duck"):
		music.duck(_line_len + 0.3, -8.0)
	# The speaker's next clip (their first already started).
	var id := str(WHO.get(who, ""))
	if id != "" and _spoken.has(id):
		_next_clip(id)
	_spoken[id] = true


var _spoken := {}


func _end_talk() -> void:
	_spoken = {}
	# A looping clip from the scene (bored, nervous) eases back to the idle;
	# a gesture still playing finishes first (StoryActor does that).
	for id in actors:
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
func _cut_camera() -> void:
	var pts: Array = []
	for id in _talk_focus:
		var a: StoryActor = actors.get(str(id))
		if a:
			pts.append(a.global_position)
	if pts.is_empty():
		return
	var f := Vector3.ZERO
	for p: Vector3 in pts:
		f += p
	f /= pts.size()
	var look := f + Vector3(0, 2.6, 0)
	var cp := car().global_position
	var away := cp - f
	away.y = 0.0
	if away.length() < 0.5:
		away = Vector3.FORWARD
	var side := away.normalized().cross(Vector3.UP)
	var pos: Vector3
	if away.length() < 30.0:
		pos = cp + away.normalized() * 6.5 + side * 2.5 + Vector3(0, 2.4, 0)
	else:
		var a0: StoryActor = actors.get(str(_talk_focus[0]))
		var fwd := a0.global_transform.basis.z if a0 else Vector3.FORWARD
		pos = f + fwd * 11.0 + Vector3(0, 3.2, 0)
	_cam.global_position = pos
	if pos.distance_to(look) > 0.5:
		_cam.look_at(look, Vector3.UP)
	_cam.current = true


# ------------------------------------------------------------ markers
func _marker_tick() -> void:
	var target: StoryActor = null
	if state == "idle":
		var nm := _next_mission()
		if not nm.is_empty():
			target = actors.get(str((nm.cast[0] as Array)[0]))
	if target == null or state == "talk":
		_marker.visible = false
		_arrow.visible = false
		return
	_marker.visible = true
	_marker.global_position = target.global_position + Vector3(0, 4.8, 0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_arrow.visible = false
		return
	var p := target.global_position + Vector3(0, 2.5, 0)
	var vr := get_viewport().get_visible_rect().size
	var on := not cam.is_position_behind(p)
	var sp := cam.unproject_position(p)
	var scale := Vector2(1600, 900) / vr
	sp *= scale
	if on and sp.x > 40 and sp.x < 1560 and sp.y > 40 and sp.y < 860:
		_arrow.visible = false
		return
	# Off screen: an arrow at the edge, pointing at them.
	var c := Vector2(800, 450)
	var d := (sp - c) if on else (c - sp)
	if d.length() < 1.0:
		d = Vector2.RIGHT
	d = d.normalized()
	var edge := c + d * minf(740.0 / maxf(absf(d.x), 0.001), 400.0 / maxf(absf(d.y), 0.001))
	_arrow.visible = true
	_arrow.position = edge - _arrow.size * 0.5
	_arrow.rotation = d.angle()
	_arrow.pivot_offset = _arrow.size * 0.5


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
	_arrow = PRUI.label(root, "➤", 54, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_arrow.size = Vector2(70, 70)
	_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_arrow.visible = false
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
	var path := ""
	for c in Garage.CARS:
		if str(c.id) == car_id:
			path = str(c.model)
	if path == "" or not ResourceLoader.exists(path):
		return
	var m := (load(path) as PackedScene).instantiate() as Node3D
	sm.get_parent().add_child(m)
	var len := 0.0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		len = maxf(len, mi.get_aabb().size.z)
	var body := car().get_node_or_null("Body") as Node3D
	var want := 2.0
	if body:
		var bl := 0.0
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			bl = maxf(bl, mi.get_aabb().size.z * mi.global_transform.basis.get_scale().z)
		if bl > 0.1:
			want = bl
	if len > 0.01:
		m.scale = Vector3.ONE * (want / len)
	m.global_position = _ground(spot)
	m.rotation.y = PI * 0.5
	_props.append(m)
