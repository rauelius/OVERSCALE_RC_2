class_name CarDriver
extends RefCounted
## A driver sitting in their car on the track (Oct 14, 2026: a test, for
## Amelia in the Bee Mobile only; Rauel: "see if you can shrink Amelia
## enough to fit inside her car, if you can and it doesn't degrade
## performance for the race, apply it").
## Her garage model (assets/models/characters/amelia.glb), shrunk to fit,
## sat on the car's driver seat (the model's Seat_Base_-1, the left one, by
## the steering wheel) in the "Driving" pose from the UAL library, which is
## set once and held (no animation running in the race). She rides on the
## car's sprung body, so she leans and bounces with it.
## Kept cheap: no shadows from her (she's under a roof), and not drawn
## beyond DRAW_RANGE (the model is detailed; a far car's driver is a speck).

const LIB := "res://assets/animations/ual_library.res"
## Which car models get which driver (model path -> character).
## (Oct 26, Rauel: Amelia is changing to her bee costume, so her old model
## comes out of the Bee Mobile until the new one can sit in it.)
const SEATED := {}
## Not drawn further from the camera than this (game units).
const DRAW_RANGE := 45.0
## Where in the Driving clip to hold the pose (seconds).
const POSE_AT := 0.4
## Her standing height as a share of the car's seat-back-to-roof room:
## measured on the Bee Mobile (Oct 14) so her head clears the roof.
const FIT := 1.0


## Seats the driver for car model `model_path` in `inst` (the car's model,
## after RCRig.attach). Returns the driver's node, or null if this car has
## no seated driver or the model has no seat.
static func seat(inst: Node3D, model_path: String) -> Node3D:
	var who: String = SEATED.get(model_path, "")
	if who == "":
		return null
	var path := "res://assets/models/characters/%s.glb" % who
	if not ResourceLoader.exists(path):
		return null
	var base := inst.find_child("Seat_Base_-1", true, false) as MeshInstance3D
	var back := inst.find_child("Seat_Back_-1", true, false) as MeshInstance3D
	var wheel := inst.find_child("Steering_Wheel", true, false) as MeshInstance3D
	var roof := inst.find_child("Roof", true, false) as MeshInstance3D
	if base == null or back == null:
		return null
	var holder := base.get_parent() as Node3D
	# The seat, seat back, wheel and roof in the holder's space.
	var b_box := _box_in(base, holder)
	var k_box := _box_in(back, holder)
	var roof_y := _box_in(roof, holder).position.y if roof else b_box.end.y + k_box.size.y * 1.6
	var driver := (load(path) as PackedScene).instantiate() as Node3D
	driver.name = "Driver"
	# The pose first (it decides how tall she sits).
	var ap: AnimationPlayer = null
	var aps := driver.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0]
		if not ap.has_animation_library("ual") and ResourceLoader.exists(LIB):
			ap.add_animation_library("ual", load(LIB))
	holder.add_child(driver)
	if ap and ap.has_animation("ual/Driving"):
		ap.play("ual/Driving")
		ap.seek(POSE_AT, true)
		ap.pause()
	# Her size: the seated figure (hips to the top of her head) fits between
	# the seat cushion and the roof, with a little headroom.
	var sk := driver.find_children("*", "Skeleton3D", true, false)
	var seated := _posed_box(driver)
	var hip_y := _hip_height(driver, sk)
	var sit_h := maxf(seated.end.y - hip_y, 0.01)
	var room := (roof_y - b_box.end.y) * 0.9 * FIT
	var s := room / sit_h
	driver.scale = Vector3.ONE * s
	# Facing forward (the cars face -Z; the models face +Z), hips on the
	# cushion, back against the seat back, centred on the seat.
	driver.rotation.y = PI
	var hips := _hips_pos(driver, sk)              # in the driver's own space
	var at := Vector3(b_box.get_center().x, b_box.end.y, minf(b_box.get_center().z, k_box.position.z - 0.02 * s))
	driver.position = at - (Basis(Vector3.UP, PI) * hips) * s + Vector3(0, -0.02 * s, 0)
	for mi in driver.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = DRAW_RANGE
	if wheel:
		driver.set_meta("wheel", _box_in(wheel, holder).get_center())
	return driver


static func _box_in(mi: MeshInstance3D, space: Node3D) -> AABB:
	var xf := Transform3D.IDENTITY
	var n: Node = mi
	while n != space and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf * mi.get_aabb()


## The driver's posed bounds (the skin's bone positions), in its own space.
static func _posed_box(driver: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for sk in driver.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		var xf := _to(driver, s)
		for i in s.get_bone_count():
			var p := xf * s.get_bone_global_pose(i).origin
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
	# Bones end at the top of the head's base: add the crown.
	box.size.y += box.size.y * 0.08
	return box


static func _hips_pos(driver: Node3D, sks: Array) -> Vector3:
	for sk in sks:
		var s := sk as Skeleton3D
		for name in ["pelvis", "Hips", "hips", "root"]:
			var i := s.find_bone(name)
			if i >= 0:
				return _to(driver, s) * s.get_bone_global_pose(i).origin
	return Vector3.ZERO


static func _hip_height(driver: Node3D, sks: Array) -> float:
	return _hips_pos(driver, sks).y


static func _to(driver: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != driver and c is Node3D:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf
