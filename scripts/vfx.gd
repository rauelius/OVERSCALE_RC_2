class_name VFX
extends RefCounted
## Rauel's VFX sheets (Oct 11), cut into assets/vfx/ from his VFX Source
## Sheets: smoke and dust puffs, a spark streak, a star-ring flash, a 4x4
## explosion flipbook, boost flames / flame puffs / exhaust wisps, and six
## 4x4 shockwave-ring flipbooks (heavy impact, sonic pulse, hammer drop,
## neutral impact, electric surge, dust pressure; their painted checker
## background keyed out). Everything here frees itself when done and does
## nothing if the art is missing.

const DIR := "res://assets/vfx/"
const RINGS := ["heavy", "sonic", "hammer", "neutral", "electric", "dust"]

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var p := DIR + name + ".png"
		_cache[name] = load(p) if ResourceLoader.exists(p) else null
	return _cache[name]


## A camera-facing material for a sprite sheet (frames come from Sprite3D).
static func sprite_material(t: Texture2D, additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_receive_shadows = true
	return m


## Plays a 4x4 (or cols x rows) flipbook once at `pos`, `size` metres across.
static func flipbook(parent: Node, pos: Vector3, name: String, size: float, duration: float, additive := false, tint := Color.WHITE, cols := 4, rows := 4) -> Sprite3D:
	var t := tex(name)
	if t == null or parent == null:
		return null
	var s := Sprite3D.new()
	s.texture = t
	s.hframes = cols
	s.vframes = rows
	s.pixel_size = size / (float(t.get_width()) / cols)
	s.modulate = tint
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.material_override = sprite_material(t, additive)
	parent.add_child(s)
	s.global_position = pos
	var n := cols * rows
	var tw := s.create_tween()
	tw.tween_method(func(v: float): s.frame = mini(int(v), n - 1), 0.0, float(n), duration)
	tw.tween_callback(s.queue_free)
	return s


## A big explosion: the flipbook plus the star flash.
static func explosion(parent: Node, pos: Vector3, size: float) -> void:
	# (Oct 24: the toy explosion from Rauel's art pack 1; the old sheet is
	# kept as explosion_4x4.)
	flipbook(parent, pos + Vector3.UP * size * 0.25, "explosion_toy_4x4" if tex("explosion_toy_4x4") else "explosion_4x4", size * 1.7, 0.95)
	flash(parent, pos + Vector3.UP * size * 0.2, size * 1.3, Color(1, 0.9, 0.7), 0.22)


## The star-ring flash: pops up and fades (hits, pickups, sparks of light).
static func flash(parent: Node, pos: Vector3, size: float, tint := Color.WHITE, time := 0.25) -> void:
	var t := tex("star_flash")
	if t == null or parent == null:
		return
	var s := Sprite3D.new()
	s.texture = t
	s.pixel_size = size / float(t.get_width())
	s.modulate = tint
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.material_override = sprite_material(t, true)
	parent.add_child(s)
	s.global_position = pos
	s.scale = Vector3.ONE * 0.4
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * 1.15, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, time).set_delay(time * 0.35)
	tw.chain().tween_callback(s.queue_free)


## A shockwave ring (one of RINGS) spreading flat on the ground. The art
## is painted as an ellipse seen at an angle, so it's stretched back into a
## circle along the ground.
static func ring(parent: Node, pos: Vector3, kind: String, size: float, duration := 0.8) -> void:
	var s := flipbook(parent, pos + Vector3.UP * 0.12, "ring_%s_4x4" % kind, size, duration, kind in ["sonic", "electric"])
	if s == null:
		return
	(s.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	s.axis = Vector3.AXIS_Y
	s.scale = Vector3(1.0, 1.0, 1.75 if kind == "sonic" else 1.6)
