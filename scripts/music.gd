extends Node
## Background music that keeps playing across menus and races, plus menu
## click sounds. Registered as an autoload called "Music".

const TRACK := "res://assets/music/good_disasters.mp3"
const BASE_DB := -7.0

var player: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _ui_move: AudioStream
var _ui_confirm: AudioStream
var _duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	player.volume_db = BASE_DB
	add_child(player)
	var stream := load(TRACK) as AudioStreamMP3
	if stream:
		stream.loop = true
		player.stream = stream
		player.play()
	_ui = AudioStreamPlayer.new()
	_ui.bus = "SFX"
	_ui.volume_db = -6.0
	add_child(_ui)
	_ui_move = load("res://assets/sfx/ui_move.wav")
	_ui_confirm = load("res://assets/sfx/ui_confirm.wav")


## 0.0 = silent, 1.0 = normal.
func set_volume(amount: float) -> void:
	player.volume_db = linear_to_db(maxf(amount, 0.0001)) + BASE_DB


## Lower the music for a moment (e.g. while the crowd roars).
func duck(seconds: float, amount_db := -8.0) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(player, "volume_db", BASE_DB + amount_db, 0.3)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_property(player, "volume_db", BASE_DB, 1.2)


## Give every button under `root` a click when focused and pressed.
func add_menu_sounds(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		var button := b as BaseButton
		button.focus_entered.connect(func(): _click(_ui_move))
		if not button.has_meta("no_confirm_sound"):
			button.pressed.connect(func(): _click(_ui_confirm))


## A one-off menu sound from assets/sfx (on its own player, so it doesn't
## cut off the clicks).
func play_sfx(sound: String, db := -4.0) -> void:
	var path := "res://assets/sfx/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = db
	p.stream = load(path)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _click(stream: AudioStream) -> void:
	_ui.stream = stream
	_ui.play()
