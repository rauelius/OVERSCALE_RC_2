extends "res://scripts/battle/tour/tour_prop.gd"
## Connecticut Tour, Groton Trailer Park: the giant industrial smoker by
## Eliza's double-wide (a TourProp). It shrugs everything off until the
## level's script arms it (the four ventilation units broken: its pressure
## gauge in the red); then one explosive hit sets it off: the Great
## Barbecue (the level's script, on `broken`).

var armed := false


func _take(amount: float, by: Node, explosive: bool) -> void:
	if dead or amount <= 0.0:
		return
	if not armed:
		if amount > 4.0:
			_shake()
		hit.emit(self, by, 0.0)
		return
	super._take(amount, by, explosive)
