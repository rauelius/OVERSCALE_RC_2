extends Control
## Plays the active story's queue (Oct 31: StoryRacing's, or StoryBattle's
## for BattlesVille): painted stills with text boxes (the
## speaker's face from their reaction art in the line's mood, their name,
## the line typed out), and title cards between them (a cup, a boss race,
## an unlock), some with a choice. Then the story's next().
##   A / Enter / click: the next line (or the whole line at once)
##   B / Esc: skip to the next card (the rest of these scenes; in the shared
##   opening, to the driver's intro)

const TYPE_SPEED := 55.0      # characters a second
const FADE := 0.35
const BOX := Rect2(40, 640, 1520, 196)
const FACE := Vector2(300, 208)
## Faces tinted for a speaker (Lord Shen: Shen's face in purple, as in the tour).
const TINTS := {"LORD SHEN": Color(0.8, 0.62, 1.0)}
## (Nov 8, Rauel) Speakers with no reaction art but a face of their own, cut
## from a story still (one picture for every mood). Rob-E: from r_mr_e_02.
## (Nov 10) Ernesto: from his approved head turnaround (Assets3
## overscale-rc/raw/story/new-faces/ernesto_viento/).
const STORY_FACES := {"ROB-E": "res://assets/story/faces/rob_e.jpg", "ERNESTO": "res://assets/story/faces/ernesto.jpg",
	# (Nov 24, Rauel Q16/Q21) The vignettes' OLD MAN: a crop of him from
	# pc_study_1 panel 3 (hat to newspaper), never Wilson's own face.
	"OLD MAN": "res://assets/story/faces/old_man.jpg"}
## (Nov 24, Rauel Q13/Q17-Q20) The pre-cup vignettes are 4-panel comic pages
## (3840 x 2160): only one panel ever shows, filling the screen (its art, no
## border), 3 lines each. At lines 4, 7 and 10: fade to black, switch panel,
## swipe back in (up, down, left, right or a star; random, never the same
## twice running). The page is never shown whole.
const PANEL_ART := [Rect2(32, 18, 1856, 1044), Rect2(1952, 18, 1856, 1044), Rect2(32, 1098, 1856, 1044), Rect2(1952, 1098, 1856, 1044)]
const PANEL_LINES := 3
const PANEL_FADE := 0.25
const PANEL_SWIPE := 0.45
var _page: Texture2D   # the comic page while a vignette plays (else null)
var _panel := 0
var _swipe: ColorRect
var _swipe_mode := -1
var _swipe_tween: Tween

var _items: Array = []
var _i := -1
var _lines: Array = []
var _li := 0
var _typing := false
var _shown := 0.0
var _still: TextureRect
var _old: TextureRect
var _box: Panel
var _face: TextureRect
var _face_frame: Panel
var _name: Panel
var _text: Label
var _card: Control
var _hints: HBoxContainer
var _lock := 0.0
## (Nov 6, Rauel's recordings) A text box's voice, when it's recorded:
## res://assets/sfx/voice/story/<scene id>_<NN>.ogg, NN = the box's number in
## that scene from 01 (every speaker counted). Missing: silent, as before.
## On the "Voice" bus (the Settings slider); the music dips while it plays.
const VOICE_DIR := "res://assets/sfx/voice/story/"
const VOICE_DUCK_DB := -8.0
const DUCK_HOLD := 0.4
var _duck_hold := 0.0
var _scene_id := ""
var _voice: AudioStreamPlayer
var _duck: AudioEffectAmplify


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.02, 0.02, 0.025)
	add_child(black)
	_old = _picture()
	_still = _picture()
	_swipe = ColorRect.new()
	_swipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_swipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/panel_swipe.gdshader")
	_swipe.material = sm
	_swipe.visible = false
	add_child(_swipe)
	_box = PRUI.panel(self, BOX, Color(0.04, 0.04, 0.05, 0.9), Color(1, 0.55, 0.15, 0.35))
	_text = PRUI.label(_box, "", 31, "medium", Color.WHITE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_face_frame = PRUI.panel(self, Rect2(BOX.position.x + 14, BOX.position.y - 70, FACE.x + 8, FACE.y + 8), Color(0.03, 0.03, 0.04, 1), PRUI.ORANGE)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_SCALE
	_face.position = Vector2(4, 4)
	_face.size = FACE
	_face_frame.add_child(_face)
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_hints = PRUI.hint_bar(self, [PRUI.A + ["Next"], PRUI.B + ["Skip"]])
	TourVoice.ensure_buses()
	_voice = AudioStreamPlayer.new()
	_voice.bus = TourVoice.BUS
	add_child(_voice)
	var mi := AudioServer.get_bus_index("Music")
	if mi >= 0:
		for i in AudioServer.get_bus_effect_count(mi):
			if AudioServer.get_bus_effect(mi, i).resource_name == TourVoice.DUCK_FX:
				_duck = AudioServer.get_bus_effect(mi, i) as AudioEffectAmplify
		if _duck == null:
			_duck = AudioEffectAmplify.new()
			_duck.resource_name = TourVoice.DUCK_FX
			AudioServer.add_bus_effect(mi, _duck)
	_items = (_story().get("queue") as Array).duplicate()
	var music := get_node_or_null("/root/Music")
	if music:
		# (Nov 12, Rauel: the menu's song under Ernesto's blessing "feels
		# grossly inappropriate": a story can name its own.)
		var track := ""
		if Cinematics.active:
			track = Cinematics.music()
		elif Finale.story:
			track = Finale.music()
		# (Nov 21, Rauel) Not the main menu's song: the scenes play their
		# characters' songs (scene_song, as each scene comes up); before the
		# first one, its song (or the mode's menu song).
		_fixed_track = track
		var first := ""
		for it in _items:
			if (it as Dictionary).has("scene"):
				var sid := str(it.scene)
				first = scene_song(sid, _story().call("scene", sid).get("lines", []))
				if first != "":
					break
		music.play_track(track if track != "" else (first if first != "" else mode_song(_story(), _items)))
	_next_item()


## (Nov 21, Rauel) Each character's (or crew's) song for their scenes, by the
## speaker's name. Chase and Vincenzo are also Samantha's Orangeside High
## crew: a scene with Samantha plays that crew's song.
const CINE_SONGS := {
	"ANTHONY": "cine_crowns", "VINCENZO": "cine_crowns",
	"LUCIUS": "cine_supersonic", "JOZI": "cine_supersonic",
	"SHEN": "cine_wreckage", "LORD SHEN": "cine_wreckage", "ELIZA": "cine_wreckage",
	"ERNESTO": "cine_house",
	"SAMANTHA": "cine_showing_up",
	"CHASE": "cine_study", "AMELIA": "cine_study", "TYRONE": "cine_study",
	"VICE DEAN": "cine_study", "WILSON": "cine_study", "GREY": "cine_study",
	"OLIVIA": "cine_olivia", "MR. E": "cine_reality", "ROB-E": "cine_reality",
	"NOAH": "cine_noah", "ST. GERMAIN": "cine_wisdom",
	"WINONA": "cine_grounds", "TABITHA": "cine_grounds",
	"T-HENNY": "cine_skill", "SNAKES": "cine_almost", "CASANDRA": "cine_sin",
}
## A driver's own scenes (r_<id>_.., r_end_<id>_.., r_boss_<id>_.., bv_ the
## same) play that driver's song, whoever else speaks.
const CINE_OWNERS := {
	"anthony": "cine_crowns", "vincenzo": "cine_crowns", "lucius_jozi": "cine_supersonic",
	"shen": "cine_wreckage", "eliza": "cine_wreckage", "samantha": "cine_showing_up",
	"chase_amelia": "cine_study", "chase": "cine_study", "amelia": "cine_study", "tyrone": "cine_study",
	"vice_dean": "cine_study", "wilson": "cine_study", "grey": "cine_study",
	"olivia": "cine_olivia", "mr_e": "cine_reality", "noah": "cine_noah",
	"stgermain": "cine_wisdom", "saint_germain": "cine_wisdom",
	"winona": "cine_grounds", "tabitha": "cine_grounds", "thenny": "cine_skill",
	"snakes": "cine_almost", "casandra": "cine_sin",
}
var _fixed_track := ""


## The song for a scene ("" = keep what's playing: no one with a song speaks).
## A tie keeps `playing` (the song already on).
static func scene_song(id: String, lines: Array, playing := "") -> String:
	# (Nov 25, Rauel Q17) The Basher Park Story's opening and pages: Basher
	# Park's theme, Concrete Combo.
	if id.begins_with("bp_") or id.begins_with("bpv_"):
		return "theme_basher"
	for pre in ["r_end_", "r_boss_", "bv_end_", "bv_", "r_"]:
		if id.begins_with(pre):
			var rest := id.trim_prefix(pre)
			var best := ""
			for who in CINE_OWNERS:
				if rest.begins_with(str(who) + "_") and str(who).length() > best.length():
					best = str(who)
			if best != "":
				return str(CINE_OWNERS[best])
			break
	var count := {}
	var order: Array = []
	for l in lines:
		var who := str((l as Array)[0])
		if who == "SAMANTHA":
			return "cine_showing_up"
		var song := str(CINE_SONGS.get(who, ""))
		if song == "":
			continue
		if not count.has(song):
			order.append(song)
		count[song] = int(count.get(song, 0)) + 1
	var pick := ""
	for song in order:
		if pick == "" or int(count[song]) > int(count[pick]) or (int(count[song]) == int(count[pick]) and song == playing):
			pick = song
	return pick


## (Nov 21) The mode's menu song for a story (a cinematic goes by its
## first scene's id: r_ Racing, bv_ BattlesVille, wb_ Wheel-Ball).
static func mode_song(story: Object, items: Array) -> String:
	if story == StoryBattle:
		return "theme_battlesville"
	if story == SocStory:
		return "theme_wheelball"
	if story == WinonaJoin:
		return "theme_lounge"
	if story == StoryRacing:
		return "theme_racing"
	if story == BasherStory:
		return "theme_basher"
	for it in items:
		var id := str((it as Dictionary).get("scene", ""))
		if id.begins_with("bv"):   # (bv_, bvg_)
			return "theme_battlesville"
		if id.begins_with("wb_"):
			return "theme_wheelball"
		if id.begins_with("winona"):
			return "theme_lounge"
		if id.begins_with("r_"):
			return "theme_racing"
	return "menu"


## Whose story is playing: BattlesVille's or Racing's (the same calls).
func _story() -> Object:
	if Cinematics.active:
		return Cinematics
	if Finale.story:
		return Finale
	if WinonaJoin.active:
		return WinonaJoin
	if StoryBattle.active:
		return StoryBattle
	if SocStory.active:
		return SocStory
	if BasherStory.active:
		return BasherStory   # (Nov 25: the Basher Park Story)
	return StoryRacing


func _picture() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# (Nov 17, Rauel: on the phone's wider screen the stills were cropped
	# top and bottom, cutting off heads) The whole picture, at full height;
	# a wider screen gets black bars at the sides. 16:9 screens look the same.
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _next_item() -> void:
	_i += 1
	for c in _card.get_children():
		c.queue_free()
	if _i >= _items.size():
		set_process_unhandled_input(false)
		_story().call("next")
		return
	var it: Dictionary = _items[_i]
	if it.has("scene"):
		_play_scene(str(it.scene))
	else:
		_play_card(it)


# ------------------------------------------------------------ scenes
func _play_scene(id: String) -> void:
	Cinematics.saw(id)   # (Nov 11: to watch again in Cinematics)
	var s: Dictionary = _story().call("scene", id)
	var tex: Texture2D = _story().call("still", id)
	_page = null
	_panel = 0
	if _swipe_tween:
		_swipe_tween.kill()
	_swipe.visible = false
	if (StoryRacing.is_comic(id) or BasherStory.is_page(id)) and tex != null:
		_page = tex
		_page_id = id
		tex = _panel_tex(0)   # (Q19: panel 1 fades in like any scene)

	# (Nov 1 fix: a title card dims the picture behind it; a scene after a
	# card stayed dimmed. Every scene shows at full brightness.)
	_still.modulate = Color(1, 1, 1, _still.modulate.a)
	if tex != _still.texture:
		_old.texture = _still.texture
		_old.modulate.a = 1.0
		_still.texture = tex
		_still.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(_still, "modulate:a", 1.0, FADE)
		tw.tween_property(_old, "modulate:a", 0.0, FADE)
	_still.visible = true
	_old.visible = true
	_lines = s.get("lines", [])
	_scene_id = id
	# (Nov 21, Rauel) The characters on screen: their song (a 2 s crossfade;
	# back to a song within 2 minutes picks up where it was).
	if _fixed_track == "":
		var music := get_node_or_null("/root/Music")
		var song := scene_song(id, _lines, str(music.current) if music else "")
		if song != "" and music:
			music.play_track(song)
	_li = -1
	_lock = FADE
	_next_line()


func _next_line() -> void:
	_li += 1
	_voice.stop()
	if _li >= _lines.size():
		_next_item()
		return
	# (Nov 25, Rauel Q13/Q14) The Basher pages split their lines their own
	# way (BasherStory.PANEL_STARTS); the others 3 a panel.
	if _page != null and BasherStory.PANEL_STARTS.has(_scene_id):
		var starts: Array = BasherStory.PANEL_STARTS[_scene_id]
		if starts.has(_li):
			_to_panel(starts.find(_li) + 1)
			return
	elif _page != null and _li > 0 and _li % PANEL_LINES == 0 and _li / PANEL_LINES < PANEL_ART.size():
		_to_panel(_li / PANEL_LINES)
		return
	_show_line()


## (Nov 28, Rauel Q26) Comic panels shown zoomed in on part of themselves
## (the file unchanged), as fractions of the panel (16:9 kept). The 4th
## panel of bvg_vientos_1: Shen isn't in that scene; zoomed so he falls off
## the right edge.
const PANEL_CROPS := {"bvg_vientos_1": {3: Rect2(0.0, 0.0, 0.77, 0.77)}}
var _page_id := ""


## The comic page's panel `k` (its art only) as the still.
func _panel_tex(k: int) -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = _page
	# (Nov 24) The panels are measured on the 3840-wide page; the Android
	# build's pages are smaller (1920 x 1080).
	var k_scale := _page.get_width() / 3840.0
	var r: Rect2 = PANEL_ART[k]
	var crop: Dictionary = PANEL_CROPS.get(_page_id, {})
	if crop.has(k):
		var c: Rect2 = crop[k]
		r = Rect2(r.position + c.position * r.size, c.size * r.size)
	at.region = Rect2(r.position * k_scale, r.size * k_scale)
	return at


## Fade to black, switch to panel `k` behind it, swipe it back in; the line
## starts as the swipe does.
func _to_panel(k: int) -> void:
	_panel = k
	_box.visible = false
	_face_frame.visible = false
	if _name:
		_name.visible = false
	var modes := [0, 1, 2, 3, 4]
	modes.erase(_swipe_mode)
	_swipe_mode = int(modes[randi() % modes.size()])
	var sm := _swipe.material as ShaderMaterial
	sm.set_shader_parameter("mode", _swipe_mode)
	sm.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	sm.set_shader_parameter("progress", 0.0)
	_swipe.modulate.a = 0.0
	_swipe.visible = true
	_lock = PANEL_FADE + 0.1
	if _swipe_tween:
		_swipe_tween.kill()
	_swipe_tween = create_tween()
	_swipe_tween.tween_property(_swipe, "modulate:a", 1.0, PANEL_FADE)
	_swipe_tween.tween_callback(func():
		_still.texture = _panel_tex(k)
		_old.texture = null
		_show_line())
	_swipe_tween.tween_method(func(v: float): sm.set_shader_parameter("progress", v), 0.0, 1.0, PANEL_SWIPE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swipe_tween.tween_callback(func(): _swipe.visible = false)


## For stills and tests: the swipe's mode and progress right now.
func swipe_state() -> Array:
	return [_swipe.visible, _swipe_mode, (_swipe.material as ShaderMaterial).get_shader_parameter("progress"), _panel]


func _show_line() -> void:
	if _name:
		_name.visible = true
	var vp := voice_path(_scene_id, _li)
	if ResourceLoader.exists(vp):
		_voice.stream = load(vp)
		_voice.play()
	var l: Array = _lines[_li]
	var who := str(l[0])
	var mood := str(l[1])
	var did := str(StoryRacing.SPEAKERS.get(who, ""))
	_box.visible = true
	var own := str(STORY_FACES.get(who, ""))
	var has_face := did != "" or (own != "" and ResourceLoader.exists(own))
	_face_frame.visible = has_face
	if did != "":
		var at := AtlasTexture.new()
		at.atlas = ReactionArt.sheet(mood)
		at.region = ReactionArt.portrait(did, mood)
		_face.texture = at
		_face.modulate = TINTS.get(who, Color.WHITE)
	elif has_face:
		_face.texture = load(own)
		_face.modulate = Color.WHITE
	var left := FACE.x + 40.0 if has_face else 28.0
	_text.position = Vector2(left, 14)
	_text.size = Vector2(BOX.size.x - left - 28, BOX.size.y - 28)
	_text.text = str(l[2])
	_text.visible_ratio = 0.0
	_shown = 0.0
	_typing = true
	if _name:
		_name.queue_free()
	var nm := who
	if StoryRacing.ROLES.has(who):
		nm = str(StoryRacing.ROLES[who]).to_upper()
	_name = PRUI.tab(self, nm, Vector2(BOX.position.x + left - 6, BOX.position.y - 30), 24)
	_name_card(_scene_id == str(BasherStory.NAME_CARD[0]) and _li == int(BasherStory.NAME_CARD[1]))


## (Nov 25, Rauel Q15) "Isn't that THE car?": a card with the player's driver
## (portrait and name) slides in at the top right for that line.
var _ncard: Control


func _name_card(on: bool) -> void:
	if _ncard:
		_ncard.queue_free()
		_ncard = null
	if not on:
		return
	var d := Roster.current()
	var id := str(d.id)
	_ncard = PRUI.panel(self, Rect2(1600, 60, 470, 150), Color(0.03, 0.03, 0.05, 0.92), PRUI.ORANGE)
	var frame := PRUI.panel(_ncard, Rect2(12, 12, 126, 126), Color(0, 0, 0, 0.5), PRUI.AMBER)
	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.position = Vector2(3, 3)
	face.size = Vector2(120, 120)
	var at := AtlasTexture.new()
	at.atlas = ReactionArt.sheet("happy")
	at.region = ReactionArt.portrait(id, "happy")
	face.texture = at
	frame.add_child(face)
	var top := PRUI.label(_ncard, "THE CAR FROM THE BIG RACE", 18, "heavy", PRUI.AMBER)
	top.position = Vector2(156, 22)
	top.size = Vector2(300, 26)
	var nm := PRUI.label(_ncard, Roster.full_name(d).to_upper(), 34, "display", Color.WHITE)
	nm.position = Vector2(156, 52)
	nm.size = Vector2(300, 80)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	create_tween().tween_property(_ncard, "position:x", 1100.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The recording for text box `index` (from 0) of scene `id`.
static func voice_path(id: String, index: int) -> String:
	return VOICE_DIR + "%s_%02d.ogg" % [id, index + 1]


func _process(delta: float) -> void:
	_lock = maxf(_lock - delta, 0.0)
	if _duck:
		# (Nov 22, Rauel) Held down DUCK_HOLD after a line, so quick lines
		# don't pump the music up and down.
		if _voice.playing:
			_duck_hold = DUCK_HOLD
		else:
			_duck_hold = maxf(_duck_hold - delta, 0.0)
		var down := _voice.playing or _duck_hold > 0.0
		_duck.volume_db = move_toward(_duck.volume_db, VOICE_DUCK_DB if down else 0.0, delta * 30.0)
	if _typing:
		_shown += TYPE_SPEED * delta
		var n := _text.text.length()
		_text.visible_characters = int(_shown)
		if _shown >= n:
			_typing = false
			_text.visible_ratio = 1.0


# ------------------------------------------------------------ cards
func _play_card(it: Dictionary) -> void:
	_lines = []
	_voice.stop()
	_box.visible = false
	_face_frame.visible = false
	if _name:
		_name.queue_free()
		_name = null
	# The last still stays behind the card, dimmed.
	var tw := create_tween()
	tw.tween_property(_still, "modulate", Color(0.25, 0.25, 0.28, 1.0), FADE)
	# (Dec 7) A card can have its own picture behind it, once delivered
	# ("picture": a res:// path; text only until the file exists).
	var pic_path := str(it.get("picture", ""))
	if pic_path != "" and ResourceLoader.exists(pic_path):
		var pic := TextureRect.new()
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = load(pic_path)
		_card.add_child(pic)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(dim)
	var t := PRUI.label(_card, str(it.card), 92, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 300)
	t.size = Vector2(1600, 110)
	var sub := PRUI.label(_card, str(it.get("sub", "")), 30, "medium", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(150, 420)
	sub.size = Vector2(1300, 90)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var choices: Array = it.get("choices", [])
	_lock = FADE
	if choices.is_empty():
		var go := PRUI.label(_card, "PRESS A TO CONTINUE  »", 30, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		go.position = Vector2(0, 560)
		go.size = Vector2(1600, 40)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_card.add_child(row)
	var first: Button
	for ch in choices:
		var b := PRUI.menu_button(row, str(ch[0]), 340.0)
		var token := str(ch[1])
		b.pressed.connect(func(): _choose(token))
		if first == null:
			first = b
	row.position = Vector2(800 - (choices.size() * 364 - 24) * 0.5, 560)
	first.grab_focus.call_deferred()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_card)


func _choose(token: String) -> void:
	set_process_unhandled_input(false)
	_story().call("next", token)


# ------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	var accept: bool = event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	var skip := event.is_action_pressed("ui_cancel")
	if not accept and not skip:
		return
	get_viewport().set_input_as_handled()
	var it: Dictionary = _items[_i] if _i >= 0 and _i < _items.size() else {}
	if it.has("choices") and not (it.choices as Array).is_empty():
		return   # (the card's buttons take it)
	if _lock > 0.0:
		return
	if skip:
		# The rest of these scenes: on to the next card (or the end). (Nov 9,
		# Rauel) Scenes marked as parts (the shared opening, then the
		# driver's intro): only the rest of this part.
		var part := str(it.get("part", ""))
		while _i + 1 < _items.size() and (_items[_i + 1] as Dictionary).has("scene") and str((_items[_i + 1] as Dictionary).get("part", "")) == part:
			_i += 1
		_next_item()
		return
	if it.has("card"):
		_next_item()
	elif _typing:
		_typing = false
		_text.visible_ratio = 1.0
	else:
		_next_line()


func _exit_tree() -> void:
	if _duck:
		_duck.volume_db = 0.0
