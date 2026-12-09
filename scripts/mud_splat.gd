extends MeshInstance3D
## (Dec 8, Rauel Q24) A mud splat on the road (SurfaceFx's pool): stays a
## moment, then fades out over a few seconds and hides until reused.

const HOLD := 2.0
const FADE := 3.0


func _process(delta: float) -> void:
	if not visible:
		return
	var t := float(get_meta("t", 0.0)) + delta
	set_meta("t", t)
	var f := 1.0 - clampf((t - HOLD) / FADE, 0.0, 1.0)
	set_instance_shader_parameter("fade", f)
	if f <= 0.0:
		visible = false
