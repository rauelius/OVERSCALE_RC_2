class_name AudioZone
extends Area3D
## Changes the sound while the player's car is inside:
##   "echo"   - stone echo on the car sounds (inside Castle Craig)
##   "hush"   - the music softens and goes a little muffled (the island,
##              the marsh), so the tyres, water and wildlife come forward
## The effect fades in and out on the bus.
##
## All zones of a kind share ONE effect on the bus (made once, never
## removed), driven by the strongest zone you're in. Zones used to add and
## remove their own effects by index; with several zones on a track the
## indexes went out of step and a filter could be left on the Music bus,
## so the music stayed quiet and muffled (worst in the mall, with six).

@export var kind := "echo"
@export var size := Vector3(20, 20, 20)

const HUSH_CUTOFF := 2600.0   # Hz at full hush (was 900: far too dull)
const HUSH_DB := -3.0         # and a little quieter
const ECHO_WET := 0.45

var _inside := false
var _amount := 0.0

## kind -> {zone instance id -> amount}
static var _amounts := {}


func _ready() -> void:
	# (Nov 4, Rauel: "Music is priority") On the racing tracks the music is
	# never muffled: their hush zones do nothing (Battlesville's and Basher
	# Park's stay as they were; the echo stays everywhere).
	if kind == "hush" and owner and owner.scene_file_path.begins_with("res://scenes/tracks/"):
		set_process(false)
		return
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = true)
	body_exited.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = false)
	_effect(kind)   # make sure it exists (and starts neutral)


func _exit_tree() -> void:
	var table: Dictionary = _amounts.get(kind, {})
	table.erase(get_instance_id())
	_apply(kind)


func _process(delta: float) -> void:
	_amount = move_toward(_amount, 1.0 if _inside else 0.0, delta * 2.0)
	if not _amounts.has(kind):
		_amounts[kind] = {}
	(_amounts[kind] as Dictionary)[get_instance_id()] = _amount
	_apply(kind)


static func _bus(k: String) -> int:
	return AudioServer.get_bus_index("SFX" if k == "echo" else "Music")


## The shared effect for a kind on its bus (added the first time).
## `part` picks the hush gain stage ("gain") instead of its filter.
static func _effect(k: String, part := "") -> AudioEffect:
	var bus := _bus(k)
	if bus < 0:
		return null
	var want := "ZoneEcho" if k == "echo" else ("ZoneHushGain" if part == "gain" else "ZoneHush")
	for i in AudioServer.get_bus_effect_count(bus):
		var fx := AudioServer.get_bus_effect(bus, i)
		if fx.resource_name == want:
			return fx
	var made: AudioEffect
	if k == "echo":
		var r := AudioEffectReverb.new()
		r.room_size = 0.7
		r.damping = 0.3
		r.wet = 0.0
		r.dry = 1.0
		made = r
	elif part == "gain":
		var amp := AudioEffectAmplify.new()
		amp.volume_db = 0.0
		made = amp
	else:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 20000.0
		made = lp
	made.resource_name = want
	AudioServer.add_bus_effect(bus, made)
	return made


static func _apply(k: String) -> void:
	var fx := _effect(k)
	if fx == null:
		return
	var strongest := 0.0
	for v in (_amounts.get(k, {}) as Dictionary).values():
		strongest = maxf(strongest, float(v))
	if k == "echo":
		(fx as AudioEffectReverb).wet = ECHO_WET * strongest
	else:
		(fx as AudioEffectLowPassFilter).cutoff_hz = lerpf(20000.0, HUSH_CUTOFF, strongest)
		var gain := _effect(k, "gain") as AudioEffectAmplify
		if gain:
			gain.volume_db = HUSH_DB * strongest
