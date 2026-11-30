extends Node
## Connecticut Tour, Level 1: Merry Den Mall Rooftop (scene
## scenes/battle/tour/rooftop.tscn, built by tools/build_tour_rooftop.gd).
## The level's secrets and events; the TourDirector runs the fight and
## calls setup / on_start / checklist / on_won.
##   Rooftop Collapse: break the three marked structural supports and the
##     middle of the roof falls into the mall (Shen: "Attention shoppers.
##     The roof is now closing. Forever."): cars on it take a heavy hit and
##     go down with it; the two slabs end up ramps down into the mall and
##     back; the hoarding comes down and the mall's on show (RC racing one
##     side, Soc-Car the other). Achievement: Structural Damage.
##   The Square Sign: shoot the MERIDEN SQUARE sign till it breaks free;
##     it crashes off the HVAC lane, and the cabinet behind it has a hidden
##     full-health kit.
##   The Ventilation Run: down a skylight (or in at the concourse's north
##     end), up the duct: the secret ricochet missile.
##   After-Hours Shopping: three explosive hits on the dock's security
##     shutter; the corridor behind runs down into the mall, license plate
##     1/8 half way along. (The hoarding comes down too.)
##   The Forgotten Prototype: three battery packs (the elevator penthouse
##     roof, the loading dock, the mall) to the locked workshop in the
##     stairwell penthouse: Gunther Northman's Oh-Kei Truck, his after you
##     win the level.
## Also: cars running into the breakables (carts, box stacks, cones) break
## them (TourProp.battle_ram).

const ID := "rooftop"
## The arena's scale (the builder's K): the scene's layout is at 1 / k.
@export var k := 1.6

var director: TourDirector
var supports_left := 3
var collapsed := false
var batteries := 0
var workshop_open := false
var shutter_open := false
var sign_down := false
var plate_now := false
var _last_breaker: Node
var _prev_speed := {}
var _skylight_told := false


func setup(d: TourDirector) -> void:
	director = d
	for s in get_tree().get_nodes_in_group("tour_support"):
		(s as TourProp).broken.connect(_on_support)
	for s in get_tree().get_nodes_in_group("tour_skylight"):
		(s as TourProp).broken.connect(_on_skylight)
	for s in get_tree().get_nodes_in_group("tour_sign"):
		(s as TourProp).broken.connect(_on_sign)
	for s in get_tree().get_nodes_in_group("tour_shutter"):
		(s as TourProp).broken.connect(_on_shutter)
		(s as TourProp).hit.connect(func(p: TourProp, by: Node, _a: float):
			if not p.dead and by == director.mgr.player:
				director.mgr.hud.feed("THE SHUTTER'S GIVING: %d OF 3" % [3 - roundi(p.health_frac() * 3.0)], PRUI.AMBER))
	for it in get_tree().get_nodes_in_group("tour_items"):
		(it as TourItem).picked.connect(_on_item)
	_objectives()


func on_start() -> void:
	pass


func _objectives() -> void:
	var lines: Array[String] = []
	lines.append("ROOF COLLAPSED" if collapsed else "STRUCTURAL SUPPORTS  %d/3" % (3 - supports_left))
	if batteries > 0 or workshop_open:
		lines.append("WORKSHOP OPEN" if workshop_open else ("BATTERY PACKS  %d/3%s" % [batteries, "  → the workshop" if batteries >= 3 else ""]))
	if plate_now:
		lines.append("PLATE 1/8 FOUND")
	director.set_objectives(lines)


# ------------------------------------------------------------ every frame
func _physics_process(_delta: float) -> void:
	if director == null or director.mgr == null:
		return
	# Cars running into the breakables.
	for c in director.mgr.cars:
		if not is_instance_valid(c):
			continue
		var sp := maxf(float(_prev_speed.get(c, 0.0)), c.velocity.length())
		_prev_speed[c] = c.velocity.length()
		for i in c.get_slide_collision_count():
			var col := c.get_slide_collision(i).get_collider()
			if col is TourProp:
				(col as TourProp).battle_ram(c, sp)
	# The battery packs to the workshop.
	if batteries >= 3 and not workshop_open:
		var p := director.mgr.player.global_position / k
		if absf(p.x + 27.0) < 3.5 and absf(p.z + 33.8) < 3.0 and absf(p.y) < 2.0:
			_open_workshop()


# ------------------------------------------------------------ the collapse
func _on_support(_p: TourProp, by: Node) -> void:
	supports_left -= 1
	_last_breaker = by
	_objectives()
	if supports_left > 0:
		director.mgr.hud.feed("A SUPPORT'S DOWN: %d LEFT" % supports_left, PRUI.AMBER)
		return
	director.transmit("SHEN VIENTO", "Attention shoppers. The roof is now closing. Forever.", 5.0, "shen_rooftop_roof_01")
	director.mgr.hud.message("THE ROOF'S COMING DOWN!", "get clear of the middle", Color(1, 0.4, 0.2), 2.6)
	_rumble()
	get_tree().create_timer(3.0, false).timeout.connect(_collapse)


func _rumble() -> void:
	var hole := Rect2(-12, -17, 24, 13)
	var dust := Weapons.puffs(Color(0.65, 0.62, 0.58, 0.5), 60, 2.4, 1.6)
	dust.direction = Vector3.UP
	dust.gravity = Vector3(0, 0.6, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(hole.size.x * 0.5, 0.3, hole.size.y * 0.5) * k
	get_parent().add_child(dust)
	dust.global_position = Vector3(hole.get_center().x, 0.3, hole.get_center().y) * k
	dust.emitting = true
	get_tree().create_timer(6.0, false).timeout.connect(dust.queue_free)
	Weapons.play_at(get_parent(), dust.global_position, "hand_slam", 4.0)


func _collapse() -> void:
	if collapsed:
		return
	collapsed = true
	_objectives()
	var hole := Rect2(-12, -17, 24, 13)
	# Cars on it: a heavy hit (credited to whoever broke the last support).
	for c in director.mgr.cars:
		var p := c.global_position / k
		if hole.grow(0.5).has_point(Vector2(p.x, p.z)) and p.y > -3.0:
			BattleFX.hurt(c, 45.0, _last_breaker if _last_breaker != c else null, Vector3.UP * 3.0, "collapse")
	for s in get_tree().get_nodes_in_group("tour_collapse_slab"):
		var body := s as AnimatableBody3D
		var to: Transform3D = body.get_meta("ramp_xf")
		var tw := body.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(body, "transform", to, 1.0)
	BattleFX.boom(get_parent(), Vector3(0, -2.0, -10.5) * k, 9.0, Color(0.8, 0.7, 0.55))
	get_tree().create_timer(0.4, false).timeout.connect(func(): BattleFX.boom(get_parent(), Vector3(-6, -6.0, -13) * k, 7.0, Color(0.8, 0.7, 0.55)))
	get_tree().create_timer(1.05, false).timeout.connect(_collapsed)
	if CTTour.achieve("structural_damage"):
		director.toast("ACHIEVEMENT: STRUCTURAL DAMAGE", "the roof's in the mall")


func _collapsed() -> void:
	for s in get_tree().get_nodes_in_group("tour_collapse_slab"):
		var body := s as AnimatableBody3D
		body.collision_layer = 0
		body.visible = false
	for n in get_tree().get_nodes_in_group("tour_collapse_after"):
		(n as Node3D).visible = true
		if n is CollisionObject3D:
			(n as CollisionObject3D).collision_layer = 1
	BattleFX.boom(get_parent(), Vector3(0, -9.0, -10.5) * k, 10.0, Color(0.8, 0.7, 0.55))
	_hoarding_down()
	_open_nav("collapse")
	director.mgr.hud.feed("THE ROOF'S IN: RAMPS DOWN INTO THE MALL", PRUI.AMBER)


## The plywood along the concourse comes down (and the mall's on show).
func _hoarding_down() -> void:
	var t := 0.0
	for side in ["w", "e"]:
		for n in get_tree().get_nodes_in_group("tour_hoarding_" + side):
			t += 0.08
			if n is TourProp:
				get_tree().create_timer(t, false).timeout.connect(_smash_later.bind((n as TourProp).get_instance_id()))
			elif n is Node3D:
				(n as Node3D).visible = false


func _smash_later(id: int) -> void:
	var p := instance_from_id(id) as TourProp
	if p and not p.dead:
		p.smash(null)


## Opens a set of route points to the AI (the ramps, the dock corridor).
func _open_nav(set_name: String) -> void:
	for m in get_tree().get_nodes_in_group("tour_nav_later"):
		if str((m as Node).get_meta("tour_set", "")) == set_name:
			(m as Node).add_to_group("battle_nav")
	for c in director.mgr.cars:
		if is_instance_valid(c):
			var ai := c.get_node_or_null("BattleAI")
			if ai:
				ai.call("rebuild_nav")


# ------------------------------------------------------------ the secrets
func _on_skylight(_p: TourProp, by: Node) -> void:
	if not _skylight_told and by == director.mgr.player:
		_skylight_told = true
		director.toast("SKYLIGHT ALLEY", "a way down into the mall")


func _on_sign(p: TourProp, _by: Node) -> void:
	if sign_down:
		return
	sign_down = true
	p.collision_layer = 0
	# Off the lane and down onto the roof, face up.
	var to := p.transform
	to.basis = Basis(Vector3.RIGHT, PI * 0.5)
	to.origin = Vector3(p.position.x, 0.35, p.position.z + 1.2)
	var tw := p.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "transform", to, 1.2)
	tw.tween_callback(func():
		BattleFX.boom(get_parent(), p.global_position + Vector3(0, 0.5, 3.0 * k), 7.0, Color(0.9, 0.75, 0.5))
		for c in director.mgr.cars:
			var q := c.global_position / k
			if absf(q.x) < 9.5 and q.z > -40.0 and q.z < -34.0 and q.y < 3.0:
				BattleFX.hurt(c, 30.0, null, Vector3.UP * 4.0, "prop"))
	var lights := p.find_children("*", "OmniLight3D", true, false)
	for l in lights:
		(l as Light3D).light_energy = 0.0
	for n in get_tree().get_nodes_in_group("tour_sign_door"):
		(n as Node3D).visible = false
	for it in get_tree().get_nodes_in_group("tour_items"):
		if (it as TourItem).kind == "full_health":
			(it as TourItem).reveal()
	director.toast("THE SQUARE SIGN", "something behind it, up on the lane")


func _on_shutter(p: TourProp, _by: Node) -> void:
	if shutter_open:
		return
	shutter_open = true
	p.collision_layer = 0
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", p.position.y + 4.2, 1.2)
	for g in get_tree().get_nodes_in_group("tour_dock_gate"):
		var gate := g as StaticBody3D
		gate.collision_layer = 0
		var tg := gate.create_tween()
		tg.tween_property(gate, "position:y", gate.position.y + 7.2, 1.6)
	_hoarding_down()
	_open_nav("dock")
	director.toast("AFTER-HOURS SHOPPING", "the dock's open, down into the mall")


func _on_item(it: TourItem, _car: RCCar) -> void:
	match it.kind:
		"plate":
			plate_now = true
			var fresh := CTTour.find_secret(ID, "plate")
			director.toast("CONNECTICUT LICENSE PLATE 1/8", "" if fresh else "(you'd found this one)")
		"battery":
			batteries += 1
			director.toast("BATTERY PACK %d/3" % batteries, "take all three to the workshop: the stairwell penthouse" if batteries >= 3 else "")
		"ricochet":
			CTTour.find_secret(ID, "ventilation_run")
			director.toast("SECRET WEAPON: RICOCHET MISSILE", "it bounces off walls (B to fire)")
		"full_health":
			CTTour.find_secret(ID, "square_sign")
			director.toast("FULL HEALTH", "")
	_objectives()


func _open_workshop() -> void:
	workshop_open = true
	for n in get_tree().get_nodes_in_group("tour_workshop_door"):
		var d := n as Node3D
		var tw := d.create_tween()
		tw.tween_property(d, "position:y", d.position.y + 4.6, 1.2)
	for n in get_tree().get_nodes_in_group("tour_workshop_prize"):
		(n as Node3D).visible = true
	director.toast("THE FORGOTTEN PROTOTYPE" if CTTour.PROMISES else "BATTERY PACKS", "Gunther Northman's Oh-Kei Truck: yours if you win" if CTTour.PROMISES else "All three battery packs in.")
	_objectives()


# ------------------------------------------------------------ the end
func checklist() -> Array:
	var r := CTTour.record(ID)
	return [
		["Find the hidden license plate: 1/8", bool(r.get("plate", false))],
		["Recover all three battery packs: the Oh-Kei Truck" if CTTour.PROMISES else "Recover all three battery packs", workshop_open or CTTour.has_driver("gunther")],
		["Trigger the rooftop collapse: Structural Damage", CTTour.has_achievement("structural_damage")],
	]


## Called when the level's won: what it unlocks.
func on_won() -> Array:
	var out: Array = []
	if workshop_open:
		CTTour.find_secret(ID, "batteries")
		if CTTour.unlock_driver("gunther") and CTTour.PROMISES:
			out.append("UNLOCKED: GUNTHER NORTHMAN & THE OH-KEI TRUCK (coming in an update)")
	return out
