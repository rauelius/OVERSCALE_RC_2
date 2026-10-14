class_name SocField
extends RefCounted
## The one shared Soc-Car field (Rauel's Soc-Car design doc, "Standard arena
## layout"): every arena uses this geometry and pickup plan, only the
## surroundings change. The doc's 5.00 x 4.20 x 1.10 m tabletop (from the
## source's 50 x 42 x 11) is scaled here to our car's speed: about three
## seconds end to end flat out, two boosting. X runs along the length
## (goals at each end), Z across, Y up; the centre of the floor is 0.

const L := 100.0          # end wall to end wall
const W := 84.0           # side wall to side wall
const H := 24.0           # floor to ceiling
const CORNER := 12.0      # rounded corners (plan radius)
const FILLET := 5.0       # the smooth floor-to-wall curve
const TOP_FILLET := 4.0   # wall to ceiling
## The goals: a little bigger since Oct 13 (Rauel: "so cars don't get
## stuck"; were 24 x 9, 10 deep), with rounder insides (GOAL_ROUND, GOAL_FILLET).
const GOAL_W := 26.0      # goal mouth
const GOAL_H := 10.0
const GOAL_D := 12.0      # how deep the goal goes past the end wall
const GOAL_ROUND := 6.0   # back corners, in plan (was 3)
const GOAL_FILLET := 3.0  # floor-to-wall and wall-to-roof curves inside (was 2)

## Pads: [x, z, full?]. Four full in the corners, ten small along the
## lanes, mirrored.
static func pads() -> Array:
	var out: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([sx * 42.0, sz * 29.0, true])
			out.append([sx * 26.0, sz * 21.0, false])
	for x: float in [-11.0, 0.0, 11.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([x, sz * 21.0, false])
	return out


## Kickoff lanes for a team (0 = blue, defends -X; 1 = orange, defends +X).
static func lanes(team: int) -> Array[Vector3]:
	var x := -36.0 if team == 0 else 36.0
	return [Vector3(x, 0.6, 0.0), Vector3(x, 0.6, -12.0), Vector3(x, 0.6, 12.0)]


## Which lanes a team of n uses (symmetric picks).
static func lane_order(n: int) -> Array[int]:
	if n == 1:
		return [0]
	if n == 2:
		return [1, 2]
	return [0, 1, 2]


## The centre of the goal a team defends (on the goal line).
static func own_goal(team: int) -> Vector3:
	return Vector3(-L * 0.5 if team == 0 else L * 0.5, 0, 0)


## Targets for ground AI stay inside the flat floor, including rounded corners.
static func clamp_drive_target(p: Vector3) -> Vector3:
	var margin := FILLET + 1.5
	if absf(p.z) < GOAL_W * 0.5 - 3.0:
		p.x = clampf(p.x, -L * 0.5 - GOAL_D + 3.0, L * 0.5 + GOAL_D - 3.0)
		return p   # the flat goal corridor must remain reachable
	p.x = clampf(p.x, -L * 0.5 + margin, L * 0.5 - margin)
	p.z = clampf(p.z, -W * 0.5 + margin, W * 0.5 - margin)
	var center := Vector2(L * 0.5 - CORNER, W * 0.5 - CORNER)
	var corner := Vector2(absf(p.x), absf(p.z)) - center
	var radius := CORNER - margin
	if corner.x > 0.0 and corner.y > 0.0 and corner.length() > radius:
		corner = corner.normalized() * radius
		p.x = signf(p.x) * (center.x + corner.x)
		p.z = signf(p.z) * (center.y + corner.y)
	return p


## Close the exposed ends of the floor-to-wall fillet beside each goal.
## Without these side faces, a car can leave the flat goal approach sideways
## and enter the empty space underneath the neighbouring curved wall.
static func add_goal_transitions(world: Node) -> void:
	if world.has_node("GoalTransitions"):
		return
	var body := StaticBody3D.new()
	body.name = "GoalTransitions"
	body.add_to_group("magnetic")
	var faces := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var anchor := Vector3(sx * L * 0.5, 0, sz * GOAL_W * 0.5)
			for k in 6:
				var a0 := PI * 0.5 * k / 6.0
				var a1 := PI * 0.5 * (k + 1) / 6.0
				var a := Vector3(sx * (L * 0.5 - FILLET + FILLET * sin(a0)), FILLET * (1.0 - cos(a0)), anchor.z)
				var b := Vector3(sx * (L * 0.5 - FILLET + FILLET * sin(a1)), FILLET * (1.0 - cos(a1)), anchor.z)
				faces.append_array(PackedVector3Array([anchor, a, b]))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in faces:
		surface.add_vertex(v)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.22, 0.35)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	body.add_child(mesh)
	world.add_child(body)


## Replace the rectangular goal side/back walls with a rounded U-shaped
## tunnel. Sweep floor and roof fillets around it, leaving the mouth open.
static func round_goal_interiors(world: Node) -> void:
	var goals := world.get_node_or_null("Arena/Goals")
	if goals == null or goals.has_node("RoundedInteriors"):
		return
	for child in goals.get_children():
		if not child is StaticBody3D:
			continue
		var wall := child as StaticBody3D
		for node in wall.get_children():
			if node is CollisionShape3D and node.shape is BoxShape3D:
				if (node.shape as BoxShape3D).size.y >= GOAL_H:
					wall.collision_layer = 0
					wall.collision_mask = 0
					wall.hide()
		wall.add_to_group("magnetic")
	var faces := PackedVector3Array()
	var r := GOAL_ROUND
	var fillet := GOAL_FILLET
	for sx: float in [-1.0, 1.0]:
		var path: Array[Vector3] = [Vector3(sx * L * 0.5, 0, -GOAL_W * 0.5)]
		var normals: Array[Vector3] = [Vector3(0, 0, 1)]
		for k in 13:
			var a := PI * 0.5 * k / 12.0
			path.append(Vector3(sx * (L * 0.5 + GOAL_D - r + r * sin(a)), 0, -GOAL_W * 0.5 + r - r * cos(a)))
			normals.append(Vector3(-sx * sin(a), 0, cos(a)))
		for k in 13:
			var a := PI * 0.5 * k / 12.0
			path.append(Vector3(sx * (L * 0.5 + GOAL_D - r + r * cos(a)), 0, GOAL_W * 0.5 - r + r * sin(a)))
			normals.append(Vector3(-sx * cos(a), 0, -sin(a)))
		path.append(Vector3(sx * L * 0.5, 0, GOAL_W * 0.5))
		normals.append(Vector3(0, 0, -1))
		var profile: Array[Vector2] = []
		for k in 13:
			var a := PI * 0.5 * k / 12.0
			profile.append(Vector2(fillet * (1.0 - sin(a)), fillet * (1.0 - cos(a))))
		for k in 13:
			var a := PI * 0.5 * k / 12.0
			profile.append(Vector2(fillet * (1.0 - cos(a)), GOAL_H - fillet + fillet * sin(a)))
		for i in range(path.size() - 1):
			for j in range(profile.size() - 1):
				var a := path[i] + normals[i] * profile[j].x + Vector3.UP * profile[j].y
				var b := path[i + 1] + normals[i + 1] * profile[j].x + Vector3.UP * profile[j].y
				var c := path[i + 1] + normals[i + 1] * profile[j + 1].x + Vector3.UP * profile[j + 1].y
				var d := path[i] + normals[i] * profile[j + 1].x + Vector3.UP * profile[j + 1].y
				faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
		# The hollows behind the floor and roof curves are sealed: a skirt
		# along their outer edge and a cap at each end, in the goal mouth.
		# Open, a car could drive in under the curve at the post and out
		# behind the goal (found Oct 13 with the 3 m curves).
		for i in range(path.size() - 1):
			for band: Vector2 in [Vector2(0.0, fillet), Vector2(GOAL_H - fillet, GOAL_H)]:
				var a := path[i] + Vector3.UP * band.x
				var b := path[i + 1] + Vector3.UP * band.x
				var c := path[i + 1] + Vector3.UP * band.y
				var d := path[i] + Vector3.UP * band.y
				faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
		for i: int in [0, path.size() - 1]:
			var low := path[i]
			var high := path[i] + Vector3.UP * GOAL_H
			for j in 12:
				faces.append_array(PackedVector3Array([low, path[i] + normals[i] * profile[j].x + Vector3.UP * profile[j].y, path[i] + normals[i] * profile[j + 1].x + Vector3.UP * profile[j + 1].y]))
				faces.append_array(PackedVector3Array([high, path[i] + normals[i] * profile[13 + j].x + Vector3.UP * profile[13 + j].y, path[i] + normals[i] * profile[14 + j].x + Vector3.UP * profile[14 + j].y]))
	var body := StaticBody3D.new()
	body.name = "RoundedInteriors"
	body.add_to_group("magnetic")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in faces:
		surface.add_vertex(v)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.11, 0.17, 0.25)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	body.add_child(mesh)
	goals.add_child(body)
