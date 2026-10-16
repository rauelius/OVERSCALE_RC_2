extends SceneTree
## Walks the menus (Oct 9 rework): main → each mode's sub-menu → back,
## Garage's three screens, Credits, Settings (with Test Arena). Prints what
## each shows and any script errors appear in the log.
var f := 0
var stage := 0
var log_lines: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")


func _buttons() -> Array[String]:
	var out: Array[String] = []
	for b in current_scene.find_children("*", "Button", true, false):
		if (b as Button).text != "" and (b as Control).is_visible_in_tree():
			out.append(("(x)" if (b as Button).disabled else "") + (b as Button).text)
	return out


func _press(text: String) -> void:
	for b in current_scene.find_children("*", "Button", true, false):
		if (b as Button).text.strip_edges().to_upper() == text.to_upper() and not (b as Button).disabled:
			(b as Button).pressed.emit()
			return
	log_lines.append("  no button " + text)


func _process(_d: float) -> bool:
	f += 1
	if f % 10 != 0:
		return false
	match stage:
		0: log_lines.append("main: %s" % [_buttons()]); _press("Racing")
		1: log_lines.append("racing: %s" % [_buttons()]); _press("Back")
		2: _press("Basher Park")
		3: log_lines.append("basher: %s" % [_buttons()]); _press("Back")
		4: _press("Battlesville")
		5: log_lines.append("battle: %s" % [_buttons()]); _press("Back")
		6: _press("WheelBall")
		7: log_lines.append("soccar: %s" % [_buttons()]); _press("Back")
		8: _press("Garage")
		9: log_lines.append("garage: %s" % [_buttons()]); _press("All Cars")
		10: log_lines.append("all cars scene: %s, cards %d" % [current_scene.name, current_scene.find_children("*", "Button", true, false).size()])
		11: change_scene_to_file("res://scenes/drivers.tscn")
		12: log_lines.append("drivers scene: %s" % current_scene.name)
		13: change_scene_to_file("res://scenes/credits.tscn")
		14: log_lines.append("credits scene: %s" % current_scene.name)
		15: change_scene_to_file("res://scenes/menu.tscn")
		16: _press("Settings")
		17: log_lines.append("settings buttons: %s" % [_buttons().slice(-4)])
		18:
			for l in log_lines:
				print(l)
			return true
	stage += 1
	return false
