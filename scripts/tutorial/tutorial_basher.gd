extends TutorialMode
## (Nov 25) Basher Park's tutorial at the Airport: Free Play with no clock
## (Q14). Steps are done by the rig's own tricks (Q15): a banked flip or
## spin, a 1 s grind, a TRANSFER, a 1.5 s manual, a wall ride then a WALL
## JUMP, 0.5 s of hover, 1 s of boost-flying, a SLAM BOUNCE (or SLAM DRIFT),
## a BARREL ROLL, any driver special landed, and a banked combo of 3+.
## Rings mark the baggage-cart rail and the container rails (Q13). Taking a
## while over the special: the driver's own inputs show under the line (Q16).

const SPECIAL_HELP_AFTER := 20.0

var sm: StuntManager
var _acc := 0.0
var _flag := false
var _wall_rode := false
var _special_label := ""
var _since := 0.0
var _helped := false
var _tricks: Array[String] = []


func car() -> RCCar:
	return sm.car if sm else null


func setup() -> void:
	sm = manager as StuntManager
	_hook.call_deferred()


func _hook() -> void:
	# (The car and rig are made in the manager's _ready.)
	while sm.rig == null:
		await get_tree().process_frame
	sm.rig.trick_done.connect(func(label: String, _p: int): _tricks.append(label))
	sm.rig.combo_banked.connect(_on_banked)
	sm.rig.special_started.connect(func(label: String, _p: int, _k: String): _special_label = label)
	var clock = sm.hud.get("_clock") if sm.hud else null
	if clock:
		(clock as Label).visible = false   # (no clock: Q14)


var _banked: Array = []


func _on_banked(_points: int, _base: int, _mult: int, names: Array) -> void:
	_banked.append(names.duplicate())


func hold(on: bool) -> void:
	if car() == null:
		return
	if on:
		car().controls_enabled = false
	elif sm.running:
		car().controls_enabled = true


func _physics_process(_delta: float) -> void:
	if sm and sm.running:
		sm.time_left = 300.0   # (no clock: it never runs out)


func begin_step(id: String, _resumed: bool) -> void:
	_acc = 0.0
	_flag = false
	_wall_rode = false
	_since = 0.0
	_helped = false
	_tricks.clear()
	_banked.clear()
	_special_label = ""
	match id:
		"grind":
			_ring_at_rail("BaggageRail")
		"transfer":
			# (Q13) The container rails, if they're side by side.
			var a := _rail("ContainerRail")
			var b := _rail("ContainerRail2")
			if a and b and _rail_point(a).distance_to(_rail_point(b)) < 12.0:
				_ring_at_rail("ContainerRail")
		"hover", "fly":
			car()._set_boost(100.0)


func _rail(n: String) -> Path3D:
	return sm.get_parent().find_child(n, true, false) as Path3D


func _rail_point(r: Path3D) -> Vector3:
	return r.to_global(r.curve.sample_baked(r.curve.get_baked_length() * 0.5)) if r.curve else r.global_position


func _ring_at_rail(n: String) -> void:
	var r := _rail(n)
	if r == null:
		return
	var p := _rail_point(r)
	ring(p - Vector3.UP * 1.5, p - car().global_position, 2.6)


func _has(prefix: String) -> bool:
	for t in _tricks:
		if t.begins_with(prefix):
			return true
	return false


func check(id: String, delta: float) -> bool:
	var c := car()
	if c == null or sm.rig == null:
		return false
	var rig := sm.rig
	_since += delta
	match id:
		"flip":
			for names in _banked:
				for n in names:
					var s := str(n)
					if s.contains("FLIP") or s.ends_with("180") or s.ends_with("360") or s.ends_with("540") or s.ends_with("720"):
						return true
			return false
		"grind":
			return rig._grinding and rig._rail_t >= 1.0
		"transfer":
			return _has("TRANSFER")
		"manual":
			return rig._manual and rig._man_t >= 1.5
		"wall":
			if _has("WALL RIDE"):
				_wall_rode = true
			return _wall_rode and _has("WALL JUMP")
		"hover":
			if c.is_hovering:
				_acc += delta
			return _acc >= 0.5
		"fly":
			if rig._flying:
				_acc += delta
			return _acc >= 1.0
		"slam":
			return _has("SLAM BOUNCE") or _has("SLAM DRIFT")
		"roll":
			return _has("BARREL ROLL")
		"special":
			if not _helped and _since > SPECIAL_HELP_AFTER:
				_helped = true
				runner.set_screen(_special_help(c.driver_id))
			return _special_label != "" and _tricks.has(_special_label)
		"combo":
			for names in _banked:
				if (names as Array).size() >= 3:
					return true
			return false
	return false


## (Q16) The driver's own special inputs, e.g. "DOWN, UP + B in the air".
func _special_help(driver_id: String) -> String:
	var parts := PackedStringArray()
	for sp: Dictionary in StuntSpecials.for_driver(driver_id):
		parts.append("%s: %s %s" % [str(sp.name), StuntSpecials.input_text(sp), "in the air" if StuntSpecials.is_air(sp) else "on a rail"])
		if parts.size() >= 2:
			break
	return "  ·  ".join(parts) if not parts.is_empty() else "D-pad: two quick taps, then B (F) in the air or Y (G) on a rail"
