@tool
extends EditorPlugin

var dock: VBoxContainer
var status: Label
var time: SpinBox
var pass_menu: OptionButton
var mode: OptionButton
var custom: LineEdit
var pose_name: LineEdit
var output: LineEdit
var auto_key: CheckButton
var session := ArticulatedWorkshop.new()
var last_pose: Dictionary = {}

func _enter_tree() -> void:
	dock=VBoxContainer.new(); dock.name="Motion Workshop"
	var heading:=Label.new(); heading.text="Select a Skeleton3D to author poses"; dock.add_child(heading)
	time=SpinBox.new();time.max_value=600;time.step=1.0/30;time.suffix="seconds";dock.add_child(time)
	pass_menu=OptionButton.new()
	for p in ["All","Root","Body","Legs","Arms","Prop"]: pass_menu.add_item(p)
	dock.add_child(pass_menu)
	custom=LineEdit.new();custom.placeholder_text="Optional bone name substring";dock.add_child(custom)
	mode=OptionButton.new()
	for label in ["Linear","Blocked","Cubic"]: mode.add_item(label)
	dock.add_child(mode)
	auto_key=CheckButton.new();auto_key.text="Auto key pose changes at current time";dock.add_child(auto_key)
	_button("Stamp current pose",_stamp)
	pose_name=LineEdit.new();pose_name.text="pose_01";dock.add_child(pose_name)
	_button("Store named pose",_store)
	_button("Recall named pose",_recall)
	_button("Double duration",func(): session.retime(2);status.text="Duration doubled")
	_button("Halve duration",func(): session.retime(.5);status.text="Duration halved")
	output=LineEdit.new();output.text="res://motion_workshop";dock.add_child(output)
	_button("Save pose shelf + working clip (.tres)",_save)
	_button("Load pose shelf + working clip",_load)
	_button("Bake native library (.res)",_bake)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.text="Paths are relative to the AnimationPlayer root. Default: Skeleton3D.";dock.add_child(status)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL,dock)
	set_process(true)

func _exit_tree() -> void:
	remove_control_from_docks(dock);dock.queue_free()

func _button(text: String, action: Callable) -> void:
	var b:=Button.new();b.text=text;b.pressed.connect(action);dock.add_child(b)

func _skeleton() -> Skeleton3D:
	for node in get_editor_interface().get_selection().get_selected_nodes():
		if node is Skeleton3D: return node
	return null

func _stamp() -> void:
	var sk:=_skeleton()
	if sk==null: status.text="Select a Skeleton3D first";return
	var interpolation: int = [Animation.INTERPOLATION_LINEAR,Animation.INTERPOLATION_NEAREST,Animation.INTERPOLATION_CUBIC][mode.selected]
	session.stamp(sk,NodePath(sk.name),time.value,pass_menu.get_item_text(pass_menu.selected),custom.text,interpolation)
	last_pose=ArticulatedWorkshop.capture(sk)
	status.text="Stamped %.3f seconds; %d tracks" % [time.value,session.animation.get_track_count()]

func _process(_delta: float) -> void:
	if not is_instance_valid(auto_key) or not auto_key.button_pressed: return
	var sk:=_skeleton()
	if sk==null:return
	var snapshot:=ArticulatedWorkshop.capture(sk)
	if snapshot!=last_pose: _stamp()

func _store() -> void:
	var sk:=_skeleton()
	if sk==null:return
	session.poses[pose_name.text]=ArticulatedWorkshop.capture(sk);status.text="Stored "+pose_name.text

func _recall() -> void:
	var sk:=_skeleton()
	if sk!=null and session.poses.has(pose_name.text): ArticulatedWorkshop.restore(sk,session.poses[pose_name.text]);status.text="Recalled "+pose_name.text

func _save() -> void:
	status.text="Saved session" if ResourceSaver.save(session,output.text+".tres")==OK else "Save failed: check output folder"

func _load() -> void:
	var loaded:=load(output.text+".tres") as ArticulatedWorkshop
	if loaded!=null:session=loaded;status.text="Loaded session";last_pose={}

func _bake() -> void:
	status.text="Baked native library" if ResourceSaver.save(session.library(),output.text+".res")==OK else "Bake failed: check output folder"
