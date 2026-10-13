class_name SpecialModels
extends RefCounted
## The specials' toy models (assets/models/weapons, see SOURCES.md there).
## Each GLB is 1 unit on its longest side, front -Z; make() scales it.
## Returns null if a model is missing, so callers keep their stand-in look.

const DIR := "res://assets/models/weapons/"
static var _cache := {}


static func make(kind: String, size: float) -> Node3D:
	if not _cache.has(kind):
		var path := DIR + kind + ".glb"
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
