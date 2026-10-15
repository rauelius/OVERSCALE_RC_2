extends SceneTree
## The driving sounds made from Rauel's field recordings (Oct 15,
## tools/make_driving_field_sfx.py): each loads, is mono 44.1 kHz 16-bit,
## has a sensible length, and loops (or doesn't) as the game expects.
## Run: godot --headless --path . -s res://tools/tests/driving_sfx_test.gd

# name -> [min s, max s, loops]
const FILES := {
	"dodgeball_impact": [0.3, 0.8, false], "dodgeball_impact_2": [0.3, 0.8, false],
	"dodgeball_impact_3": [0.3, 0.8, false], "goal_net": [0.5, 1.5, false],
	"land_2": [0.3, 1.0, false], "land_3": [0.3, 1.0, false], "bail_2": [0.5, 1.5, false],
	"balloon_throw": [0.3, 0.8, false], "shield_pop": [0.1, 0.5, false],
	"splash": [0.5, 1.2, false], "gum_stick": [0.4, 1.0, false],
	"item_pickup": [0.8, 1.4, false], "glass_crack": [0.3, 0.8, false],
	"grind_loop": [1.0, 4.0, true], "wall_scrape_loop": [1.0, 4.0, true],
	"road_loop": [1.0, 4.0, true], "grass_roll_loop": [1.0, 4.0, true],
	"sand_roll_loop": [1.0, 4.0, true], "wood_roll_loop": [1.0, 4.0, true],
	"drone_loop": [1.0, 4.0, true], "rotor_loop": [1.0, 4.0, true],
}


var _ball: SocBall
var _f := 0
var failed := 0


func _initialize() -> void:
	for n in FILES:
		var spec: Array = FILES[n]
		var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
		var ok := s != null
		var line := "%-20s " % n
		if ok:
			var len_s := s.get_length()
			var loops := s.loop_mode == AudioStreamWAV.LOOP_FORWARD
			# (16-bit PCM, or QOA where the file's import settings compress it.)
			ok = len_s >= spec[0] and len_s <= spec[1] and loops == spec[2] and not s.stereo \
				and s.mix_rate == 44100 and s.format in [AudioStreamWAV.FORMAT_16_BITS, AudioStreamWAV.FORMAT_QOA]
			if loops:
				ok = ok and s.loop_begin == 0
			line += "len=%.2f loop=%s stereo=%s rate=%d format=%d" % [len_s, loops, s.stereo, s.mix_rate, s.format]
		else:
			line += "missing"
		print(line, "" if ok else "  <-- FAIL")
		if not ok:
			failed += 1
	# The code that plays them: CarAudio's grass loop and takes, the ball's takes.
	var ca_src := (load("res://scripts/car_audio.gd") as GDScript).source_code
	for want in ["grass_roll_loop", "\"land_2\"", "\"bail_2\""]:
		if not want in ca_src:
			print("car_audio.gd doesn't use ", want, "  <-- FAIL")
			failed += 1
	_ball = SocBall.new()
	root.add_child(_ball)


func _process(_d: float) -> bool:
	_f += 1
	if _f < 3:
		return false
	var takes: Array = _ball.get("_impact_takes")
	print("soc ball takes: ", takes.size())
	if takes.size() != 3:
		failed += 1
	print("DRIVING_SFX_RESULT files=%d failed=%d" % [FILES.size(), failed])
	quit(1 if failed else 0)
	return true
