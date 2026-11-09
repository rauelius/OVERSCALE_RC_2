class_name SocField
extends RefCounted
## The one shared WheelBall (was Soc-Car) field (Rauel's Soc-Car design doc, "Standard arena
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
## The 3-point goals (Oct 15, Rauel: "a goal above the goal ... gives 3
## points"): a smaller mouth set into each end wall straight above the main
## goal, with a pocket behind it (UP_D deep). It scores by itself (its own
## check, goal_points()) the moment the whole ball is through the wall
## plane inside the mouth. A see-through screen across the mouth (a
## "magnetic" surface, flush with the wall) stops the cars, so they drive
## over it like the rest of the wall; the ball has a collision exception
## with it and passes. The arena builder leaves the hole in its shell
## (wall_hole()); add_upper_goals() builds the rest at load.
const UP_W := 12.0        # mouth width (main goal: 26)
const UP_Y0 := 12.0       # bottom of the mouth (crossbar at GOAL_H = 10)
const UP_Y1 := 18.0       # top of the mouth (the wall curves into the ceiling at 20)
const UP_D := 6.0         # pocket depth behind the wall
const UP_POINTS := 3
const BALL_R := 1.6       # (SocBall.RADIUS; here so the builders needn't load the ball)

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
	# (Nov 9, Rauel) A strict triangle: the two wings nearer the ball, the
	# middle spot further back. The fourth: a 1v1's car, straight at the
	# ball from the old distance (Rauel, Nov 9: it stays at 36 m).
	var s := -1.0 if team == 0 else 1.0
	return [Vector3(44.0 * s, 0.6, 0.0), Vector3(36.0 * s, 0.6, -12.0), Vector3(36.0 * s, 0.6, 12.0), Vector3(36.0 * s, 0.6, 0.0)]


## Which lanes a team of n uses (symmetric picks).
static func lane_order(n: int) -> Array[int]:
	if n == 1:
		return [3]
	if n == 2:
		return [1, 2]
	return [0, 1, 2]


## The centre of the goal a team defends (on the goal line).
static func own_goal(team: int) -> Vector3:
	return Vector3(-L * 0.5 if team == 0 else L * 0.5, 0, 0)


## Points for a ball centred at `bp`: 1 in a main goal (the whole ball over
## the line), UP_POINTS in a 3-point pocket (the whole ball through the
## wall), 0 otherwise. Which goal: the sign of bp.x (+X is orange's).
static func goal_points(bp: Vector3) -> int:
	if absf(bp.x) <= L * 0.5 + BALL_R:
		return 0
	if absf(bp.z) < GOAL_W * 0.5 and bp.y < GOAL_H:
		return 1
	if absf(bp.z) < UP_W * 0.5 and bp.y > UP_Y0 and bp.y < UP_Y1 and absf(bp.x) < L * 0.5 + UP_D + 1.0:
		return UP_POINTS
	return 0


## For the arena builders: true where the end wall (a face centred at `c`)
## is left open for a 3-point mouth.
static func wall_hole(c: Vector3) -> bool:
	return absf(c.x) > L * 0.5 - 0.1 and absf(c.z) < UP_W * 0.5 and c.y > UP_Y0 and c.y < UP_Y1


## The 3-point pockets, their screens and their look (both ends), built at
## load under world/Arena/UpperGoals. The screens are in the group
## "soc_ball_pass": SocManager gives the ball a collision exception with
## each. Team colours: blue defends -X, orange +X.
static func add_upper_goals(world: Node) -> void:
	var arena := world.get_node_or_null("Arena")
	if arena == null:
		arena = world
	if arena.has_node("UpperGoals"):
		return
	var g := Node3D.new()
	g.name = "UpperGoals"
	arena.add_child(g)
	var hx := L * 0.5
	var hw := UP_W * 0.5
	var mid_y := (UP_Y0 + UP_Y1) * 0.5
	var hgt := UP_Y1 - UP_Y0
	var amber := _glow_mat(Color(1.0, 0.7, 0.2), 1.6)
	for sx: float in [-1.0, 1.0]:
		var team_col := Color(0.2, 0.5, 1.0) if sx < 0.0 else Color(1.0, 0.5, 0.12)
		var inner := StandardMaterial3D.new()
		inner.albedo_color = team_col.darkened(0.55)
		inner.roughness = 0.7
		inner.emission_enabled = true
		inner.emission = team_col.darkened(0.3)
		inner.emission_energy_multiplier = 0.25
		var side := Node3D.new()
		side.name = "Blue" if sx < 0.0 else "Orange"
		g.add_child(side)
		# The pocket: back, sides, floor and roof (the ball's; the cars never
		# get in). Boxes just outside the wall plane.
		var pocket := StaticBody3D.new()
		pocket.name = "Pocket"
		pocket.set_meta("surface", "concrete")
		side.add_child(pocket)
		var cx := sx * (hx + UP_D * 0.5)
		_box_part(pocket, Vector3(1.0, hgt + 2.0, UP_W + 2.0), Vector3(sx * (hx + UP_D + 0.5), mid_y, 0), inner, true)
		for sz: float in [-1.0, 1.0]:
			_box_part(pocket, Vector3(UP_D + 1.0, hgt + 2.0, 1.0), Vector3(sx * (hx + UP_D * 0.5 + 0.5), mid_y, sz * (hw + 0.5)), inner, true)
		_box_part(pocket, Vector3(UP_D + 1.0, 1.0, UP_W + 2.0), Vector3(sx * (hx + UP_D * 0.5 + 0.5), UP_Y0 - 0.5, 0), inner, true)
		_box_part(pocket, Vector3(UP_D + 1.0, 1.0, UP_W + 2.0), Vector3(sx * (hx + UP_D * 0.5 + 0.5), UP_Y1 + 0.5, 0), inner, true)
		# The screen across the mouth: flush with the wall's inside face,
		# magnetic like the wall (cars drive over it), the ball passes.
		var screen := StaticBody3D.new()
		screen.name = "CarScreen"
		screen.add_to_group("magnetic")
		screen.add_to_group("soc_ball_pass")
		screen.set_meta("surface", "concrete")
		side.add_child(screen)
		var film := StandardMaterial3D.new()
		film.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		film.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.1)
		film.cull_mode = BaseMaterial3D.CULL_DISABLED
		_box_part(screen, Vector3(0.3, hgt + 0.2, UP_W + 0.2), Vector3(sx * (hx + 0.15), mid_y, 0), film, true)
		# Its thin wires (looks only): a few across, so it reads as a screen.
		var wire := _glow_mat(team_col.lightened(0.3), 0.8)
		for k in 5:
			_box_part(side, Vector3(0.04, 0.05, UP_W), Vector3(sx * (hx + 0.02), UP_Y0 + hgt * (k + 1) / 6.0, 0), wire, false)
		# The net: a glowing grid on the back.
		var net := _glow_mat(team_col, 1.6)
		for k in 7:
			_box_part(side, Vector3(0.1, hgt, 0.1), Vector3(sx * (hx + UP_D - 0.05), mid_y, -hw + k * UP_W / 6.0), net, false)
		for k in 4:
			_box_part(side, Vector3(0.1, 0.1, UP_W), Vector3(sx * (hx + UP_D - 0.05), UP_Y0 + 0.5 + k * (hgt - 1.0) / 3.0, 0), net, false)
		# The amber frame round the mouth (like the main goal's), sitting
		# almost flush so it's no bump for a car on the wall (looks only).
		for sz: float in [-1.0, 1.0]:
			_box_part(side, Vector3(0.4, hgt + 0.8, 0.4), Vector3(sx * (hx + 0.1), mid_y, sz * (hw + 0.2)), amber, false)
		for y: float in [UP_Y0 - 0.2, UP_Y1 + 0.2]:
			_box_part(side, Vector3(0.4, 0.4, UP_W + 0.8), Vector3(sx * (hx + 0.1), y, 0), amber, false)
		# A big "3" either side, facing the field.
		for sz: float in [-1.0, 1.0]:
			var l := Label3D.new()
			l.name = "Three"
			l.text = "3"
			l.font_size = 260
			l.outline_size = 36
			l.pixel_size = 0.02
			l.modulate = Color(1.0, 0.78, 0.3)
			l.outline_modulate = team_col.darkened(0.5)
			l.shaded = false
			l.transform = Transform3D(Basis.looking_at(Vector3(sx, 0, 0), Vector3.UP), Vector3(sx * (hx - 0.12), mid_y, sz * (hw + 3.0)))
			side.add_child(l)
		var light := OmniLight3D.new()
		light.name = "PocketLight"
		light.light_color = team_col
		light.light_energy = 1.4
		light.omni_range = 9.0
		light.shadow_enabled = false
		light.position = Vector3(cx, mid_y, 0)
		side.add_child(light)


static func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## A box mesh (and, `solid`, its collision) under `parent` (positions in
## the parent's space; the parents here sit at the origin).
static func _box_part(parent: Node, size: Vector3, at: Vector3, mat: Material, solid: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if solid and parent is CollisionObject3D:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.position = at
		parent.add_child(cs)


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
