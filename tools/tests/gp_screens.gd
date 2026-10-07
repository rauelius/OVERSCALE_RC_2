extends SceneTree
## Screenshots of the Grand Prix screens: cup select, then a made-up final
## standings (PLACE env = where you finish, default 2).
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var f := 0
var scene: Node


func _initialize() -> void:
	Roster.selected = Roster.index_of(OS.get_environment("DRIVER") if OS.get_environment("DRIVER") != "" else "casandra")
	Garage.selected = Garage.pool_for(Roster.current())[0]
	RaceSetup.mode = "grand_prix"
	_show("res://scenes/grand_prix_select.tscn")


func _show(path: String) -> void:
	if scene:
		scene.queue_free()
	scene = (load(path) as PackedScene).instantiate()
	root.add_child(scene)


func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		root.get_texture().get_image().save_png(DIR + "gp_select.png")
		GrandPrix.start(1)
		var me := int(OS.get_environment("PLACE")) if OS.get_environment("PLACE") != "" else 2
		for race in 5:
			var order: Array = []
			for e in GrandPrix.field:
				order.append({"id": e.id, "name": GrandPrix.display_name(e.id)})
			order.shuffle()
			order.insert(clampi(me - 1, 0, order.size()), {"id": "you", "name": "You"})
			GrandPrix.record_race(order)
		_show("res://scenes/grand_prix_results.tscn")
	if f == 60:
		root.get_texture().get_image().save_png(DIR + "gp_results.png")
		quit()
	return false
