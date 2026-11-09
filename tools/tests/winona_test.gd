extends SceneTree
## Winona White (Nov 3, Rauel): she's a driver (roster, car, reactions, 3D
## model, pixel stand-in), and her unlock: the Wheel-Ball story won plus a
## 5-star song plays her scene once and unlocks her. Saves are put back.
##   godot --headless --path . -s res://tools/tests/winona_test.gd
## Prints WINONA_RESULT failed=<n>.

var fails := 0
const FILES := ["user://unlocks.cfg", "user://story_wheelball.json", "user://rhythm.cfg"]
var _kept := {}


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	for f in FILES:
		_kept[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
	# She's a driver.
	var d := Roster.driver("winona")
	_ok(not d.is_empty() and d.cars == ["winona_car"] and bool(d.locked), "in the roster, locked, with the Brew Bruiser")
	var car := {}
	for c in Garage.CARS:
		if c.id == "winona_car":
			car = c
	_ok(not car.is_empty() and ResourceLoader.exists(str(car.model)) and ResourceLoader.exists("res://assets/ui/cars/winona_car.png"), "her car and its picture")
	for k in ["portrait", "portrait_sel", "victory", "plate"]:
		_ok(ResourceLoader.exists("res://assets/ui/drivers/winona_%s.png" % k), "her %s art" % k)
	_ok(ResourceLoader.exists("res://assets/ui/battle/faces/winona.webp"), "her Battlesville faces")
	_ok(TripoDancer.has_model("winona"), "her 3D model for the garage and the Music Lounge")
	var cell := ReactionArt.cell("winona", "talking")
	_ok(cell.end.y <= ReactionArt.sheet("talking").get_height(), "her reactions are on the sheets (%s)" % cell)
	var pa := PixelActor.new()
	_ok(pa.set_driver("winona") and PixelActor.has_driver("winona"), "the race screens' pixel sprite: her own (Nov 9)")
	pa.free()
	_ok(Roster.specials_of("winona") == "tabitha", "her specials: Tabitha's for now")
	# Her unlock.
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://unlocks.cfg"))
	SocStory._save = {}
	SocStory.save_data()["runs"] = {"chase": {"done": false, "match": 3}}
	_ok(not WinonaJoin.due(), "not yet: the Wheel-Ball story isn't won")
	SocStory.save_data()["runs"] = {"chase": {"done": true, "match": 12}}
	var song := str(RhythmSession.song_ids()[0])
	RhythmSave.record(song, "easy", 1000, 70.0, false)
	_ok(RhythmSave.best_stars(song) < 5 and not WinonaJoin.due(), "not yet: no 5-star song")
	RhythmSave.record(song, "easy", 99999, 100.0, true)
	_ok(RhythmSave.best_stars(song) >= 5 and WinonaJoin.due(), "Wheel-Ball won and a 5-star song: her scene is due")
	_ok(WinonaJoin.check("res://scenes/menu.tscn") and WinonaJoin.active and str(WinonaJoin.queue[0].scene) == "winona_join" and WinonaJoin.still("") != null, "her scene plays, on the Summers Brew picture")
	var cfg := ConfigFile.new()
	cfg.load("user://unlocks.cfg")
	_ok(bool(cfg.get_value("drivers", "winona", false)) and not WinonaJoin.due(), "she's unlocked, and the scene doesn't play again")
	WinonaJoin.active = false
	for f in FILES:
		if _kept[f] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(_kept[f])
			w.close()
	print("WINONA_RESULT failed=%d" % fails)
	quit(fails)
