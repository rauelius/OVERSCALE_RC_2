extends "res://tools/tests/race_test.gd"
## Prints the player car's sound levels once a second during an autopilot
## race (the car's AudioStreamPlayer3Ds: volume, playing, pitch).

func _physics_process(d: float) -> bool:
	var r := super._physics_process(d)
	if f % 60 == 0:
		var ca: Node = car.get_node_or_null("CarAudio")
		if ca == null:
			for c in car.get_children():
				if c is CarAudio:
					ca = c
		var line := "t=%d spd=%.0f rpm=%.0f gear=%d |" % [f / 60, car.velocity.length(), ca.rpm, ca.gear]
		for p in ca.get_children():
			if p is AudioStreamPlayer3D and p.stream and p.volume_db > -60.0:
				line += " %s %.0fdB%s x%.2f;" % [String(p.stream.resource_path).get_file().get_basename(), p.volume_db, "" if p.playing else "(stopped)", p.pitch_scale]
		print(line)
	return r
