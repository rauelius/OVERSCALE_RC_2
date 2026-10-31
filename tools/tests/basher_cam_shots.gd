extends SceneTree
## What the player sees in a Basher Park at chosen spots (Oct 31, for the
## camera and ground fixes): the real chase camera, the car dropped at each
## spot facing `yaw` degrees (0 = +x), a screenshot after it settles.
## env SCENE (basher scene name), SPOTS ("x,y,z,yaw;..."), OUT (file prefix).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 --rendering-method gl_compatibility -s res://tools/tests/basher_cam_shots.gd
var f := 0
var i := 0
var mgr: Node
var spots: Array = []


func _initialize() -> void:
	RaceSetup.mode = "basher"
	for s in OS.get_environment("SPOTS").split(";", false):
		var v := s.split(",")
		spots.append([Vector3(float(v[0]), float(v[1]), float(v[2])), float(v[3]) if v.size() > 3 else 0.0])
	change_scene_to_file("res://scenes/basher/%s.tscn" % OS.get_environment("SCENE"))


func _place() -> void:
	var car: RCCar = mgr.car
	var p: Vector3 = spots[i][0]
	var yaw := deg_to_rad(float(spots[i][1]))
	var xf := Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), p)
	car.warp_to(xf)


func _process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = current_scene.find_child("StuntManager", true, false) if current_scene else null
		if mgr and mgr.car:
			var hud = mgr.get("hud")
			if hud:
				hud.visible = false
			f = 0
			_place()
		return false
	if f == 20:
		_place()
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("OUT"), i])
		print("BASHER_SHOT %d %s" % [i, mgr.car.global_position.round()])
		i += 1
		f = 0
		if i >= spots.size():
			return true
		_place()
	return false
