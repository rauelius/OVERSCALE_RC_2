@tool
class_name SignArt
extends Node3D
## (Nov 26, Rauel) A painted sign where the levels had plain 3D lettering:
## the art session's PNGs (assets/signs/<sign_id>.webp, see-through, the
## sign's own shape), as wide as the old lettering (`width`, in this node's
## space; the height follows the picture) and centred where it was
## (`center`). Lit by the level like the buildings around it (Q10).
## Two-sided signs show the sign the right way round from both sides (Q12).
## Neon signs (painted lit) glow; under a LapGlow (they light up on later
## laps) a dim "off" board stays in their place until they do (Q13).
## Built when it enters the tree (in the editor too); nothing extra is saved.

const ART := "res://assets/signs/%s.webp"
## The ids of the neon ones (painted lit).
const NEON := ["diner_open_24_hrs", "vacancy", "books_and_more", "gamezone", "game_over", "play",
	"star_high_score_star", "diner", "pretzels", "cinnamon_twist"]

@export var sign_id := "":
	set(v):
		sign_id = v
		if is_inside_tree():
			_build()
@export var width := 1.0:
	set(v):
		width = v
		if is_inside_tree():
			_build()
@export var center := Vector2.ZERO
## How far in front of its own origin the sign sits (on a board: just off
## the board's face, scripts/sign_boards.gd).
@export var depth := 0.0
## The old lettering's drawn box (position = its centre, size = its size),
## for fitting signs to boards.
@export var words := Rect2()
## 0 = fixed, 1 = always faces the camera, 2 = turns round its up axis only.
@export_enum("Off", "Enabled", "Y") var billboard := 0
@export var two_sided := true
## Hidden past this distance (0 = always drawn), like the lettering was.
@export var vis_end := 0.0

## Every sign's wording in the levels (normalised: see norm()) -> its id.
const IDS := "res://assets/signs/sign_ids.json"

static var _mats := {}
static var _ids := {}
var _parts: Array[Node] = []
## (Neon on a lap timer) its dim board, once made.
var off_board: Node3D


func _ready() -> void:
	_build()


func _exit_tree() -> void:
	for p in _parts:
		if is_instance_valid(p) and p.get_parent() != self:
			p.queue_free()


func is_neon() -> bool:
	return sign_id in NEON


## The sign's size in its own space (width, height).
func size() -> Vector2:
	var t := texture()
	if t == null:
		return Vector2(width, width * 0.3)
	return Vector2(width, width * float(t.get_height()) / float(maxi(t.get_width(), 1)))


func texture() -> Texture2D:
	var path := ART % sign_id
	return load(path) as Texture2D if sign_id != "" and ResourceLoader.exists(path) else null


func _build() -> void:
	for p in _parts:
		if is_instance_valid(p):
			p.queue_free()
	_parts.clear()
	var tex := texture()
	if tex == null:
		if sign_id != "":
			push_warning("SignArt: no art for '%s'" % sign_id)
		return
	var s := size()
	var q := QuadMesh.new()
	q.size = s
	var neon := is_neon()
	var front := _quad(q, material(sign_id, "neon" if neon else "lit", billboard))
	front.position = Vector3(center.x, center.y, depth)
	add_child(front, false, Node.INTERNAL_MODE_FRONT)
	_parts.append(front)
	if two_sided and billboard == 0:
		var back := _quad(q, front.material_override)
		back.rotation.y = PI
		back.position = Vector3(center.x, center.y, depth - 0.004)
		add_child(back, false, Node.INTERNAL_MODE_FRONT)
		_parts.append(back)
	# A neon sign that lights up on a later lap: its LapGlow hides it till
	# then, so a dim board takes its place (outside the LapGlow, a hair
	# behind, always there).
	if neon and not Engine.is_editor_hint() and get_parent() != null and get_parent().get_script() != null \
			and str(get_parent().get_script().resource_path).ends_with("lap_glow.gd"):
		_dim_board.call_deferred(q)


func _dim_board(q: QuadMesh) -> void:
	var host := get_parent().get_parent() if get_parent() else null
	if host == null or not is_inside_tree():
		return
	var off := Node3D.new()
	off.name = "SignOff_" + sign_id
	host.add_child(off)
	off_board = off
	off.global_transform = global_transform
	for side in ([0.0, PI] if two_sided and billboard == 0 else [0.0]):
		var m := _quad(q, material(sign_id, "off", billboard))
		m.rotation.y = side
		m.position = Vector3(center.x, center.y, depth - 0.008 if side == 0.0 else depth)
		off.add_child(m)
	_parts.append(off)


func _quad(q: QuadMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
		mi.visibility_range_end_margin = vis_end * 0.1
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return mi


## One material per sign and look, shared by every copy. Looks: "lit" (by
## the level), "neon" (glowing), "off" (a neon sign before it lights up).
static func material(id: String, look: String, bb := 0) -> StandardMaterial3D:
	var key := "%s|%s|%d" % [id, look, bb]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var tex := load(ART % id) as Texture2D
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.85
	if bb != 0:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if bb == 1 else BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
	match look:
		"neon":
			m.emission_enabled = true
			m.emission_texture = tex
			m.emission_energy_multiplier = 1.4
		"off":
			m.albedo_color = Color(0.32, 0.32, 0.36)
			m.roughness = 0.6
	_mats[key] = m
	return m


## The wording as the sign list has it: one line per row joined with " / ",
## runs of spaces as one, capitals.
static func norm(text: String) -> String:
	var t := text.strip_edges().replace("\n", " / ")
	while t.contains("  "):
		t = t.replace("  ", " ")
	return t.to_upper()


## The painted sign for `text`, or "" if there's none.
static func id_for(text: String) -> String:
	if _ids.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(IDS))
		_ids = d if d is Dictionary else {}
	return str(_ids.get(norm(text), ""))


## (For the level builders and code that makes signs.) The painted sign that
## replaces `l` (same name, place, size and draw distance), or null when its
## words aren't a sign, or it lies flat (painted on the ground: not a sign).
## `l` itself is left alone (the caller frees it).
static func from_label(l: Label3D) -> SignArt:
	var id := id_for(l.text)
	if id == "":
		return null
	var up := l.transform.basis.z.normalized()
	if absf(up.y) > 0.8:
		return null   # (facing the sky: a road marking)
	var font := l.font if l.font else ThemeDB.fallback_font
	var w := font.get_multiline_string_size(l.text, l.horizontal_alignment, -1, l.font_size).x * l.pixel_size
	var s := SignArt.new()
	s.name = l.name
	s.transform = l.transform
	s.sign_id = id
	s.width = maxf(w, 0.2)
	var cx := l.offset.x * l.pixel_size
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		cx += w * 0.5
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		cx -= w * 0.5
	s.center = Vector2(cx, l.offset.y * l.pixel_size)
	s.words = Rect2(s.center, Vector2(s.width, font.get_multiline_string_size(l.text, l.horizontal_alignment, -1, l.font_size).y * l.pixel_size))
	s.billboard = int(l.billboard)
	s.two_sided = l.double_sided
	s.vis_end = l.visibility_range_end
	s.visible = l.visible
	return s


## Swaps a label already in a tree for its painted sign (same parent, place
## and owner); returns the sign, or the label if it isn't one.
static func swap(l: Label3D) -> Node3D:
	var s := from_label(l)
	if s == null:
		return l
	var parent := l.get_parent()
	if parent != null:
		var at := l.get_index()
		var own := l.owner
		parent.remove_child(l)
		parent.add_child(s)
		parent.move_child(s, at)
		if own:
			s.owner = own
	l.free()
	return s


## (Level builders, just before saving.) Every 3D label under `root` whose
## words are a painted sign becomes that sign; labels with words in `drop`
## are taken out (redundant next to a painted start sign). Returns how many.
static func swap_all(root: Node, drop: Array = []) -> int:
	var n := 0
	for l in root.find_children("*", "Label3D", true, false):
		if norm((l as Label3D).text) in drop:
			l.get_parent().remove_child(l)
			l.free()
			n += 1
		elif swap(l as Label3D) is SignArt:
			n += 1
	return n


## The painted sign for a label not in a tree yet (the label's freed), or
## the label itself if it isn't a sign.
static func swap_free(l: Label3D) -> Node3D:
	var s := from_label(l)
	if s == null:
		return l
	l.free()
	return s
