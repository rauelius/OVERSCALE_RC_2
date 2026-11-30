extends SceneTree
## (Nov 29) Stills of mega-boost's look: from the side as it starts (burst
## and ring), then the race camera with the faint cone. OUT=/path/prefix
var car: RCCar
var f := 0
var side: Camera3D
func _initialize() -> void:
	RaceSetup.mode = "race"
	root.add_child(load("res://scenes/tracks/dirt_stadium.tscn").instantiate())

func _process(_d: float) -> bool:
	f += 1
	var out := OS.get_environment("OUT")
	if f == 55:
		for c in root.find_children("*", "RCCar", true, false):
			if not (c as RCCar).bot:
				car = c
		side = Camera3D.new()
		root.add_child(side)
		var p := car.global_position + car.global_basis.x * 6.0 + car.global_basis.z * 3.0 + Vector3.UP * 1.5
		side.global_transform = Transform3D(Basis.looking_at(car.global_position + Vector3.UP * 0.5 - p, Vector3.UP), p)
		side.current = true
	if f == 60:
		car.mega_enabled = false   # (else its own rules end it: nobody holds boost here)
		car.is_mega = true
		car._mega_fx().start(false)
	if f == 61:
		root.get_texture().get_image().save_jpg(out + "_1side_start.jpg", 0.9)
	if f == 64:
		root.get_texture().get_image().save_jpg(out + "_2side_ring.jpg", 0.9)
	if f == 100:
		root.get_texture().get_image().save_jpg(out + "_3side_faint.jpg", 0.9)
		side.current = false
	if f == 104:
		root.get_texture().get_image().save_jpg(out + "_4race_faint.jpg", 0.9)
		quit()
	return false
