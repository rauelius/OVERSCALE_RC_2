extends SceneTree
## (Nov 25, 2026) A contact sheet of one cast member playing the test clips in
## the high school park, with the player's car beside them (Rauel Q17, Q18,
## Q34-Q36): 5 x 2 cells, each the moment the hands come closest to the body.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/story_actor_still.gd -- vice_dean OUT.png [--before]
## --before: without the arm fix, to compare.
const LIB := "res://assets/animations/story/test.res"
const CELL := Vector2i(192, 270)
var args := OS.get_cmdline_user_args()
var t := 0
var sm: Node
var actor: StoryActor
var clips: Array = []
var ci := -1
var wait := 0
var sheet: Image
var cam: Camera3D
var car: RCCar
var spot := Transform3D.IDENTITY
var seat := Transform3D.IDENTITY
var seat_top := 0.0


func _initialize() -> void:
	Roster.choose(0)
	Garage.choose(0)
	RaceSetup.mode = "basher"
	change_scene_to_file("res://scenes/basher/high_school.tscn")
	sheet = Image.create(CELL.x * 5, CELL.y * 2, false, Image.FORMAT_RGB8)


func _process(_d: float) -> bool:
	t += 1
	if t < 150 or current_scene == null:
		return false
	if actor == null:
		return not _setup()
	if wait > 0:
		wait -= 1
		if wait == 0:
			_grab()
			_next()
		return false
	return ci >= clips.size()


func _setup() -> bool:
	sm = current_scene.find_children("*", "StuntManager", true, false)[0] if current_scene.find_children("*", "StuntManager", true, false).size() > 0 else null
	car = sm.get("car") if sm else null
	for c in current_scene.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	# A bench: sit on it; stand in front of it otherwise, the car beside.
	var bench: Node3D
	var back: Node3D
	for n in current_scene.find_children("BenchSeat*", "", true, false):
		bench = n
		break
	for n in current_scene.find_children("BenchBack*", "", true, false):
		if bench and (n as Node3D).global_position.distance_to(bench.global_position) < 4.0:
			back = n
			break
	var face := Vector3.FORWARD
	if bench and back:
		face = bench.global_position - back.global_position
		face.y = 0.0
		face = face.normalized()
	var top := bench.global_position.y + 0.5 if bench else 0.0
	seat_top = top
	seat = Transform3D(Basis.looking_at(-face, Vector3.UP), Vector3(bench.global_position.x, top, bench.global_position.z) if bench else Vector3.ZERO)
	var ground := top - 1.0
	spot = Transform3D(seat.basis, seat.origin + face * 4.0 + Vector3(0, ground - top, 0))
	if car:
		car.set_physics_process(false)
		car.velocity = Vector3.ZERO
	actor = StoryActor.make(args[0])
	if args.has("--before"):
		actor.fix_arms = false
	current_scene.add_child(actor)
	actor.use(LIB)
	var lib := load(LIB) as AnimationLibrary
	for k in lib.get_animation_list():
		clips.append(str((lib.get_animation(k) as Animation).get_meta("title")))
	clips.sort()
	cam = Camera3D.new()
	cam.fov = 50.0
	current_scene.add_child(cam)
	cam.current = true
	_next()
	return true


func _next() -> void:
	ci += 1
	if ci >= clips.size():
		var img := sheet
		img.save_png(args[1])
		return
	var title: String = clips[ci]
	var a := actor.play(title, 0.0)
	var sit := a != null and str(a.get_meta("kind", "")) == "sit"
	actor.global_transform = seat if sit else spot
	actor.hold(title, float(actor.stats.close_t))
	if sit:
		# Sit the thighs on the seat.
		await process_frame
		var hips := actor.bone_at("Hips")
		actor.global_position.y += seat_top + 0.12 * actor._model.scale.y - hips.y
	if car:
		# The car parked at their feet, to the side away from the camera.
		var base := spot.origin + seat.basis.z * (1.6 if sit else 0.0) - seat.basis.x * 3.0
		car.global_transform = Transform3D(Basis.looking_at(-seat.basis.x, Vector3.UP), base + Vector3(0, 0.3, 0))
	var f := actor.global_transform.basis.z
	var side := actor.global_transform.basis.x
	var mid := actor.global_position + Vector3(0, 1.9, 0)
	cam.global_position = mid + (f * 0.82 + side * 0.57).normalized() * 7.5 + Vector3(0, 0.4, 0)
	cam.look_at(mid, Vector3.UP)
	wait = 6


func _grab() -> void:
	var img := root.get_texture().get_image()
	var w := int(img.get_height() * float(CELL.x) / CELL.y)
	var crop := img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
	crop.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	crop.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i((ci % 5) * CELL.x, (ci / 5) * CELL.y))
