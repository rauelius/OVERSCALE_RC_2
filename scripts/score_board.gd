class_name ScoreBoard
extends Label3D
## The giant pinball machine's score display: it keeps counting up on its
## own. From lap 2 it starts glitching (digits jump, garbage characters),
## worse on lap 3.

var _score := 1250040
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.12:
		return
	_t = 0.0
	var lap := Weapons.race_lap(get_tree())
	_score += randi_range(10, 50) * 10 * (1 + (lap - 1) * 4)
	var s := "%09d" % (_score % 1000000000)
	if lap >= 2 and randf() < 0.15 * (lap - 1):
		var junk := "#?%&@*8"
		var chars := s.split("")
		for k in randi_range(1, 2 + lap):
			chars[randi() % chars.size()] = junk[randi() % junk.length()]
		s = "".join(chars)
	text = s
