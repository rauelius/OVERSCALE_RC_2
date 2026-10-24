extends Node3D
## Basher Park (Oct 11, Rauel's kit sheet 3): a letter or laptop pickup's
## toy look. Put as a child of a StuntPickup (tools/basher_kit.gd does): once
## the pickup has made its own model (a plain label / boxes), this hides
## those and shows the kit's chunky S-C-A-L-E letter, or the laptop, as a
## sprite that turns to face you, in the model (so it bobs with it and goes
## when it's picked up). Without the texture the plain look stays.

const LETTER := "res://assets/textures/basher/bp_letter_%s.png"
const LAPTOP := "res://assets/textures/basher/bp_laptop.png"
## Height of the sprite (metres).
@export var letter_height := 2.4
@export var laptop_height := 2.2


func _ready() -> void:
	_restyle.call_deferred()


func _restyle() -> void:
	var p := get_parent()
	if p == null:
		return
	var model := p.get("_model") as Node3D
	var kind := str(p.get("kind"))
	# (Oct 24) The laptop: Rauel's Tripo model, turning, in place of the
	# picture.
	if kind == "laptop" and model and SpecialModels.is_tripo("laptop"):
		for c in model.get_children():
			if c is Node3D:
				(c as Node3D).visible = false
		var lap := SpecialModels.make("laptop", 1.5)
		lap.name = "KitLook"
		lap.position.y = 0.75
		model.add_child(lap)
		return
	var path := (LETTER % str(p.get("value"))) if kind == "letter" else LAPTOP
	if model == null or not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	for c in model.get_children():
		if c is Node3D:
			(c as Node3D).visible = false
	var s := Sprite3D.new()
	s.name = "KitLook"
	s.texture = tex
	var h := letter_height if kind == "letter" else laptop_height
	s.pixel_size = h / float(tex.get_height())
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.double_sided = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position.y = 1.35
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	model.add_child(s)
