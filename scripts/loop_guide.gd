class_name LoopGuide
extends StaticBody3D
## A vertical loop-de-loop built as one smooth surface (track kit
## _vertical_loop). It's magnetic, and it tells a car on it which way the
## loop runs at that point (guide_at), so you're carried round its spiral
## and can't fall off the side.
##
## Local frame: the loop starts at the origin heading -Z with up +Y, rises
## round a circle of radius `radius` and comes out `offset` metres along +X.

@export var radius := 8.0
@export var offset := 12.0


## World direction of travel along the loop at a point on (or near) it.
func guide_at(world_pos: Vector3) -> Vector3:
	var p := global_transform.affine_inverse() * world_pos
	# Angle round the loop from the bottom (0 at the entry, TAU at the exit).
	var th := atan2(-p.z, radius - p.y)
	if th < 0.0:
		th += TAU
	# Near the bottom both the entry and the exit are close: the side
	# position (the spiral moves across as it goes round) says which.
	var f := clampf(p.x / maxf(offset, 0.001), 0.0, 1.0)
	if absf(th / TAU - f) > 0.5:
		th = TAU if f > 0.5 else 0.0
	# (On the flat run-up and run-out th is 0 or TAU: straight ahead.)
	var t := Vector3(offset / TAU, radius * sin(th), -radius * cos(th))
	var on_runup := p.z > 0.0 and f < 0.5
	var on_runout := p.z < 0.0 and f > 0.5
	if p.y < 0.3 and (on_runup or on_runout):
		t = Vector3(0, 0, -1)   # the flat bits: straight on, no sideways drift
	return (global_basis * t).normalized()
