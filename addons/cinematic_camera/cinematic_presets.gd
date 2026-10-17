class_name CinematicPresets
extends RefCounted
## Factory returns a fresh Resource; modifications never alter another rig's preset.

static func names() -> PackedStringArray:
	return PackedStringArray(["Eye level", "Low angle", "High angle", "Overhead", "Dutch angle", "Over shoulder", "Ground level", "Wide establishing", "Close up", "Pan", "Tilt", "Whip pan", "Push in", "Pull out", "Truck", "Pedestal", "Crane reveal", "Arc", "Orbit", "Zoom in", "Zoom out", "Dolly zoom", "Tracking", "Leading", "Handheld", "Snorricam", "Shoulder level", "Hip level", "Knee level", "POV", "Aerial", "Extreme wide", "Wide shot", "Full shot", "Medium full", "Cowboy", "Medium shot", "Medium close up", "Extreme close up", "Insert", "Locked off", "Two shot", "Rack focus", "Thirds left", "Thirds right", "Barrel roll", "Crash zoom"])

static func make(preset: String) -> CinematicShot:
	var s := CinematicShot.new()
	s.label = preset
	match preset:
		"Eye level": s.start_offset = Vector3(0, 1, 6)
		"Low angle": s.start_offset = Vector3(0, 0.15, 5)
		"High angle": s.start_offset = Vector3(0, 6, 6)
		"Overhead": s.start_offset = Vector3(0, 11, 0)
		"Dutch angle": s.start_roll_degrees = 18.0; s.end_roll_degrees = 18.0
		"Over shoulder": s.start_offset = Vector3(1.5, 2.1, 3.5)
		"Ground level": s.start_offset = Vector3(3, 0.12, 6); s.aim_offset.y = 0.35
		"Wide establishing": s.start_offset = Vector3(12, 10, 16); s.start_fov = 65
		"Close up": s.start_offset = Vector3(0, 1.2, 2.8); s.start_fov = 32
		"Shoulder level": s.start_offset = Vector3(0, 1.5, 6); s.aim_offset.y = 1.5
		"Hip level": s.start_offset = Vector3(0, 0.9, 6); s.aim_offset.y = 0.9
		"Knee level": s.start_offset = Vector3(0, 0.45, 6); s.aim_offset.y = 0.45
		"POV": s.start_offset = Vector3(0, 1.7, -0.4); s.aim_offset = Vector3(0, 1.7, -8); s.follow_target = true; s.start_fov = 75
		"Aerial": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(-18, 20, 22); s.end_offset = Vector3(5, 14, 12); s.duration = 7
		"Extreme wide", "Wide shot", "Full shot", "Medium full", "Cowboy", "Medium shot", "Medium close up", "Extreme close up", "Insert":
			s.frame_subject = true
			s.start_offset = Vector3(0, 1, 8)
			s.subject_width = 0.8
			match preset:
				"Extreme wide": s.frame_fill = 0.1
				"Wide shot": s.frame_fill = 0.3
				"Full shot": s.frame_fill = 0.8
				"Medium full": s.subject_height = 1.35; s.aim_offset.y = 1.15
				"Cowboy": s.subject_height = 1.1; s.aim_offset.y = 1.2
				"Medium shot": s.subject_height = 0.9; s.aim_offset.y = 1.3
				"Medium close up": s.subject_height = 0.6; s.subject_width = 0.5; s.aim_offset.y = 1.45
				"Extreme close up": s.subject_height = 0.16; s.subject_width = 0.2; s.aim_offset.y = 1.55
				"Insert": s.subject_height = 0.3; s.subject_width = 0.3
		"Locked off": s.duration = 8; s.handheld_position = 0; s.handheld_degrees = 0
		"Two shot": s.frame_group = true; s.follow_target = true; s.group_subject_radius = 1.2; s.frame_fill = 0.8
		"Rack focus": s.focus_mode = CinematicShot.Focus.RACK; s.focus_start_distance = 4; s.focus_end_distance = 14
		"Thirds left": s.screen_position = Vector2(1.0 / 3.0, 0.5)
		"Thirds right": s.screen_position = Vector2(2.0 / 3.0, 0.5)
		"Barrel roll": s.end_roll_degrees = 360; s.duration = 6
		"Crash zoom": s.start_fov = 80; s.end_fov = 20; s.duration = 0.35
		"Pan", "Whip pan":
			s.lock_subject = false; s.pan_degrees = 65; s.duration = 4.0 if preset == "Pan" else 0.4
		"Tilt": s.lock_subject = false; s.tilt_degrees = 35
		"Push in": s.motion = CinematicShot.Motion.TRANSLATE; s.end_offset = Vector3(0, 1.5, 3)
		"Pull out": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(0, 1.5, 3); s.end_offset = Vector3(0, 4, 12)
		"Truck": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(-6, 2, 7); s.end_offset = Vector3(6, 2, 7)
		"Pedestal": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(0, 0.4, 7); s.end_offset = Vector3(0, 6, 7)
		"Crane reveal": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(0, 1.5, 4); s.end_offset = Vector3(8, 12, 16)
		"Arc", "Orbit": s.motion = CinematicShot.Motion.ORBIT; s.arc_degrees = 100 if preset == "Arc" else 360; s.duration = 6 if preset == "Arc" else 12
		"Zoom in": s.start_fov = 75; s.end_fov = 28
		"Zoom out": s.start_fov = 28; s.end_fov = 75
		"Dolly zoom": s.motion = CinematicShot.Motion.TRANSLATE; s.start_offset = Vector3(0, 1, 9); s.end_offset = Vector3(0, 1, 3); s.start_fov = 35; s.dolly_zoom = true
		"Tracking", "Leading", "Snorricam":
			s.follow_target = true
			s.start_offset = Vector3(0, 2.4, 6) if preset == "Tracking" else Vector3(0, 1.5, -6)
			if preset == "Snorricam": s.start_offset = Vector3(0, 1.5, -2.8); s.start_fov = 80
		"Handheld": s.follow_target = true; s.handheld_position = 0.045; s.handheld_degrees = 0.5
		_:
			push_warning("Unknown cinematic preset '%s'; using Eye level." % preset)
			s.label = "Eye level"; s.start_offset = Vector3(0, 1, 6)
	if preset not in ["Zoom in", "Zoom out", "Crash zoom"]: s.end_fov = s.start_fov
	return s
