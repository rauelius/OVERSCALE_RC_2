extends SceneTree
## Screenshots of Shen's face in the Tour's transmission box (needs a
## display: xvfb-run). OUT = folder (default /tmp/shen_faces/).
var main: Node
var mgr: BattleManager
var t := 0
var i := 0
var out := "/tmp/shen_faces/"
const SHOTS := [
	["SHEN VIENTO  ·  OPENING TRANSMISSION", "shen_rooftop_intro_01", "Welcome to Meriden, Connecticut. Where the stores are abandoned, the parking is empty, and the bargains are to die for."],
	["SHEN VIENTO", "shen_heitmann_power_01", "Oh, you've got to be joking. Do you have any idea how much this facility cost me? That's MY job!"],
	["LORD SHEN", "shen_boss_phase_01", "You've scratched the paint. Lord Shen is done playing nice."],
	["ELIZA VIENTO", "eliza_hurt_01", "Hey! That's my good bumper!"],
]

func _initialize() -> void:
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	CTTour.reset("user://ct_tour_shenfaces.json")
	CTTour.begin(0)
	BattleManager.autopilot = true
	main = load(CTTour.scene_of(0)).instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.tour == null:
		return false
	t += 1
	if t < 60:
		return false
	var k := (t - 60) % 30
	if k == 0:
		if i >= SHOTS.size():
			print("shots done")
			return true
		mgr.tour.voice.stop()
		mgr.tour.speech(SHOTS[i][0], [[SHOTS[i][1], SHOTS[i][2], 8.0]], 8.0)
	elif k == 20:
		root.get_texture().get_image().save_png(out + "face_%d.png" % i)
		print("saved ", i)
		i += 1
	return false
