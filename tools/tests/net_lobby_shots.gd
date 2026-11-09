extends SceneTree
## Screenshots of the online lobby: the start screen, the games list (two
## pretend games), and the host's lobby with three players (two pretend),
## racing and then BattlesVille.
## xvfb-run -a ~/bin/godot --path . --resolution 1600x900 -s res://tools/tests/net_lobby_shots.gd
## OUT (env): folder for lobby_N.png.

var f := 0
var lobby: Node
var net: Node
var out := ""
var shots := 0


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp"
	Roster.selected = Roster.index_of("samantha")
	Garage.selected = Garage.pool_for(Roster.current())[0]
	change_scene_to_file("res://scenes/net_lobby.tscn")


func _process(_d: float) -> bool:
	f += 1
	net = root.get_node("Net")
	lobby = current_scene
	match f:
		30:
			_shot()
		35:
			lobby.set("_state", "browse")
			lobby.call("_refresh")
		40:
			net.games = {"192.168.1.23": {"name": "rauel", "track": "dirt_stadium", "players": 2, "max": 4, "version": net.version(), "seen": Time.get_ticks_usec() / 1e6 + 9999.0},
				"192.168.1.31": {"name": "olivia", "track": "backyard_canyon", "players": 1, "max": 4, "version": net.version(), "seen": Time.get_ticks_usec() / 1e6 + 9999.0, "racing": true}}
			net.games_changed.emit()
		60:
			_shot()
		65:
			lobby.call("_host")
		70:
			net.players[1001] = {"name": "Amelia", "driver": "amelia", "car": Garage.pool_for(Roster.driver("amelia"))[0], "paint": Color(0, 0, 0, 0), "order": 2}
			net.players[1002] = {"name": "Chase", "driver": "chase", "car": Garage.pool_for(Roster.driver("chase"))[0], "paint": Color(0, 0, 0, 0), "order": 3}
			net.set_settings("hubbard_park", 3)
		95:
			_shot()
		100:
			net.set_options({"mode": "battle", "arena": "missile_site", "bots": 1})   # (Nov 7: BattlesVille online)
		125:
			_shot()
		130:
			net.set_options({"mode": "basher", "park": "mall"})   # (Nov 8: Online Hang-Out)
		155:
			_shot()
		160:
			# (Nov 8: Wheel-Ball online, teams: two Orange, the host Blue, 2v2)
			net.players[1001]["team"] = 1
			net.players[1002]["team"] = 1
			net.set_options({"mode": "soccar", "wb_arena": "neo_canada", "wb_size": 2})
		185:
			_shot()
		190:
			# (Nov 9: Online Music Battle, one computer player)
			net.set_options({"mode": "music", "cpus": 1, "song": str(load("res://scripts/net/net_lobby.gd").call("_music_songs")[0])})
		215:
			_shot()
		218:
			# (Nov 9) The song picker: the Aspirant Cup's list (or the next one), and its box.
			var lob := current_scene
			lob.call("_step_song_page", 1)
		230:
			current_scene.call("_open_song_box")
		245:
			_shot()
		250:
			net.leave(false)
			quit()
	return false


func _shot() -> void:
	shots += 1
	var img := root.get_texture().get_image()
	img.save_png("%s/lobby_%d.png" % [out, shots])
	print("shot ", shots)
