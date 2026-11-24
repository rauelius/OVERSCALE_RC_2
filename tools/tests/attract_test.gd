extends SceneTree
## (Nov 23, Rauel Q4, Q26) The attract mode's footage plays one clip of each
## kind (a race, a BattlesVille match, a Wheel-Ball match) without a single
## script error. Run with a display (the footage needs a renderer); the
## runner counts SCRIPT ERROR lines in the output:
##   xvfb-run -a -s "-screen 0 960x540x24" godot --path . --resolution 960x540 --rendering-driver opengl3 --fixed-fps 30 -s res://tools/tests/attract_test.gd 2>&1 | tee /tmp/attract.log
##   grep -c "SCRIPT ERROR" /tmp/attract.log   (must be 0)
var f := 0
var mf: MenuFootage
var kinds := {}


func _initialize() -> void:
	mf = MenuFootage.new()
	mf.all_modes = true
	mf.cycle = 4.0
	root.add_child(mf)
	mf.clip_started.connect(func(place: Dictionary) -> void:
		kinds[str(place.get("kind", "track"))] = true
		print("ATTRACT clip: ", place.get("kind", "track"), " ", place.get("id", "")))


func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		_one_of_each()
	if kinds.size() >= 3 and f > 60:
		print("ATTRACT TEST DONE: ", kinds.keys())
		quit()
	elif f > 30 * 240:
		print("ATTRACT TEST: only saw ", kinds.keys())
		quit()
	return false


## One of each kind first (the order is shuffled; Wheel-Ball has only a few
## matches among dozens of clips). After the footage's _ready (which shuffles).
func _one_of_each() -> void:
	var first := {}
	var rest := []
	for p in MenuFootage.places(true):
		if not first.has(p.kind):
			first[p.kind] = p
		else:
			rest.append(p)
	mf._order = [mf._order[0]] + first.values() + rest
