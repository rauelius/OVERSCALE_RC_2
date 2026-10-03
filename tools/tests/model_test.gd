extends SceneTree
## Builds a stand-in "car model" (rotated, huge, off-center) and checks
## that the car fits it to the right size and position.
var car: RCCar
var f := 0
func _initialize() -> void:
	var fake := Node3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(18, 12, 40)
	mi.mesh = box
	mi.position = Vector3(5, 20, -3)
	fake.add_child(mi)
	mi.owner = fake
	var ps := PackedScene.new()
	ps.pack(fake)
	car = load("res://scenes/car.tscn").instantiate()
	car.model = ps
	car.model_turn_deg = 90.0
	root.add_child(car)
func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var body: Node3D = car.get_node("Body")
	var m: MeshInstance3D = body.get_node("ModelHolder/Model").get_child(0)
	var wb: AABB = m.global_transform * m.mesh.get_aabb()
	print("fitted model box: pos=%s size=%s" % [wb.position, wb.size])
	print("chassis hidden: ", not body.get_node("Chassis").visible, "  wheels hidden: ", not body.get_node("WheelFL").visible)
	return true
