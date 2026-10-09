class_name StuntRail
extends Path3D
## Basher Park: a rail you can lock onto (Y), or a lip (coping, a ramp's
## top edge) you can hold. Rails carry you along the path at your entry
## speed until you jump (A) or run off the end; lips hold you still on the
## edge. Each one is its own trick identity in a combo ("rail_id").

@export var rail_id := ""
## Shown in the combo ("BAGGAGE CART RAIL").
@export var display := "RAIL"
@export_enum("rail", "lip", "edge") var kind := "rail"
## The level's signature rail: lock its whole length in one go.
@export var signature := false
## Lips: which way is out of the ramp (flat, away from the transition).
@export var outward := Vector3.ZERO
## How far above the path the car's wheels ride.
@export var ride_height := 0.15


func _ready() -> void:
	add_to_group("stunt_rails")
	# (The racing car's own grinding rides all of them. Lips and edges - a
	# ramp's top edge, a ledge, a kicker's sides - only catch you while Y is
	# held, so landing on a box doesn't grab its edge.)
	add_to_group("grind_rails")
	if kind != "rail":
		set_meta("needs_lock", true)


## (Lengths and offsets are in world metres: the level may be scaled up.)
func _k() -> float:
	return global_basis.get_scale().x if is_inside_tree() else 1.0


func length() -> float:
	return curve.get_baked_length() * _k()


func point_at(d: float) -> Vector3:
	var k := _k()
	return to_global(curve.sample_baked(clampf(d / k, 0.0, curve.get_baked_length()), true))


func tangent_at(d: float) -> Vector3:
	var a := point_at(d - 0.4)
	var b := point_at(d + 0.4)
	var t := b - a
	return t.normalized() if t.length() > 0.001 else Vector3.FORWARD


func closest_offset(p: Vector3) -> float:
	return curve.get_closest_offset(to_local(p)) * _k()
