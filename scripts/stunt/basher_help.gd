class_name BasherHelp
extends Node
## (Nov 25, 2026, Rauel: "Hitting Pause should tell the player this. Goes for
## other stunts since a lot of these are vague.") Basher Park's help, in the
## Story, Career and Free Play (not Hang-Out or the tutorial):
## - The pause help (Q1-Q4): a panel on the left of the pause menu. Story:
##   who to find and where, or the running goal and its how-to. Career and
##   Free Play: the park's named gaps (landed ones marked), the selected
##   one's how-to; left / right picks another. The how-tos are in
##   assets/story/basher_gaps.json.
## - Spark Powers (Q9-Q20, Q30, Q33-Q34): "Spark Powers: On / Off", right
##   under Resume. It lasts until switched off, for this run only, costs
##   nothing. Story: the running goal's things (letters, objects, the gap's
##   take-off in orange and landing in green, with its name). Career:
##   everything still to find (letters, laptops, the hard drive, the five
##   objects). Free Play: letters and laptops. Each glows through walls with a
##   marker, faint from 150 m, full at 20 m.

const DATA := "res://assets/story/basher_gaps.json"
const FAR := 150.0
const NEAR := 20.0

static var spark_on := false
static var _gaps := {}
static var _sel := 0

var sm: Node
var _marks: Array = []      # pooled markers
var _zones: Array = []      # gap zone boxes (Story gap missions)
var _zone_for: Array = []
var _t := 0.0
var _list: Array = []        # Career / Free Play: the park's gap names
var _panel: Control
var _panel_owner: Node


static func gap_info(name_: String) -> Dictionary:
	if _gaps.is_empty():
		var t := FileAccess.get_file_as_string(DATA)
		var d = JSON.parse_string(t) if t != "" else null
		_gaps = d.get("gaps", {}) if d is Dictionary else {}
	for k in _gaps:
		if str(k).to_lower() == name_.to_lower():
			return _gaps[k]
	return {}


## A gap's take-off or landing zone, in the world.
static func zone_center(gap: Node, which: String) -> Vector3:
	var z := gap.get_node_or_null("TakeOff" if which == "takeoff" else "Landing") as Node3D
	return z.global_position if z else (gap as Node3D).global_position


static func zone_box(gap: Node, which: String) -> Array:
	var z := gap.get_node_or_null("TakeOff" if which == "takeoff" else "Landing") as Node3D
	if z == null:
		return []
	var size := Vector3(4, 3, 4)
	for c in z.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			size = ((c as CollisionShape3D).shape as BoxShape3D).size
	return [z.global_transform, size]


func _ready() -> void:
	spark_on = false   # (Q18: for the run only)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var names := {}
	for g in get_tree().get_nodes_in_group("stunt_gaps"):
		if sm.get_parent().is_ancestor_of(g):
			names[str(g.get("gap_name"))] = true
	_list = names.keys()
	_list.sort()
	_sel = clampi(_sel, 0, maxi(_list.size() - 1, 0))


func story() -> Node:
	return sm.get_node_or_null("BasherStoryPark") if sm else null


## The pause menu's extra: Spark Powers, right under Resume (Q17).
func pause_extra() -> Array:
	return ["Spark Powers: %s" % ("On" if spark_on else "Off"), func(): spark_on = not spark_on]


# ------------------------------------------------------------ the pause help
func add_panel(m: Node) -> void:
	_panel_owner = m
	_build_panel()


func _build_panel() -> void:
	if _panel and is_instance_valid(_panel):
		_panel.queue_free()
	if _panel_owner == null or not is_instance_valid(_panel_owner):
		return
	_panel = PRUI.panel(_panel_owner, Rect2(30, 210, 545, 600))
	_panel.name = "BasherHelpPanel"
	var col := VBoxContainer.new()
	col.position = Vector2(20, 14)
	col.size = Vector2(505, 570)
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)
	var st := story()
	if st and st.has_method("help") and not bool(st.get("in_comp")):
		var h: Dictionary = st.call("help")
		PRUI.label(col, str(h.title), 28, "heavy", PRUI.AMBER)
		for ln in h.lines:
			_wrap(col, str(ln), 21, Color.WHITE if not str(ln).begins_with("•") else Color(1, 1, 1, 0.85))
		_wrap(col, "Spark Powers (in this menu) lights up what you need, through walls.", 17, PRUI.DIM)
		return
	PRUI.label(col, "THIS PARK'S GAPS", 28, "heavy", PRUI.AMBER)
	if _list.is_empty():
		_wrap(col, "No named gaps here.", 21, Color.WHITE)
		return
	var landed: Array = sm.get("gaps") if sm else []
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.custom_minimum_size = Vector2(505, 0)
	col.add_child(row)
	for i in _list.size():
		var n := str(_list[i])
		var done := n.to_upper() in landed
		var c := PRUI.ORANGE if i == _sel else (PRUI.AMBER if done else Color(1, 1, 1, 0.7))
		PRUI.label(row, ("> " if i == _sel else "") + n + ("  (LANDED)" if done else ""), 19, "heavy" if i == _sel else "medium", c)
	var name_ := str(_list[_sel])
	var info := gap_info(name_)
	var g := _gap_node(name_)
	var pts := int(g.get("points")) if g else 0
	var secs := float(g.get("max_seconds")) if g else 3.0
	PRUI.label(col, "%s  ·  %s pts  ·  %.1f s from take-off" % [name_.to_upper(), StuntHUD._commas(pts), secs], 22, "heavy", Color.WHITE)
	for stp in info.get("how", []):
		_wrap(col, "• " + str(stp), 20, Color(1, 1, 1, 0.9))
	_wrap(col, "LEFT / RIGHT: another gap.   Spark Powers lights up what's left to find.", 16, PRUI.DIM)


func _wrap(parent: Node, text: String, size: int, color: Color) -> void:
	var l := PRUI.label(parent, text, size, "medium", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(505, 0)


func _gap_node(name_: String) -> Node:
	for g in get_tree().get_nodes_in_group("stunt_gaps"):
		if sm.get_parent().is_ancestor_of(g) and str(g.get("gap_name")) == name_:
			return g
	return null


func _input(event: InputEvent) -> void:
	if _panel == null or not is_instance_valid(_panel) or not _panel.is_visible_in_tree() or _list.is_empty():
		return
	var st := story()
	if st and not bool(st.get("in_comp")):
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_sel = posmod(_sel + (1 if event.is_action_pressed("ui_right") else -1), _list.size())
		_build_panel()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------ Spark Powers
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		_fade()
		return
	_t = 0.25
	var pts: Array = []
	var gaps: Array = []
	if spark_on and sm and sm.get("car"):
		var st := story()
		if st:
			pts = st.call("goal_points")
			gaps = st.call("mission_gaps")
		else:
			pts = _career_points()
	_place(pts)
	_place_zones(gaps)
	_fade()


## Career: letters, laptops, the hard drive and the five objects still to
## find; Free Play: letters and laptops.
func _career_points() -> Array:
	var out: Array = []
	var career := str(sm.get("mode")) == "career"
	for n in sm.get_parent().find_children("*", "StuntPickup", true, false):
		var pk := n as StuntPickup
		if pk.taken or not pk.visible:
			continue
		if pk.kind == "hard_drive" and not career:
			continue
		out.append(pk.global_position)
	if career:
		for n in get_tree().get_nodes_in_group("career_object"):
			if sm.get_parent().is_ancestor_of(n) and not bool(n.get("done")):
				out.append((n as Node3D).global_position)
	return out


func _mark_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.55, 0.12, 0.9)
	m.render_priority = 10
	return m


func _place(pts: Array) -> void:
	while _marks.size() < pts.size():
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()   # (4 sides, 2 rings: a diamond)
		sp.radial_segments = 4
		sp.rings = 2
		sp.radius = 0.6
		sp.height = 1.8
		mi.mesh = sp
		mi.material_override = _mark_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_marks.append(mi)
	for i in _marks.size():
		var mi: MeshInstance3D = _marks[i]
		mi.visible = i < pts.size()
		if mi.visible:
			mi.global_position = (pts[i] as Vector3) + Vector3(0, 2.6, 0)


func _place_zones(gaps: Array) -> void:
	var want: Array = []
	for g in gaps:
		want.append([g, "takeoff"])
		want.append([g, "landing"])
	while _zones.size() < want.size():
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = _mark_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 160
		l.pixel_size = 0.02
		l.outline_size = 30
		l.modulate = PRUI.ORANGE
		l.position.y = 3.0
		mi.add_child(l)
		_zones.append(mi)
	for i in _zones.size():
		var mi: MeshInstance3D = _zones[i]
		mi.visible = i < want.size()
		if not mi.visible:
			continue
		var b := zone_box(want[i][0], str(want[i][1]))
		if b.is_empty():
			mi.visible = false
			continue
		mi.global_transform = b[0]
		(mi.mesh as BoxMesh).size = b[1]
		var take := str(want[i][1]) == "takeoff"
		(mi.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.55, 0.12, 0.35) if take else Color(0.3, 1.0, 0.45, 0.35)
		var l := mi.get_child(0) as Label3D
		l.text = ("TAKE OFF: " + str(want[i][0].get("gap_name")).to_upper()) if take else "LAND HERE"
		l.modulate = PRUI.ORANGE if take else Color(0.4, 1.0, 0.5)


## Faint from 150 m, full at 20 m (Q16); bigger farther off so they read.
func _fade() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	for mi: MeshInstance3D in _marks:
		if not mi.visible:
			continue
		var d := cp.distance_to(mi.global_position)
		var a := clampf((FAR - d) / (FAR - NEAR), 0.0, 1.0)
		mi.visible = d < FAR
		(mi.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.25, 0.95, a)
		mi.scale = Vector3.ONE * maxf(1.0, d * 0.035)
		mi.rotate_y(0.04)
