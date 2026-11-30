class_name Rumble
extends RefCounted
## (Nov 29, Rauel Q30-Q34) Controller rumble, game-wide. Settings' Rumble
## switch turns it all off. Single player shakes every connected controller
## (some wireless pads, like 8BitDo's dongles, show up as two devices, so the
## one that last pressed a button may not be the one in your hands); split
## screen shakes only that player's own controller.
## What shakes: mega-boost's boom (car.gd), item hits, wall crashes, hard
## car bumps, big landings and bails (car.gd hooks these up), and the test
## shake when the switch is turned on.

## The controllers to shake for `car` (a human's car), or for no car: all.
static func devices(car: Node = null) -> Array[int]:
	var out: Array[int] = []
	var tree := Engine.get_main_loop() as SceneTree
	var P := tree.root.get_node_or_null("/root/Players") if tree else null
	if car != null and P and bool(P.call("multi")):
		var idx := int(car.get("player_index")) if car.get("player_index") != null else 0
		if idx < (P.get("slots") as Array).size():
			var dev := int((P.get("slots") as Array)[idx].device)
			if dev >= 0:
				out.append(dev)
		return out
	for d in Input.get_connected_joypads():
		out.append(int(d))
	return out


static func on() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var S := tree.root.get_node_or_null("/root/Settings") if tree else null
	return S == null or bool(S.get("rumble"))


## One shake: `weak` (the small motor) and `strong` (the big one), 0-1, for
## `seconds`. For `car` (none: every controller). Off when the switch is off.
static func shake(car: Node, weak: float, strong: float, seconds: float) -> void:
	if not on():
		return
	for d in devices(car):
		Input.start_joy_vibration(d, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), seconds)


## (Q30) The test shake when Rumble is switched on: short and strong, 0.4 s.
static func test() -> void:
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(int(d), 0.8, 1.0, 0.4)


## (Q33) The controllers as the game reads them, for the Settings line.
static func pad_names() -> String:
	var names: Array[String] = []
	for d in Input.get_connected_joypads():
		names.append("%s (#%d)" % [Input.get_joy_name(int(d)), int(d)])
	if names.is_empty():
		return "No controller found"
	return "Controllers: " + ",  ".join(names)
