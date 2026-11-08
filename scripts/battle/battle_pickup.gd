class_name BattlePickup
extends Area3D
## A Battlesville pickup: health (+25), turbo (+40), a weapon crate (an ammo
## bundle of one weapon), special charge (+12.5: halved with the slower
## meter, Oct 13). The first car through takes
## it; it comes back after a while (a ring shows where).

@export_enum("health", "turbo", "weapon", "special") var kind := "weapon"
## A weapon crate's weapon ("" = a random one each time).
@export var weapon := ""

## (Oct 9, Rauel: more boxes, back quicker — these were 30 / 20 / 20 / 40.)
const RESPAWN := {"health": 16.0, "turbo": 10.0, "weapon": 8.0, "special": 22.0}
const COLORS := {"health": Color(0.3, 1.0, 0.4), "turbo": Color(0.3, 0.7, 1.0), "weapon": Color(1.0, 0.7, 0.15), "special": Color(0.85, 0.35, 1.0)}
const BUNDLE := {"missile": 3, "homing": 3, "mine": 2, "rear": 3}
## What a weapon crate holds, by chance (Oct 8, Rauel: "mostly mines";
## missiles and homing missiles much more often now).
const ODDS := {"missile": 0.42, "homing": 0.38, "rear": 0.12, "mine": 0.08}


static func roll_weapon() -> String:
	var r := randf()
	for w: String in ODDS:
		r -= float(ODDS[w])
		if r <= 0.0:
			return w
	return "missile"

var _model: Node3D
var _ring: MeshInstance3D
var _wait := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group("battle_pickups")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.8
	cs.shape = sh
	cs.position.y = 0.8
	add_child(cs)
	var col: Color = COLORS[kind]
	_model = Node3D.new()
	add_child(_model)
	var art := "res://assets/ui/battle/items/%s.png" % kind
	if ResourceLoader.exists(art):
		# Rauel's item art (Oct 11), facing the camera.
		var spr := Sprite3D.new()
		spr.texture = load(art)
		spr.pixel_size = 2.0 / 256.0      # two metres across
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.shaded = false
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		spr.position.y = 0.3
		_model.add_child(spr)
	else:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 1.1
		box.mesh = bm
		box.material_override = Weapons.lit(col, 0.4, 1.6)
		_model.add_child(box)
		var label := Label3D.new()
		label.text = {"health": "+", "turbo": "»", "weapon": "!", "special": "★"}[kind]
		label.font_size = 160
		label.pixel_size = 0.01
		label.outline_size = 24
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 1.2
		_model.add_child(label)
	_model.position.y = 1.0
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.3
	tm.outer_radius = 1.5
	_ring.mesh = tm
	_ring.material_override = Weapons.lit(col, 0.4, 1.0)
	_ring.position.y = 0.1
	add_child(_ring)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.0
	l.omni_range = 5.0
	l.position.y = 1.4
	add_child(l)
	body_entered.connect(_on_body)


func ready_now() -> bool:
	return _wait <= 0.0


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 1.5
	_model.position.y = 1.0 + sin(_t * 2.0) * 0.15
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_model.visible = true
			for b in get_overlapping_bodies():
				_on_body(b)


## (Online, Nov 8) Asked the host for it this long ago (a second's wait
## before asking again).
var _asked := 0.0


func _on_body(b: Node) -> void:
	if _wait > 0.0 or not (b is RCCar):
		return
	var car := b as RCCar
	var rig: Node = car.battle
	if rig == null or bool(rig.get("wrecked")) or not wants(car):
		return
	# Online (part 3b): the host decides who gets a crate, so every screen
	# has the same ones. Another computer's car asks from there; ours asks
	# the host (the host's own cars take it at once).
	if NetBattle.me:
		if car.net_puppet:
			return
		if Time.get_ticks_msec() / 1000.0 - _asked < 1.0:
			return
		_asked = Time.get_ticks_msec() / 1000.0
		NetBattle.me.ask_pickup(self, car)
		return
	take(car, roll_weapon() if kind == "weapon" else "")


## Would `car` take this now? (Not a full health or special meter.)
func wants(car: RCCar) -> bool:
	var rig: Node = car.battle
	match kind:
		"health":
			return float(rig.get("health")) < 100.0
		"special":
			return float(rig.get("special")) < 100.0
	return true


## `car` takes it (`w`: a weapon crate's weapon); it comes back after a
## while. Online, every computer calls this when the host says who got it;
## only the car's own computer gives it the goods.
func take(car: RCCar, w: String) -> void:
	var rig: Node = car.battle
	if not car.net_puppet:
		match kind:
			"health":
				rig.call("heal", 25.0)
			"turbo":
				car._set_boost(minf(car.boost + 40.0, 100.0))
			"weapon":
				# (Every crate rolls now; a crate's own weapon is ignored.)
				if w == "" or not BUNDLE.has(w):
					w = roll_weapon()
				rig.call("give_ammo", w, int(BUNDLE[w]))
				car.set_meta("last_pickup", w)
			"special":
				rig.call("add_special", 12.5)
		if rig.has_signal("picked_up"):
			rig.emit_signal("picked_up", kind)
	_wait = float(RESPAWN[kind])
	_asked = 0.0
	_model.visible = false
	Weapons.play_at(get_parent(), global_position, "item_pickup", -2.0)
	if get_meta("once", false):
		# (Dropped by something broken, Connecticut Tour: one-time.)
		queue_free()
