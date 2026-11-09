extends SceneTree
## (Nov 9, Rauel's fixes list) The modes' menus in his order, no Experiment
## Mode outside the editor, "Main menu" landing on the main menu, Settings'
## bottom row, and the Garage and Drivers pages starting on Amelia.
##   godot --headless --path . -s res://tools/tests/menu_order_test.gd
## (Run from a command line, OS.has_feature("editor") is false, like a build.)
var f := 0
var failed := 0
var menu: Node


func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		failed += 1


func _labels() -> Array:
	var out: Array = []
	for b in menu.get("_buttons"):
		if is_instance_valid(b) and (b as Control).is_visible_in_tree():
			out.append(str((b as Button).text).strip_edges().to_upper())
	return out


func _expect(sub: String, want: Array) -> void:
	menu.call("_sub", sub, 0)
	want = want.map(func(x): return str(x).to_upper())
	var got := _labels().filter(func(x): return x != "BACK")
	# (Demo builds lack the Early Access-only entries; compare in order.)
	var seen := got.filter(func(x): return want.has(x))
	_ok(seen == want.filter(func(x): return got.has(x)) and not seen.is_empty(), "%s: %s" % [sub, got])


func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		menu = current_scene
		var top := _labels()
		# (This command-line Godot is the editor's, which keeps it: only the
		# exported games drop it.)
		_ok(top.has("EXPERIMENT MODE") == OS.has_feature("editor"), "Experiment Mode only in the editor: %s" % [top])
		_expect("battle", ["Story Mode", "Connecticut Tour", "Arenas", "Online"])
		_expect("basher", ["Career", "Free Play", "Hang-Out", "Online Hang-Out"])
		_expect("racing", ["Story Mode", "Grand Prix", "Arcade Mode", "Online"])
		if RhythmUnlocks.mode_open():
			_expect("music", ["Track Select", "Set Up Playlist", "Music Battles", "Online Music Battle"])
			menu.call("_sub", "music_battles", 0)
			_ok(not _labels().has("ONLINE MUSIC BATTLE"), "Music Battles' own list: %s" % [_labels()])
		else:
			print("(the Music Lounge isn't open on this save: skipped)")
		# "Main menu" from a mode: the main menu, not the mode's list.
		var mm: Script = load("res://scripts/menu.gd")
		mm.set("_open_sub", "battle")
		mm.set("back_to_sub", true)
		mm.call("go_main", self)
	if f == 12:
		menu = current_scene
		_ok(str(menu.get("_in_sub")) == "", "Main menu lands on the main menu (open: '%s')" % menu.get("_in_sub"))
		change_scene_to_file("res://scenes/drivers.tscn")
	if f == 18:
		_ok(int(current_scene.get("_i")) == Roster.index_of("amelia"), "Drivers starts on Amelia")
		load("res://scripts/ui/garage.gd").set("view", "all")   # (loaded: it names the Music autoload)
		change_scene_to_file("res://scenes/garage.tscn")
	if f == 26:
		var am := Garage.pool_for(Roster.DRIVERS[Roster.index_of("amelia")])
		_ok(int(current_scene.get("_shown")) == am[0], "All Cars starts on Amelia's car")
		change_scene_to_file("res://scenes/menu.tscn")
	if f == 32:
		var sm := SettingsMenu.open(current_scene, true)
		var row: Array = []
		for b in sm.find_children("*", "Button", true, false):
			if (b as Button).text == "Reset controls":
				row = b.get_parent().get_children().filter(func(n): return n is Button)
		var ok := row.size() >= 2
		for i in row.size():
			var b: Button = row[i]
			ok = ok and b.get_node(b.focus_neighbor_bottom) == b
			ok = ok and b.get_node(b.focus_neighbor_right) == row[mini(i + 1, row.size() - 1)]
			ok = ok and b.get_node(b.focus_neighbor_left) == row[maxi(i - 1, 0)]
		_ok(ok, "Settings' bottom row: left and right along it, down stays (%d buttons)" % row.size())
	if f == 36:
		print("MENU_ORDER_RESULT failed=%d" % failed)
		quit(failed)
		return true
	return false
