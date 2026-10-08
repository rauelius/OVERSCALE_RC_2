class_name BattleManager
extends Node3D
## Battlesville: one elimination round in an arena (Rauel's "Battlesville
## Game Design" doc, Oct 8). Four cars: yours and three AI drivers (or 2 v 2
## in a team battle), each at a protected corner spawn (group
## battle_spawn) with a BattleRig. A countdown with no damage, then the
## last car (or team) running wins; no respawns, no time limit. If the
## last two wreck each other at once it's a draw. Wrecked, you watch the
## others (d-pad to switch); the results show who placed where, their
## eliminations, damage, specials, and how the last car was finished.
## Built into each arena scene by its builder.

@export var arena_id := "rooftop"
@export var arena_name := "Meriden Square Mall"
@export var arena_title := "Condemned"
@export var music_track := "mall"
@export var kill_height := -10.0

## Set by the Battlesville select screen: "ffa" (free for all) or "teams".
static var match_mode := "ffa"
## For tests: drive the player's car with the AI too.
static var autopilot := false

const SAVE := "user://battlesville.json"

var cars: Array[RCCar] = []
var player: RCCar
var hud: BattleHUD
var camera: Camera3D
var running := false
var over := false
var result := ""          # "win" / "lose" / "draw"
var winner: RCCar
var order: Array[RCCar] = []   # wrecked, in order (first out first)
var finisher := ""
var _countdown := 0.0
var _count_shown := 0
var _overlay: Control
var _watch := 0
var _end_t := 0.0
var _tags := {}


func _ready() -> void:
	add_to_group("battle_manager")
	_spawn.call_deferred()


func _spawn() -> void:
	var spawns: Array[Node3D] = []
	for m in get_tree().get_nodes_in_group("battle_spawn"):
		spawns.append(m as Node3D)
	spawns.sort_custom(func(a, b): return str(a.name) < str(b.name))
	var me := Roster.current()
	var mine := str(me.get("id", "noah"))
	var others: Array = []
	for d in Roster.DRIVERS:
		if str(d.id) != mine:
			others.append(d)
	others.shuffle()
	var count := mini(4, maxi(spawns.size(), 1))
	for i in count:
		var xf: Transform3D = spawns[i].global_transform if i < spawns.size() else Transform3D.IDENTITY
		var c := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		c.use_garage = false
		var d: Dictionary
		if i == 0:
			c.name = "Car1"
			if Garage.selected < 0:
				Garage.selected = Garage.load_choice()
			Garage.apply(c, Garage.selected)
			if Garage.paint.a > 0.0:
				c.paint_color = Garage.paint
			d = me
			c.add_to_group("human_cars")
			if autopilot:
				c.bot = true
		else:
			d = others[i - 1]
			c.name = "Bot_" + (str(d.first) if str(d.first) != "" else str(d.last))
			var pool := Garage.pool_for(d)
			var ci: int = pool[randi() % pool.size()] if not pool.is_empty() else 0
			Garage.apply(c, ci)
			var paints := Garage.paints_of(Garage.CARS[ci])
			if not paints.is_empty():
				c.paint_color = paints[randi() % paints.size()]
			c.bot = true
		c.driver_id = str(d.get("id", ""))
		c.set_meta("driver_name", str(d.first) if str(d.get("first", "")) != "" else str(d.get("last", "")))
		DriverTune.apply(c, d)
		c.kill_height = kill_height - 20.0
		c.transform = xf
		get_parent().add_child(c)
		c.set_respawn_point(xf)
		var rig := BattleRig.new()
		rig.name = "BattleRig"
		c.add_child(rig)
		rig.kill_height_override = kill_height
		if match_mode == "teams":
			rig.team = 0 if i % 2 == 0 else 1
		rig.wrecked_by.connect(_on_wrecked.bind(c))
		rig.special_fired.connect(func(n): _on_special(c, n))
		if c.bot:
			var ai := BattleAI.new()
			ai.name = "BattleAI"
			ai.skill = 0.6 + 0.1 * i if i > 0 else 0.9
			c.add_child(ai)
		if i > 0:
			_tag(c)
		cars.append(c)
	player = cars[0]
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.set_script(load("res://scripts/chase_camera.gd"))
	camera.set("target", player)
	camera.far = 2500.0
	get_parent().add_child(camera)
	camera.make_current()
	if camera.has_method("snap_to_target"):
		camera.call_deferred("snap_to_target")
	hud = BattleHUD.new()
	hud.name = "BattleHUD"
	get_parent().add_child(hud)
	hud.watch(player.battle as BattleRig)
	hud.set_left(cars.size() - 1)
	hud.set_hint("RB gun   B weapon (d-pad: switch)   Y special   X turbo   A hop   LB drift   Back: back on your wheels")
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music_track)
	for c in cars:
		c.controls_enabled = false
	_countdown = 3.0
	_count_shown = 4
	var sub := "Free for all: last car running wins" if match_mode != "teams" else "Team battle: you and %s against the rest" % str(cars[2].get_meta("driver_name")) if cars.size() > 2 else ""
	hud.message(arena_title.to_upper(), sub, PRUI.AMBER, 2.4)


## The driver's name and health over a car (yours: none).
func _tag(c: RCCar) -> void:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0018
	l.font_size = 30
	l.outline_size = 10
	l.position = Vector3(0, 2.4, 0)
	l.text = str(c.get_meta("driver_name"))
	c.add_child(l)
	_tags[c] = l


func _physics_process(delta: float) -> void:
	if cars.is_empty():
		return
	if _countdown > 0.0:
		for c in cars:
			c.freeze()
		_countdown -= delta
		var n := int(ceil(_countdown))
		if n != _count_shown and n <= 3 and n >= 1:
			_count_shown = n
			hud.message(str(n), "", Color.WHITE, 0.9)
			_play("countdown")
		if _countdown <= 0.0:
			hud.message("FIGHT!", "", PRUI.ORANGE, 0.9)
			_play("go")
			running = true
			for c in cars:
				c.controls_enabled = true
				(c.battle as BattleRig).invulnerable = false
		return
	for c in _tags:
		var l := _tags[c] as Label3D
		var r := (c as RCCar).battle as BattleRig
		var ally := match_mode == "teams" and r.team == (player.battle as BattleRig).team
		l.text = "%s  %d" % [str(c.get_meta("driver_name")), int(ceil(r.health))] if not r.wrecked else ""
		l.modulate = Color(0.45, 0.85, 1.0) if ally else (Color(1, 0.4, 0.3) if r.health < 30.0 else Color.WHITE)
	if over:
		_end_t -= delta
		if _end_t <= 0.0 and _overlay == null:
			_results()
		return
	if not running:
		return
	# Spectating: switch cars.
	var mine := player.battle as BattleRig
	if mine.wrecked and not autopilot:
		if Input.is_action_just_pressed("battle_next") or Input.is_action_just_pressed("battle_prev"):
			_spectate(1 if Input.is_action_just_pressed("battle_next") else -1)


func _alive() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in cars:
		if not (c.battle as BattleRig).wrecked:
			out.append(c)
	return out


func _on_wrecked(by: Node, source: String, c: RCCar) -> void:
	if over:
		return
	order.append(c)
	var who := str(c.get_meta("driver_name"))
	var killer := str(by.get_meta("driver_name")) if by != null and by != c and by.has_meta("driver_name") else ""
	var how: String = {"fall": "fell", "drop": "went over the edge", "ram": "rammed", "landing": "landed too hard"}.get(source, "")
	var text := ("%s wrecked %s" % [killer, who]) if killer != "" else ("%s %s" % [who, how if how != "" else "wrecked"])
	hud.feed(text.to_upper(), PRUI.ORANGE if c == player or by == player else Color.WHITE)
	finisher = _finisher_name(source)
	var alive := _alive()
	var enemies := 0
	for a in alive:
		if BattleFX.is_enemy(player, a) and a != player:
			enemies += 1
	hud.set_left(enemies)
	if c == player and not autopilot:
		hud.message("WRECKED", "d-pad: watch the others" if alive.size() > 1 else "", Color(1, 0.35, 0.25), 2.0)
		_spectate(1)
	elif by == player:
		hud.message("WRECKED %s!" % who.to_upper(), "", PRUI.AMBER, 1.2)
	# Is it over?
	var teams_left := {}
	for a in alive:
		var t := (a.battle as BattleRig).team
		teams_left[t if t >= 0 else a.get_instance_id()] = true
	if teams_left.size() <= 1:
		_finish(alive)
	elif match_mode != "teams" and c == player and not autopilot:
		pass   # (solo: you're out, but watch it play out)


func _finisher_name(source: String) -> String:
	return {"gun": "machine gun", "missile": "missile", "homing": "homing rocket", "rear": "rear missile",
		"mine": "mine", "rocket": "rocket spread", "shell": "cannon shell", "ghost": "ghost missile",
		"seismic": "Seismic Slam", "sonic": "Sonic Pulse", "hammer": "Hammer Drop", "heart": "Black Heart",
		"psychic": "Psychic Slam", "turret": "Auto-Turret", "bee": "Honey Bee", "hopper": "Hopper Drone",
		"tornado": "Tornado", "ram": "a ram", "fall": "a fall", "drop": "the drop", "landing": "a hard landing",
		"hazard": "the arena"}.get(source, source)


func _finish(alive: Array[RCCar]) -> void:
	running = false
	over = true
	_end_t = 2.5
	# Locked: nobody else gets wrecked now.
	for c in cars:
		(c.battle as BattleRig).invulnerable = true
	if alive.is_empty():
		result = "draw"
		hud.message("DRAW!", "the last cars wrecked each other", PRUI.AMBER, 2.4)
		_play("finish", -2.0)
	else:
		winner = alive[0]
		var mine := (player.battle as BattleRig)
		var won := not mine.wrecked or (match_mode == "teams" and (winner.battle as BattleRig).team == mine.team)
		result = "win" if won else "lose"
		hud.message("YOU WIN!" if won else "%s WINS" % str(winner.get_meta("driver_name")).to_upper(), "finished with the %s" % finisher, PRUI.ORANGE if won else Color.WHITE, 2.4)
		_play("finish_win" if won else "finish", -2.0)
		if won and not autopilot:
			_record_win()


func _spectate(dir: int) -> void:
	var alive := _alive()
	if alive.is_empty():
		return
	_watch = posmod(_watch + dir, alive.size())
	camera.set("target", alive[_watch])
	hud.watch(alive[_watch].battle as BattleRig)


func _on_special(c: RCCar, n: String) -> void:
	if c != player:
		hud.feed("%s: %s" % [str(c.get_meta("driver_name")).to_upper(), n], Color(1, 0.8, 0.4))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _overlay == null and (running or _countdown > 0.0):
		get_viewport().set_input_as_handled()
		_pause_menu()


func _play(sound: String, db := 0.0) -> void:
	var path := "res://assets/sfx/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = "SFX"
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# ------------------------------------------------------------ records
func _record_win() -> void:
	var data := _load_all()
	var rec: Dictionary = data.get(arena_id, {})
	rec["wins"] = int(rec.get("wins", 0)) + 1
	var mine := player.battle as BattleRig
	rec["best_kills"] = maxi(int(rec.get("best_kills", 0)), mine.kills)
	data[arena_id] = rec
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))


static func _load_all() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d if d is Dictionary else {}


static func progress(id: String) -> Dictionary:
	return _load_all().get(id, {})


# ------------------------------------------------------------ screens
## Placings: the winner (or last ones standing), then the wrecked in
## reverse order.
func placings() -> Array[RCCar]:
	var out: Array[RCCar] = []
	for c in _alive():
		out.append(c)
	for i in range(order.size() - 1, -1, -1):
		out.append(order[i])
	return out


func _results() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	_overlay.add_child(dim)
	var p := PRUI.panel(_overlay, Rect2(330, 110, 940, 660), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var head: String = {"win": "VICTORY", "lose": "DEFEATED", "draw": "DRAW"}[result]
	var t := PRUI.label(p, head, 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(940, 80)
	t.position = Vector2(0, 16)
	var s := PRUI.label(p, "%s  ·  %s   —   finished with the %s" % [arena_name.to_upper(), arena_title, finisher], 20, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	s.size = Vector2(940, 30)
	s.position = Vector2(0, 96)
	var cols := [["", 50], ["DRIVER", 110], ["WRECKS", 480], ["DAMAGE", 620], ["SPECIALS", 770]]
	for cdef in cols:
		var h := PRUI.label(p, cdef[0], 20, "heavy", PRUI.DIM)
		h.position = Vector2(cdef[1], 150)
	var y := 190.0
	var place := 1
	for c in placings():
		var r := c.battle as BattleRig
		var col := PRUI.AMBER if c == player else Color.WHITE
		var vals := ["%d" % place, str(c.get_meta("driver_name")) + ("  (you)" if c == player else "") + ("" if r.wrecked else "  ★"), str(r.kills), str(int(r.damage_dealt)), str(r.specials_used)]
		for k in vals.size():
			var l := PRUI.label(p, vals[k], 30, "heavy", col)
			l.position = Vector2(cols[k][1], y)
		y += 56.0
		place += 1
	var row := HBoxContainer.new()
	row.position = Vector2(150, 560)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	var again := PRUI.menu_button(row, "Rematch" if result != "lose" else "Retry", 280.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "Battlesville", 280.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/battle_select.tscn"))
	again.grab_focus()


func _pause_menu() -> void:
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	_overlay.add_child(dim)
	var col := VBoxContainer.new()
	col.position = Vector2(620, 300)
	col.add_theme_constant_override("separation", 10)
	_overlay.add_child(col)
	var t := PRUI.label(col, "PAUSED", 60, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(360, 70)
	var close := func():
		get_tree().paused = false
		layer.queue_free()
		_overlay = null
	var resume := PRUI.menu_button(col, "Resume", 360.0)
	resume.pressed.connect(close)
	var restart := PRUI.menu_button(col, "Restart the round", 360.0)
	restart.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	var quit := PRUI.menu_button(col, "Battlesville", 360.0)
	quit.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/battle_select.tscn"))
	resume.grab_focus()
