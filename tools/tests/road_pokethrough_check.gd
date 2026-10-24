extends SceneTree
## Ground poking up through a road (Oct 23, Rauel: "a dark splotch on the
## road" before Dudleytown's secret tunnel, and Anthony stuck there all
## race). Rays straight down across every road, every metre: the first
## thing hit should be the road, not the Terrain under it.
## TRACK=<id> (default dudleytown). Prints POKE lines and "POKETHROUGH <n>".
func _initialize() -> void:
	var t := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dudleytown"
	var main: Node = load("res://scenes/tracks/%s.tscn" % t).instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame
	var space := (main as Node3D).get_world_3d().direct_space_state
	var bad := 0
	var last := Vector3(1e9, 0, 0)
	for road in main.get_node("Roads").find_children("*", "Path3D", true, false):
		var r := road as Path3D
		if r.curve == null:
			continue
		var L := r.curve.get_baked_length()
		var d := 0.0
		while d < L:
			var a := r.to_global(r.curve.sample_baked(d))
			var b := r.to_global(r.curve.sample_baked(minf(d + 0.5, L)))
			var fwd := b - a
			fwd.y = 0.0
			if fwd.length() > 0.01:
				var right := fwd.normalized().cross(Vector3.UP)
				var hw := (float(r.call("width_at", d)) if r.has_method("width_at") else 8.0) * 0.5 - 0.5
				for k in 7:
					var lat := -hw + hw * 2.0 * k / 6.0
					var p := a + right * lat
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0))
					if not hit.is_empty() and (hit.collider as Node).name == "Terrain":
						bad += 1
						if p.distance_to(last) > 6.0:
							print("POKE %s %s along %.0f across %.1f: ground %.2f m over the road line" % [r.name, p.snapped(Vector3.ONE * 0.1), d, lat, (hit.position as Vector3).y - p.y])
							last = p
			d += 1.0
	print("POKETHROUGH %s %d" % [t, bad])
	quit()
