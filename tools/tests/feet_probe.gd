extends SceneTree
## (Nov 29) How low each driver's feet go while playing each Music Lounge
## instrument clip: the lowest of the toe/foot bones and of the shoe mesh
## (skinned, sampled), relative to the dancer's floor (y = 0). IDS=a,b,...
const FEET := ["mixamorig_LeftToeBase", "mixamorig_RightToeBase", "mixamorig_LeftFoot", "mixamorig_RightFoot"]
const CLIP := {"guitar": "Guitar_Playing", "bass": "BASS_PLAYING", "mic": "Microphone1", "idle": "Idle"}

func _initialize() -> void:
	var ids := OS.get_environment("IDS").split(",", false)
	for id in ids:
		var line := id + ":"
		for role in CLIP:
			var d := TripoDancer.make(id, 1.0)
			if d == null:
				line += " (no model)"
				break
			root.add_child(d)
			var td := d as TripoDancer
			if role != "idle":
				td.play_clip(CLIP[role], TripoDancer.INSTRUMENTS, 0.0)
			var low_b := INF
			var low_m := INF
			for k in 40:
				await process_frame
				if k < 10:
					continue
				for b in FEET:
					var at := td.bone_at(b)
					if at != Vector3.ZERO:
						low_b = minf(low_b, at.y - d.global_position.y)
				if k % 10 == 0:
					low_m = minf(low_m, _mesh_low(d))
			line += " %s bone %.3f mesh %.3f |" % [role, low_b, low_m]
			d.queue_free()
		print("FEET ", line)
	quit()

## The lowest skinned vertex (sampled) in the dancer's space.
func _mesh_low(d: Node3D) -> float:
	var low := INF
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
		var mesh := m.mesh
		if mesh == null:
			continue
		var skin := m.skin
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var weights = arr[Mesh.ARRAY_WEIGHTS]
			if sk == null or skin == null or bones == null:
				continue
			var per: int = bones.size() / verts.size()
			for i in range(0, verts.size(), 7):
				var p := Vector3.ZERO
				for j in per:
					var w: float = weights[i * per + j]
					if w <= 0.0:
						continue
					var bi: int = bones[i * per + j]
					var bone := skin.get_bind_bone(bi)
					if bone < 0:
						bone = sk.find_bone(skin.get_bind_name(bi))
					var xf := sk.global_transform * sk.get_bone_global_pose(bone) * skin.get_bind_pose(bi)
					p += (xf * verts[i]) * w
				low = minf(low, p.y - d.global_position.y)
	return low
