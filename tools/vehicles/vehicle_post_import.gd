@tool
extends EditorScenePostImport
## Import script for the driver cars in assets/models/vehicles/ (set as each
## GLB's import_script in its .import file; runs only when Godot imports).
##
## Godot's glTF import gives every clip a track for every node that any clip
## animates, so "Door_L_Open" also holds Door_R, Hood and Trunk at rest:
## playing it would snap an open hood shut. Each car's clips are named
## "<Part>_<Action>" (Door_L_Open, Hood_Open, Trunk_Swing, Cargo_Slide...),
## so this keeps only the tracks of the node named <Part>, or <Part>_...
##
## The same .import files also turn off Godot's name suffixes: with them on,
## a node ending in "_Wheel" (Steering_Wheel) is turned into a VehicleWheel3D.


func _post_import(scene: Node) -> Object:
	for player in scene.find_children("*", "AnimationPlayer", true, false):
		var ap := player as AnimationPlayer
		for lib_name in ap.get_animation_library_list():
			var lib := ap.get_animation_library(lib_name)
			for clip in lib.get_animation_list():
				var name := str(clip)
				var cut := name.rfind("_")
				if cut <= 0:
					continue
				var part := name.substr(0, cut)
				var anim := lib.get_animation(clip)
				for i in range(anim.get_track_count() - 1, -1, -1):
					var path := anim.track_get_path(i)
					var first := str(path.get_name(0)) if path.get_name_count() > 0 else ""
					# "Door_R" keeps Door_R (not Door_RL); "Trunk" keeps Trunk_L/R.
					if first != part and not first.begins_with(part + "_"):
						anim.remove_track(i)
	return scene
