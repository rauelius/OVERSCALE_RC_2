extends SceneTree
## Rauel's Tripo models, pack 1 (Oct 24, 2026; assets/models/tripo/*.glb,
## CC BY 4.0, credited in the game's credits) made ready for the game: each
## is turned to the game's way (front -Z, up +Y; wheels: axle along X, the
## rim side +X), scaled to 1 on its longest side (wheels: radius 1), and
## centred (or stood on y 0 for things that sit on the ground). Writes
## assets/models/tripo/game/<name>.scn (the GLB instanced inside, turned).
##   godot --headless --path . --script res://tools/tripo/make_tripo.gd

const SRC := "res://assets/models/tripo/%s.glb"
const OUT := "res://assets/models/tripo/game/%s.scn"
## name: [turn about Y (degrees), "center" | "base" | "wheel" | "hammer"]
const MODELS := {
	"missile": [90.0, "center"],
	"homing_rocket": [90.0, "center"],
	"ghost_missile": [90.0, "center"],
	"black_heart": [0.0, "center"],
	"grasshopper_drone": [180.0, "center"],
	"auto_turret": [180.0, "base"],
	"machine_gun": [180.0, "base"],
	"giant_hammer": [0.0, "hammer"],
	"laptop": [0.0, "base"],
	"wheel_light": [90.0, "wheel"],
	"wheel_medium": [90.0, "wheel"],
	"wheel_heavy": [0.0, "wheel"],
	"shock": [0.0, "center"],
	"transmitter": [180.0, "base"],
	"cargo_plane": [180.0, "base"],
	"fuel_truck": [-90.0, "base"],
	"honey_bee_spare": [180.0, "center"],
	"chassis": [0.0, "base"],
}


func _points(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		for s in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				out.append(xf * v)
	for c in n.get_children():
		_points(c, xf, out)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/tripo/game"))
	for name: String in MODELS:
		var spec: Array = MODELS[name]
		var ps := load(SRC % name) as PackedScene
		if ps == null:
			push_error("missing " + name)
			continue
		var model := ps.instantiate() as Node3D
		var pts := PackedVector3Array()
		_points(model, Transform3D.IDENTITY, pts)
		var turn := Basis(Vector3.UP, deg_to_rad(float(spec[0])))
		if str(spec[1]) == "hammer":
			turn = _hammer_turn(pts)
		var box := AABB(turn * pts[0], Vector3.ZERO)
		for p in pts:
			box = box.expand(turn * p)
		var k := 1.0 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		if str(spec[1]) == "wheel":
			k = 2.0 / maxf(box.size.y, box.size.z)   # radius 1
		var c := box.get_center()
		var off := -c
		if str(spec[1]) == "base":
			off.y = -box.position.y
		var root := Node3D.new()
		root.name = name.to_pascal_case()
		root.add_child(model)
		model.owner = root
		model.transform = Transform3D(turn.scaled(Vector3.ONE * k), off * k)
		var out := PackedScene.new()
		out.pack(root)
		var err := ResourceSaver.save(out, OUT % name)
		print("TRIPO %s: %s, size %s, err %d" % [name, spec[1], (box.size * k).snapped(Vector3.ONE * 0.01), err])
	quit()


## The hammer lies on a slant: its long axis to Z, the head at -Z, up kept
## as near +Y as it goes.
func _hammer_turn(pts: PackedVector3Array) -> Basis:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	# Its long axis: the main direction its points spread along (power
	# iteration on their covariance).
	var cov := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for p in pts:
		var d := p - c
		cov[0] += d * d.x
		cov[1] += d * d.y
		cov[2] += d * d.z
	var axis := Vector3(1, 1, 1).normalized()
	for _i in 40:
		axis = (cov[0] * axis.x + cov[1] * axis.y + cov[2] * axis.z).normalized()
	var a := c
	var b := c
	for p in pts:
		var t := (p - c).dot(axis)
		if t < (a - c).dot(axis): a = p
		if t > (b - c).dot(axis): b = p
	a = c + axis * (a - c).dot(axis)
	b = c + axis * (b - c).dot(axis)
	# The head end has more of the model near it (it's the heavy end).
	var na := 0
	var nb := 0
	for p in pts:
		var t := (p - a).dot(axis) / a.distance_to(b)
		if t < 0.3: na += 1
		elif t > 0.7: nb += 1
	var head := -axis if na > nb else axis   # direction from the middle to the head
	var z := -head
	var x := Vector3.UP.cross(z).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var y := z.cross(x).normalized()
	return Basis(x, y, z).transposed()
