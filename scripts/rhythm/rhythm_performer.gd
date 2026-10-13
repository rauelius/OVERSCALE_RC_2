class_name RhythmPerformer
extends Node
## Animates the driver on the rhythm stage (Oct 13, 2026), with the clips we
## already have: the driver's own Idle, and the shared CC0 Quaternius library
## (assets/animations/ual_library.res), which plays on every driver because
## they all share one rig.
##
##   warming up, or a combo under GROOVE_FROM   their own Idle
##   a combo of GROOVE_FROM or more             Dance, sped up or slowed to
##                                              the song's tempo and kept on
##                                              its beat
##   a miss that breaks a groove                Hit_Chest (a quick flinch),
##                                              then back to Idle
##   results                                    Jump (rank S or A), Dance (B, C)
##                                              or Idle (D)
##
## The clip names are in CLIPS, so the guitar clips (Guitar_Idle,
## Guitar_Strum, Miss_Wince, Cheer...) can replace these when they exist.

const LIBRARY := "res://assets/animations/ual_library.res"
const CLIPS := {
	"idle": "Idle",           # the driver's own clip (Anthony's keeps his wrench grip)
	"groove": "ual/Dance",
	"flinch": "ual/Hit_Chest",
	"cheer": "ual/Jump",
}
const GROOVE_FROM := 10
const BLEND := 0.25

var ap: AnimationPlayer
var bpm := 0.0
var first_beat := 0.0
var state := ""
var _flinch_left := 0.0
var _resync_left := 0.0


## `driver` is the instanced driver model.
func setup(driver: Node3D, chart_bpm: float, chart_first_beat: float) -> void:
	bpm = chart_bpm
	first_beat = chart_first_beat
	var players := driver.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	ap = players[0] as AnimationPlayer
	if not ap.has_animation_library("ual") and ResourceLoader.exists(LIBRARY):
		ap.add_animation_library("ual", load(LIBRARY))
	if ap.has_animation(CLIPS.idle):
		ap.get_animation(CLIPS.idle).loop_mode = Animation.LOOP_LINEAR
	_play_idle()


## Called every frame with the song time and the current combo.
func update(t: float, combo: int, delta: float) -> void:
	if ap == null or state == "results":
		return
	if _flinch_left > 0.0:
		_flinch_left -= delta
		if _flinch_left <= 0.0:
			_play_idle()
		return
	if combo >= GROOVE_FROM:
		if state != "groove":
			_play_groove(t)
		else:
			_keep_on_beat(t, delta)
	elif state == "groove":
		_play_idle()


## A note was missed. `combo_before` is the streak it broke.
func miss(combo_before: int) -> void:
	if ap == null or state == "results":
		return
	if combo_before >= GROOVE_FROM and ap.has_animation(CLIPS.flinch):
		ap.play(CLIPS.flinch, 0.08)
		state = "flinch"
		_flinch_left = ap.get_animation(CLIPS.flinch).length
	elif state == "groove":
		_play_idle()


func set_paused(on: bool) -> void:
	if ap:
		ap.speed_scale = 0.0 if on else 1.0


func results(rank: String, t: float) -> void:
	if ap == null:
		return
	_flinch_left = 0.0
	if rank == "S" or rank == "A":
		if ap.has_animation(CLIPS.cheer):
			ap.play(CLIPS.cheer, BLEND)
	elif rank == "B" or rank == "C":
		_play_groove(t)
	else:
		_play_idle()
	state = "results"


func _play_idle() -> void:
	if ap.has_animation(CLIPS.idle):
		ap.play(CLIPS.idle, BLEND)
	state = "idle"


## How many beats one loop of the groove clip covers at the song's tempo,
## and the speed that makes it fit exactly.
func _groove_fit() -> Vector2:
	var length := ap.get_animation(CLIPS.groove).length
	if bpm <= 0.0:
		return Vector2(length, 1.0)
	var period := 60.0 / bpm
	var beats := maxf(roundf(length / period), 1.0)
	return Vector2(beats * period, length / (beats * period))   # (cycle seconds, speed)


func _groove_position(t: float) -> float:
	var fit := _groove_fit()
	var length := ap.get_animation(CLIPS.groove).length
	return fposmod(t - first_beat, fit.x) / fit.x * length


func _play_groove(t: float) -> void:
	if not ap.has_animation(CLIPS.groove):
		return
	ap.play(CLIPS.groove, BLEND, _groove_fit().y)
	ap.seek(_groove_position(t), true)
	state = "groove"
	_resync_left = 1.0


## The animation runs on frame time and the song on the audio clock; once a
## second, nudge the dance back onto the beat if it has drifted.
func _keep_on_beat(t: float, delta: float) -> void:
	_resync_left -= delta
	if _resync_left > 0.0:
		return
	_resync_left = 1.0
	var length := ap.get_animation(CLIPS.groove).length
	var want := _groove_position(t)
	var off := absf(wrapf(ap.current_animation_position - want, -length * 0.5, length * 0.5))
	if off > 0.03 * length:
		ap.seek(want, true)
