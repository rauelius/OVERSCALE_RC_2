extends SceneTree
## (Nov 22, Rauel: "Eliza is supposed to be 3x her size, but is her normal
## size") Both Connecticut Tour boss levels (Eliza at the trailer park, Shen
## at the museum; BattlesVille's story mode plays the same levels):
##   drawn 3x on arrival, after a put-back and after a wreck
##   name tag above the 3x roof; top speed 10% under the same car's normal;
##   engine pitch 0.7; a twice-size radar dot (the boss meta)
##   the AI leaves out routes too low for it; the arrival spot fits
##   wedged 4 s: put back at a safe spot
##   (a player's Eliza or Shen, anywhere: normal size; tour_test / others)
##   timeout 900 $G --headless --path . --fixed-fps 60 -s tools/tests/tour_boss_size_test.gd
## Ends "TOUR_BOSS_SIZE_RESULT failed=n".
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _drawn(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var a := mi.global_transform * mi.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


func _initialize() -> void:
	for lv in [3, 7]:
		CTTour.reset("user://ct_tour_boss_test.json")
		CTTour.begin(lv)
		BattleManager.autopilot = true
		var main: Node = load(CTTour.scene_of(CTTour.level)).instantiate()
		root.add_child(main)
		var mgr: BattleManager = null
		var n := 0
		while n < 60 * 60:
			await physics_frame
			n += 1
			mgr = main.get_node_or_null("BattleManager") as BattleManager
			if mgr and mgr.tour and mgr.player and (mgr.player as RCCar).controls_enabled:
				break
		await _frames(30)
		var who := str(CTTour.LEVELS[lv].boss)
		print("== level %d (%s): %s" % [lv + 1, CTTour.LEVELS[lv].id, who])
		mgr.tour._boss_arrives()
		await _frames(3)
		var boss := mgr.tour.boss as RCCar
		var space := boss.get_world_3d().direct_space_state
		var excl: Array[RID] = []
		for c in mgr.cars:
			excl.append((c as RCCar).get_rid())
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(boss.global_position + Vector3.UP * 0.5, boss.global_position + Vector3.UP * 6.0, 1, excl))
		_ok(up.is_empty(), "the arrival spot has room overhead for 3x")
		var rig := boss.battle as BattleRig
		var body := boss.get_node("Body") as Node3D
		_ok(body.scale.is_equal_approx(Vector3.ONE * 3.0), "%s drawn 3x on arrival (body %s)" % [who, str(body.scale)])
		await _frames(180)
		var bs := _drawn(body)
		var ps := _drawn((mgr.player as RCCar).get_node("Body") as Node3D)
		_ok(bs.size.x > ps.size.x * 2.2 and bs.size.z > ps.size.z * 2.2, "...drawn far bigger than your car (%.1f x %.1f vs %.1f x %.1f)" % [bs.size.x, bs.size.z, ps.size.x, ps.size.z])
		var normal := float(boss.get_meta("normal_max_speed", 0.0))
		_ok(normal > 0.0 and absf(boss.max_speed - normal * 0.9) < 0.05, "top speed 10%% under the same car's normal (%.1f vs %.1f)" % [boss.max_speed, normal])
		_ok(is_equal_approx(float(boss.get_node("CarAudio").get("pitch_mul")), 0.7) and is_equal_approx(float((mgr.player as RCCar).get_node("CarAudio").get("pitch_mul")), 1.0), "a deeper engine (0.7), yours unchanged")
		_ok(boss.has_meta("boss") and not (mgr.player as RCCar).has_meta("boss"), "the radar knows the boss (twice the dot)")
		var tag_y := -1.0
		for ch in boss.get_children():
			if ch is Label3D:
				tag_y = (ch as Node3D).position.y
		var roof := -INF
		var inv := boss.global_transform.affine_inverse()
		for m in body.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh and mi.is_visible_in_tree():
				roof = maxf(roof, (inv * mi.global_transform * mi.get_aabb()).end.y)
		_ok(tag_y > roof and tag_y < roof + 1.5, "the name tag just above the 3x roof (tag %.1f m, roof %.1f m)" % [tag_y, roof])
		# The AI's low routes.
		var ai := boss.get_node("BattleAI")
		var blocked: Array = ai.get("_blocked")
		print("   routes: %d points left out as too low" % blocked.count(true))
		_ok(float(ai.get("clear_height")) > 4.0, "the boss's AI knows its height (%.1f m)" % float(ai.get("clear_height")))
		# Put back after a fall.
		rig.put_back()
		await _frames(2)
		_ok(body.scale.is_equal_approx(Vector3.ONE * 3.0), "after a put-back: still 3x")
		# A wreck (a life), and back.
		if rig.lives > 1:
			rig.instant_wreck(null, "test")
			n = 0
			while (rig.wrecked or not boss.controls_enabled) and n < 60 * 12:
				await physics_frame
				n += 1
			await _frames(5)
			_ok(not rig.wrecked and body.scale.is_equal_approx(Vector3.ONE * 3.0), "after a wreck and back: still 3x (%s)" % str(body.scale))
		# Wedged: held still while it drives.
		await _frames(30)
		var p0 := boss.global_position
		var moved := false
		n = 0
		var tb := boss.get_node("TourBoss")
		var u0 := int(tb.get("unwedged"))
		print("   held at %s: %.0f m from the arena's points, on floor %s" % [p0.round(), rig.area_distance(p0), boss.is_on_floor()])
		while n < 60 * 6:
			boss.global_position = p0
			boss.velocity = Vector3.ZERO
			await physics_frame
			n += 1
			if int(tb.get("unwedged")) > u0:
				moved = boss.global_position.distance_to(p0) > 5.0
				break
		_ok(moved, "wedged: moved to an open spot 8 m+ away after %.1f s (%.0f m)" % [n / 60.0, boss.global_position.distance_to(p0)])
		main.queue_free()
		await process_frame
		await process_frame
	print("TOUR_BOSS_SIZE_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
