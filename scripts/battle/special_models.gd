class_name SpecialModels
extends RefCounted
## The specials' toy models (assets/models/weapons, see SOURCES.md there).
## Each GLB is 1 unit on its longest side, front -Z; make() scales it.
## Returns null if a model is missing, so callers keep their stand-in look.

const DIR := "res://assets/models/weapons/"
## (Oct 24) Rauel's Tripo models, pack 1 (assets/models/tripo/game/, made
## ready by tools/tripo/make_tripo.gd; the same 1 unit, front -Z), used in
## place of these. Amelia keeps her bee (Rauel: the Tripo bee is a spare).
const TRIPO := "res://assets/models/tripo/game/%s.scn"
const TRIPO_FOR := {"hammer": "giant_hammer", "heart": "black_heart", "hopper": "grasshopper_drone",
	"ghost": "ghost_missile", "missile": "missile", "homing": "homing_rocket", "turret": "auto_turret",
	"machine_gun": "machine_gun", "laptop": "laptop", "transmitter": "transmitter"}
static var _cache := {}
## (Nov 16) Every kind the game makes, for warm().
const KINDS := ["missile", "homing", "rocket", "shell", "ghost", "hammer", "hand", "bee", "heart",
	"hopper", "laptop", "transmitter", "machine_gun", "turret", "turret_base", "turret_head", "whirl"]
static var _pending := {}   # kind -> path being loaded in the background


static func _path(kind: String) -> String:
	return TRIPO % TRIPO_FOR[kind] if is_tripo(kind) else DIR + kind + ".glb"


## (Nov 16) Starts loading every model in the background when a battle is
## built, so the first missile or special doesn't stall the game while its
## model loads from disk (measured: 85-110 ms on PC, far longer on phones).
## (Nov 17) `kinds` picks a few (a race only needs the tornado's "whirl").
static func warm(kinds: Array = KINDS) -> void:
	for kind: String in kinds:
		if _cache.has(kind) or _pending.has(kind):
			continue
		var path := _path(kind)
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
			_pending[kind] = path


## Is there a Tripo model for `kind`?
static func is_tripo(kind: String) -> bool:
	return TRIPO_FOR.has(kind) and ResourceLoader.exists(TRIPO % TRIPO_FOR[kind])


static func make(kind: String, size: float) -> Node3D:
	if not _cache.has(kind):
		if _pending.has(kind):
			# Started by warm(): usually done by now (waits if not).
			_cache[kind] = ResourceLoader.load_threaded_get(str(_pending[kind]))
			_pending.erase(kind)
		else:
			var path := _path(kind)
			_cache[kind] = load(path) if ResourceLoader.exists(path) else null
	var ps := _cache[kind] as PackedScene
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	n.scale = Vector3.ONE * size
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Puts one material over every mesh in the model (the ghost and the hand glow).
static func tint(n: Node3D, mat: Material) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat


## Height of the model's meshes in its parent's space.
static func height(n: Node3D) -> float:
	var top := 0.0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var a := (m as MeshInstance3D).get_aabb()
		top = maxf(top, (a.position.y + a.size.y) * n.scale.y)
	return top
