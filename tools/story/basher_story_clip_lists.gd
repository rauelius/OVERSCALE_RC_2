extends SceneTree
## (Nov 25, 2026) Writes design/story/basher_clips_<park>.tsv for each park
## in BasherStoryPark.PARKS: every clip its scenes use, plus the idle, with
## the file names from Rauel's library index (its CSV, passed as the first
## argument). Then copy those files into assets/animations/story_src/ and run
## tools/story/build_story_clips.gd for each park.
##   godot --headless --path . -s res://tools/story/basher_story_clip_lists.gd -- <index.csv>
const LOOPS := ["Idle", "Digging", "Talking", "Dancing", "Dance", "Walk", "Sitting", "Look Around", "Texting", "Bartending"]
const ONCE_EXCEPT := []


func _initialize() -> void:
	var idx := {}
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var header := true
	while not f.eof_reached():
		var row := f.get_csv_line()
		if header:
			header = false
			continue
		if row.size() < 3:
			continue
		var title := row[1].strip_edges() + (" (%s)" % row[2].strip_edges() if row[2].strip_edges() != "" and row[2].strip_edges() != row[1].strip_edges() else "")
		idx[title] = row[0]
	for park in BasherStoryPark.PARKS:
		var want := {StoryActor.IDLE: true}
		var p: Dictionary = BasherStoryPark.PARKS[park]
		var groups: Array = (p.missions as Array).duplicate()
		if p.has("opt"):
			groups.append(p.opt)
		for m: Dictionary in groups:
			for k in ["before", "after", "lost", "done"]:
				for id in m.get(k, {}):
					for c in m[k][id]:
						want[str(c)] = true
			for c in m.get("miss", []):
				want[str(c)] = true
		# (Nov 26) The cameo's clips. Rob-E's "car:" moves aren't clips.
		for id in (p.get("cameo", {}) as Dictionary).get("clips", {}):
			for c in p.cameo.clips[id]:
				if not str(c).begins_with("car:"):
					want[str(c)] = true
		for id in (p.get("end", {}) as Dictionary).get("clips", {}):
			for c in p.end.clips[id]:
				want[str(c)] = true
		var out := FileAccess.open("res://design/story/basher_clips_%s.tsv" % park, FileAccess.WRITE)
		out.store_line("name\tfile\tkind\tloop")
		var files: Array = []
		for t in want:
			if not idx.has(t):
				push_error("%s: no library clip '%s'" % [park, t])
				continue
			var loop := false
			for w in LOOPS:
				if str(t).contains(w):
					loop = true
			var kind := "sit" if str(t).begins_with("Sitting") else ("free" if str(t).contains("Fall") or str(t).contains("Tripping") else "stand")
			out.store_line("%s\t%s\t%s\t%s" % [t, StoryActor.key(str(t)), kind, "1" if loop else "0"])
			files.append(str(idx[t]))
		print(park, " ", want.size(), " clips: ", "|".join(files))
	quit()
