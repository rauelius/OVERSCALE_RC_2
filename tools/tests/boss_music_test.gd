extends SceneTree
## The bosses' songs (Nov 3, Rauel): each boss's level, their song in the
## boss fight and nowhere else (Nov 13, Rauel; it used to come back every
## 3rd play of their level once beaten) (the developer
## build counts every boss as beaten).
##   godot --headless --path . -s res://tools/tests/boss_music_test.gd
## Prints BOSS_MUSIC_RESULT failed=<n>.

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


var music
var f := 0


func _initialize() -> void:
	music = load("res://scripts/music.gd").new()
	root.add_child(music)


func _process(_d: float) -> bool:
	f += 1
	if f == 2:
		_run()
	return false


func _run() -> void:
	var where := {}
	for b in ["samantha", "olivia", "casandra", "wilson", "snakes", "eliza", "shen"]:
		where[b] = ""
	for t in TrackCatalog.TRACKS:
		var b: String = music.boss_of(str(t.id))
		if where.has(b):
			where[b] = str(t.id)
	for k in ["bv_trailer_park", "bv_heitmann"]:
		where[music.boss_of(k)] = k
	_ok(where.samantha == "meriden_square" and where.eliza == "bv_trailer_park" and where.shen == "bv_heitmann" and not where.values().has(""), "each boss has a level: %s" % [where])
	for b in where:
		_ok(ResourceLoader.exists(str(music.TRACKS["boss_" + b])), "%s's song is in the game" % b)
	music.play_level("mall", "meriden_square", "samantha")
	_ok(music.current == "boss_samantha", "the boss race plays Samantha's song")
	# (Nov 13, Rauel) Never outside a boss encounter, beaten or not, however
	# many times the level is played, in every mode's levels.
	var got := {}
	for i in 9:
		music.play_level("mall", "meriden_square")
		got[music.current] = true
		music.play_level("bv_trailer_park", "bv_trailer_park")
		got[music.current] = true
		music.play_level("bp_meriden_skatepark", "bp_meriden_skatepark")
		got[music.current] = true
	var boss_heard := false
	for k in got:
		if str(k).begins_with("boss_"):
			boss_heard = true
	_ok(not boss_heard, "no boss song outside a boss encounter (heard: %s)" % [got.keys()])
	music.play_level("bv_trailer_park", "bv_trailer_park", "eliza")
	_ok(music.current == "boss_eliza", "the tour's boss level plays Eliza's song")
	music.play_level("race", "backyard_canyon")
	_ok(music.current == "race", "a track without a boss keeps its own song")
	print("BOSS_MUSIC_RESULT failed=%d" % fails)
	quit(fails)
