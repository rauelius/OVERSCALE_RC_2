extends StaticBody3D
## Connecticut Tour, Level 6 (Flurry Ridge): one breakable piece of the
## Frozen Basin's ice: a tile, a bridge, a large platform (the centre never
## goes). Built by tools/build_tour_powder_ridge.gd, run by
## powder_ridge_tour.gd (which picks the scripted collapses and wrecks cars
## that end up in the water).
##   Shots and blasts wear it down (battle_hit / battle_blast, like a
##   TourProp; machine-gun rounds count for less), hard landings too (the
##   level's script calls damage()). Cracks show at two thirds and at a
##   third of its health.
##   crack(): the warning: every crack shows, an orange glow pulses faster
##   and faster, a crack and a rumble, the piece trembles; `warn` seconds
##   later it sinks (down into the dark water and gone), and anything on it
##   goes in with it.

signal cracking(piece: Node, by: Node)
signal sunk(piece: Node, by: Node)

## "tile" / "bridge" / "large" / "center"
@export var kind := "tile"
@export var hp := 60.0
## The scripted collapse stage that takes it (2 to 4), 0 = never.
@export var stage := 0
## Goes in the Big Thaw.
@export var thaw := true
## Never goes (the central platform).
@export var permanent := false
## Its footprint (world x, z).
@export var rect := Rect2()

var state := 0                  # 0 solid, 1 cracking, 2 sinking, 3 gone
var by_who: Node
var _full := 60.0
var _warn := 0.0
var _t := 0.0
var _base_y := 0.0
var _warn_mi: MeshInstance3D
var _warn_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("battle_props")
	_full = maxf(hp, 0.01)
	_base_y = position.y
	_warn_mi = get_node_or_null("Warn") as MeshInstance3D
	if _warn_mi and _warn_mi.material_override is StandardMaterial3D:
		_warn_mat = (_warn_mi.material_override as StandardMaterial3D).duplicate()
		_warn_mi.material_override = _warn_mat
		_warn_mi.visible = false
	_show_cracks()
	set_physics_process(false)


func battle_hit(dmg: float, by: Node) -> void:
	damage(dmg * (1.0 if dmg >= 8.0 else 0.4), by)


func battle_blast(amount: float, by: Node) -> void:
	damage(amount, by)


func damage(amount: float, by: Node) -> void:
	if permanent or state != 0 or amount <= 0.0:
		return
	hp -= amount
	_show_cracks()
	if hp <= 0.0:
		crack(1.6, by)


func health_frac() -> float:
	return clampf(hp / _full, 0.0, 1.0)


func solid() -> bool:
	return state == 0


## The area it covers (for the basin's share of ice left).
func area() -> float:
	return rect.size.x * rect.size.y


func _show_cracks() -> void:
	var f := hp / _full
	var c1 := get_node_or_null("Cracks1") as Node3D
	if c1:
		c1.visible = f < 0.67 or state > 0
	var c2 := get_node_or_null("Cracks2") as Node3D
	if c2:
		c2.visible = f < 0.34 or state > 0


## The warning, then it sinks.
func crack(warn: float, by: Node = null) -> void:
	if permanent or state != 0:
		return
	state = 1
	by_who = by
	_warn = maxf(warn, 0.2)
	_t = 0.0
	_show_cracks()
	if _warn_mi:
		_warn_mi.visible = true
	set_physics_process(true)
	Weapons.play_at(get_parent(), global_position + Vector3.UP, "glass_crack", 3.0 if kind == "large" else -1.0)
	if kind != "tile":
		Weapons.play_at(get_parent(), global_position + Vector3.UP, "rumble", 0.0)
	cracking.emit(self, by)


func _physics_process(delta: float) -> void:
	_t += delta
	if state != 1:
		return
	var k := clampf(_t / _warn, 0.0, 1.0)
	if _warn_mat:
		_warn_mat.emission_energy_multiplier = 0.5 + (1.0 + k * 2.5) * (0.5 + 0.5 * sin(_t * (7.0 + k * 18.0)))
	position.y = _base_y + sin(_t * 41.0) * 0.02 * k
	if _t >= _warn:
		_sink()


func _sink() -> void:
	state = 2
	_t = 0.0
	position.y = _base_y
	set_physics_process(false)
	if _warn_mi:
		_warn_mi.visible = false
	var at := global_position
	var spray := Weapons.puffs(Color(0.85, 0.93, 1.0, 0.75), 40, 1.4, 1.2)
	spray.one_shot = true
	spray.explosiveness = 0.8
	spray.direction = Vector3.UP
	spray.spread = 50.0
	spray.initial_velocity_min = 3.0
	spray.initial_velocity_max = 7.0
	spray.gravity = Vector3(0, -6, 0)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(rect.size.x * 0.45, 0.2, rect.size.y * 0.45)
	get_parent().add_child(spray)
	spray.global_position = at + Vector3.UP * 0.3
	spray.emitting = true
	get_tree().create_timer(3.0, false).timeout.connect(spray.queue_free)
	Weapons.play_at(get_parent(), at + Vector3.UP, "splash", 2.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", _base_y - 3.2, 1.1)
	tw.tween_callback(_gone)
	sunk.emit(self, by_who)


func _gone() -> void:
	state = 3
	visible = false
	collision_layer = 0
	collision_mask = 0
