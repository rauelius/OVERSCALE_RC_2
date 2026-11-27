extends SceneTree
## (Nov 27, Rauel) St. Germain can't be beaten until BattlesVille's, Basher
## Park's and Wheel-Ball's stories are done: much faster, and if you catch
## him he teleports in front of you. Puts your car right on his tail and
## checks he jumps ahead; then checks the unlock rules.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/count_impossible_test.gd -- --no-dev
var f := 0
var step := 0
var fails := 0
var rm: Node
var me: RCCar
var him: RCCar


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	Roster.selected = Roster.index_of("chase")
	StoryRacing.active = true
	StoryRacing.driver = "chase"
	StoryRacing.true_challenge = true
	StoryRacing.start_secret()
	StoryRacing.secret_impossible = true   # (whatever this machine's saves say)


func _physics_process(_d: float) -> bool:
	f += 1
	if f > 60 * 90:
		check(false, "timed out at step %d" % step)
		quit(1)
		return true
	var scene := current_scene
	if scene == null:
		return false
	match step:
		0:
			rm = scene.get_node_or_null("RaceManager")
			if rm and int(rm.get("state")) == 1:
				me = scene.get_node("Car")
				for r in rm.get("racers"):
					if (r.car as RCCar).bot:
						him = r.car
				check(him != null and him.driver_id == "saint_germain", "St. Germain is in the race")
				step = 1
				f = 0
		1:
			if f == 120:
				var base: Vector2 = rm.get("_bot_base")[him]
				check(him.max_speed > base.x * 1.3, "he's much faster (%.1f vs %.1f)" % [him.max_speed, base.x])
				# Put you just behind him on the road.
				var hr: Dictionary = rm.call("_racer_of", him)
				var road: Path3D = rm.get("main_route")
				var L := road.curve.get_baked_length()
				var d := fposmod(float(hr.rel) - 5.0 + float(rm.get("_start_offset")), L)
				var p := road.to_global(road.curve.sample_baked(d))
				var q := road.to_global(road.curve.sample_baked(fposmod(d + 2.0, L)))
				me.global_transform = Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 0.6)
				me.velocity = Vector3.ZERO
				me.speed = 0.0
				set_meta("before", float(hr.rel))
				# (A teleported test car's reading would be smoothed for half a
				# second: give it its new place straight away.)
				var mr: Dictionary = rm.call("_racer_of", me)
				mr.rel = float(hr.rel) - 5.0
				mr["raw_last"] = mr.rel
				mr.crossed = true
				mr.next = hr.next
				step = 2
				f = 0
		2:
			if f == 20:
				var hr: Dictionary = rm.call("_racer_of", him)
				var mr: Dictionary = rm.call("_racer_of", me)
				var ahead := float(hr.rel) - float(mr.rel)
				check(ahead > 30.0, "caught him: he jumped in front of you (%.0f m ahead)" % ahead)
				step = 3
				f = 0
		3:
			# The unlock rules.
			StoryRacing.driver = "chase"
			var sd := StoryRacing.save_data()
			var had: Dictionary = sd.duplicate(true)
			if not sd.has("beaten"):
				sd["beaten"] = {}
			sd.beaten.erase("saint_germain")
			check(StoryRacing._offer_challenge(), "a story ending offers his challenge while he's unbeaten")
			sd.beaten["saint_germain"] = true
			check(not StoryRacing._offer_challenge(), "not once he's beaten")
			StoryRacing.driver = "saint_germain"
			sd.beaten.erase("saint_germain")
			check(not StoryRacing._offer_challenge(), "not for St. Germain himself")
			sd["rules_nov27"] = true
			sd.erase("challenge_kept")
			sd["runs"] = {"chase": {"done": true}}
			check(not StoryRacing.secret_open(), "his button stays shut with one driver done")
			var runs := {}
			for dd in Roster.ALL:
				runs[str(dd.id)] = {"done": true}
			runs.erase("saint_germain")
			sd["runs"] = runs
			check(StoryRacing.secret_open(), "and opens once every driver but him is done")
			StoryRacing._save = had   # (leave this machine's save as it was; nothing written)
			print("COUNT IMPOSSIBLE TEST: %s" % ("PASS" if fails == 0 else "FAIL"))
			quit(fails)
			return true
	return false
