extends SceneTree
## Checks the shared hush/echo effects: several zones, overlapping, then the
## track unloaded twice. The Music bus must end up clean (filter open, no
## gain dip) with exactly one filter and one gain stage on it.
var f := 0
var main: Node
var loads := 0

func _initialize() -> void:
	_load()

func _load() -> void:
	main = load("res://scenes/tracks/meriden_square.tscn").instantiate()
	root.add_child(main)
	loads += 1

func _report(tag: String) -> void:
	var bus := AudioServer.get_bus_index("Music")
	var parts := []
	for i in AudioServer.get_bus_effect_count(bus):
		var fx := AudioServer.get_bus_effect(bus, i)
		if fx is AudioEffectLowPassFilter:
			parts.append("%s cutoff %.0f" % [fx.resource_name, fx.cutoff_hz])
		elif fx is AudioEffectAmplify:
			parts.append("%s %.1f dB" % [fx.resource_name, fx.volume_db])
		else:
			parts.append(fx.get_class())
	print(tag, ": music bus ", AudioServer.get_bus_volume_db(bus), " dB, effects ", parts)

func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		var zones := main.find_children("*", "AudioZone", true, false)
		print("hush/echo zones: ", zones.size())
		for z in zones:
			z.set("_inside", true)   # as if you were in all of them at once
	if f == 120:
		_report("inside all")
	if f == 125:
		main.queue_free()
	if f == 130:
		_report("after unload %d" % loads)
		if loads < 2:
			_load()
			f = 0
		else:
			return true
	return false
