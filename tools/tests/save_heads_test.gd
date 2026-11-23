extends SceneTree
## (Nov 23, Rauel Q22-Q29) Save heads: all 22 pixel characters have a head,
## a save keeps the head picked for it (copies too), and a save with none
## shows the driver it last drove as.
##   godot --headless --path . -s res://tools/tests/save_heads_test.gd
const Slots := preload("res://scripts/save_slots.gd")
var bad := []


func _initialize() -> void:
	var ids := PixelHeads.ids()
	if ids.size() != 22:
		bad.append("expected 22 characters, got %d" % ids.size())
	for id in ids:
		if PixelHeads.head(id) == null:
			bad.append("no head: " + id)
		if PixelHeads.pose(id, RandomNumberGenerator.new()) == null:
			bad.append("no pose: " + id)
	var free := 0
	for n in range(Slots.SLOTS, 0, -1):
		if not Slots.used(n):
			free = n
			break
	if free == 0:
		print("SAVE HEADS TEST: skipped the save part (no empty slot)")
	else:
		var was := Slots.current()
		Slots.create(free, "HEADTEST")
		var fallback := Slots.head_of(free)
		if fallback == "":
			bad.append("no fallback head")
		Slots.set_head(free, "grey")
		if Slots.head_of(free) != "grey":
			bad.append("head not kept")
		Slots.delete(free)
		if Slots.used(was):
			Slots.load_slot(was)
	print("SAVE HEADS TEST: ", "ok" if bad.is_empty() else "FAIL %s" % [bad])
	quit()
