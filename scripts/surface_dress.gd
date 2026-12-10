class_name SurfaceDress
## (Dec 9, Rauel's textures job 2, Q7-Q10, Q37, Q38) Brick on plain painted
## town walls and cobble areas on the ground, per scene. Settings calls
## apply() for each WorldEnvironment as it's added (gameplay scenes only:
## the rules below name only those).
##
## Brick goes only on meshes painted with a plain colour (a
## StandardMaterial3D with no picture, not see-through, not glowing: no
## glass, signs or murals, Q37), tinted to that colour (Q9). Red brick on
## town halls and old buildings, yellow on brighter, newer ones (Q8).
## Rauel sees this list with the stills (Q38).

const BRICK_MAT := {
	"red": "res://assets/textures/brick_red_mat.png",
	"yellow": "res://assets/textures/brick_yellow_mat.png",
}
const BRICK_NRM := {
	"red": "res://assets/textures/brick_red_nrm.png",
	"yellow": "res://assets/textures/brick_yellow_nrm.png",
}
## Metres per repeat, so a brick is about a car wheel long (Q34).
const BRICK_TILE := {"red": 6.0, "yellow": 4.5}
const SHADER := preload("res://shaders/toy_brick.gdshader")

## scene: [[parent node name, mesh name without its number, "red"/"yellow"]].
## A mesh called "Mesh" is matched by its parent's and grandparent's names.
const BRICK := {
	"res://scenes/tracks/elm_city_spiral.tscn": [["BrickL", "W", "red"], ["BrickR", "W", "red"], ["LowWall", "W", "red"]],
	"res://scenes/tracks/meriden_city_hall.tscn": [["AlleyR", "W", "red"], ["ShopL", "W", "yellow"], ["ShopR", "W", "yellow"]],
	"res://scenes/tracks/jesters_courtyard.tscn": [["ArcadeShell", "Facade", "red"], ["ArcadeShell", "WestWall", "red"], ["Strip", "Shop", "yellow"]],
	"res://scenes/tracks/meriden_square.tscn": [["ParkingLot", "MallFront", "yellow"], ["ParkingLot", "AnchorWestA", "yellow"], ["ParkingLot", "AnchorWestB", "yellow"]],
	"res://scenes/battle/hartford.tscn": [["Terrain", "WestFront", "red"], ["Terrain", "Warehouse", "red"], ["Downtown", "TowerBase", "yellow"]],
	"res://scenes/basher/high_school.tscn": [["Outside", "House", "yellow"]],
}

## Cobble areas on the ground (x0, z0, x1, z1), flat ground only (Q10, Q35).
## Empty for now (CONFIRMED in the Dec 9 stills): the City Hall plaza is
## already paved with slabs by its road, Gillette's yard is the castle's
## own floors, and Jester's "courtyard" is a parking lot and the arcade's
## inside, so no ground there shows; Rauel was told (Q27).
const COBBLE := {}

static var _mats := {}
static var TUFTS := true


static func apply(we: WorldEnvironment) -> void:
	var scene := GroundScenes.scene_of(we)
	var root := we.owner if we.owner else we.get_parent()
	if root == null:
		return
	# (Q14) The tufts show on Medium, High and Ultra; the quality can change
	# mid-race.
	var tufts := root.get_node_or_null("GrassTufts") as GrassTufts
	if tufts and tufts.multimesh:
		tufts.visible = GrassTufts.showing()
	if root.has_meta("pr_dressed"):
		return
	root.set_meta("pr_dressed", true)
	# (Q20/T7) Tufts on racing tracks only: Rauel's ChatGPT cartoon tufts
	# (Dec 9; the Grass Bermuda ones were too wispy). TUFTS_OFF=1 hides them
	# (for the stills).
	if TUFTS and GroundLook.on("tufts") and scene.begins_with("res://scenes/tracks/") and GroundScenes.gameplay(scene) and not OS.has_environment("TUFTS_OFF"):
		GrassTufts.add_to(root)
	if BRICK.has(scene) and not OS.has_environment("BRICK_OFF"):
		_brick(root, BRICK[scene])
	_cobble(root, COBBLE.get(scene, []) if not OS.has_environment("COBBLE_OFF") else [])


static func _key(mi: MeshInstance3D) -> Array:
	var n := mi
	var parent := mi.get_parent()
	if String(mi.name) == "Mesh" and parent and parent.get_parent():
		return [String(parent.get_parent().name), String(parent.name).rstrip("0123456789")]
	return [String(parent.name) if parent else "", String(mi.name).rstrip("0123456789")]


static func _brick(root: Node, rules: Array) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var k := _key(mi)
		var kind := ""
		for r: Array in rules:
			if k[0] == r[0] and k[1] == r[1]:
				kind = r[2]
				break
		if kind == "":
			continue
		var mat: Material = mi.material_override
		if mat == null:
			mat = mi.get_surface_override_material(0)
		if mat == null:
			mat = mi.mesh.surface_get_material(0)
		var sm := mat as StandardMaterial3D
		if sm == null or sm.albedo_texture or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled:
			continue
		mi.set_meta("pr_brick_was", [mi.material_override])
		mi.material_override = brick_material(kind, sm.albedo_color)


static func brick_material(kind: String, c: Color) -> ShaderMaterial:
	var key := kind + c.to_html(false) + ("_half" if GroundLook.phone() else "")
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mat_tex", GroundLook.pic(BRICK_MAT[kind]))
	m.set_shader_parameter("nrm_tex", GroundLook.pic(BRICK_NRM[kind]))
	# (A Color, so it's converted like the wall's own paint was; a Vector3
	# skipped that and made the brick lighter than the paint.)
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("tile", float(BRICK_TILE[kind]))
	_mats[key] = m
	return m


## Cobble areas: on the scene's terrain material(s) (terrain.gdshader).
static func _cobble(root: Node, rects: Array) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var sm := mi.material_override as ShaderMaterial
		if sm == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			sm = mi.mesh.surface_get_material(0) as ShaderMaterial
		if sm == null or sm.shader == null or sm.shader.resource_path != "res://shaders/terrain.gdshader":
			continue
		var a := Vector4.ZERO
		var b := Vector4.ZERO
		if rects.size() > 0:
			a = rects[0]
		if rects.size() > 1:
			b = rects[1]
		sm.set_shader_parameter("cobble_a", a)
		sm.set_shader_parameter("cobble_b", b)
