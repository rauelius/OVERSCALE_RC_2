extends Node
## (Nov 10, Rauel: "WAY too easy. He should be either out in front or right
## on the player's butt.") Ernesto's pace in the Finale, on Doctrine: he
## keeps a few car lengths ahead of you. Fall back and he eases off a
## little; get close or past him and he puts his foot down. Over the last
## stretch his catch-up is capped, so the race is yours to win with boosts,
## tricks and the short cuts.

const AHEAD := 8.0          # metres ahead he likes to be (or closer)
const EASE_AFTER := 30.0    # past this lead he eases off
const CATCH_RATE := 0.6     # extra speed per metre he's behind where he wants
const CATCH_MAX := 26.0
const CATCH_MAX_END := 8.0  # over the last stretch
const END_FROM := 0.85      # (of the road)
const EASE_RATE := 0.2
const EASE_MAX := 10.0

var bot: RCCar
var player: RCCar
var route: Path3D
var _len := 1.0
var _extra := 0.0


func _ready() -> void:
	_len = maxf(route.curve.get_baked_length(), 1.0)


func _d(c: Node3D) -> float:
	return route.curve.get_closest_offset(route.to_local(c.global_position))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(bot) or not is_instance_valid(player):
		return
	var dp := _d(player)
	var gap := _d(bot) - dp
	var want := 0.0
	if gap < AHEAD:
		want = minf((AHEAD - gap) * CATCH_RATE, CATCH_MAX_END if dp / _len > END_FROM else CATCH_MAX)
	elif gap > EASE_AFTER:
		want = -minf((gap - EASE_AFTER) * EASE_RATE, EASE_MAX)
	_extra = lerpf(_extra, want, 1.0 - exp(-1.5 * delta))
	bot.max_speed = Finale.TOP_SPEED + _extra
	bot.boost_speed = Finale.TOP_SPEED + 6.0 + _extra
