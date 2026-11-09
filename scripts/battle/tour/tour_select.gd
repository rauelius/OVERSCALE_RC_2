extends ModeSelect
## The Connecticut Tour's map (Battlesville → Connecticut Tour). (Nov 9,
## Rauel: "a panning shot of the map of CT with spots where the BattlesVille
## levels take place showing up on the map as selections. When selected we
## get the image for the level on the map with the Avatar (the sprite of the
## character jumping happy) going to the next location.")
## Rauel's painted map (assets/ui/battle/tour/ct_map.jpg) pans to the chosen
## spot; each level is a spot at its town (the stick or d-pad goes to the
## nearest spot that way), the chosen one shows the level's picture and logo
## pinned beside it, and your driver's pixel sprite hops along the road to
## it. A level opens when you beat the one before it. The panel: the level's
## numbers, the boss, what you've found there (the plate, the no-death
## paint). X: the difficulty. You drive the driver and car chosen before this.

const MAP := "res://assets/ui/battle/tour/ct_map.jpg"
## Each level's town on the map, as a fraction of the picture (Rauel's map
## has no names: placed by the real towns, against its river and coast).
const SPOTS := {
	"rooftop": Vector2(566, 404),          # Meriden, the mall
	"missile_site": Vector2(668, 328),     # Portland, Meshomasic forest
	"washington_park": Vector2(536, 398),  # Meriden, downtown
	"trailer_park": Vector2(838, 456),     # Groton
	"hartford": Vector2(578, 228),         # Hartford
	"powder_ridge": Vector2(598, 384),     # Middlefield
	"daffodil": Vector2(528, 366),         # Meriden, Hubbard Park
	"heitmann": Vector2(452, 508),         # West Haven
}
const SPOT_REF := Vector2(1280, 720)
## The map drawn this much bigger than the screen, so it can pan.
const ZOOM := 1.45
## Where the chosen spot sits on the screen (left of the panel).
const FOCUS := Vector2(560, 470)
const HOP := 0.2           # seconds a hop
const HOP_LEN := 70.0      # px a hop

var _world: Control
var _map_size := Vector2.ZERO
var _spots: Array[Button] = []
var _pin: Control
var _pin_pic: TextureRect
var _pin_logo: TextureRect
var _pin_tag: Label
var _avatar: PixelActor
var _at := -1                  # the spot the avatar stands on
var _pan: Tween
var _walk: Tween
var _pin_tw: Tween
var _opening := true


func setup() -> void:
	title = "CONNECTICUT TOUR"
	tagline = "CONNECTICUT TOUR  ·  EIGHT BATTLEGROUNDS. ONE CHAMPION. THE KEYS TO THE KINGDOM."
	art = "battle"
	music_key = "bv_menu"
	hints = [PRUI.A + ["Fight"], PRUI.X + ["Difficulty"], PRUI.B + ["Back"]]
	CTTour.stop()
	for i in CTTour.LEVELS.size():
		var l: Dictionary = CTTour.LEVELS[i]
		var r := CTTour.record(str(l.id))
		var lines: Array[String] = []
		lines.append("%s  ·  %d opponents (%d at the start, %d at once)%s" % [str(l.difficulty), int(l.total), int(l.start), int(l.max_active),
			("  ·  boss: %s" % str(CTTour.BOSSES[l.boss].name)) if str(l.boss) != "" else ""])
		var done: Array[String] = []
		if bool(r.get("done", false)):
			var bt := float(r.get("best_time", 0.0))
			done.append("BEATEN (best %d:%02d)" % [int(bt) / 60, int(bt) % 60])
		if bool(r.get("plate", false)):
			done.append("PLATE %d/8 FOUND" % (i + 1))
		if bool(r.get("no_death", false)):
			done.append("%s PAINT" % str(CTTour.PAINTS[l.paint].name).to_upper())
		lines.append("   ".join(done) if not done.is_empty() else "Not beaten yet.")
		if str(l.get("tour_scene", "")) == "" or not ResourceLoader.exists(str(l.tour_scene)):
			lines.append("Its secrets and events are on the way; for now it's the arena as it is.")
		entries.append({"id": l.id, "name": l.name, "sub": "Level %d  ·  \"%s\"  ·  %s" % [i + 1, str(l.title), str(l.get("place", ""))], "scene": CTTour.scene_of(i), "info": "\n".join(lines), "done": bool(r.get("done", false))})


## Open in the menu: won your way to it, or Rauel's developer build (Oct 29:
## "I should have EVERYTHING unlocked when I run this in GODOT"). The save
## itself still keeps the real progress.
func _open(index: int) -> bool:
	return Edition.is_dev() or CTTour.is_unlocked(index)


func is_locked(index: int) -> bool:
	return not _open(index) or super.is_locked(index)


func lock_text(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "FULL GAME"   # (Nov 9: the Demo's three levels)
	return "LOCKED" if not _open(index) else super.lock_text(index)


func lock_info(index: int) -> String:
	if not Edition.level_in_demo(art, str(entries[index].id)):
		return "In the full game."
	if not _open(index):
		return "Beat %s to open this one." % str(CTTour.LEVELS[maxi(index - 1, 0)].name)
	return super.lock_info(index)


func extra_text() -> String:
	return "DIFFICULTY: %s   (X)   ·   PLATES %d/8" % [CTTour.difficulty().to_upper(), CTTour.plates()]


func extra_input(event: InputEvent) -> bool:
	if event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		var i := CTTour.DIFFICULTIES.find(CTTour.difficulty())
		CTTour.set_difficulty(CTTour.DIFFICULTIES[(i + 1) % CTTour.DIFFICULTIES.size()])
		return true
	return false


func start(index: int) -> void:
	CTTour.begin(index)
	get_tree().change_scene_to_file(CTTour.scene_of(index))


# ---------------------------------------------------------------- the map

func _ready() -> void:
	setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.035, 0.035, 0.045)
	add_child(black)
	# The map, bigger than the screen, in a layer that pans.
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world)
	var tex: Texture2D = load(MAP)
	var screen := Vector2(1600, 900)
	var cover := maxf(screen.x / tex.get_width(), screen.y / tex.get_height())
	_map_size = Vector2(tex.get_width(), tex.get_height()) * cover * ZOOM
	var map := TextureRect.new()
	map.texture = tex
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	map.size = _map_size
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(map)
	_build_route()
	for i in entries.size():
		_spots.append(_make_spot(i))
	_link_spots()
	_build_pin()
	_avatar = PixelActor.new()
	_avatar.pixel_scale = 1
	_avatar.size = Vector2(112, 112)
	_world.add_child(_avatar)
	_avatar.set_driver(str(Roster.current().get("id", "")))
	# The edges darkened so the header, panel and hints read over the map.
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _map_shade()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_build_header()
	_build_detail()
	_logo.visible = false   # (the logo's on the map, by the picture)
	PRUI.hint_bar(self, hints)
	_selected = clampi(int(_last.get(art, 0)), 0, maxi(entries.size() - 1, 0))
	if not is_built(_selected):
		for i in entries.size():
			if is_built(i):
				_selected = i
				break
	refresh_extra()
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music_key)
		music.add_menu_sounds(self)
	# The opening: the view sweeps down the map from the north, then
	# settles on your spot, where your driver waves.
	_place_avatar(_selected)
	_world.position = _pan_for(_selected) + Vector2(0, 420)
	_world.position = _clamp_pan(_world.position)
	if not _spots.is_empty():
		_spots[_selected].grab_focus()
		_show(_selected)
	_opening = false
	_pan_to(_selected, 1.6)
	_avatar.play_then("victory_2", "idle")


## A spot's place on the map layer.
func _spot_pos(index: int) -> Vector2:
	var f: Vector2 = SPOTS.get(str(entries[index].id), Vector2(640, 360))
	return f / SPOT_REF * _map_size


## The map's position that puts the spot at FOCUS on the screen.
func _pan_for(index: int) -> Vector2:
	return _clamp_pan(FOCUS - _spot_pos(index))


func _clamp_pan(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 1600.0 - _map_size.x, 0.0), clampf(p.y, 900.0 - _map_size.y, 0.0))


func _pan_to(index: int, seconds := 0.6) -> void:
	if _pan:
		_pan.kill()
	_pan = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan.tween_property(_world, "position", _pan_for(index), seconds)


## The road between the levels, in order: dotted, brighter where you've won.
func _build_route() -> void:
	for i in range(1, entries.size()):
		var a := _spot_pos(i - 1)
		var b := _spot_pos(i)
		var won := bool(entries[i - 1].get("done", false))
		var n := maxi(int(a.distance_to(b) / 14.0), 2)
		for k in range(1, n):
			var dot := ColorRect.new()
			dot.size = Vector2(5, 5)
			dot.position = a.lerp(b, float(k) / n) - dot.size * 0.5
			dot.color = Color(1.0, 0.75, 0.25, 0.9) if won else Color(1, 1, 1, 0.45)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_world.add_child(dot)


func _make_spot(index: int) -> Button:
	var b := Button.new()
	var r := 22.0
	b.size = Vector2(r * 2, r * 2)
	b.position = _spot_pos(index) - b.size * 0.5
	b.focus_mode = Control.FOCUS_ALL
	var built := is_built(index)
	var fill := PRUI.ORANGE if built else Color(0.25, 0.25, 0.28)
	if bool(entries[index].get("done", false)):
		fill = Color(0.2, 0.62, 0.3)
	var normal := PRUI.box(fill, Color(1, 1, 1, 0.85), 3, 0.0, int(r))
	var focus := PRUI.box(fill.lightened(0.25), PRUI.AMBER, 5, 0.0, int(r))
	focus.expand_margin_left = 6
	focus.expand_margin_right = 6
	focus.expand_margin_top = 6
	focus.expand_margin_bottom = 6
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("focus", focus)
	_world.add_child(b)
	var num := PRUI.label(b, str(index + 1), 24, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	num.size = b.size
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not built:
		num.modulate = Color(1, 1, 1, 0.55)
	b.pressed.connect(func(): _try_start(index))
	b.focus_entered.connect(func(): _show(index))
	return b


## The stick and d-pad: to the nearest spot that way (more off to the side
## counts as farther); none that way stays put.
func _link_spots() -> void:
	var dirs := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "top": Vector2.UP, "bottom": Vector2.DOWN}
	for i in _spots.size():
		for side: String in dirs:
			var d: Vector2 = dirs[side]
			var best := -1
			var best_score := INF
			for j in _spots.size():
				if j == i:
					continue
				var v := _spot_pos(j) - _spot_pos(i)
				var along := v.dot(d)
				if along <= 0.0:
					continue
				var across := absf(v.cross(d))
				if across > along * 1.1:
					continue
				var score := along + across * 2.0
				if score < best_score:
					best_score = score
					best = j
			var path := _spots[i].get_path_to(_spots[best if best >= 0 else i])
			_spots[i].set("focus_neighbor_" + side, path)
		_spots[i].focus_next = _spots[i].get_path_to(_spots[(i + 1) % _spots.size()])
		_spots[i].focus_previous = _spots[i].get_path_to(_spots[(i - 1 + _spots.size()) % _spots.size()])


## The chosen level's picture and logo, pinned beside its spot.
func _build_pin() -> void:
	_pin = Panel.new()
	_pin.size = Vector2(336, 196)
	_pin.add_theme_stylebox_override("panel", PRUI.box(Color(0.05, 0.05, 0.06, 0.92), PRUI.AMBER, 3, 0.0, 8))
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.pivot_offset = Vector2(0, _pin.size.y)
	_world.add_child(_pin)
	_pin_pic = TextureRect.new()
	_pin_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pin_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pin_pic.position = Vector2(6, 6)
	_pin_pic.size = _pin.size - Vector2(12, 12)
	_pin_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.add_child(_pin_pic)
	_pin_logo = TextureRect.new()
	_pin_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pin_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pin_logo.position = Vector2(20, 64)
	_pin_logo.size = Vector2(296, 120)
	_pin_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.add_child(_pin_logo)
	_pin_tag = PRUI.label(_pin, "", 16, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_pin_tag.position = Vector2(6, 12)
	_pin_tag.size = Vector2(_pin.size.x - 12, 24)


func _show(index: int) -> void:
	var e: Dictionary = entries[index]
	var built := is_built(index)
	_name.text = str(e.name).to_upper()
	_sub.text = str(e.get("sub", ""))
	_info.text = str(e.get("info", "")) if built else (lock_info(index) if is_locked(index) else "In the works.")
	_count.text = "%d OF %d" % [index + 1, entries.size()]
	_go.text = "PRESS A TO START  »" if built else (("IN THE FULL GAME" if lock_text(index) == "FULL GAME" else lock_text(index)) if is_locked(index) else "COMING SOON")
	# The picture pops up beside the spot (to its upper right, or left
	# near the map's east edge).
	_pin_pic.texture = thumb_of(str(e.id))
	_pin_pic.modulate = Color.WHITE if built else Color(0.35, 0.35, 0.4)
	_pin_logo.texture = logo_of(str(e.id))
	_pin_logo.modulate = Color.WHITE if built else Color(0.6, 0.6, 0.65)
	_pin_tag.text = "" if built else (lock_text(index) if is_locked(index) else "COMING SOON")
	var sp := _spot_pos(index)
	var right := sp.x + 40.0 + _pin.size.x < _map_size.x - 40.0
	_pin.position = Vector2(sp.x + 36.0 if right else sp.x - 36.0 - _pin.size.x, sp.y - 40.0 - _pin.size.y)
	_pin.pivot_offset = Vector2(0.0 if right else _pin.size.x, _pin.size.y)
	if _pin_tw:
		_pin_tw.kill()
	_pin.scale = Vector2(0.6, 0.6)
	_pin.modulate.a = 0.0
	_pin_tw = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pin_tw.tween_property(_pin, "scale", Vector2.ONE, 0.25)
	_pin_tw.tween_property(_pin, "modulate:a", 1.0, 0.15)
	if _selected != index or _at < 0:
		_selected = index
		if not _opening:
			_pan_to(index)
			_hop_to(index)
	_selected = index


## The avatar's box: feet on the spot's top edge (standing on the marker).
func _avatar_pos(index: int) -> Vector2:
	return _spot_pos(index) - Vector2(56, 104)


func _place_avatar(index: int) -> void:
	_at = index
	_avatar.position = _avatar_pos(index)


## Hops along the straight road to the new spot, jumping happily, then a
## little cheer on arrival.
func _hop_to(index: int) -> void:
	if _walk:
		_walk.kill()
	var from := _avatar.position
	var to := _avatar_pos(index)
	_at = index
	var hops := clampi(int(ceil(from.distance_to(to) / HOP_LEN)), 1, 8)
	_avatar.flip = to.x < from.x
	_avatar.play("jump")
	_walk = create_tween()
	for h in hops:
		var a := from.lerp(to, float(h) / hops)
		var b := from.lerp(to, float(h + 1) / hops)
		_walk.tween_method(func(t: float): _avatar.position = a.lerp(b, t) + Vector2(0, -26.0 * sin(t * PI)), 0.0, 1.0, HOP)
	_walk.tween_callback(func(): _avatar.play_then("victory_2", "idle"))


func _map_shade() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float r = smoothstep(0.62, 1.0, UV.x) * 0.55;
	float b = smoothstep(0.82, 1.0, UV.y) * 0.6;
	float t = smoothstep(0.15, 0.0, UV.y) * 0.75;
	COLOR = vec4(0.02, 0.02, 0.03, clamp(max(max(r, b), t), 0.0, 0.9));
}
"""
	m.shader = sh
	return m
