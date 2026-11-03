extends SceneTree
## The bosses' songs (Nov 3, Rauel): each boss's level, their song in the
## boss fight, and every 3rd play of their level once beaten (the developer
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(music.PLAYS))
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
	var got := []
	for i in 6:
		music.play_level("mall", "meriden_square")
		got.append(music.current)
	_ok(got == ["mall", "mall", "boss_samantha", "mall", "mall", "boss_samantha"], "once beaten: her song every 3rd race there (%s)" % [got])
	music.play_level("race", "backyard_canyon")
	_ok(music.current == "race", "a track without a boss keeps its own song")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(music.PLAYS))
	print("BOSS_MUSIC_RESULT failed=%d" % fails)
	quit(fails)
