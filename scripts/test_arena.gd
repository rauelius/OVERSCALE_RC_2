extends Node3D
## Test arena helper: warp the car between test stations.
##
## Keyboard: number keys 1–7. Controller: D-pad left/right. Esc / Start: menu.
## Each station is a Marker3D under "TestStations"; move them around in the
## editor or add more and they'll show up automatically.

@export var car: RCCar
@export var stations_root: Node3D

var _current := 0


func _ready() -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("race")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return
	if car == null or stations_root == null:
		return
	var count := stations_root.get_child_count()
	if count == 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < mini(count, 9):
			_warp(index)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_DPAD_RIGHT:
			_warp((_current + 1) % count)
		elif event.button_index == JOY_BUTTON_DPAD_LEFT:
			_warp((_current - 1 + count) % count)


func _warp(index: int) -> void:
	_current = index
	var marker := stations_root.get_child(index) as Node3D
	car.warp_to(marker.global_transform)
