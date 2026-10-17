extends SceneTree
## Battlesville's face portraits (Oct 17): a battle on autopilot; the
## player's face is pushed through every reaction and screenshot, the
## natural events (hits, pickups, wrecks) are counted, and the results
## screen is shot with the winner's face. Also checks every driver's atlas
## loads. OUT=<folder> (default /tmp/battle_faces), DRIVER (player's id),
## ARENA (scene). With a renderer (xvfb-run ... --rendering-method
## gl_compatibility) it takes the shots and ends the match early (software
## rendering is slow); headless it skips the shots and plays the battle out.
## Prints BATTLE_FACE_RESULT checked=N failed=N.
const FACE := preload("res://scripts/battle/battle_face_hud.gd")
var main: Node
var mgr: Node
var f := 0
var out := "/tmp/battle_faces"
var checked := 0
var failed := 0
var counts := {"got_hit": 0, "hit_enemy": 0, "pickup": 0, "lost_life": 0}
var hooked := false
var step := 0
var shot_at := -1
var shot_name := ""
var face: Node
var hud: Node
var done_results := false
var shots := true


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	shots = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(out)
	Roster.selected = Roster.index_of(OS.get_environment("DRIVER") if OS.has_environment("DRIVER") else "amelia")
	for d in Roster.DRIVERS:
		_check(FACE.has_art(str(d.id)), "atlas for %s" % d.id)
		var t: Texture2D = load(FACE.DIR % str(d.id)) if FACE.has_art(str(d.id)) else null
		_check(t != null and t.get_width() == 288 * 4 and t.get_height() == 200 * 6, "atlas size for %s" % d.id)
	main = load(OS.get_environment("ARENA") if OS.has_environment("ARENA") else "res://scenes/battle/rooftop.tscn").instantiate()
	root.add_child(main)


func _check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _shot(name: String) -> void:
	if not shots:
		return
	var img := root.get_texture().get_image()
	if img and not img.is_empty():
		img.save_png(out.path_join(name + ".png"))


func _physics_process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager")
		return false
	var cars: Array = mgr.get("cars")
	if cars.is_empty():
		return false
	if not hooked:
		hooked = true
		hud = mgr.call("_hud_of", cars[0])   # (split screen: player 1's view)
		face = hud.get("face")
		_check(face != null, "the HUD has a face")
		_check(face != null and face.visible, "the player's face shows")
		var rig: Node = cars[0].battle
		rig.connect("damaged", func(_a, _b): counts["got_hit"] += 1)
		rig.connect("picked_up", func(_k): counts["pickup"] += 1)
		rig.connect("wrecked_by", func(_b, _s): counts["lost_life"] += 1)
		for c in cars:
			if c != cars[0]:
				c.battle.connect("damaged", func(_a, by): if by == cars[0]: counts["hit_enemy"] += 1)
	# Each reaction by hand, then a shot of its peak and its hold.
	var plan := [["got_hit", 20], ["hit_enemy", 60], ["pickup", 100], ["lost_life", 140], ["back_in", 180], ["won", 220]]
	if step < plan.size() and f == int(plan[step][1]):
		var what: String = plan[step][0]
		match what:
			"got_hit": face.got_hit(30.0)
			"hit_enemy": face.hit_enemy(30.0)
			"pickup": face.picked_up("health")
			"lost_life": face.lost_life()
			"back_in": face.back_in()
			"won": face.won()
		_check(str(face.get("reaction")) == ("idle" if what == "back_in" else ("win" if what == "won" else what)), "reaction %s plays" % what)
		shot_name = what
		shot_at = f + 10
		step += 1
	if f == shot_at:
		_shot("face_%s_peak" % shot_name)
	if shot_at > 0 and f == shot_at + 26:
		_shot("face_%s_hold" % shot_name)
		if shot_name == "won":
			_check(str(face.get("reaction")) == "win", "the win face holds")
			face.back_in()
	if f == 270:
		_shot("face_battle")
	# (Rendering is slow and split screen gives everyone 5 lives: end early.)
	if (f == 280 if shots else (f == 60 * 90 and int(mgr.get("humans")) > 1)) and not bool(mgr.get("over")):
		mgr.call("_finish", [cars[0]] as Array[RCCar])
	if bool(mgr.get("over")) and not done_results and mgr.get("_overlay") != null:
		done_results = true
		shot_at = -1
		var rf: Node = (mgr.get("_overlay") as Node).find_child("ResultFace", true, false)
		_check(rf != null or str(mgr.get("result")) == "draw", "the results show a face")
		_results_shot()
	if f > 60 * 300:
		_check(false, "the battle ended within 300 s")
		_finish()
	return false


## (Its own function: an await inside _physics_process would end the run.)
func _results_shot() -> void:
	await create_timer(1.5).timeout
	_shot("face_results")
	_finish()


func _finish() -> void:
	print("events seen: ", counts)
	print("BATTLE_FACE_RESULT checked=%d failed=%d" % [checked, failed])
	quit(1 if failed > 0 else 0)
