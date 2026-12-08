extends SceneTree
## The Ultra quality (Dec 8, Rauel Q5/Q6): its extras sit only on tracks marked
## "ultra_look" (Dudleytown) and only on Ultra; every other quality and track
## is as before; the far blur gets stronger in the replay and overview; the
## Settings menu offers it.
##   godot --headless --path . -s res://tools/tests/ultra_test.gd
var fails := 0
var checks := 0
var started := false
var S: Node


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


func _process(_d: float) -> bool:
	if not started:
		started = true
		_run()
	return false


func _track(id: String, quality: String) -> Node:
	S.set("quality", quality)
	var m := (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
	root.add_child(m)
	return m


func _env(m: Node) -> Environment:
	return (m.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment


func _we(m: Node) -> WorldEnvironment:
	return m.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment


func _sun(m: Node) -> DirectionalLight3D:
	return m.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D


func _drop(m: Node) -> void:
	m.queue_free()
	for i in 3:
		await process_frame


func _run() -> void:
	S = root.get_node("Settings")
	RaceSetup.mode = "time_trial"
	_check(S.QUALITY.has("ultra") and bool(S.QUALITY.ultra.get("ultra", false)), "Settings has an ultra quality")
	_check(S.ultra_allowed(), "Ultra is offered on PC Early Access in the normal renderer")
	_check(S.usable_quality("ultra") == "ultra" and S.usable_quality("high") == "high", "a saved Ultra stays Ultra here")
	_check(S.default_quality() != "ultra", "Ultra is never the default")
	_check(S.QUALITY.ultra.scale == S.QUALITY.high.scale and S.QUALITY.ultra.shadow_atlas == S.QUALITY.high.shadow_atlas, "Ultra draws at High's size and shadows")

	# High on Dudleytown: the track's own look
	var m := _track("dudleytown", "high")
	await process_frame
	await process_frame
	var we := _we(m)
	var env := _env(m)
	var sun := _sun(m)
	_check(we.has_meta("ultra_look"), "Dudleytown carries the ultra_look mark")
	var ao_r := env.ssao_radius
	var vol_e := sun.light_volumetric_fog_energy
	_check(not env.ssil_enabled and not env.volumetric_fog_enabled and not env.ssr_enabled, "High: no bounced light, volumetric fog or reflections")
	_check(we.camera_attributes == null, "High: no far blur")
	var rig_h := CinematicRig.new()
	root.add_child(rig_h)
	await process_frame
	var rig_attrs := rig_h.camera.attributes
	UltraLook.lend(self, rig_h.camera)
	_check(rig_h.camera.attributes == rig_attrs, "High: the replay camera keeps its own attributes")
	rig_h.queue_free()
	await _drop(m)

	# Ultra on Dudleytown
	m = _track("dudleytown", "ultra")
	await process_frame
	await process_frame
	we = _we(m)
	env = _env(m)
	sun = _sun(m)
	_check(env.ssao_enabled and env.ssil_enabled, "Ultra: ambient occlusion and bounced light on")
	_check(env.ssao_radius > ao_r, "Ultra: stronger ambient occlusion (%.2f > %.2f)" % [env.ssao_radius, ao_r])
	_check(env.volumetric_fog_enabled and sun.light_volumetric_fog_energy > vol_e, "Ultra: volumetric fog on and the sun shows in it")
	_check(not env.ssr_enabled, "Ultra: reflections stay off (until the weather job)")
	var ca := we.camera_attributes as CameraAttributesPractical
	_check(ca != null and ca.dof_blur_far_enabled and not ca.dof_blur_near_enabled, "Ultra: a far blur (the near is never blurred)")
	_check(ca != null and is_equal_approx(ca.dof_blur_far_distance, float(UltraLook.BLUR.race.distance)), "Ultra: subtle in a race (starts at %.0f m)" % (ca.dof_blur_far_distance if ca else -1.0))
	var race_amount := ca.dof_blur_amount
	# The replay/overview camera (the Cinematic Camera Kit) has its own attributes: on Ultra's track it borrows the track's
	var rig := CinematicRig.new()
	root.add_child(rig)
	await process_frame
	var own_attrs := rig.camera.attributes
	_check(own_attrs != null and own_attrs != ca, "the replay camera starts with its own camera attributes")
	UltraLook.lend(self, rig.camera)
	_check(rig.camera.attributes == ca, "Ultra: the replay camera borrows the track's far blur")
	rig.queue_free()
	UltraLook.set_view(self, "replay")
	_check(ca.dof_blur_far_distance < float(UltraLook.BLUR.race.distance) and ca.dof_blur_amount > race_amount, "Ultra: stronger in a replay")
	var replay_d := ca.dof_blur_far_distance
	UltraLook.set_view(self, "overview")
	_check(ca.dof_blur_far_distance < replay_d and ca.dof_blur_amount > race_amount, "Ultra: strongest in the overview")
	UltraLook.set_view(self, "race")
	_check(is_equal_approx(ca.dof_blur_far_distance, float(UltraLook.BLUR.race.distance)) and is_equal_approx(ca.dof_blur_amount, race_amount), "Ultra: back to subtle for the next race")

	# Back to High while the track is up (the menu does this)
	S.set("quality", "high")
	S.call("_on_node_added", we)
	await process_frame
	await process_frame
	_check(not env.ssil_enabled and not env.volumetric_fog_enabled and we.camera_attributes == null, "High again: the extras go (flags and the blur)")
	_check(is_equal_approx(env.ssao_radius, ao_r) and is_equal_approx(sun.light_volumetric_fog_energy, vol_e), "High again: the track's own occlusion size and sun are back")
	await _drop(m)

	# A track not set up for Ultra: High
	var other := "backyard_canyon"
	m = _track(other, "high")
	await process_frame
	await process_frame
	var oenv := _env(m)
	var o_ssil := oenv.ssil_enabled
	var o_vol := oenv.volumetric_fog_enabled
	var o_r := oenv.ssao_radius
	await _drop(m)
	m = _track(other, "ultra")
	await process_frame
	await process_frame
	_check(not _we(m).has_meta("ultra_look"), "%s is not marked for Ultra" % other)
	_check(_env(m).ssil_enabled == o_ssil and _env(m).volumetric_fog_enabled == o_vol and is_equal_approx(_env(m).ssao_radius, o_r) and _we(m).camera_attributes == null,
		"%s on Ultra is exactly High (no extras)" % other)
	await _drop(m)

	# The menu offers it
	S.set("quality", "high")
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 12:
		await process_frame
	var sm: Control = load("res://scripts/settings_menu.gd").open(current_scene)
	await process_frame
	var found := false
	var note: Label = null
	for ob in sm.find_children("*", "OptionButton", true, false):
		var ob2 := ob as OptionButton
		for i in ob2.item_count:
			if ob2.get_item_text(i) == "Ultra (strong graphics card)":
				found = true
				_check(ob2.get_item_text(0) == "Ultra (strong graphics card)", "Ultra is the first quality in the list")
				_check(ob2.get_item_tooltip(i).contains("RX 480"), "its tooltip says about RX 480 or better")
				ob2.select(i)
				ob2.item_selected.emit(i)
	_check(found, "Settings > Quality lists Ultra (strong graphics card)")
	_check(str(S.get("quality")) == "ultra", "picking it sets the quality to Ultra")
	for l in sm.find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("Needs a strong graphics card"):
			note = l
	_check(note != null and note.visible, "the note under it shows once Ultra is picked")
	S.set("quality", "high")
	sm.queue_free()
	await process_frame
	await process_frame

	print("ULTRA_TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
