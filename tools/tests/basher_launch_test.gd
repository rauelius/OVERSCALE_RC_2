extends SceneTree
## (Nov 20, Rauel: design/basher-effects-launch-nov20.md) Basher Park gets
## racing's start and trick look:
##   charged: gas from "3", held: charged launch, LAUNCH +500, Grey's drone
##            counted 3-2-1 and flew off at GO
##   perfect: gas just before GO: start boost, PERFECT LAUNCH +1,000
##   final:   the last 10 s: Grey's drone with the count on his sign, gone
##            when the time's up
##   cheer:   a second cheer inside 4 s plays the small sound instead
##   glow:    an air trick: the car glows at half strength; sparks on a
##            clean landing, a puff on a bad one
## Run: godot --headless --fixed-fps 60 -s tools/tests/basher_launch_test.gd
const SCENE := "res://scenes/basher/airport.tscn"
var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "charged"
var fails := 0
var checks := 0
var gas_at := 3.0      # countdown time to press the gas
var seen := {}


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_load()


func _load() -> void:
	if main:
		main.queue_free()
	main = load(SCENE).instantiate()
	root.add_child(main)
	mgr = null
	t = 0
	seen = {}


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 40:
		_ok(false, "phase %s timed out" % phase)
		return _end()
	if mgr == null:
		var found := main.find_children("*", "StuntManager", true, false)
		if found.is_empty():
			return false
		mgr = found[0] as StuntManager
		return false
	if car == null or not is_instance_valid(car) or car != mgr.car:
		car = mgr.car
		rig = mgr.rig
		if car == null:
			return false
	match phase:
		"charged", "perfect":
			if mgr._countdown > 0.0:
				if mgr._countdown <= gas_at and not seen.has("gas"):
					seen["gas"] = true
					Input.action_press(car.input_prefix + "accelerate")
				if is_instance_valid(mgr._count_drone):
					seen["drone"] = true
				return false
			if not seen.has("go"):
				seen["go"] = t
				return false
			if t - int(seen.go) == 3:
				var want := 500 if phase == "charged" else 1000
				_ok(seen.has("drone"), "%s: Grey's countdown drone was there" % phase)
				_ok(mgr._count_drone == null, "%s: the drone flew off at GO" % phase)
				_ok(mgr.score == want, "%s: launch bonus %d (score %d)" % [phase, want, mgr.score])
				_ok(car.boost >= 99.0, "%s: boost full (%.0f)" % [phase, car.boost])
				Input.action_release(car.input_prefix + "accelerate")
				if phase == "charged":
					phase = "perfect"
					gas_at = 0.2
					_load()
				else:
					phase = "final"
					mgr.time_left = 10.6
			return false
		"final":
			if mgr.time_left <= 9.5 and mgr.time_left > 9.0 and not seen.has("f"):
				seen["f"] = true
				var d: Variant = car.get_meta("race_drone") if car.has_meta("race_drone") else null
				_ok(d != null and is_instance_valid(d) and str(d.get("_mode")) == "final", "final 10: Grey's drone came back")
				if d:
					var txt: String = str((d.get("_sign") as Label3D).text) if d.get("_sign") else str((d.get("_big") as Label3D).text)
					_ok(txt == "10", "final 10: his sign reads %s" % txt)
			if mgr.time_left <= 0.0 and not mgr.running and not seen.has("end"):
				seen["end"] = t
			if seen.has("end") and t - int(seen.end) == 120:
				_ok(mgr._final_drone == null, "final 10: the drone left when the time was up")
				phase = "cheer"
			return false
		"cheer":
			var before := mgr.get_child_count()
			mgr._cheer(-6.0)
			var first := _last_sound()
			mgr._cheer(-6.0)
			var second := _last_sound()
			_ok(first.contains("crowd_cheer"), "cheer: first one plays the crowd (%s)" % first.get_file())
			_ok(second.contains("pad"), "cheer: inside 4 s, the small sound (%s)" % second.get_file())
			phase = "glow"
			_load()
			car = null
			return false
		"glow":
			if mgr._countdown > 0.0 or not mgr.running:
				return false
			if not seen.has("lift"):
				seen["lift"] = t
				car.global_position += Vector3.UP * 14.0
				car.velocity = Vector3.ZERO
				return false
			if rig._air and not seen.has("air"):
				seen["air"] = t
				rig._note_air_trick()
			if seen.has("air") and t - int(seen.air) == 25 and rig._air:
				_ok(absf(car.air_trick_glow - StuntRig.GLOW) < 0.05, "glow: half strength in the air (%.2f)" % car.air_trick_glow)
			if seen.has("air") and not rig._air and not seen.has("down"):
				seen["down"] = t
				var sp: CPUParticles3D = car._fx._trick_sparks
				var landed_bad := bool(rig._bad_landing)
				_ok(landed_bad or (sp != null and sp.emitting), "landing: %s" % ("a bad landing (puff)" if landed_bad else "clean, sparks fly"))
			if seen.has("down") and t - int(seen.down) == 90:
				_ok(car.air_trick_glow < 0.05, "glow: gone after landing (%.2f)" % car.air_trick_glow)
				return _end()
			return false
	return false


func _last_sound() -> String:
	var path := ""
	for c in mgr.get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).stream:
			path = (c as AudioStreamPlayer).stream.resource_path
	return path


func _end() -> bool:
	print("%s: %d checks, %d failed" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(1 if fails else 0)
	return true
