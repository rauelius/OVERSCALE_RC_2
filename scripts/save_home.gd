extends Node
## Saves follow the game's new name (Oct 20, Rauel: Pocket Racing is now
## Overscale RC). Godot keeps user:// in a folder named after the game
## (application/config/name), so after the rename it looked in a new, empty
## folder and players would have lost their records, settings and progress.
## The first autoload: on the first run under the new name, before anything
## reads a save, copies everything from the old folder ("Pocket Racing",
## next to the new one) into the new one. The old folder is left as it was.

const OLD_NAME := "Pocket Racing"
const MARK := "user://.moved_from_pocket_racing"


func _enter_tree() -> void:
	var new_dir := OS.get_user_data_dir()
	var old_dir := new_dir.get_base_dir().path_join(OLD_NAME)
	if new_dir.get_file() == OLD_NAME or FileAccess.file_exists(MARK) or not DirAccess.dir_exists_absolute(old_dir):
		return
	# (Already playing under the new name with saves of its own: leave them.)
	if FileAccess.file_exists("user://settings.cfg") or FileAccess.file_exists("user://records.cfg"):
		_mark("kept the new saves")
		return
	var n := _copy(old_dir, new_dir)
	_mark("copied %d files from %s" % [n, old_dir])
	print("SaveHome: copied %d save files from %s" % [n, old_dir])


func _copy(from: String, to: String) -> int:
	DirAccess.make_dir_recursive_absolute(to)
	var n := 0
	for f in DirAccess.get_files_at(from):
		if DirAccess.copy_absolute(from.path_join(f), to.path_join(f)) == OK:
			n += 1
	for d in DirAccess.get_directories_at(from):
		if d.begins_with("."):
			continue   # (Godot's own caches)
		n += _copy(from.path_join(d), to.path_join(d))
	return n


func _mark(what: String) -> void:
	var f := FileAccess.open(MARK, FileAccess.WRITE)
	if f:
		f.store_line(what)
