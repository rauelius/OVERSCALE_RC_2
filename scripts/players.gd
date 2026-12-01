extends Node
## Local multiplayer (split screen, 1 to 4 players on one computer).
##
## Each player is a slot: which controller they use, and the driver, car and
## paint they picked. Player 1's picks are also the saved Roster / Garage
## choices, so a solo game works exactly as before.
##
## With more than one player, every game action gets a copy per player,
## "p1_accelerate", "p2_accelerate", ..., holding only that player's
## controller's buttons (the keyboard counts as a controller of its own).
## A car reads its player's copies through RCCar.input_prefix.

const MAX := 4
## The keyboard (and mouse) as a "controller".
const KEYBOARD := -1
## The actions a player drives with (menus keep the shared ui_* ones).
const ACTIONS := ["accelerate", "brake", "steer_left", "steer_right", "drift", "jump",
	"boost", "reset", "use_item", "use_item_alt", "pitch_down", "pitch_up", "aim_back", "aim_ahead", "dump_item", "item_prev", "item_next",
	"look_back", "cam_left", "cam_right", "cam_up", "cam_down", "pause",
	"stunt_flip", "stunt_roll", "stunt_spin_left", "stunt_spin_right", "stunt_lock", "stunt_slam",
	"battle_gun", "battle_fire", "battle_turbo", "battle_special", "battle_next", "battle_prev", "battle_drift"]
## Player colours (name tags, split-screen borders, the join screen).
const COLORS := [Color(1.0, 0.55, 0.12), Color(0.25, 0.65, 1.0), Color(0.35, 0.9, 0.4), Color(1.0, 0.35, 0.6)]

## [{device, driver (Roster index), car (Garage index), paint (Color)}]
var slots: Array[Dictionary] = []
## Driver select: which player is picking now (they take turns, P1 first).
var picking := 0
## While picking (driver select), only this controller drives the menus
## (null = anyone).
var _locked_device = null
## The controller that last pressed something (who opened the join screen).
var last_device := KEYBOARD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_environment("PLAYERS"):
		# Testing: PLAYERS=2 (or 3, 4) fakes a split-screen game; each extra
		# player gets the next driver, and their own (pretend) pad.
		var n := clampi(int(OS.get_environment("PLAYERS")), 1, MAX)
		slots.clear()
		for i in n:
			var d := (maxi(Roster.selected, 0) + i * 3) % Roster.DRIVERS.size() if i > 0 else maxi(Roster.selected, 0)
			var pool := Garage.pool_for(Roster.DRIVERS[d])
			slots.append({"device": KEYBOARD if i == 0 else i - 1, "driver": d, "car": pool[0], "paint": Garage.car_paint(pool[0])})   # (Nov 23, Q22)
		build_actions()


func count() -> int:
	return maxi(slots.size(), 1)


## (Nov 17, Rauel) Split screen is for computers: on a phone the screen is
## too small, so Android plays one player per device (LAN for playing
## together). The PC is unchanged.
static var split_screen := not OS.has_feature("mobile")   # (tests can switch it)


static func local_multiplayer() -> bool:
	return split_screen


func multi() -> bool:
	return slots.size() > 1


## The action prefix for player i ("" when playing alone: the shared actions).
func prefix(i: int) -> String:
	return "p%d_" % (i + 1) if multi() else ""


## Back to one player (the main menu does this).
func solo() -> void:
	slots.clear()
	_locked_device = null
	build_actions()


## Remakes the per-player actions from the current bindings (call after the
## slots or the controls change).
func build_actions() -> void:
	for i in MAX:
		for a in ACTIONS:
			var n := "p%d_%s" % [i + 1, a]
			if InputMap.has_action(n):
				InputMap.erase_action(n)
	if not multi():
		return
	for i in slots.size():
		var dev := int(slots[i].device)
		for a in ACTIONS:
			if not InputMap.has_action(a):
				continue
			var n := "p%d_%s" % [i + 1, a]
			InputMap.add_action(n, InputMap.action_get_deadzone(a))
			for e in InputMap.action_get_events(a):
				if dev == KEYBOARD and (e is InputEventKey or e is InputEventMouseButton):
					InputMap.action_add_event(n, e)
				elif dev >= 0 and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
					var d := e.duplicate() as InputEvent
					d.device = dev
					InputMap.action_add_event(n, d)


## Which controller an input event came from (KEYBOARD for keys and mouse).
static func device_of(e: InputEvent) -> int:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		return e.device
	return KEYBOARD


## Is a controller already a player? Returns the slot, or -1.
func slot_of_device(dev: int) -> int:
	for i in slots.size():
		if int(slots[i].device) == dev:
			return i
	return -1


## Menus answer only to one controller while it picks (null = anyone).
func lock_menus_to(dev) -> void:
	_locked_device = dev


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		last_device = device_of(event)
	if _locked_device == null or not multi():
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		return
	if device_of(event) != int(_locked_device):
		get_viewport().set_input_as_handled()


## A driver someone else has already taken (index), or -1 for player `except`.
func taken_by(driver: int, except: int) -> int:
	for i in slots.size():
		if i != except and int(slots[i].get("driver", -1)) == driver:
			return i
	return -1


## A name for player i in results ("P2 · Alex").
func label(i: int) -> String:
	if i >= slots.size():
		return "P%d" % (i + 1)
	var d: Dictionary = Roster.DRIVERS[int(slots[i].driver)] if int(slots[i].get("driver", -1)) >= 0 else {}
	var first := str(d.get("first", ""))
	return "P%d · %s" % [i + 1, first if first != "" else str(d.get("last", ""))]
