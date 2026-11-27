extends SceneTree
## (Nov 26, Rauel) No "Try the tutorial?" pop-up any more: each mode menu's
## Tutorial button shines in rainbow colours until that tutorial has been
## started (once the level loads), then it's normal again. A finished one
## (old saves) counts as started. Focus stays on the menu (the old pop-up's
## "Not now" lost it).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/tutorial_rainbow_test.gd
var fails := 0
var saved_cfg := ""
var menu: Node
var step := 0
var t := 0
const SUBS := {"racing": "racing", "battle": "battle", "basher": "basher", "soccar": "wheelball"}


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	if FileAccess.file_exists(Tutorial.SAVE):
		saved_cfg = FileAccess.get_file_as_string(Tutorial.SAVE)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.SAVE))
	Tutorial.reload_save()
	change_scene_to_file("res://scenes/menu.tscn")


func _tut_button() -> Button:
	for b in menu.get("_buttons"):
		if str(b.text).strip_edges().to_upper().begins_with("TUTORIAL"):
			return b
	return null


func _layers() -> int:
	var n := 0
	for c in menu.get_children():
		if c is CanvasLayer and c.layer == 20:
			n += 1
	return n


func _shines(b: Button) -> bool:
	for c in b.get_children():
		if c.get_script() == preload("res://scripts/ui/rainbow_text.gd"):
			return true
	return false


func _process(_d: float) -> bool:
	t += 1
	if menu == null:
		menu = current_scene
		return false
	if t < 10:
		return false
	var keys := SUBS.keys()
	if step < keys.size() * 2:
		var k: String = keys[step % keys.size()]
		var m: String = SUBS[k]
		var second := step >= keys.size()
		menu.call("_sub", k, 0)
		var b := _tut_button()
		check(b != null, "%s: Tutorial button there" % k)
		if b:
			if not second:
				check(_shines(b), "%s: shines before it's started" % k)
				check(_layers() == 0, "%s: no pop-up" % k)
				Tutorial.mark_started(m) if m != "basher" else Tutorial.mark_done(m)
			else:
				check(not _shines(b), "%s: normal colours once started%s" % [k, " (finished)" if m == "basher" else ""])
		step += 1
		return false
	Tutorial.reload_save()
	check(Tutorial.started("racing") and Tutorial.started("basher"), "started is saved")
	_restore()
	print("TUTORIAL RAINBOW: %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
	return true


func _restore() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.SAVE))
	if saved_cfg != "":
		var f := FileAccess.open(Tutorial.SAVE, FileAccess.WRITE)
		f.store_string(saved_cfg)
	Tutorial.reload_save()
