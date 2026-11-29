class_name ModeCredits
extends Control
## (Nov 28, Rauel) A short credits roll after a mode's story is beaten, so
## the way back to the menu is gentler: the game's credits roll up the middle
## to the mode's own song (the whole song: the roll is paced to end with it),
## with that mode's story pictures drifting up both sides. It plays each time
## the story is beaten with a driver who hasn't seen these credits yet
## (play_if_new); once seen it can be watched again from Cinematics, and its
## song opens in the Music Lounge. Hold B to leave early.

const SONGS := {"racing": "credits_racing", "battle": "credits_battlesville", "basher": "credits_basher", "soccar": "credits_wheelball"}
const NAMES := {"racing": "RACING", "battle": "BATTLESVILLE", "basher": "BASHER PARK", "soccar": "WHEELBALL"}
const PICS := {"racing": "res://assets/story/racing", "battle": "res://assets/story/battlesville", "basher": "res://assets/story/basher", "soccar": "res://assets/story/wheelball"}
const SCENE := "res://scenes/mode_credits.tscn"
const MUSIC := preload("res://scripts/music.gd")
const SAVE := "user://mode_credits.cfg"   # (a save's file: SaveSlots.FILES)
const PIC_W := 330.0
const PIC_GAP := 60.0
const HOLD_TO_LEAVE := 1.0
## Comic pages (four panels on one picture): each panel on its own.
const PANELS := [Rect2(32, 18, 1856, 1044), Rect2(1952, 18, 1856, 1044), Rect2(32, 1098, 1856, 1044), Rect2(1952, 1098, 1856, 1044)]

static var mode := "racing"
static var then_scene := "res://scenes/menu.tscn"

var _player: AudioStreamPlayer
var _roll: VBoxContainer
var _len := 240.0
var _speed := 30.0
var _pics: Array[Texture2D] = []
var _next_pic := 0
var _moving: Array[TextureRect] = []
var _spawn_y := [0.0, 0.0]        # left, right: where the next picture starts (below the screen)
var _hold := 0.0
var _hint: Label
var _done := false
var _t := 0.0


# ------------------------------------------------------------ who's seen it
static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(SAVE)
	return c


## The drivers who've seen `m`'s credits (this save).
static func seen_by(m: String) -> Array:
	return _cfg().get_value("seen", m, [])


static func ever_seen(m: String) -> bool:
	return not seen_by(m).is_empty()


static func mark_seen(m: String, driver: String) -> void:
	var c := _cfg()
	var list: Array = c.get_value("seen", m, [])
	if not list.has(driver):
		list.append(driver)
	c.set_value("seen", m, list)
	c.save(SAVE)


## After `m`'s story is beaten with `driver`: the credits, if this driver
## hasn't seen them (then on to `after`). True if they're playing.
static func play_if_new(m: String, driver: String, after := "res://scenes/menu.tscn") -> bool:
	if not SONGS.has(m) or seen_by(m).has(driver):
		return false
	mark_seen(m, driver)
	play(m, after)
	return true


static func play(m: String, after := "res://scenes/menu.tscn") -> void:
	mode = m
	then_scene = after
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(SCENE)


# ------------------------------------------------------------ the roll
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.03, 0.04)
	add_child(bg)
	_load_pictures()
	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 6)
	_roll.position = Vector2(400, 900)
	_roll.custom_minimum_size = Vector2(800, 0)
	add_child(_roll)
	_title(str(NAMES.get(mode, "")), 64, PRUI.AMBER)
	_title("OVERSCALE RC", 96, PRUI.ORANGE)
	_line("a game by Rauel Crespo", 30, PRUI.AMBER)
	_space(80)
	for sec in load("res://scripts/ui/credits.gd").sections():
		_line(str(sec[0]).to_upper(), 24, PRUI.AMBER)
		for t in sec[1]:
			_line(str(t), 24, Color.WHITE)
		_space(40)
	_space(60)
	_title("THANKS FOR PLAYING " + str(NAMES.get(mode, "")), 44, PRUI.ORANGE)
	_hint = PRUI.label(self, "HOLD B TO LEAVE", 22, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.position = Vector2(1180, 20)
	_hint.size = Vector2(400, 26)
	_hint.modulate.a = 0.0
	# The song, on its own (not looping); the menu music stops.
	var m := get_node_or_null("/root/Music")
	var path := str(MUSIC.TRACKS.get(str(SONGS.get(mode, "")), ""))
	if m:
		m.player.stop()
		m._old.stop()
		m.current = ""
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	var st: AudioStream = load(path) if path != "" else null
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = false
	_player.stream = st
	_player.volume_db = (m.BASE_DB if m else 0.0) + MUSIC.song_gain(path)
	add_child(_player)
	if st:
		_len = st.get_length()
		_player.play()
	# The roll ends as the song does: the last line leaves the top then.
	await get_tree().process_frame
	_speed = (_roll.size.y + 900.0) / maxf(_len - 2.0, 10.0)
	_spawn_y = [900.0, 900.0 + (PIC_W * 9.0 / 16.0 + PIC_GAP) * 0.5]


func _title(t: String, size: int, col: Color) -> void:
	var l := PRUI.label(_roll, t, size, "display", col, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(800, size + 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _line(t: String, size: int, col: Color) -> void:
	var l := PRUI.label(_roll, t, size, "heavy", col, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(800, size + 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _space(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(10, h)
	_roll.add_child(c)


## The mode's story pictures, comic pages cut into their panels, shuffled.
func _load_pictures() -> void:
	var dir := str(PICS.get(mode, ""))
	var files: Array = []
	for f in ResourceLoader.list_directory(dir):
		if f.get_extension() in ["jpg", "png", "webp"]:
			files.append(f)
	files.sort()
	for f in files:
		var tex: Texture2D = load("%s/%s" % [dir, f])
		if tex == null:
			continue
		var id := str(f).get_basename()
		if StoryRacing.is_comic(id) or BasherStory.is_page(id):
			var k := tex.get_width() / 3840.0
			for r: Rect2 in PANELS:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(r.position * k, r.size * k)
				_pics.append(at)
		else:
			_pics.append(tex)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(mode)
	for i in range(_pics.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := _pics[i]
		_pics[i] = _pics[j]
		_pics[j] = tmp


func _process(delta: float) -> void:
	_t += delta
	var dy := _speed * delta
	_roll.position.y -= dy
	# Pictures drift up the sides at the roll's pace, one after another.
	for side in 2:
		_spawn_y[side] -= dy
		if _spawn_y[side] <= 900.0 and not _pics.is_empty() and _t < _len - 8.0:
			_add_picture(side, _spawn_y[side])
			_spawn_y[side] += PIC_W * 9.0 / 16.0 + PIC_GAP
	for p in _moving.duplicate():
		p.position.y -= dy
		if p.position.y < -300.0:
			_moving.erase(p)
			p.queue_free()
	# Leaving: hold B.
	if Input.is_action_pressed("ui_cancel"):
		_hold += delta
		_hint.modulate.a = 1.0
		if _hold >= HOLD_TO_LEAVE:
			_leave()
	else:
		_hold = 0.0
		_hint.modulate.a = maxf(_hint.modulate.a - delta * 0.5, 0.0)
	if not _done and (_t > _len + 1.0 or (_player and _player.stream and not _player.playing and _t > 3.0)):
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_action("ui_cancel"):
		_hint.modulate.a = 1.0


func _add_picture(side: int, y: float) -> void:
	var tex := _pics[_next_pic % _pics.size()]
	_next_pic += 1
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.size = Vector2(PIC_W, PIC_W * 9.0 / 16.0)
	p.position = Vector2(40.0 if side == 0 else 1600.0 - 40.0 - PIC_W, y)
	p.modulate = Color(1, 1, 1, 0.9)
	add_child(p)
	_moving.append(p)


func _leave() -> void:
	if _done:
		return
	_done = true
	if _player:
		_player.stop()
	get_tree().change_scene_to_file(then_scene)
