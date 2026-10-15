extends "res://tools/tests/battle_test.gd"
## Battlesville's weapon sounds (Rauel's recordings, Oct 15; built by
## tools/make_bv_weapon_sfx.py): every bv_*.wav loads as a one-shot (mono,
## 44.1 kHz, no loop, a sensible length), every take BattleFX.take() can
## pick exists, and in a real fight (battle_test's four AI cars, MAXT,
## default 120 s) the code actually plays them: counts each one heard.
## Run: godot --headless --path . --fixed-fps 60 -s tools/tests/bv_sfx_test.gd
## Prints BV_SFX_RESULT ... failed=N; exits 1 on any failure.

const FILES := {
	# name: [takes, min length, max length]
	"bv_mg_shot": [3, 0.05, 0.3],
	"bv_missile_launch": [1, 0.4, 1.5],
	"bv_rocket_whoosh": [1, 0.3, 1.2],
	"bv_overheat": [1, 0.4, 2.0],
	"bv_explosion_small": [3, 0.2, 1.0],
	"bv_explosion_medium": [3, 0.5, 1.5],
	"bv_explosion_big": [3, 1.0, 2.5],
	"bv_explosion_tail": [2, 2.0, 4.5],
	"bv_mine_drop": [1, 0.1, 0.8],
	"bv_mine_arm": [1, 0.05, 0.5],
	"bv_wreck": [2, 0.8, 2.5],
}
var fails: Array[String] = []
var heard := {}


func _initialize() -> void:
	for sound: String in FILES:
		var spec: Array = FILES[sound]
		for k in int(spec[0]):
			var n := sound if k == 0 else "%s_%d" % [sound, k + 1]
			var s := load("res://assets/sfx/%s.wav" % n) as AudioStreamWAV
			if s == null:
				fails.append("%s: missing / not an AudioStreamWAV" % n)
				continue
			var len_s := s.get_length()
			if len_s < float(spec[1]) or len_s > float(spec[2]):
				fails.append("%s: length %.2f s outside %.2f-%.2f" % [n, len_s, spec[1], spec[2]])
			if s.loop_mode != AudioStreamWAV.LOOP_DISABLED or s.stereo or s.mix_rate != 44100:
				fails.append("%s: loop %d stereo %s rate %d" % [n, s.loop_mode, s.stereo, s.mix_rate])
			print("  %-24s %.2f s" % [n, len_s])
		for i in 60:
			var pick := BattleFX.take(sound, int(spec[0]))
			if not ResourceLoader.exists("res://assets/sfx/%s.wav" % pick):
				fails.append("take(%s) gave %s, which doesn't exist" % [sound, pick])
				break
	if not OS.has_environment("MAXT"):
		maxt = 120.0
	node_added.connect(_hook)
	super._initialize()


## Every node added anywhere: a 3D player with one of ours is counted.
func _hook(n: Node) -> void:
	if n is AudioStreamPlayer3D:
		_count.call_deferred(n)


func _count(p: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(p) or p.stream == null:
		return
	var nm := p.stream.resource_path.get_file().get_basename()
	if nm.begins_with("bv_"):
		heard[nm] = int(heard.get(nm, 0)) + 1


func _physics_process(d: float) -> bool:
	var done := super._physics_process(d)
	if done:
		print("heard: ", heard)
		var base := {}
		for nm: String in heard:
			base[nm.trim_suffix("_2").trim_suffix("_3")] = true
		# (A fight always has gunfire, explosions and wrecks; missiles, mines
		# and overheating depend on the pickups and the AI, so just reported.)
		for need in ["bv_mg_shot", "bv_wreck"]:
			if not base.has(need):
				fails.append("never heard %s in the fight" % need)
		if not (base.has("bv_explosion_small") or base.has("bv_explosion_medium") or base.has("bv_explosion_big")):
			fails.append("never heard an explosion in the fight")
		for e in fails:
			print("FAIL: ", e)
		print("BV_SFX_RESULT files=%d heard=%d failed=%d" % [FILES.size(), heard.size(), fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
