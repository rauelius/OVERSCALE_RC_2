extends SceneTree
## Fires each driver's Battlesville special from the player's car in an
## arena and photographs what it spawned (visual check of the special
## models). Env: SCENE (default rooftop), IDS (comma list, default all 12),
## OUT (file prefix, PNGs <OUT>_<id>.png), WAIT (seconds after firing, 0.45).
## Run with a renderer (xvfb-run, not --headless).
## Specials v2: an enemy is parked 7 m ahead first (bots off; KEEP=1 to
## leave everyone where they are), so a stun shows on someone, and the
## specials that last get a second photo a moment later, <OUT>_<id>_after.png
## (the giant, the gold glow, the EMP sparks, the ice, the spikes).

var main: Node
var cam: Camera3D
var ids: PackedStringArray


func _initialize() -> void:
	main = load(OS.get_environment("SCENE") if OS.has_environment("SCENE") else "res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)
	ids = (OS.get_environment("IDS") if OS.has_environment("IDS") else "amelia,tabitha,samantha,tyrone,casandra,vincenzo,chase,wilson,noah,olivia,anthony,snakes").split(",")
	_run()


func _player() -> RCCar:
	for c in get_nodes_in_group("battle_cars"):
		if not (c as RCCar).bot:
			return c
	return null


## Seconds after the first photo for the second one.
const AFTER := {"noah": 0.6, "tyrone": 0.4, "chase": 0.2, "olivia": 0.8, "casandra": 0.6, "anthony": 2.2,
	"amelia": 0.5, "tabitha": 5.0, "wilson": 0.8, "samantha": 0.4}


## What the last special left in the world (cleared before the next one,
## so a bee or a tornado doesn't turn up in the next photo).
var _left: Array[Node] = []


## Everyone back to normal with their bots off, the last special's things
## gone, and the nearest enemy parked 7 m in front of `car` (none with
## KEEP=1).
func _park_victim(car: RCCar) -> RCCar:
	for n in _left:
		if is_instance_valid(n):
			n.queue_free()
	_left.clear()
	var victim: RCCar = null
	for c in get_nodes_in_group("battle_cars"):
		var bai := (c as Node).get_node_or_null("BattleAI")
		if bai:
			bai.set_physics_process(false)
			(c as RCCar).bot_input = {}
		var r: Node = (c as RCCar).battle
		if r == null:
			continue
		r.call("_clear_effects")
		r.set("guard_t", 0.0)
		r.set("health", 100.0)
		r.set("invulnerable", false)   # (the photos are taken in the countdown)
		if c != car and victim == null and not bool(r.get("wrecked")):
			victim = c
	if OS.has_environment("KEEP") or victim == null:
		return victim
	var ai := victim.get_node_or_null("BattleAI")
	if ai:
		ai.set_physics_process(false)
	victim.bot_input = {}
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	victim.warp_to(Transform3D(Basis.looking_at(-fwd, Vector3.UP), car.global_position + fwd * 7.0 + Vector3.UP * 0.3))
	victim.velocity = Vector3.ZERO
	return victim


func _run() -> void:
	for k in 90:
		await process_frame
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.far = 2000.0
	main.add_child(cam)
	var wait := float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 0.45
	for id in ids:
		var car := _player()
		if car == null or car.battle == null:
			push_error("no player car")
			quit(1)
			return
		car.driver_id = id
		var victim := _park_victim(car)
		var world := car.get_parent()
		var before := {}
		for c in world.get_children():
			before[c] = true
		var fired := BattleSpecials.fire(car.battle)
		await process_frame
		for c in world.get_children():
			if not before.has(c) and not (c is RCCar):
				_left.append(c)
		# Projectiles are quick; the hand waits half a second before it falls.
		await create_timer({"chase": 0.3, "noah": 0.5, "wilson": 0.6, "casandra": 0.85, "amelia": 0.9, "samantha": 0.7, "snakes": 0.6}.get(id, wait)).timeout
		if OS.has_environment("DEBUG"):
			for c in world.get_children():
				if not before.has(c): print("  new: ", c.get_class(), " ", c.name, " meshes=", c.find_children("*", "MeshInstance3D", true, false).size())
		var focus: Node3D = null
		for c in world.get_children():
			if before.has(c) or not (c is Node3D) or (c is GPUParticles3D) or (c is AudioStreamPlayer3D):
				continue
			if (c as Node).find_children("*", "MeshInstance3D", true, false).size() > 0 or c is MeshInstance3D:
				focus = c
				break
		var at: Vector3 = focus.global_position if focus else car.global_position
		var fwd := -car.global_basis.z
		var side := fwd.cross(Vector3.UP).normalized()
		var dist: float = {"tyrone": 9.0, "casandra": 9.0, "olivia": 9.0, "snakes": 9.0, "wilson": 12.0, "samantha": 14.0, "amelia": 6.0}.get(id, 5.0)
		cam.current = true
		cam.look_at_from_position(at + side * dist + Vector3.UP * dist * 0.45 - fwd * dist * 0.4, at + Vector3.UP * 0.5, Vector3.UP)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), id])
		print("shot ", id, " (", fired, ") focus=", focus.get_class() if focus else "none", " ", focus.name if focus else "")
		if AFTER.has(id):
			# The effect a moment later, on whoever it's on.
			await create_timer(float(AFTER[id])).timeout
			var on: RCCar = car if id in ["noah", "tyrone", "chase", "amelia", "wilson"] or victim == null else victim
			var vfwd := -on.global_basis.z
			var vside := vfwd.cross(Vector3.UP).normalized()
			var vd: float = {"noah": 7.5, "tabitha": 14.0, "wilson": 10.0, "amelia": 7.0, "samantha": 9.0}.get(id, 4.5)
			cam.look_at_from_position(on.global_position + vside * vd + Vector3.UP * vd * 0.5 + vfwd * vd * 0.6, on.global_position + Vector3.UP * 0.5, Vector3.UP)
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s_%s_after.png" % [OS.get_environment("OUT"), id])
			var vr: Node = on.battle
			print("  after ", id, ": on ", on.driver_id, " status=", vr.call("status_kind"), " size=", vr.get("size_scale"), " health=", int(vr.get("health")))
		await create_timer(1.0).timeout
	quit()
