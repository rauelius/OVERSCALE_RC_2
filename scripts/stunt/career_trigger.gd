extends Area3D
## Basher Park career: one of a park's FIVE OBJECTS done by moving through
## an invisible zone (Oct 15: the high school's 5 lunch-table skid slides).
## When the player's car is inside it the right way (`mode`), it tells the
## StuntManager (object_done(object_id, self)); the id is kept in the
## driver's career save (cumulative across runs).
##   mode "slide":   skidding across it: grinding (a rail / edge / coping
##                   strip) or powersliding (drifting) while inside
##   mode "through": driving through it at min_speed or more
##   mode "air":     flying over it (in the air inside the zone)
## Career runs only: inactive in Free Play and competitions (the manager
## calls set_active(false)).
##
## No class_name (see basher_career.gd). A builder:
##   var t := Area3D.new()
##   t.name = "TableSlide1"
##   t.set_script(load("res://scripts/stunt/career_trigger.gd"))
##   t.set("object_id", "table_1"); t.set("mode", "slide")
##   t.set("size", Vector3(2.4, 2.0, 6.0))   # the box, standing on the origin
##   t.position = <the table top's middle, at its surface>; t.rotation.y = yaw
##   _own(t, parent)
## With no CollisionShape3D child it makes a box of `size` standing on its
## origin. `marker_text` (optional) floats a label over it in career runs
## until it's done. Group "career_object".

@export var object_id := ""
@export_enum("slide", "through", "air") var mode := "slide"
@export var size := Vector3(2.4, 2.0, 6.0)
@export var min_speed := 4.0
@export var marker_text := ""

var done := false
var active := true
var _inside := {}
var _marker: Label3D

signal triggered(trigger: Node, by: Node)


func _ready() -> void:
	add_to_group("career_object")
	if object_id == "":
		object_id = str(name).to_lower()
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var has_shape := false
	for c in get_children():
		if c is CollisionShape3D:
			has_shape = true
	if not has_shape:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position.y = size.y * 0.5
		add_child(cs)
	if marker_text != "":
		_marker = Label3D.new()
		_marker.text = marker_text
		_marker.font_size = 72
		_marker.pixel_size = 0.01
		_marker.outline_size = 14
		_marker.modulate = Color(1.0, 0.7, 0.18)
		_marker.outline_modulate = Color(0.2, 0.08, 0.0)
		_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_marker.position.y = size.y + 0.8
		add_child(_marker)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(b: Node) -> void:
	if b is RCCar and not (b as RCCar).bot:
		_inside[b] = true


func _on_exit(b: Node) -> void:
	_inside.erase(b)


func set_active(on: bool) -> void:
	active = on
	set_deferred("monitoring", on and not done)
	if _marker:
		_marker.visible = on and not done


## Already done in an earlier career run.
func set_done() -> void:
	done = true
	set_deferred("monitoring", false)
	if _marker:
		_marker.visible = false


func _physics_process(_delta: float) -> void:
	if done or not active or _inside.is_empty():
		return
	for c in _inside.keys():
		if not is_instance_valid(c):
			_inside.erase(c)
			continue
		var car := c as RCCar
		var ok := false
		match mode:
			"slide":
				ok = car.is_grinding or (car.is_drifting and car.is_on_floor())
			"through":
				ok = car.velocity.length() >= min_speed
			"air":
				ok = not car.is_on_floor() and not car.is_grinding
		if ok:
			fire(car)
			return


## Count it now (tests, scripted moments).
func fire(by: Node = null) -> void:
	if done:
		return
	done = true
	set_deferred("monitoring", false)
	if _marker:
		_marker.visible = false
	triggered.emit(self, by)
	var mgr := get_tree().get_first_node_in_group("stunt_manager")
	if mgr and mgr.has_method("object_done"):
		mgr.call("object_done", object_id, self)
