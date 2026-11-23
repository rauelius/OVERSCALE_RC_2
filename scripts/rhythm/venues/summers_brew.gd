extends RhythmVenue
## (Nov 22) Summers Brew: Winona's cafe, as the Lounge has always had it.

func _init() -> void:
	crowd_watch = RhythmShow3D.CROWD_WATCH
	crowd_spots = RhythmShow3D.CROWD_SPOTS
	walkers = 5
	video_wall = true
	spot_height = RhythmStage3D.ROOM_H - 0.3


func build(stage: Node3D) -> void:
	st = stage
	st.call("_build_cafe")
	st.call("_build_cafe_lamps")
