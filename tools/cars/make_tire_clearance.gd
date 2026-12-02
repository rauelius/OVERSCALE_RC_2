extends SceneTree
## (Dec 2) Writes scripts/car_clearance.gd: every garage car's tire-to-shell
## room (RCRig._clearances), so the game doesn't measure it while loading.
## Run after changing a car model or the rig's wheel sizes:
## godot --headless --path . -s res://tools/cars/make_tire_clearance.gd
func _init() -> void:
	var lines := []
	for c in Garage.CARS:
		var inst := (load(str(c.model)) as PackedScene).instantiate() as Node3D
		var rig := RCRig.attach(inst, str(c["class"]), Color.WHITE)
		if rig and rig.new_motion:
			var key := str(inst.scene_file_path) + "|" + str(snappedf(rig.radius, 0.0001))
			var vals := []
			for k in rig._corners:
				vals.append("INF" if is_inf(float(k.clear)) else "%.5f" % float(k.clear))
			lines.append('\t"%s": [%s],' % [key, ", ".join(vals)])
		inst.free()
	var f := FileAccess.open("res://scripts/car_clearance.gd", FileAccess.WRITE)
	f.store_string("class_name CarClearance\n## (Dec 2) How far each roster car's tires can rise toward the shell above\n## them (RCRig._clearances), measured by tools/cars/make_tire_clearance.gd.\n## Key: \"<model path>|<rear tire radius>\", values FL, FR, RL, RR (model units).\nconst TABLE := {\n" + "\n".join(lines) + "\n}\n")
	f.close()
	print("TIRE_CLEARANCE %d cars" % lines.size())
	quit()
