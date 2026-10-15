extends "res://scripts/battle/trailer_park_fire.gd"
## Connecticut Tour, Groton Trailer Park: the arena's fires
## (scripts/battle/trailer_park_fire.gd, unchanged) with what the tour level
## needs on top:
##   fireproof cars (meta "fireproof": the Fireproof Shield) take no heat
##   douse(seconds): water (the pool's wave, Water Logged) puts it out for
##     a while; it comes back after (a temporary fire just goes out)
##   life > 0: a temporary fire (a broken grill, a propane blast, the
##     spreading fire): it burns that long, then dies down and is gone
##   tint: a coloured flame (the golden-C grills)
## The tour builder (tools/build_tour_trailer_park.gd) gives the arena's
## fires this script; the level's script spawns the temporary ones.

## Seconds it burns (0: always, the arena's own fires).
@export var life := 0.0
## A flame colour (alpha 0: the usual orange).
@export var tint := Color(0, 0, 0, 0)
## How far it spreads (the level's script reads it): 0 none, 1, 2.
@export var generation := 0

var doused_left := 0.0
var _age := 0.0
var _dying := false


func _ready() -> void:
	add_to_group("tp_fires")
	super._ready()
	if tint.a > 0.0:
		var ramp := Gradient.new()
		ramp.set_color(0, tint.lightened(0.6))
		ramp.set_color(1, Color(tint.r * 0.4, tint.g * 0.4, tint.b * 0.4, 0.0))
		ramp.add_point(0.35, Color(tint.r, tint.g, tint.b, 0.9))
		for p in _flames:
			p.color_ramp = ramp
		if _light:
			_light.light_color = tint


func is_burning() -> bool:
	return doused_left <= 0.0 and not _dying


## Water on it: out for `seconds` (a temporary fire is out for good).
func douse(seconds: float) -> void:
	if life > 0.0:
		_die()
		return
	doused_left = maxf(doused_left, seconds)
	_show(false)


func _show(on: bool) -> void:
	for p in _flames:
		p.emitting = on and kind != "lane"
	for p in _embers:
		p.emitting = on and kind != "lane"
	if _light:
		_light.visible = on
	if kind == "lane":
		# (the beds pick their state up again on the next tick)
		for i in _state.size():
			_state[i] = -1
		for m in _beds:
			m.emission_energy_multiplier = 0.05


func _die() -> void:
	if _dying:
		return
	_dying = true
	_show(false)
	get_tree().create_timer(1.6, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	if _dying:
		return
	if life > 0.0:
		_age += delta
		if _age >= life:
			_die()
			return
	if doused_left > 0.0:
		doused_left -= delta
		if doused_left <= 0.0:
			_show(true)
		return
	super._physics_process(delta)


## The heat, as the arena's, but not for a fireproof car.
func _hurt(delta: float) -> void:
	var inv := global_transform.affine_inverse()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		if not BattleFX.is_alive(c) or (c as Node).get_meta("fireproof", false):
			continue
		var k := _heat(inv * (c as Node3D).global_position)
		if k <= 0.0:
			continue
		var r: Node = (c as RCCar).battle
		if r:
			r.call("take_damage", dps * k * delta, r.get("last_hit_by"), Vector3.ZERO, "hazard")
