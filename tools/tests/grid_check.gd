extends SceneTree
## Lines up a 12-car Grand Prix grid on every track and reports slots where a
## car doesn't sit on the road (no floor under it, fell, or got shoved off
## its slot by a wall). Args: [track ids...] (default all).
var tracks: Array = []
var i := 0
var f := 0
var main: Node
var slots := {}
var bad_total := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for t in TrackCatalog.TRACKS:
		if TrackCatalog.is_built(t) and (only.is_empty() or t.id in only):
			tracks.append(t)
	Roster.selected = 0
	Garage.selected = Garage.pool_for(Roster.current())[0]


func _physics_process(_d: float) -> bool:
	if main == null:
		if i >= tracks.size():
			print("GRID CHECK DONE, bad slots: ", bad_total)
			quit()
			return true
		GrandPrix.start(0)
		RaceSetup.mode = "grand_prix"
		main = (load(TrackCatalog.scene_path(tracks[i])) as PackedScene).instantiate()
		root.add_child(main)
		f = 0
		slots.clear()
		return false
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if f == 3:
		for r in rm.racers:
			slots[r.car] = (r.car as Node3D).global_position
	if f == 90:
		var bad: Array = []
		for r in rm.racers:
			var c := r.car as RCCar
			var p0: Vector3 = slots.get(c, c.global_position)
			var moved := c.global_position.distance_to(p0)
			var q := PhysicsRayQueryParameters3D.create(c.global_position + Vector3.UP * 1.5, c.global_position + Vector3.DOWN * 3.0, c.collision_mask, [c.get_rid()])
			var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or moved > 1.5 or not c.is_on_floor():
				bad.append("%s moved %.1f floor %s ray %s" % [r.name, moved, c.is_on_floor(), not hit.is_empty()])
		bad_total += bad.size()
		print("%-22s %d racers  %s" % [tracks[i].id, rm.racers.size(), "OK" if bad.is_empty() else "BAD: " + ", ".join(bad)])
		main.queue_free()
		main = null
		i += 1
	return false
