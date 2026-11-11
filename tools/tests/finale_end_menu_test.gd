extends SceneTree
## (Nov 11, Rauel: after a boss race or the Finale a menu popped up and a
## stray button press could restart the race) The Finale, warped to the
## line: the results show without buttons and nothing has the focus.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/finale_end_menu_test.gd -- --no-dev
var rm: Node
var f := 0
var warped_at := -1
var failed := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	OS.set_environment("NO_REPLAY", "1")
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	Finale.start(self)


func _process(_d: float) -> bool:
	f += 1
	if rm == null and warped_at < 0:
		rm = get_first_node_in_group("race_manager")
		return false
	if warped_at < 0 and rm.race_time > 1.0:
		warped_at = f
		for r in rm.racers:
			if r.player:
				r.next = rm._checkpoints.size() - 1
				(r.car as Node3D).global_transform = rm._checkpoints[-1].global_transform
	if warped_at > 0 and f == warped_at + 60:
		var hud: Node = rm.hud
		var fin: Control = hud.get("_finish")
		var shown := 0
		for b in fin.find_children("*", "Button", true, false):
			if (b as Button).is_visible_in_tree():
				shown += 1
		_ok(fin.visible, "the results show")
		_ok(shown == 0, "no buttons on them (%d)" % shown)
		_ok(root.gui_get_focus_owner() == null, "nothing to press by accident")
		DirAccess.remove_absolute(Finale.SAVE)
		print("FINALE_END_MENU_RESULT failed=%d" % failed)
		quit(failed)
	return false
