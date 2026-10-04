extends SceneTree
## Music: the menu plays the menu track, a race switches to the race track
## (crossfade), restarting the race keeps it, and going back to the menu
## switches back.
var f := 0
func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
func _report(label: String) -> void:
	var m: Node = root.get_node("Music")
	var p: AudioStreamPlayer = m.get("player")
	var o: AudioStreamPlayer = m.get("_old")
	print("%-22s current=%-5s playing=%s %s vol=%.1f | fading out: %s vol=%.1f" % [label, m.current, p.playing,
		p.stream.resource_path.get_file() if p.stream else "-", p.volume_db, o.playing, o.volume_db])
func _process(_d: float) -> bool:
	f += 1
	if f == 10: _report("menu")
	if f == 12:
		RaceSetup.mode = "race"
		change_scene_to_file("res://scenes/tracks/backyard_canyon.tscn")
	if f == 20: _report("race, fading")
	if f == 120: _report("race, after fade")
	if f == 122: reload_current_scene()
	if f == 130: _report("race restarted")
	if f == 132: change_scene_to_file("res://scenes/menu.tscn")
	if f == 230: _report("back at menu")
	if f == 232: return true
	return false
