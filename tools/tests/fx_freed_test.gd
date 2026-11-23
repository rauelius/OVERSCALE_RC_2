extends SceneTree
## (Nov 23, Rauel Q25) An explosion whose scene goes away before its 2 s
## clean-up (the attract mode's battle footage changing clip, a retry) must
## not log "Lambda capture ... was freed". Run, then grep the log for it.
##   godot --headless --path . -s res://tools/tests/fx_freed_test.gd
var _f := 0
var _world: Node3D


func _initialize() -> void:
	_world = Node3D.new()
	root.add_child(_world)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		BattleFX.boom(_world, Vector3.ZERO, 5.0)
	if _f == 10:
		_world.queue_free()   # (the clip changes)
	if _f == 200:
		print("FX FREED TEST: done (grep the log for 'Lambda capture')")
		return true
	return false
