extends SceneTree
## Bakes Articulated Motion Studio actions (addons/articulated_motion, Rauel's
## package, MIT) for the drivers: one library per base rig (Mara for the
## women, Rowan for the men; every driver is built on one of them), saved as
## assets/animations/motion_mara.res and motion_rowan.res. The drivers face
## +Z and the studio's actions face -Z: hence the 180 degree turn.
## Run: godot --headless --path . -s res://tools/bake_driver_motions.gd
const CLIPS := ["blade_flourish", "weapon_salute", "ready_hold", "guard_high", "brace", "landing_recover"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	for base in ["mara", "rowan"]:
		var m: Node3D = (load("res://assets/models/characters/%s.glb" % base) as PackedScene).instantiate()
		root.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var prof := ArticulatedMotionBoneMap.new()
		prof.forward_yaw_degrees = 180.0
		var r := ArticulatedMotionRetargeter.build_library(sk, m.get_path_to(sk), prof, false, true, false, PackedStringArray(CLIPS))
		if r.library == null:
			push_error("%s: %s" % [base, r.report])
			continue
		var out := "res://assets/animations/motion_%s.res" % base
		var err := ResourceSaver.save(r.library, out)
		print("%s -> %s (%s): %s" % [base, out, m.get_path_to(sk), r.library.get_animation_list()])
		m.free()
	quit()
