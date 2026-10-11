class_name StuntManager
extends Node3D
## Basher Park: runs one five-minute stunt run in a level (Rauel's "Basher
## Park Game Design" doc, Oct 8). Puts your car in at the start with a
## StuntRig, counts down, runs the clock, banks combo points, keeps the
## letters and laptops you find, and shows the summary at the end. Built
## into each Basher Park level scene by its builder.
##
## Objectives (kept between runs, in user://basher_park.json): bank the
## target score in one run, find P O C K E T, find all three laptops, and
## (levels 3 on) the full-length signature rail.

@export var level_id := "airport"
@export var level_name := "Meriden Markham Airport"
@export var target_score := 10000
@export var run_seconds := 300.0
@export var music_track := "i84"
@export var has_signature := false
@export var signature_name := ""
@export var kill_height := -30.0
@export var start_path: NodePath

const SAVE := "user://basher_park.json"
const WORD := "POCKET"

var car: RCCar
var rig: StuntRig
var hud: StuntHUD
var camera: Camera3D
var score := 0
var time_left := 300.0
var running := false
var letters: Array[String] = []
var laptops: Array[String] = []
var signature_done := false
var _countdown := 0.0
var _count_shown := 0
var _overlay: Control
var _record := {}
var _new_this_run: Array[String] = []


func _ready() -> void:
	add_to_group("stunt_manager")
	time_left = run_seconds
	_record = _load_level()
	for l in _record.get("letters", []):
		letters.append(str(l))
	for l in _record.get("laptops", []):
		laptops.append(str(l))
	_spawn_car.call_deferred()


func _spawn_car() -> void:
	# Already found in an earlier run: they stay found (and stay away).
	for n in get_parent().find_children("*", "StuntPickup", true, false):
		var pk := n as StuntPickup
		var have: bool = (pk.kind == "letter" and pk.value in letters) or (pk.kind == "laptop" and pk.value in laptops)
		if have:
			pk.taken = true
			pk.visible = false
			pk.set_deferred("monitoring", false)
	var start := get_node_or_null(start_path) as Node3D
	var xf := start.global_transform if start else Transform3D.IDENTITY
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.name = "Car1"
	car.use_garage = false
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	Garage.apply(car, Garage.selected)
	if Garage.paint.a > 0.0:
		car.paint_color = Garage.paint
	var d := Roster.current()
	car.driver_id = str(d.get("id", ""))
	DriverTune.apply(car, d)
	car.kill_height = kill_height
	car.transform = xf
	car.add_to_group("human_cars")
	get_parent().add_child(car)
	car.set_respawn_point(xf)
	rig = StuntRig.new()
	rig.name = "StuntRig"
	car.add_child(rig)
	rig.trick_done.connect(_on_trick)
	rig.combo_changed.connect(func(b, m, n): hud.set_combo(b, m, n))
	rig.combo_banked.connect(_on_banked)
	rig.combo_lost.connect(_on_lost)
	rig.signature_done.connect(_on_signature)
	rig.manual_changed.connect(func(on, b): hud.set_manual(on, b))
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.set_script(load("res://scripts/chase_camera.gd"))
	camera.set("target", car)
	camera.far = 2500.0
	get_parent().add_child(camera)
	camera.make_current()
	if camera.has_method("snap_to_target"):
		camera.call_deferred("snap_to_target")
	hud = StuntHUD.new()
	hud.name = "StuntHUD"
	hud.car = car
	get_parent().add_child(hud)
	hud.set_score(0, target_score)
	hud.set_letters(letters)
	hud.set_laptops(laptops.size())
	hud.set_clock(time_left)
	hud.set_hint("RT gas   LT brake   A jump, again + stick: dodge, at a wall: wall jump   stick in the air: spins and flips   LB/RB: roll   Y: grind   X or B: boost (fly)   stick back on the ground: manual   BACK: reset the car")
	var music := get_node_or_null("/root/Music")
	if music:
		# The level's own song (Rauel's Basher Park list) when there is one.
		music.play_track("bp_" + level_id if music.TRACKS.has("bp_" + level_id) else music_track)
	car.controls_enabled = false
	_countdown = 3.0
	_count_shown = 4
	hud.message(level_name.to_upper(), "Bank %s in five minutes" % StuntHUD._commas(target_score), PRUI.AMBER, 2.4)


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if _countdown > 0.0:
		car.freeze()
		_countdown -= delta
		var n := int(ceil(_countdown))
		if n != _count_shown and n <= 3 and n >= 1:
			_count_shown = n
			hud.message(str(n), "", Color.WHITE, 0.9)
			_play("countdown")
		if _countdown <= 0.0:
			hud.message("GO!", "", PRUI.ORANGE, 0.9)
			_play("go")
			car.controls_enabled = true
			running = true
		return
	if not running:
		return
	# BACK: unstick the car (Rauel, Oct 9): back on its wheels where it is,
	# or at the start if it's fallen out of the level.
	if Input.is_action_just_pressed(car.input_prefix + "reset"):
		_reset_car()
	time_left -= delta
	hud.set_clock(time_left)
	if time_left <= 0.0:
		_end_run()


func _reset_car() -> void:
	rig._on_respawning()
	var p := car.global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 30.0)
	q.exclude = [car.get_rid()]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		car.respawn()
		return
	var f := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z)
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	car.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), (hit["position"] as Vector3) + Vector3.UP * 0.8)
	car.freeze()
	car.velocity = Vector3.ZERO
	hud.message("RESET", "", Color.WHITE, 0.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and car != null and _overlay == null and running:
		get_viewport().set_input_as_handled()
		_pause_menu()


# ------------------------------------------------------------ scoring
func _on_trick(label: String, points: int) -> void:
	if points >= 200:
		_play("ring", -10.0)


func _on_banked(points: int, base: int, mult: int, _names: Array) -> void:
	if not running:
		return
	score += points
	hud.set_score(score, target_score)
	var big := points >= 2000
	hud.message("+%s" % StuntHUD._commas(points), "%s x%d" % [StuntHUD._commas(base), mult], PRUI.AMBER if big else Color.WHITE, 1.4)
	_play("pad" if not big else "crowd_cheer", -4.0)
	if score >= target_score and not bool(_record.get("goals", {}).get("score", false)) and not "score" in _new_this_run:
		_new_this_run.append("score")
		hud.message("TARGET BEATEN!", "%s banked" % StuntHUD._commas(score), PRUI.ORANGE, 2.2)
		_play("finish_win", -4.0)


func _on_lost(reason: String) -> void:
	if not running:
		return
	hud.message(reason if reason != "RESET" else "RESET", "combo lost", Color(1, 0.35, 0.25), 1.2)


func _on_signature(_id: String) -> void:
	if not running:
		return
	signature_done = true
	hud.message("SIGNATURE RAIL!", signature_name, PRUI.ORANGE, 2.2)
	_play("finish_win", -4.0)


func collect(kind: String, value: String, pos: Vector3) -> void:
	if kind == "letter":
		if not value in letters:
			letters.append(value)
		hud.set_letters(letters)
		var all := true
		for ch in WORD:
			if not ch in letters:
				all = false
		hud.message(value, "P O C K E T complete!" if all else "letter %d of 6" % letters.size(), PRUI.ORANGE, 1.4)
	else:
		if not value in laptops:
			laptops.append(value)
		hud.set_laptops(laptops.size())
		hud.message("LAPTOP!", "%d of 3" % laptops.size(), Color(0.5, 0.85, 1.0), 1.4)
	Weapons.play_at(get_parent(), pos, "item_pickup", 0.0)
	_save_progress(false)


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


# ------------------------------------------------------------ end of the run
func _end_run() -> void:
	running = false
	car.controls_enabled = false
	rig.enabled = false
	hud.set_combo(0, 1, [])
	hud.set_clock(0.0)
	_play("finish_win" if score >= target_score else "finish", -2.0)
	var best_before := int(_record.get("best", 0))
	_save_progress(true)
	_summary(best_before)


func _goals_done() -> Dictionary:
	var g: Dictionary = _record.get("goals", {}).duplicate()
	if score >= target_score:
		g["score"] = true
	var all := true
	for ch in WORD:
		if not ch in letters:
			all = false
	if all:
		g["letters"] = true
	if laptops.size() >= 3:
		g["laptops"] = true
	if signature_done:
		g["signature"] = true
	return g


func _save_progress(end_of_run: bool) -> void:
	var data := _load_all()
	var rec: Dictionary = data.get(level_id, {})
	rec["letters"] = letters
	rec["laptops"] = laptops
	rec["goals"] = _goals_done()
	if end_of_run:
		rec["best"] = maxi(int(rec.get("best", 0)), score)
		rec["best_combo"] = maxi(int(rec.get("best_combo", 0)), rig.best_combo)
		rec["runs"] = int(rec.get("runs", 0)) + 1
	data[level_id] = rec
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
	_record = rec


static func _load_all() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var txt := FileAccess.get_file_as_string(SAVE)
	var d = JSON.parse_string(txt)
	return d if d is Dictionary else {}


func _load_level() -> Dictionary:
	return _load_all().get(level_id, {})


## Level progress for the select screen.
static func progress(id: String) -> Dictionary:
	return _load_all().get(id, {})


func _summary(best_before: int) -> void:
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
	var p := PRUI.panel(_overlay, Rect2(450, 120, 700, 640), PRUI.PANEL, PRUI.ORANGE, 0.0)
	var t := PRUI.label(p, "TIME'S UP", 64, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.size = Vector2(700, 80)
	t.position = Vector2(0, 18)
	var lines := [
		["SCORE", StuntHUD._commas(score) + ("   NEW BEST!" if score > best_before else "")],
		["PERSONAL BEST", StuntHUD._commas(maxi(best_before, score))],
		["BEST COMBO", StuntHUD._commas(rig.best_combo)],
		["TARGET %s" % StuntHUD._commas(target_score), "DONE" if score >= target_score else "not yet"],
		["LETTERS", " ".join(letters) if not letters.is_empty() else "none"],
		["LAPTOPS", "%d / 3" % laptops.size()],
	]
	if has_signature:
		lines.append(["SIGNATURE RAIL", "DONE" if bool(_goals_done().get("signature", false)) else "not yet"])
	var y := 120.0
	for ln in lines:
		var a := PRUI.label(p, ln[0], 30, "heavy", PRUI.DIM)
		a.position = Vector2(60, y)
		var b := PRUI.label(p, ln[1], 30, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		b.size = Vector2(320, 40)
		b.position = Vector2(320, y)
		y += 52.0
	var row := HBoxContainer.new()
	row.position = Vector2(110, 540)
	row.add_theme_constant_override("separation", 30)
	p.add_child(row)
	var again := PRUI.menu_button(row, "Run it again", 220.0)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	var out := PRUI.menu_button(row, "Basher Park", 220.0)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/basher_select.tscn"))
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
	var unstick := PRUI.menu_button(col, "Reset the car", 360.0)
	unstick.pressed.connect(func():
		close.call()
		_reset_car())
	var restart := PRUI.menu_button(col, "Restart the run", 360.0)
	restart.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	var quit := PRUI.menu_button(col, "Basher Park", 360.0)
	quit.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/basher_select.tscn"))
	resume.grab_focus()
