extends SceneTree
## Engine sound logic: full throttle from a standstill down the start
## straight, then lift off, then boost. Logs speed, gear, RPM and which
## recordings are playing (and how loud) so the gearbox can be checked.
## Also writes engine_trace.csv (for an offline listening preview).
var main: Node
var car: RCCar
var ca: CarAudio
var f := 0
var shifts := []
var last_gear := 1
var csv := "t,speed,gear,rpm,load,idle_db,low_db,mid_db,high_db,off_db,idle_p,low_p,mid_p,high_p,off_p,shift,backfire\n"
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	ca = car.get_node("CarAudio")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 200: Input.action_press("accelerate")
	if f == 560: Input.action_release("accelerate")
	if f == 680:
		Input.action_press("accelerate")
		car._set_boost(100.0)
		Input.action_press("boost")
	if f == 820: Input.action_release("boost")
	if f >= 200 and ca.gear != last_gear:
		shifts.append("f=%d %d->%d at speed %.1f rpm %.0f" % [f, last_gear, ca.gear, car.velocity.length(), ca.rpm])
	var shifted := ca.gear != last_gear
	last_gear = ca.gear
	if f >= 190:
		var L: Array = ca.get("_layers")
		var o: AudioStreamPlayer3D = ca.get("_off_layer")
		csv += "%.4f,%.2f,%d,%.0f,%.2f,%.1f,%.1f,%.1f,%.1f,%.1f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,0\n" % [(f - 190) / 60.0, car.velocity.length(), ca.gear, ca.rpm, ca.get("_load"),
			L[0].volume_db, L[1].volume_db, L[2].volume_db, L[3].volume_db, o.volume_db, L[0].pitch_scale, L[1].pitch_scale, L[2].pitch_scale, L[3].pitch_scale, o.pitch_scale, 1 if shifted else 0]
	if f % 30 == 0 and f >= 200:
		var L: Array = ca.get("_layers")
		print("f=%d spd=%4.1f gear=%d rpm=%4.0f load=%.2f | idle %5.1f low %5.1f mid %5.1f high %5.1f off %5.1f dB | turbo=%s" % [f, car.velocity.length(), ca.gear, ca.rpm, ca.get("_load"),
			L[0].volume_db, L[1].volume_db, L[2].volume_db, L[3].volume_db, (ca.get("_off_layer") as AudioStreamPlayer3D).volume_db, car.is_turbo()])
	if f == 900:
		Input.action_release("accelerate")
		print("shifts:"); for s in shifts: print("  ", s)
		var fa := FileAccess.open("/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/engine_trace.csv", FileAccess.WRITE)
		fa.store_string(csv); fa.close()
		return true
	return false
