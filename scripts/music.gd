extends Node
## Background music, plus menu click sounds. Registered as an autoload
## called "Music". The menu and the races each have their own track; scenes
## call play_track("menu") / play_track("race") and the music crossfades.
## Restarting a race keeps the race track going instead of starting over.

const TRACKS := {
	"menu": "res://assets/music/clipped_riff.mp3",
	"race": "res://assets/music/good_disasters.mp3",       # Backyard Canyon (and the arena)
	"stadium": "res://assets/music/off_script_hoedown.mp3",  # Dirt Stadium
	"park": "res://assets/music/no_brakes_basic.mp3",        # Hubbard Park
	"cheshire": "res://assets/music/broken_like_were_human.mp3",
	"elm_city": "res://assets/music/just_smile_for_the_heathens.mp3",
	"mall": "res://assets/music/beautiful_trade.mp3",           # Meriden Square
	"city_hall": "res://assets/music/flower_in_the_wrong_garden.mp3",
	"beach": "res://assets/music/aquarium_hell.mp3",            # Hammonasset Beach
	"castle": "res://assets/music/sanctuary_closed.mp3",        # Gillette Castle
	"dudleytown": "res://assets/music/bury_the_bright_one.mp3",
	"jester": "res://assets/music/where_is_my_head.mp3",
	"falcon": "res://assets/music/paper_lies.mp3",
	"i84": "res://assets/music/tricks_are_for_kids.mp3",
	"swamp": "res://assets/music/daemons.mp3",
	"casino": "res://assets/music/sparks_for_stars.mp3",
	"aquarium": "res://assets/music/upgraded_kicks.mp3",
	"wadsworth": "res://assets/music/read_past_commas.mp3",
	"berlin": "res://assets/music/you_gotta_believe.mp3",
	"zenleaf": "res://assets/music/small_things_hard_lessons.mp3",
	"hospital": "res://assets/music/they_didnt_come_with_me.mp3",
	"powder": "res://assets/music/want_you_toxic.mp3",
	"silver": "res://assets/music/life_on_pause.mp3",
	"kidd": "res://assets/music/physics_won.mp3",
	"pantheon": "res://assets/music/hero_in_a_box.mp3",
	"clinton": "res://assets/music/salt_and_honey.mp3",
}
## Shown on the main menu.
const CREDITS := {
	"menu": "Music: \"Clipped Riff\" by Rauel Crespo",
	"race": "Music: \"Good Disasters\" by Rauel Crespo",
	"stadium": "Music: \"Off-Script Hoedown\" by Rauel Crespo",
	"park": "Music: \"No Brakes, Basic\" by Rauel Crespo",
	"cheshire": "Music: \"Broken Like We're Human\" by Rauel Crespo",
	"elm_city": "Music: \"Just Smile for the Heathens\" by Rauel Crespo",
	"mall": "Music: \"Beautiful Trade\" by Rauel Crespo",
	"city_hall": "Music: \"Flower in the Wrong Garden\" by Rauel Crespo",
	"beach": "Music: \"Aquarium Hell\" by Rauel Crespo",
	"castle": "Music: \"Sanctuary Closed\" by Rauel Crespo",
	"dudleytown": "Music: \"Bury the Bright One\" by Rauel Crespo",
	"jester": "Music: \"Where Is My Head\" by Rauel Crespo",
	"falcon": "Music: \"Paper Lies\" by Rauel Crespo",
	"i84": "Music: \"Tricks Are for Kids\" by Rauel Crespo",
	"swamp": "Music: \"Daemons\" by Rauel Crespo",
	"casino": "Music: \"Sparks for Stars\" by Rauel Crespo",
	"aquarium": "Music: \"Upgraded Kicks\" by Rauel Crespo",
	"wadsworth": "Music: \"Read Past Commas\" by Rauel Crespo",
	"berlin": "Music: \"You Gotta Believe\" by Rauel Crespo",
	"zenleaf": "Music: \"Small Things & Hard Lessons\" by Rauel Crespo",
	"hospital": "Music: \"They Didn't Come With Me\" by Rauel Crespo",
	"powder": "Music: \"Want You Toxic\" by Rauel Crespo",
	"silver": "Music: \"Life on Pause\" by Rauel Crespo",
	"kidd": "Music: \"Physics Won\" by Rauel Crespo",
	"pantheon": "Music: \"Hero in a Box\" by Rauel Crespo",
	"clinton": "Music: \"Salt & Honey\" by Rauel Crespo",
}
const BASE_DB := -4.0
const FADE_TIME := 1.2

## The track that's playing ("menu", "race" or "").
var current := ""
var player: AudioStreamPlayer
var _old: AudioStreamPlayer   # the track fading out
var _fade_tween: Tween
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
	_old = AudioStreamPlayer.new()
	_old.bus = "Music"
	add_child(_old)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "SFX"
	_ui.volume_db = -6.0
	add_child(_ui)
	_ui_move = load("res://assets/sfx/ui_move.wav")
	_ui_confirm = load("res://assets/sfx/ui_confirm.wav")


## Switch to a track ("menu" or "race"), crossfading from the old one.
func play_track(name: String) -> void:
	if name == current or not TRACKS.has(name):
		return
	# (MP3 or OGG: both loop. OGG files can carry their own loop point.)
	var stream := load(TRACKS[name]) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	current = name
	if _fade_tween:
		_fade_tween.kill()
	if _duck_tween:
		_duck_tween.kill()
	# The playing track moves to _old and fades out; the new one fades in.
	if player.playing:
		_old.stream = player.stream
		_old.volume_db = player.volume_db
		_old.play(player.get_playback_position())
	player.stream = stream
	player.volume_db = -40.0
	player.play()
	_fade_tween = create_tween().set_parallel()
	_fade_tween.tween_property(player, "volume_db", BASE_DB, FADE_TIME)
	if _old.playing:
		_fade_tween.tween_property(_old, "volume_db", -60.0, FADE_TIME)
		_fade_tween.chain().tween_callback(_old.stop)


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
