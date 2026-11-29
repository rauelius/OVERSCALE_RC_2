class_name PolyModels
extends RefCounted
## (Nov 28, Rauel) Models picked from Poly Pizza for things that were made of
## code shapes (assets/models/poly/SOURCES.md; CC-BY "Poly by Google", in the
## credits). make() returns one sized by its length, nose (front) toward -Z
## like the shapes it replaces, standing on y = 0, centred on x and z. The
## level builders and tools/apply_poly_models.gd both use it.

const MODELS := {
	# path, its length along z, its lowest y, front toward +z (turned round)
	"caiman": ["res://assets/models/poly/black_caiman.glb", 17.973, 0.0, true],
	"bulldozer": ["res://assets/models/poly/bulldozer.glb", 17.678, -1.103, true],
}


static func make(id: String, length: float) -> Node3D:
	var spec: Array = MODELS[id]
	var wrap := Node3D.new()
	wrap.name = "Model"
	var inst := (load(str(spec[0])) as PackedScene).instantiate() as Node3D
	var k := length / float(spec[1])
	inst.scale = Vector3.ONE * k
	inst.position = Vector3(0, -float(spec[2]) * k, 0)
	if bool(spec[3]):
		inst.rotation.y = PI
	wrap.add_child(inst)
	return wrap


## Height of the model at `length` (for floating and fitting).
static func height(id: String, length: float) -> float:
	match id:
		"caiman": return 2.194 * length / 17.973
		"bulldozer": return 11.523 * length / 17.678
	return 1.0
