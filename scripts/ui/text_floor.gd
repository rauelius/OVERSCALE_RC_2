class_name TextFloor
extends RefCounted
## (Nov 24, Rauel) Readable menus on a 5.5" phone. On Android (and on PC with
## `-- --phone-text`, for checking), menu and story text is at least MIN in
## the 1600x900 layout (about 2 mm tall on a 5.5" phone).
## - Text in containers (lists, columns, rows) just grows; the layout makes
##   room. A one-line label wider than a box it can't grow out of shrinks to
##   fit, never below FLOOR.
## - Text at fixed spots (cards, stat rows, info panels) grows as far as it
##   can without running into the text beside it or out of its card: there
##   it may stay smaller, down to its PC size (Rauel's correction to Q18).
## The in-race HUDs keep their sizes (their pause and results panels, marked
## "text_floor_menu", grow). The PC is unchanged.

const MIN := 28
const FLOOR := 24
## The in-race HUDs: their text keeps its size.
const HUD_SCRIPTS := ["hud.gd", "race_hud.gd", "battle_hud.gd", "battle_face_hud.gd", "rhythm_hud.gd",
	"soc_hud.gd", "stunt_hud.gd", "boost_hud.gd", "character_reaction_hud.gd", "perf_overlay.gd"]

static var _on := false
static var _pending := {}


static func wanted() -> bool:
	return OS.has_feature("mobile") or "--phone-text" in OS.get_cmdline_user_args()


## Settings calls this once at start.
static func install(tree: SceneTree) -> void:
	if _on or not wanted():
		return
	_on = true
	tree.node_added.connect(func(n: Node):
		if n is Label or n is Button or n is RichTextLabel or n is LineEdit:
			_raise.call_deferred(n))


static func _font_key(c: Control) -> String:
	return "normal_font_size" if c is RichTextLabel else "font_size"


static func _raise(node) -> void:
	if not is_instance_valid(node) or not (node as Control).is_inside_tree():
		return
	var c := node as Control
	if c.has_meta("tf_size") or in_hud(c):
		return
	var key := _font_key(c)
	var s := c.get_theme_font_size(key)
	if s >= MIN:
		return
	c.set_meta("tf_size", s)
	if c is RichTextLabel:
		for k in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
			if c.get_theme_font_size(k) < MIN:
				c.add_theme_font_size_override(k, MIN)
		return
	var p := c.get_parent()
	# (Scrolling text boxes, ScrollText, scroll when the text is longer: their
	# text just grows, like text in a container.)
	if c is Label and not (p is Container) and not (p is ScrollText):
		# A fixed spot: settled with the text around it.
		(c as Label).resized.connect(_queue.bind(p))
		_queue(p)
		return
	c.add_theme_font_size_override(key, MIN)
	if c is Label:
		(c as Label).resized.connect(_fit.bind(c))
		_fit.call_deferred(c)


## A one-line label in a container, wider than its box: shrink toward FLOOR.
static func _fit(node) -> void:
	if not is_instance_valid(node):
		return
	var l := node as Label
	if not l.is_inside_tree() or l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return
	var w := l.size.x
	if w <= 1.0:
		return
	var want := MIN
	while want > FLOOR and _width(l, want) > w + 0.5:
		want -= 1
	if want != l.get_theme_font_size(&"font_size"):
		l.add_theme_font_size_override(&"font_size", want)


static func _queue(p) -> void:
	if not is_instance_valid(p) or _pending.has(p) or not (p as Node).is_inside_tree():
		return
	_pending[p] = true
	# After the next layout pass, so the card's own size is known.
	(p as Node).get_tree().process_frame.connect(func(): _settle(p), CONNECT_ONE_SHOT)
	if p is Control and not (p as Node).has_meta("tf_watch"):
		(p as Node).set_meta("tf_watch", true)
		(p as Control).resized.connect(_queue.bind(p))


static func _width(l: Label, size: int) -> float:
	var w := 0.0
	for line in l.text.split("\n"):
		w = maxf(w, l.get_theme_font(&"font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return w


## Where `l`'s text sits at font `size` (in its parent's space).
static func _rect(l: Label, size: int) -> Rect2:
	var f := l.get_theme_font(&"font")
	var lines := maxi(l.text.split("\n").size(), 1)
	var w := _width(l, size)
	var h := f.get_height(size) * lines
	var r := Rect2(l.position, Vector2(maxf(w, 1.0), h))
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.size.x > 1.0:
		var m := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, size)
		r.size = Vector2(l.size.x, m.y)
	elif l.size.x > w:
		match l.horizontal_alignment:
			HORIZONTAL_ALIGNMENT_RIGHT:
				r.position.x += l.size.x - w
			HORIZONTAL_ALIGNMENT_CENTER:
				r.position.x += (l.size.x - w) * 0.5
	return r


## The fixed-spot labels of one parent: all up to MIN, then any that run
## into each other (and didn't at their PC sizes) or out of the parent step
## back down, toward their PC sizes.
static func _settle(p) -> void:
	_pending.erase(p)
	if not is_instance_valid(p) or not (p as Node).is_inside_tree():
		return
	var labels: Array[Label] = []   # (grown here)
	var others: Array[Label] = []   # (the rest beside them, as they are)
	var boxes: Array[Rect2] = []    # (text boxes beside them: scrolling text, lists)
	for c in (p as Node).get_children():
		if c is Label and (c as Label).text.strip_edges() != "":
			if c.has_meta("tf_size"):
				labels.append(c)
			else:
				others.append(c)
		elif c is Control and (c as Control).visible and _has_text(c):
			boxes.append(Rect2((c as Control).position, (c as Control).size))
	if labels.is_empty():
		return
	var sizes := {}
	var pc := {}
	for l in labels:
		sizes[l] = MIN
		pc[l] = int(l.get_meta("tf_size"))
	for o in others:
		sizes[o] = o.get_theme_font_size(&"font_size")
		pc[o] = sizes[o]
	var everyone: Array[Label] = labels + others
	var bound := Rect2()
	if p is Control:
		var ps := (p as Control).size
		if ps.x <= 1.0:
			ps = (p as Control).custom_minimum_size
		if ps.x > 1.0 and ps.y > 1.0:
			bound = Rect2(Vector2.ZERO, ps).grow(1.0)
	for _pass in 40:
		var changed := false
		for a in labels:
			if sizes[a] <= pc[a]:
				continue
			var ra := _rect(a, sizes[a])
			# Out of its card: only further out than on PC counts.
			var shrink := bound.size.x > 1.0 and _outside(ra, bound) > _outside(_rect(a, pc[a]), bound) + 1.0
			if not shrink:
				for b in everyone:
					if b == a:
						continue
					# Only more overlap than on PC counts (some text touches by design).
					if _overlap(ra, _rect(b, sizes[b])) > _overlap(_rect(a, pc[a]), _rect(b, pc[b])) + 1.0:
						shrink = true
						break
			if not shrink:
				for bx in boxes:
					if _overlap(ra, bx) > _overlap(_rect(a, pc[a]), bx) + 1.0:
						shrink = true
						break
			if shrink:
				sizes[a] -= 1
				changed = true
		if not changed:
			break
	for l in labels:
		if l.get_theme_font_size(&"font_size") != sizes[l]:
			l.add_theme_font_size_override(&"font_size", sizes[l])


static func _has_text(n: Node) -> bool:
	for c in n.get_children():
		if c is Label or c is RichTextLabel or _has_text(c):
			return true
	return false


## How far a text box sticks out of its card (0 if inside).
static func _outside(r: Rect2, bound: Rect2) -> float:
	return maxf(maxf(bound.position.x - r.position.x, bound.position.y - r.position.y), maxf(r.end.x - bound.end.x, r.end.y - bound.end.y))


## How far two text boxes overlap (their shared height, 0 if they don't).
static func _overlap(a: Rect2, b: Rect2) -> float:
	var i := a.intersection(b)
	return i.size.y if i.size.x > 2.0 and i.size.y > 0.0 else 0.0


## True for text inside an in-race HUD (but not its menus).
static func in_hud(n: Node) -> bool:
	var p: Node = n
	while p != null:
		if p.has_meta("text_floor_menu"):
			return false
		var sc: Script = p.get_script()
		if sc and sc.resource_path.get_file() in HUD_SCRIPTS:
			return true
		p = p.get_parent()
	return false
