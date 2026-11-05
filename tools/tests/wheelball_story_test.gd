extends SceneTree
## Wheel-Ball (Nov 1): the tackle, the face box, the goal celebration, and
## Story Mode, as a player (-- --no-dev).
##   Tackle: a supersonic hit leaves the car on the field, tackled: doors
##   and hood opening (its clips), smoke, slower, no boost or powerslide;
##   5 s later it's back to normal. The face box shows your driver; a goal
##   pops up the scorer's celebration picture.
##   Story: from a new save with Chase: wb_open, SECTIONALS, the HR Express
##   scene, the match card; CHANGE TEAMMATES and back; KICK OFF: a 3 v 3 at
##   VIM Stadium with your two picks and the HR Express; a win saves 1/12
##   and STORY goes to the next match's scenes; Middletown's win unlocks
##   Olivia; the final (Lucius & Jozi and two drivers you didn't pick)
##   unlocks Lucius & Jozi, then wb_ending and STORY COMPLETE.
##   godot --headless --path . --fixed-fps 60 -s res://tools/tests/wheelball_story_test.gd -- --no-dev
## Prints PASS / FAIL and WHEELBALL_TEST_RESULT failed=N.

var fails := 0
var f := 0
var step := 0
var wait := 0
var _rig: SocRig
var _car: RCCar


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	SocStory.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SocStory.SAVE))
	var cfg := ConfigFile.new()
	cfg.save(Roster.UNLOCKS)
	Roster.DRIVERS = Roster._available()
	_ok(not Edition.is_dev() and not Roster.is_available("olivia") and not Roster.is_available("lucius_jozi"), "a player's save: Olivia and Lucius & Jozi locked")
	var missing := []
	for id in (JSON.parse_string(FileAccess.get_file_as_string(SocStory.DATA)) as Dictionary).scenes:
		if SocStory.still(str(id)) == null or (SocStory.scene(str(id)).lines as Array).is_empty():
			missing.append(id)
	for m in SocStory.MATCHES:
		for s in (m.before as Array) + (m.after as Array):
			if SocStory.scene(str(s)).is_empty():
				missing.append(s)
		if not ResourceLoader.exists(str(m.scene)):
			missing.append(m.scene)
	_ok(missing.is_empty(), "19 scenes with pictures and lines; every match's scenes and arena exist (missing: %s)" % [missing])
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	# First, a plain 1 v 1 for the tackle and the celebration.
	SocManager.team_size = 1
	SocManager.practice = false
	SocManager.lineup = {}
	RaceSetup.mode = "soccar"
	change_scene_to_file("res://scenes/soccar/trinity.tscn")


func _mgr() -> SocManager:
	return get_first_node_in_group("soc_manager") as SocManager


func _player() -> Node:
	return current_scene if current_scene and current_scene.name == "StoryPlayer" else null


func _button(prefix: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if (n as Button).text.strip_edges().to_upper().begins_with(prefix.to_upper()) and (n as Button).is_visible_in_tree():
			return n
	return null


func _in_match(scene: String) -> bool:
	return current_scene and current_scene.scene_file_path == scene and _mgr() != null and _mgr().hud != null and _mgr().state == "play"


func _process(_d: float) -> bool:
	f += 1
	wait += 1
	match step:
		0:
			var m := _mgr()
			if m and m.hud and m.state == "play" and wait > 30:
				_ok(m.hud.face != null and m.hud.face.visible and m.hud.face.driver_id == "chase", "the face box shows Chase")
				for c in m.cars:
					if c != m.human:
						_car = c
				_rig = m.rigs[_car]
				var boost0 := _car.boost
				m._tackle(_car, m.human)
				var ap := _car.rc_rig._model_ap if _car.rc_rig else null
				_ok(_car.visible and _rig.is_tackled() and _car.blocked_actions.has("boost") and _car.blocked_actions.has("drift") and is_equal_approx(_car.max_speed, SocRig.DRIVE_SPEED * SocRig.TACKLE_SPEED) and is_equal_approx(_car.boost, boost0), "tackled: still on the field, slower, no boost or powerslide, boost meter kept")
				_ok(ap == null or (ap.current_animation == "tackle/open"), "its doors and hood fly open (%s)" % [ap.current_animation if ap else "no clips"])
				_ok(_rig._tackle_smoke != null and _rig._tackle_smoke.emitting, "it smokes")
				_ok(m.tackles == 1, "counted as a tackle, not a demolition")
				step = 1
				wait = 0
		1:
			if wait == 60 * 2:
				var m := _mgr()
				m._tackle(_car, m.human)
				_ok(_rig.tackled_left < SocRig.TACKLE_TIME - 1.5, "hit again while tackled: no fresh 5 s")
			if wait > int(60 * (SocRig.TACKLE_TIME + 0.4)):
				_ok(not _rig.is_tackled() and not _car.blocked_actions.has("boost") and is_equal_approx(_car.max_speed, SocRig.DRIVE_SPEED) and not _rig._tackle_smoke.emitting, "5 s later: back to normal")
				var m := _mgr()
				m.ball.last_touch = m.human
				m._goal(0)
				step = 2
				wait = 0
		2:
			if wait == 30:
				var m := _mgr()
				var cel: TextureRect = m.hud._celebrate
				_ok(cel.visible and cel.texture and cel.texture.resource_path.ends_with("goal/chase.png") and cel.modulate.a > 0.3 and cel.modulate.a < 0.9, "GOAL: Chase's celebration pops up, see-through (%.2f)" % cel.modulate.a)
				_ok(not m.goals_log.is_empty() and str(m.goals_log[-1][1]) == "chase", "the goal is Chase's")
				# (Nov 5) Five goals up in the story: the other team forfeits. Their goal picture's name.
				var was: bool = SocStory.active
				var sc: Array = m.score.duplicate()
				SocStory.active = true
				m.score = [5, 0]
				var five := m._forfeit_due()
				m.score = [5, 1]
				var four := m._forfeit_due()
				SocStory.active = was
				m.score = sc
				_ok(five and not four, "story: 5 goals up, the other team forfeits; 4 up, play on")
				_ok(SocStory.team_art(0).ends_with("goal/teams/the_hr_express.png") and SocStory.team_art(3).ends_with("goal/teams/olivia_and_her_mini_mes.png"), "each story team's goal picture has its name (%s)" % SocStory.team_art(3))
			if wait == 60 * 4:
				_ok(not _mgr().hud._celebrate.visible, "then it blows up and goes")
				RaceSetup.mode = "wb_story"
				SocStory.begin("chase")
				step = 3
				wait = 0
		3:
			if _player() and wait > 5:
				var q: Array = SocStory.queue
				var labels := q.map(func(x): return str(x.get("scene", x.get("card", ""))))
				_ok(labels.slice(0, 3) == ["wb_open", "SECTIONALS", "wb_vim_stadium"] and str(q[-1].card) == "VS THE HR EXPRESS" and (q[-1].choices as Array).map(func(c): return c[1]) == ["match", "team"], "wb_open, SECTIONALS, the HR Express, then KICK OFF / CHANGE TEAMMATES (%s)" % [labels])
				SocStory.next("team")
				step = 4
				wait = 0
		4:
			if current_scene and current_scene.name == "StoryTeamPick" and wait > 5:
				var cards: Dictionary = current_scene._cards
				_ok(not cards.has("chase") and cards.size() == Roster.DRIVERS.size() - 1, "the team picker: everyone you have but Chase (%d)" % cards.size())
				current_scene._picked = []
				current_scene._toggle("amelia")
				current_scene._toggle("tyrone")
				current_scene._done(true)
				step = 5
				wait = 0
		5:
			if _player() and wait > 5:
				_ok(SocStory.mates() == ["amelia", "tyrone"] and str(SocStory.queue[0].sub).contains("Amelia and Tyrone"), "picked Amelia and Tyrone: the card says so")
				SocStory.next("match")
				step = 6
				wait = 0
		6:
			if _in_match("res://scenes/soccar/trinity.tscn") and wait > 30:
				var m := _mgr()
				var blue := []
				var orange := []
				for c in m.cars:
					var nm := str(c.get_meta("driver_name", ""))
					(blue if int(m.teams[c]) == 0 else orange).append(nm)
				_ok(m.cars.size() == 6 and blue == ["Chase", "Amelia", "Tyrone"] and orange == ["Patricia", "Karen", "Quabanka"], "3 v 3: you, Amelia and Tyrone against the HR Express (%s v %s)" % [blue, orange])
				m.score = [2, 1]
				m._end_match()
				step = 7
				wait = 0
		7:
			if wait > 10:
				_ok(_button("STORY") != null and _button("Quit story") != null and SocStory.progress_text("chase") == "MATCHES 1/12", "won: STORY / Retry / Quit story; saved MATCHES 1/12")
				_button("STORY").pressed.emit()
				step = 8
				wait = 0
		8:
			if _player() and wait > 5:
				var q: Array = SocStory.queue
				# (Nov 4) The HR ladies' won scene first, then the softball dads.
				_ok(str(q[0].get("scene", "")) == "wb_vim_stadium_won" and str(q[1].get("scene", "")) == "wb_butternut" and str(q[-1].card) == "VS THE SOFTBALL DADS", "STORY: the won scene, then the softball dads")
				SocStory.run().match = 3
				SocStory.start_match()
				step = 9
				wait = 0
		9:
			if _in_match("res://scenes/soccar/middletown_industrial.tscn") and wait > 30:
				var m := _mgr()
				var ids := []
				for c in m.cars:
					if int(m.teams[c]) == 1:
						ids.append(c.driver_id)
				_ok(ids == ["olivia", "", ""], "Middletown: Olivia and two mini-mes (%s)" % [ids])
				m.score = [3, 0]
				m._end_match()
				step = 10
				wait = 0
		10:
			if wait > 10:
				_ok(Roster.is_available("olivia"), "beating Olivia unlocks her")
				_button("STORY").pressed.emit()
				step = 11
				wait = 0
		11:
			if _player() and wait > 5:
				var labels := SocStory.queue.map(func(x): return str(x.get("scene", x.get("card", ""))))
				_ok(labels.slice(0, 4) == ["wb_middletown_won", "OLIVIA UNLOCKED", "REGIONALS", "wb_cresponia"], "then Olivia's won scene (Nov 4), OLIVIA UNLOCKED, REGIONALS, the Crespos (%s)" % [labels])
				SocStory.run().match = 11
				SocStory.start_match()
				step = 12
				wait = 0
		12:
			if _in_match("res://scenes/soccar/east_haven_beaches.tscn") and wait > 30:
				var m := _mgr()
				var ids := []
				for c in m.cars:
					if int(m.teams[c]) == 1:
						ids.append(c.driver_id)
				_ok(ids.size() == 3 and ids[0] == "lucius_jozi" and not ids.has("chase") and not ids.has("amelia") and not ids.has("tyrone") and ids[1] != "" and ids[2] != "", "the final: Lucius & Jozi and two drivers you didn't pick (%s)" % [ids])
				m.score = [1, 0]
				m._end_match()
				step = 13
				wait = 0
		13:
			if wait > 10:
				_ok(Roster.is_available("lucius_jozi"), "winning the final unlocks Lucius & Jozi")
				_button("STORY").pressed.emit()
				step = 14
				wait = 0
		14:
			if _player() and wait > 5:
				var labels := SocStory.queue.map(func(x): return str(x.get("scene", x.get("card", ""))))
				_ok(labels == ["wb_east_haven_won", "LUCIUS & JOZI UNLOCKED", "wb_ending", "STORY COMPLETE"] and bool(SocStory.run().done) and SocStory.progress_text("chase") == "STORY DONE", "then their won scene (Nov 4), LUCIUS & JOZI UNLOCKED, the ending, STORY COMPLETE (%s)" % [labels])
				# Coming back to a story under way.
				SocStory._save = {"runs": {"noah": {"open_seen": true, "match": 5, "done": false, "mates": ["chase", "amelia"]}}}
				SocStory.begin("noah")
				_ok((SocStory.queue[0].choices as Array).map(func(c): return c[1]) == ["continue", "new"], "picking Noah again asks CONTINUE or NEW STORY")
				SocStory.next("continue")
				_ok(str(SocStory.queue[0].get("scene", "")) == "wb_neo_canada", "CONTINUE: match 6, Neo-Canada")
				DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.UNLOCKS))
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SocStory.SAVE))
				print("WHEELBALL_TEST_RESULT failed=%d" % fails)
				quit(fails)
	if f > 60 * 300:
		_ok(false, "timed out at step %d" % step)
		print("WHEELBALL_TEST_RESULT failed=%d" % fails)
		quit(fails + 1)
	return false
