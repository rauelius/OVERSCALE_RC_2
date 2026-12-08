class_name MainMenu
extends Control
const Slots := preload("res://scripts/save_slots.gd")   # (Nov 22: the save slots)
## Main menu (Rauel's concept): the logo and the menu on the left, your car
## in the garage behind, and along the bottom the next track and your
## current driver and car. Race and Time Trial go driver -> car -> track.

## Demo builds are exported with the "demo" feature tag (or run the game
## with `-- --demo` to preview it).
static func is_demo() -> bool:
	return Edition.is_demo()


var _buttons: Array[Button] = []
var _col: VBoxContainer
## (Nov 22, Rauel: design/nov22-save-slots.md, Q8/Q9/Q10) The saves button,
## upper right, away from the list: SAVES · NAME. Reached by moving right
## from the main list (controller) or a click.
var _saves: Button
var _sub_title: Label
## Rauel's menu art (Oct 11): the highlighted mode's picture, top middle.
var _showcase: TextureRect
var _showcase_tween: Tween
## (Nov 1, Rauel) The drivers hanging out, bottom right (main menu and the
## Garage list), and each mode's hosts welcoming you on its list
## (assets/ui/menu/hosts/<mode>.png: Anthony & Vincenzo, Shen & Eliza, the
## Vice Dean & T-Henny, Lucius & Jozi).
var _hangout: HangoutCorner
var _host: Panel
var _host_pic: TextureRect
const HOSTS := {"racing": "racing", "battle": "battle", "basher": "basher", "soccar": "wheelball",
	"music": "music", "music_battles": "music"}   # (Nov 5: Winona welcomes you; shown once assets/ui/menu/hosts/music.png is in)
## (Nov 1, Rauel: big, in the open space under the mode's logo.)
const HOST_RECT := Rect2(646, 372, 732, 488)
var _sub_art := ""
var _in_sub := ""
## Which main-menu button to focus when coming back to the menu.
static var _last_main := 0
## (Oct 29, Rauel) Back from the screens a mode's list leads to (driver
## select, the players screen) lands on that list again (Racing, Battlesville,
## Basher Park or WheelBall), not the top of the main menu, as Back from the
## Garage's screens already did (Oct 20). _open_sub is the list on show;
## those screens set back_to_sub before coming back.
static var _open_sub := ""
static var back_to_sub := false
## (Nov 23) The button to land on when a submenu opens again ("" = the first).
static var focus_label := ""


## (Nov 9, Rauel) "Main menu" anywhere: the game's main menu, never a mode's.
static func go_main(tree: SceneTree) -> void:
	_open_sub = ""
	back_to_sub = false
	GarageScreen.back_to_list = false
	tree.change_scene_to_file("res://scenes/menu.tscn")


func _ready() -> void:
	Finale.active = false   # (Nov 10: back from the Finale race)
	if Tutorial.active():
		Tutorial.mode = ""   # (Nov 25: left a tutorial some other way)
		Tutorial.hold_start = false
		DriverVoice.muted = false
	# (Nov 19) Gold at Meriden Skatepark / beating the Vice Dean's score at
	# Cheshire before this update: they join now.
	preload("res://scripts/stunt/basher_career.gd").unlock_from_old_saves()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Players.lock_menus_to(null)
	CTTour.stop()
	# (Oct 31) Back on the menu, no story is running.
	StoryRacing.active = false
	StoryBattle.active = false
	SocStory.active = false
	BasherStory.active = false   # (Nov 25: the Basher Park Story)
	SocManager.lineup = {}
	# (Nov 3) Winona joins once the Wheel-Ball story is won and a song has
	# 5 stars (WinonaJoin), then back here.
	if WinonaJoin.check("res://scenes/menu.tscn"):
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		return
	# (Nov 23, Rauel Q22-Q30) Then, once per save, the card saying the
	# Penultimate Challenge is open in the Racing menu.
	RaceDifficulty.forced = -1
	if StoryRacing.news_check() or MirrorView.news_check():   # (Dec 7: Mirror Mode's card, Q35)
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		return
	DisplayServer.window_set_title("Overscale RC 2 - Demo" if is_demo() else "Overscale RC 2 (Early Access)")
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	var d := Roster.current()
	# (Nov 23, Rauel) One car per driver: the car always follows the driver.
	var own := Garage.own_car(d)
	if own >= 0 and Garage.selected != own:
		Garage.choose(own)

	# Behind everything, the race footage Music Lounge uses, cycling (Oct 18,
	# Rauel). No car on show any more (Oct 18, Rauel: "get rid of the
	# spinning car" now the background is live); black until the first race
	# loads.
	# (Nov 16, Rauel) A waving checkered flag instead, on every platform:
	# the replays made the menu hang while they loaded.
	if FlagBackdrop.wanted():
		_flag = FlagBackdrop.new()
		add_child(_flag)
	else:
		var footage := MenuFootage.new()
		footage.name = "Footage"
		add_child(footage)
		footage.fade.color.a = 1.0
		add_child(footage.fade)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _left_shade()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	PRUI.logo(self, Vector2(40, 16), 1.0)
	# (Nov 21, Rauel) Attract mode: 30 s with no input, the replays (PC).
	if AttractMode.wanted():
		var am := AttractMode.new()
		am.name = "AttractMode"
		add_child(am)
	_col = VBoxContainer.new()
	_col.position = Vector2(30, 222)
	_col.add_theme_constant_override("separation", 2)
	add_child(_col)
	_sub_title = PRUI.label(self, "", 26, "heavy", PRUI.AMBER)
	_sub_title.position = Vector2(44, 186)
	_showcase = TextureRect.new()
	_showcase.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_showcase.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_showcase.position = Vector2(470, 40)
	_showcase.size = Vector2(600, 330)
	_showcase.pivot_offset = _showcase.size * 0.5
	_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_showcase)
	_hangout = HangoutCorner.place(self)
	_host = PRUI.panel(self, HOST_RECT, Color(0, 0, 0, 0.6), PRUI.ORANGE)
	_host_pic = PRUI.picture(_host, null, Rect2(Vector2(3, 3), HOST_RECT.size - Vector2(6, 6)))
	_host.pivot_offset = HOST_RECT.size * 0.5
	_host.visible = false
	_saves_button()
	var reopen := _open_sub if back_to_sub else ""
	back_to_sub = false
	_main()
	if reopen != "":
		_sub(reopen, _last_main)
	# Back from All Cars or Drivers lands on the Garage list (Oct 20, Rauel).
	if GarageScreen.back_to_list:
		GarageScreen.back_to_list = false
		_sub("garage", _last_main)

	# (Oct 11, Rauel: no NEXT UP or CURRENT DRIVER cards here - nothing's
	# been picked yet on the main menu. The car on show is the last one used.)
	PRUI.hint_bar(self, [PRUI.A + ["Select"], PRUI.X + ["Garage"]])

	var credit := PRUI.label(self, Music.CREDITS["menu"], 16, "medium", Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	credit.offset_left = -560
	credit.offset_top = -40
	credit.offset_right = -24
	credit.offset_bottom = -14
	var note := PRUI.label(self, ("Free demo: two cups, three levels of each mode and the story modes.  v%s" if is_demo() else "Early Access: still growing, and your feedback shapes it.  v%s") % Edition.version(), 16, "medium", Color(1, 1, 1, 0.55))
	note.position = Vector2(44, 836)

	var music := get_node_or_null("/root/Music")
	if music:
		# (Nov 21) A mode's page reopened (back from its screens): its song.
		music.play_mode(_open_sub if _open_sub != "" else "")
		music.add_menu_sounds(self)
	_freeze_tip()
	# Testing hook for exported builds: `-- --race=<track id>` starts a race.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--race="):
			var t := TrackCatalog.find(arg.trim_prefix("--race="))
			if not t.is_empty() and TrackCatalog.is_built(t) and Edition.track_allowed(t.id):
				RaceSetup.mode = "race"
				get_tree().change_scene_to_file.call_deferred(TrackCatalog.scene_path(t))


func _add(text: String, action: Callable, parent: Node, enabled := true, art := "") -> Button:
	var b := PRUI.menu_button(parent, text, 400.0)
	var a := art if art != "" else _sub_art
	b.focus_entered.connect(func(): _show_art(a))
	b.custom_minimum_size.y = 58
	b.add_theme_font_size_override("font_size", 36)
	b.pressed.connect(action)
	b.disabled = not enabled
	_buttons.append(b)
	return b


func _clear() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()


func _link_focus(first := 0) -> void:
	var live: Array[Button] = []
	for b in _buttons:
		if not b.disabled:
			live.append(b)
	for i in live.size():
		live[i].focus_neighbor_top = live[i].get_path_to(live[posmod(i - 1, live.size())])
		live[i].focus_neighbor_bottom = live[i].get_path_to(live[(i + 1) % live.size()])
	if not live.is_empty():
		live[clampi(first, 0, live.size() - 1)].grab_focus.call_deferred()


## Pops in a menu picture (assets/ui/menu/<art>.png); "" hides it.
func _show_art(art: String) -> void:
	var p := "res://assets/ui/menu/%s.png" % art
	var tex: Texture2D = load(p) if art != "" and ResourceLoader.exists(p) else null
	if tex == _showcase.texture:
		return
	_showcase.texture = tex
	if _showcase_tween:
		_showcase_tween.kill()
	if tex == null:
		return
	_showcase.scale = Vector2.ONE * 0.86
	_showcase.modulate.a = 0.0
	_showcase_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_showcase_tween.tween_property(_showcase, "scale", Vector2.ONE, 0.28)
	_showcase_tween.tween_property(_showcase, "modulate:a", 1.0, 0.16)


## A mode's hosts on its list ("" none: the main menu and the Garage, which
## show the hangout corner instead).
func _show_host(mode: String) -> void:
	if _host == null:
		return
	var p := "res://assets/ui/menu/hosts/%s.png" % mode
	var on := mode != "" and ResourceLoader.exists(p)
	if _hangout:
		_hangout.visible = not on and (_in_sub == "" or _in_sub == "garage")
	if not on:
		_host.visible = false
		return
	_host_pic.texture = load(p)
	_host.visible = true
	_host.scale = Vector2.ONE * 0.9
	_host.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_host, "scale", Vector2.ONE, 0.3)
	tw.tween_property(_host, "modulate:a", 1.0, 0.18)


## The main menu: each mode opens its own little menu (Rauel, Oct 9).
var _flag: FlagBackdrop


func _main() -> void:
	_clear()
	if _flag:
		_flag.set_mode("", not is_node_ready())   # (Nov 28: the main menu's orange)
	var mu := get_node_or_null("/root/Music")
	if mu and is_node_ready():   # (_ready picks the song itself)
		mu.play_mode("")   # (Nov 21: the main menu's own song)
	_sub_art = ""
	_in_sub = ""
	_open_sub = ""
	_sub_title.text = ""
	_show_host("")
	# (Oct 18, Rauel) Racing first, then Battlesville, Basher Park and
	# WheelBall. Online moved into each mode (Racing's for now: online is
	# planned for every mode). Story Mode is now Experiment Mode (below).
	var ri := _buttons.size()
	_add("Racing", func(): _sub("racing", ri), _col, true, "racing")
	_add("Battlesville", func(): _sub("battle", ri + 1), _col, true, "battle")
	_add("Basher Park", func(): _sub("basher", ri + 2), _col, true, "basher")
	# WheelBall (Oct 15, Rauel: the new name for Soc-Car; the id stays
	# "soccar"). Its picture is assets/ui/menu/wheelball.png when there is
	# one (the old soccar.png logo says SOC-CAR, so it's not shown).
	_add("WheelBall", func(): _sub("soccar", ri + 3), _col, true, "wheelball")
	# Music Lounge (Oct 18 name; Music Mode, Oct 17, Rauel: hidden until the player finishes a Grand
	# Prix, wins a Battlesville battle, finds S-C-A-L-E in Basher Park or
	# wins a WheelBall match, in the Demo and Early Access alike; each song
	# unlocks with its level, RhythmUnlocks). Scenes in scenes/rhythm/.
	if RhythmUnlocks.mode_open() and ResourceLoader.exists("res://scenes/rhythm/rhythm_dev.tscn"):
		var mi := _buttons.size()
		# (Nov 5, Rauel) Its own little menu now, like the other modes.
		_add("Music Lounge", func(): _sub("music", mi), _col, true, "music_lounge")
	# The Finale (Nov 10, Rauel: where Experiment Mode was): Ernesto's
	# challenge and the race to El Viento Estate (scripts/story/finale.gd).
	# Players see it once every story's done (Finale.unlocked); in Godot,
	# always. Never in the Demo.
	if Finale.unlocked() and ResourceLoader.exists(Finale.SCENE):
		var fi := _buttons.size()
		# Pick your driver and car, then Ernesto's challenge and the race.
		_add("Finale", func():
			_last_main = fi
			RaceSetup.mode = "finale"
			Players.solo()
			get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col, true, "finale")
	# Cinematics (Nov 11, Rauel): every story scene you've seen, to watch
	# again, per driver, per mode and the Finale's (scripts/story/
	# cinematics.gd). Shows once there's something to watch; in Godot, always.
	# (Nov 11, Rauel) Not in the Demo.
	if not Edition.is_demo() and Cinematics.any():
		var ci := _buttons.size()
		_add("Cinematics", func():
			_last_main = ci
			get_tree().change_scene_to_file(Cinematics.MENU), _col, true, "cinematics")
	# Experiment Mode (Oct 18, Rauel; was Story Mode, Oct 14): where new
	# modes are tried before they join the game. For now the open-world
	# Connecticut map (scenes/openworld/; design/open-world-*). (Nov 9,
	# Rauel: the developer's only, not in the Early Access or the Demo: run
	# from the Godot editor.)
	if OS.has_feature("editor") and ResourceLoader.exists("res://scenes/openworld/ct_world.tscn"):
		var xi := _buttons.size()
		_add("Experiment Mode", func():
			_last_main = xi
			OWWorld.next_scale = "story"
			get_tree().change_scene_to_file("res://scenes/openworld/ct_world.tscn"), _col, true, "experiment_mode")
	var gi := _buttons.size()   # (where Garage is: after Music Mode when it's there)
	_add("Garage", func(): _sub("garage", gi), _col)
	# (Records and Credits are in Settings since Oct 18.)
	var settings_button := _add("Settings", func(): pass, _col)
	settings_button.pressed.connect(func():
		var m := SettingsMenu.open(self, true)
		m.closed.connect(func():
			if is_instance_valid(settings_button):
				settings_button.grab_focus()))
	_add("Quit", func(): get_tree().quit(), _col)
	_fit_rows()
	_link_focus(_last_main)
	if _saves:
		_saves.focus_mode = Control.FOCUS_ALL
		for b in _buttons:
			b.focus_neighbor_right = b.get_path_to(_saves)
			b.focus_entered.connect(func(): if is_instance_valid(_saves): _saves.focus_neighbor_left = _saves.get_path_to(b))


## The main menu grew (Story Mode, Online, Music Mode): squeeze the rows so
## Quit stays above the button hints (Oct 17).
func _fit_rows() -> void:
	var rows := _col.get_child_count()
	if rows == 0:
		return
	var avail := get_viewport_rect().size.y - _col.position.y - 76.0
	var h := clampf(floorf(avail / rows) - 2.0, 40.0, 58.0)
	for b in _col.get_children():
		if b is Button:
			(b as Button).custom_minimum_size.y = h
			(b as Button).add_theme_font_size_override("font_size", int(round(36.0 * clampf(h / 58.0, 0.8, 1.0))))


func _sub(which: String, main_index: int) -> void:
	_last_main = main_index
	_clear()
	if _saves:
		_saves.focus_mode = Control.FOCUS_NONE   # (the main list's only; a click still works)
	_in_sub = which
	_open_sub = which
	# (Nov 21, Rauel) Each mode's page plays its own song (garage and the
	# rest: the main menu's), fading in.
	var mu := get_node_or_null("/root/Music")
	if mu and is_node_ready():
		mu.play_mode(which)
	_sub_art = {"garage": "", "soccar": "wheelball", "music": "music_lounge", "music_battles": "music_lounge"}.get(which, which)
	if _flag:
		_flag.set_mode(which, not is_node_ready())   # (Nov 28, Rauel: each mode's colour)
	_show_host(str(HOSTS.get(which, "")))
	match which:
		"racing":
			_sub_title.text = "RACING"
			# Story Mode (Oct 31): Rauel's Racing story, five cups and their
			# bosses (scripts/story/story_racing.gd). In the Demo (Oct 31):
			# up to Samantha.
			_add("Story Mode", func():
				RaceSetup.mode = "story"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col, true, "story_mode")
			# (Nov 23, Rauel) The Penultimate Challenge: St. Germain's race,
			# once it's open (StoryRacing.challenge_open). Pick a driver,
			# then his scenes and the race. One player; no picture (Q17).
			if StoryRacing.challenge_open():
				_add("Penultimate Challenge", func():
					RaceSetup.mode = "penultimate"
					Players.solo()
					get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col, true, "penultimate")
			_add("Grand Prix", func(): _go_drivers("grand_prix"), _col, true, "grand_prix")
			_add("Arcade Mode", func(): _go_drivers("race"), _col, true, "arcade")
			# Online (Oct 16; inside Racing since Oct 18, Rauel: every mode
			# gets its own when its online is built). Each player on their
			# own computer, over the home network for now (scripts/net/).
			# Driver and car first, then the lobby.
			_add("Online", func():
				Net.next_mode = "racing"
				RaceSetup.mode = "online"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col, true, "arcade")
		"basher":
			_sub_title.text = "BASHER PARK"
			# (Oct 15, Rauel) Free Play: the parks as they've always been;
			# Career: the driver you pick through the nine parks
			# (scripts/stunt/basher_career.gd). Career is Early Access only,
			# like the Connecticut Tour. (Nov 9, Rauel: Career first, then
			# Free Play, Hang-Out, Online Hang-Out.)
			# (Nov 25, Rauel Q2) Story first: the Basher Park Story
			# (scripts/story/basher_story.gd), in the Demo up to the mall.
			_add("Story Mode", func():
				RaceSetup.mode = "basher_story"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			_add("Career", func():   # (Nov 9: in the Demo too, its three parks)
				RaceSetup.mode = "basher_career"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			_add("Free Play", func():
				RaceSetup.mode = "basher"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			# (Nov 8, Rauel) Hang-Out Mode: 1 to 4 players in one park, top
			# score in five minutes (scripts/stunt/stunt_hang.gd).
			_add("Hang-Out", func(): _go_drivers("basher_hangout"), _col)
			# Online Hang-Out (Nov 8): the lobby, hosting a Basher Park Hang-Out.
			_add("Online Hang-Out", func():
				Net.next_mode = "basher"
				RaceSetup.mode = "online"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
		"battle":
			_sub_title.text = "BATTLESVILLE"
			# Story Mode (Oct 31): the Connecticut Tour with each driver's
			# story before and after it (scripts/story/story_battle.gd).
			# Early Access only, like the tour.
			_add("Story Mode", func():   # (Nov 9: in the Demo too, its three levels)
				RaceSetup.mode = "battle_story"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			# The Connecticut Tour (Oct 14, Rauel): one player through the
			# eight arenas (scripts/battle/tour/). Early Access only. (Nov 9,
			# Rauel: Story, the Tour, Arenas, Online.)
			_add("Connecticut Tour", func():   # (Nov 9: in the Demo too)
				RaceSetup.mode = "battle_tour"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			_add("Arenas", func(): _go_drivers("battle"), _col)
			# Online (Nov 7): the lobby, hosting a BattlesVille match.
			_add("Online", func():
				Net.next_mode = "battle"
				RaceSetup.mode = "online"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
		"soccar":
			_sub_title.text = "WHEELBALL"
			# Story Mode (Nov 1): Lucius & Jozi's twelve matches
			# (scripts/story/soc_story.gd). Early Access only.
			_add("Story Mode", func():   # (Nov 9: in the Demo too, its first three matches)
				RaceSetup.mode = "wb_story"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
			# (Nov 8, Rauel) Matches are 1-4 players (split screen): the join
			# screen first, then each player's driver, the arena, the teams.
			_add("Matches", func(): _go_drivers("soccar"), _col)
			# Online (Nov 8): the lobby, hosting a Wheel-Ball match.
			_add("Online", func():
				Net.next_mode = "soccar"
				RaceSetup.mode = "online"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
		"music":
			_sub_title.text = "MUSIC LOUNGE"
			# (Nov 5, Rauel) Track Select: one song at a time, as before.
			# Set Up Playlist: up to five songs played in a row.
			# (Nov 6, Rauel) Every mode is 1-4 players: the join screen first.
			_add("Track Select", func(): _music_join(false, false, 4), _col)
			_add("Set Up Playlist", func(): _music_join(true, false, 4), _col)
			# Winona's Music Battles: boosts are attacks; first how many play
			# in all, and computer players fill the seats nobody joins.
			_add("Music Battles", func(): _sub("music_battles", main_index), _col)
			# (Nov 9, Rauel) Each player on their own computer and screen: the
			# driver, then the lobby (scripts/net/net_rhythm.gd). On the
			# Lounge's own menu, under Music Battles, like the other modes'
			# Online.
			_add("Online Music Battle", func():
				Net.next_mode = "music"
				RaceSetup.mode = "online"
				Players.solo()
				get_tree().change_scene_to_file("res://scenes/driver_select.tscn"), _col)
		"music_battles":
			_sub_title.text = "MUSIC BATTLES"
			for n in [2, 3, 4]:
				_add("%d Players" % n, func(): _music_join(false, true, n), _col)
		"garage":
			_sub_title.text = "GARAGE"
			_add("All Cars", func():
				GarageScreen.view = "all"
				GarageScreen.back_to_list = true
				get_tree().change_scene_to_file("res://scenes/garage.tscn"), _col)
			_add("Drivers", func():
				GarageScreen.back_to_list = true
				get_tree().change_scene_to_file("res://scenes/drivers.tscn"), _col)
	# (Nov 25, Rauel) Amelia & Jozi's tutorial: last in the mode's list (Q1),
	# with a checkmark once done. (Nov 26) No "Try the tutorial?" pop-up any
	# more: the button shines in rainbow colours until it's been started.
	var tut := {"racing": "racing", "battle": "battle", "basher": "basher", "soccar": "wheelball"}.get(which, "") as String
	if tut != "":
		var tb := _add(Tutorial.button_text(tut), func(): Tutorial.start(get_tree(), tut), _col)
		if not Tutorial.started(tut):
			tb.add_child(preload("res://scripts/ui/rainbow_text.gd").new())
	_add("Back", _main, _col)
	var first := 0
	if focus_label != "":
		for k in _buttons.size():
			if _buttons[k].text.strip_edges().to_upper() == focus_label.to_upper():   # (buttons show their text in capitals)
				first = k
		focus_label = ""
	_link_focus(first)


## (Nov 6) A Music Lounge mode: the join screen (up to `seats` people), then
## who's playing, then the songs.
func _music_join(playlist: bool, battle: bool, seats: int) -> void:
	RhythmSession.set_playlist_mode(playlist)
	RhythmSession.battle_mode = battle
	RhythmSession.battle_total = seats
	var pj = load("res://scripts/ui/player_join.gd")
	pj.set("music", true)
	pj.set("max_players", seats)
	Players.solo()
	get_tree().change_scene_to_file("res://scenes/player_join.tscn")


func _go_drivers(mode: String) -> void:
	RaceSetup.mode = mode
	# With a controller plugged in, first the players screen (split screen).
	# (Nov 17) Not on Android: one player, straight to the drivers.
	if not Players.local_multiplayer():
		Players.solo()
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")
	elif Input.get_connected_joypads().size() > 0 or Players.multi():
		get_tree().change_scene_to_file("res://scenes/player_join.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")


## (Nov 17) The developer unlock (Edition.dev_unlocked): hold LB + RB and
## press Back three times within three seconds.
var _dev_n := 0
var _dev_t := 0


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK):
		return
	var dev := (event as InputEventJoypadButton).device
	if not (Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER) and Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)):
		return
	get_viewport().set_input_as_handled()
	var now := Time.get_ticks_msec()
	if now - _dev_t > 3000:
		_dev_n = 0
	_dev_t = now
	_dev_n += 1
	if _dev_n < 3:
		return
	_dev_n = 0
	Edition.set_dev_unlocked(not Edition.dev_unlocked())
	var on := Edition.dev_unlocked()
	var note := PRUI.label(self, "DEVELOPER UNLOCK %s" % ("ON: EVERYTHING IS OPEN" if on else "OFF"), 40, "display", PRUI.AMBER if on else Color(1, 1, 1))
	note.position = Vector2(470, 420)
	# The menus read the unlocks as they build: start the menu again.
	get_tree().create_timer(1.5).timeout.connect(func():
		if is_inside_tree():
			get_tree().reload_current_scene())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _in_sub == "music_battles":
		get_viewport().set_input_as_handled()
		_sub("music", _last_main)
		return
	if event.is_action_pressed("ui_cancel") and _in_sub != "":
		get_viewport().set_input_as_handled()
		_main()
		return
	if event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		get_viewport().set_input_as_handled()
		GarageScreen.view = "all"
		GarageScreen.back_to_list = false
		get_tree().change_scene_to_file("res://scenes/garage.tscn")


## "NEXT UP": the track you raced last (or the first one).
func _next_up_card() -> void:
	var t: Dictionary = TrackCatalog.TRACKS[clampi(LevelSelect.last_selected, 0, TrackCatalog.TRACKS.size() - 1)]
	var p := PRUI.panel(self, Rect2(470, 600, 470, 210), PRUI.PANEL, Color(1, 0.5, 0.1, 0.35), 0.0)
	var pic := PRUI.picture(p, TrackCatalog.thumbnail(t), Rect2(8, 8, 454, 194))
	pic.modulate = Color(0.85, 0.85, 0.85)
	var fade := ColorRect.new()
	fade.position = Vector2(8, 110)
	fade.size = Vector2(454, 92)
	fade.color = Color(0, 0, 0, 0.6)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(fade)
	PRUI.tab(p, "NEXT UP", Vector2(-6, -16), 20)
	var n := PRUI.label(p, t.name.to_upper(), 36, "display")
	n.position = Vector2(22, 116)
	var info := "%s    %d RACERS" % [TrackCatalog.laps_text(t).to_upper(), RaceSetup.opponents + 1]
	PRUI.label(p, info, 19, "heavy", Color(1, 1, 1, 0.85)).position = Vector2(24, 160)


## "CURRENT DRIVER": portrait, name, the car, archetype and stats.
func _driver_card(d: Dictionary) -> void:
	var c: Dictionary = Garage.CARS[Garage.selected]
	var p := PRUI.panel(self, Rect2(966, 600, 600, 210), PRUI.PANEL, Color(1, 0.5, 0.1, 0.35), 0.0)
	PRUI.tab(p, "CURRENT DRIVER", Vector2(-6, -16), 20)
	PRUI.picture(p, Roster.art(d, "portrait"), Rect2(14, 30, 150, 150))
	var nm := PRUI.label(p, Roster.full_name(d).to_upper(), 32, "display")
	nm.position = Vector2(180, 16)
	var car := PRUI.label(p, c.name.to_upper(), 20, "heavy", PRUI.AMBER)
	car.position = Vector2(182, 54)
	var arch := PRUI.label(p, d.archetype.to_upper() + "  ·  " + d.skill.to_upper(), 16, "heavy", Color(1, 1, 1, 0.75))
	arch.position = Vector2(182, 80)
	var stats := VBoxContainer.new()
	stats.position = Vector2(182, 106)
	stats.add_theme_constant_override("separation", 0)
	p.add_child(stats)
	PRUI.stat_row(stats, "Control", d.control, 396)
	PRUI.stat_row(stats, "Drift", d.drift, 396)
	PRUI.stat_row(stats, "Boost", d.boost, 396)
	PRUI.stat_row(stats, "Speed", d.speed, 396)


## A dark wash over the left of the screen so the menu reads over the garage.
func _left_shade() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float l = smoothstep(0.42, 0.0, UV.x) * 0.82;
	float b = smoothstep(0.55, 1.0, UV.y) * 0.55;
	COLOR = vec4(0.02, 0.02, 0.03, max(l, b));
}
"""
	m.shader = sh
	return m


## (Nov 20, Rauel Q10/Q37) Once, after a session that ended with the
## graphics card freezing: a tip at the top right, gone after 12 s.
func _freeze_tip() -> void:
	if GraphicsMode.freeze_tip == "":
		return
	var text := GraphicsMode.freeze_tip
	GraphicsMode.freeze_tip = ""   # (one time only)
	var box := PRUI.panel(self, Rect2(Vector2(1084, 24), Vector2(496, 126)), Color(0, 0, 0, 0.8), PRUI.ORANGE)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := PRUI.label(box, text, 20, "medium")
	l.position = Vector2(16, 12)
	l.size = Vector2(464, 102)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tw := box.create_tween()
	tw.tween_interval(12.0)
	tw.tween_property(box, "modulate:a", 0.0, 0.8)
	tw.tween_callback(box.queue_free)


## (Nov 22, Rauel: design/nov22-save-slots.md) The saves button in the upper
## right (SAVES · NAME, Q6/Q8), and the "Loaded NAME" flash after a load (Q12).
func _saves_button() -> void:
	var cur := Slots.current()
	var nm := Slots.name_of(cur) if Slots.used(cur) else ""
	_saves = PRUI.menu_button(self, "Saves" + ("  ·  " + nm if nm != "" else ""), 360.0)
	_saves.custom_minimum_size = Vector2(360, 54)
	_saves.add_theme_font_size_override("font_size", 30)
	_saves.position = Vector2(1600 - 360 - 28, 22)
	_saves.pressed.connect(func(): get_tree().change_scene_to_file(SaveScreen.SCENE))
	for side in ["focus_neighbor_right", "focus_neighbor_top", "focus_neighbor_bottom"]:
		_saves.set(side, NodePath("."))
	if Slots.just_loaded != "":
		var flash := PRUI.label(self, "LOADED  %s" % Slots.just_loaded, 30, "display", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
		flash.position = Vector2(1600 - 28 - 500, 84)
		flash.size = Vector2(500, 40)
		Slots.just_loaded = ""
		var tw := create_tween()
		tw.tween_interval(1.6)
		tw.tween_property(flash, "modulate:a", 0.0, 0.6)
		tw.tween_callback(flash.queue_free)
