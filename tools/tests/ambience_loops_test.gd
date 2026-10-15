extends SceneTree
## Rauel's field-recording ambiences (Oct 15): every new or replaced loop
## loads, loops forward and has a sensible length; the cheers are one-shots;
## every PlaceAmbience entry points at a real sound and level; TrackAmbience
## and StuntManager add the place's loops (fake level roots), and with
## FULL=1 the real Meriden Square / Basher mall / Dudleytown scenes do too.
##   godot --headless --path . --fixed-fps 60 -s res://tools/tests/ambience_loops_test.gd

const LOOPS := {   # name -> [min s, max s]
	"waves_loop": [20.0, 40.0], "river_loop": [15.0, 40.0], "swamp_loop": [15.0, 40.0],
	"highway_loop": [20.0, 40.0], "park_loop": [20.0, 40.0], "trees_loop": [20.0, 40.0],
	"woods_night_loop": [18.0, 40.0], "garage_loop": [15.0, 40.0], "mall_loop": [20.0, 40.0],
	"school_loop": [18.0, 40.0], "field_loop": [18.0, 40.0], "skatepark_loop": [20.0, 40.0],
	"fountain_loop": [10.0, 40.0],
}
const ONESHOTS := {"crowd_cheer": [3.0, 7.0], "crowd_cheer_big": [5.0, 9.0]}

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for n in LOOPS:
		var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
		check(s != null, "%s loads" % n)
		if s:
			check(s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops forward" % n)
			check(not s.stereo, "%s is mono (3D)" % n)
			var r: Array = LOOPS[n]
			check(s.get_length() >= r[0] and s.get_length() <= r[1], "%s length %.1f s" % [n, s.get_length()])
	for n in ONESHOTS:
		var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
		check(s != null and s.loop_mode != AudioStreamWAV.LOOP_FORWARD and s.stereo, "%s is a stereo one-shot" % n)
		var r: Array = ONESHOTS[n]
		check(s != null and s.get_length() >= r[0] and s.get_length() <= r[1], "%s length" % n)

	for key in PlaceAmbience.PLACES:
		check(ResourceLoader.exists("res://scenes/%s.tscn" % key), "PlaceAmbience %s is a level" % key)
		var place: Dictionary = PlaceAmbience.PLACES[key]
		for e in place.get("loops", []):
			check(ResourceLoader.exists("res://assets/sfx/%s.wav" % e[0]), "  %s: %s exists" % [key, e[0]])
		if place.has("wind"):
			check(ResourceLoader.exists("res://assets/sfx/%s.wav" % place.wind), "  %s: wind %s exists" % [key, place.wind])

	# A fake Dudleytown: TrackAmbience plays the trees and adds the woods.
	var amb := _fake("res://scenes/tracks/dudleytown.tscn", "res://scripts/track_ambience.gd")
	var winds := amb.get_children().filter(func(c): return c is AudioStreamPlayer and c.stream and c.stream.resource_path.ends_with("trees_loop.wav"))
	check(winds.size() == 1, "Dudleytown's wind is the trees")
	check(_places(amb) == 1, "Dudleytown adds the woods at night")
	# A fake Meriden Square: seven 3D mall spots, all playing, at different points.
	amb = _fake("res://scenes/tracks/meriden_square.tscn", "res://scripts/track_ambience.gd")
	check(_places(amb) == 7, "Meriden Square: 7 mall spots (%d)" % _places(amb))
	await process_frame
	await process_frame
	var starts := {}
	for c in amb.get_children():
		if String(c.name).begins_with("Place_"):
			var p := c as AudioStreamPlayer3D
			check(p.playing and p.top_level and p.global_position.distance_to(Vector3.ZERO) > 1.0, "  %s plays at %s" % [c.name, p.global_position])
			starts[snappedf(p.get_playback_position(), 0.5)] = true
	check(starts.size() == 7, "  ...each from a different point in the loop (%s)" % [starts.keys()])
	# A track with no entry keeps plain wind and adds nothing.
	amb = _fake("res://scenes/tracks/berlin_turnpike.tscn", "res://scripts/track_ambience.gd")
	check(_places(amb) == 0, "Berlin Turnpike: no extra loops")
	# Basher Park: PlaceAmbience on a fake mall root (as StuntManager calls it).
	var holder := Node3D.new()
	var root := Node3D.new()
	root.scene_file_path = "res://scenes/basher/mall.tscn"
	root.add_child(holder)
	holder.owner = root
	get_root().add_child(root)
	PlaceAmbience.add_loops(holder)
	check(_places(holder) == 2, "Basher mall: the murmur bed and the fountain")

	if OS.get_environment("FULL") == "1":
		for path in ["res://scenes/tracks/meriden_square.tscn", "res://scenes/tracks/dudleytown.tscn", "res://scenes/basher/mall.tscn", "res://scenes/basher/high_school.tscn"]:
			var lvl: Node = (load(path) as PackedScene).instantiate()
			get_root().add_child(lvl)
			await process_frame
			var n := 0
			for p in lvl.find_children("Place_*", "", true, false):
				n += 1
			check(n > 0, "%s: %d place loops in the real scene" % [path, n])
			lvl.queue_free()
	for c in get_root().get_children():
		if c is Node3D:
			c.queue_free()
	await process_frame
	print("AMBIENCE_TEST failed=%d" % failed)
	quit(1 if failed else 0)


func _fake(scene_path: String, script: String) -> Node:
	var root := Node3D.new()
	root.scene_file_path = scene_path
	var amb := Node3D.new()
	amb.set_script(load(script))
	root.add_child(amb)
	amb.owner = root
	get_root().add_child(root)   # _ready runs here
	return amb


func _places(n: Node) -> int:
	var k := 0
	for c in n.get_children():
		if String(c.name).begins_with("Place_"):
			k += 1
	return k
