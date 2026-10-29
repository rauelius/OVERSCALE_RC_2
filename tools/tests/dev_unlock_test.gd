extends SceneTree
## Rauel's developer build (Oct 29: "I should have EVERYTHING unlocked when I
## run this in GODOT"): from a brand-new save, every Connecticut Tour level
## and Basher Park career park is open on its select screen, the Music
## Lounge is on the menu, all 18 drivers are in, and the garage offers every
## tour paint. Run from the editor binary (always the developer build):
##   godot --headless --path . -s res://tools/tests/dev_unlock_test.gd
const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_ok(Edition.is_dev(), "running as the developer build")
	CTTour.reset("user://dev_unlock_test_tour.json")
	BasherCareer.reset("user://dev_unlock_test_career.json")
	_ok(CTTour.unlocked_count() == 1 and BasherCareer.unlocked_count() == 1, "fresh save: the real progress is still level 1 / park 1")
	for scene in ["res://scenes/battle_tour.tscn", "res://scenes/basher_career.tscn"]:
		var s = (load(scene) as PackedScene).instantiate()
		s.setup()
		var locked := 0
		for i in s.entries.size():
			if s.is_locked(i):
				locked += 1
		_ok(locked == 0, "%s: %d of %d locked" % [scene.get_file(), locked, s.entries.size()])
		s.free()
	_ok(RhythmUnlocks.mode_open(), "Music Lounge open")
	_ok(Roster.DRIVERS.size() == 18, "all 18 drivers (%d)" % Roster.DRIVERS.size())
	var g = load("res://scripts/ui/garage.gd").new()
	var c: Dictionary = Garage.CARS[Garage.index_of("bee_mobile") if Garage.index_of("bee_mobile") >= 0 else 0]
	var paints: Array = g._paints_for(c)
	var tour := 0
	for p in paints:
		if CTTour.paint_named(p) != "":
			tour += 1
	_ok(tour == CTTour.PAINT_ORDER.size(), "garage: every tour paint (%d of %d)" % [tour, CTTour.PAINT_ORDER.size()])
	g.free()
	print("DEV_UNLOCK_RESULT failed=%d" % fails)
	quit(fails)
