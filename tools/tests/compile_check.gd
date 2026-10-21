extends SceneTree
## Loads scripts (env FILES, space separated, or the battle + stunt folders)
## so parse errors show up.
func _initialize() -> void:
	var files: Array = []
	if OS.has_environment("FILES"):
		files = OS.get_environment("FILES").split(" ")
	else:
		for d in ["res://scripts/battle/", "res://scripts/stunt/"]:
			for f in DirAccess.get_files_at(d):
				if f.ends_with(".gd"):
					files.append(d + f)
	var bad := 0
	for f in files:
		var s = load(f)
		if s == null or not (s as Script).can_instantiate():
			print("FAILED: ", f)
			bad += 1
	print("checked %d, failed %d" % [files.size(), bad])
	quit(1 if bad else 0)
