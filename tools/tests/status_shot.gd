extends SceneTree
## Screenshots of the status banners in the HUD (forced through the trick
## slot). Env: TRACK, OUT (prefix), KEYS ("flip_3x,grind,...").
var main: Node
var f := 0
var keys: PackedStringArray
var i := 0
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	keys = OS.get_environment("KEYS").split(",")
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	var hud := main.get_node("HUD")
	if f > 30 and i < keys.size():
		hud.set("_trick_key", keys[i])
		hud.set("_trick_left", 1.0)
		if f % 40 == 0:
			root.get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("OUT"), i])
			i += 1
	if i >= keys.size():
		quit()
	return false
