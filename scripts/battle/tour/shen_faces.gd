extends RefCounted
## Shen's face in the Connecticut Tour's transmission box (Oct 16, Rauel:
## "Shen's face in the Tour" from his emotion sheet, Character ART -
## Extended / Shen Viento Emotion Sheet.png, cut into
## assets/ui/tour/shen/<face>.png). Each line picks a face by its voice id;
## Lord Shen's lines use the same faces, tinted and framed in violet.
##   smug     the cool smirk (most event lines)
##   laugh    eyes shut, laughing
##   calm     the polite host
##   sly      a knowing look, one brow up
##   proud    chin up, the showman
##   angry    shouting
##   sinister the menacing grin (Lord Shen)
##   manic    wide-eyed laughing (Lord Shen unhinged)

const DIR := "res://assets/ui/tour/shen/%s.png"

## Lines that aren't the default for their kind (intro = proud, outro = sly,
## other transmissions = smug; Lord Shen = sinister).
const FACE := {
	"shen_rooftop_intro_01": "proud", "shen_rooftop_roof_01": "smug", "shen_rooftop_outro_01": "sly",
	"shen_missile_site_intro_01": "smug", "shen_missile_site_button_01": "sly", "shen_missile_site_outro_01": "calm",
	"shen_washington_park_intro_01": "proud", "shen_washington_park_tower_01": "smug",
	"shen_washington_park_outro_01": "sly", "shen_washington_park_outro_02": "sinister",
	"shen_trailer_park_intro_01": "proud", "shen_trailer_park_barbecue_01": "sly",
	"shen_trailer_park_outro_01": "calm", "shen_trailer_park_outro_02": "proud", "shen_trailer_park_outro_03": "smug",
	"shen_hartford_intro_01": "proud", "shen_hartford_annex_01": "smug", "shen_hartford_drone_01": "sly",
	"shen_hartford_outro_01": "smug", "shen_hartford_outro_02": "sly", "shen_hartford_outro_03": "sinister",
	"shen_powder_ridge_intro_01": "proud", "shen_powder_ridge_ice_01": "sly", "shen_powder_ridge_ice_02": "smug",
	"shen_powder_ridge_ice_03": "laugh", "shen_powder_ridge_thaw_01": "angry", "shen_powder_ridge_blizzard_01": "sly",
	"shen_powder_ridge_outro_01": "smug", "shen_powder_ridge_outro_02": "calm", "shen_powder_ridge_outro_03": "proud",
	"shen_powder_ridge_outro_04": "sinister",
	"shen_daffodil_intro_01": "proud", "shen_daffodil_banner_01": "laugh", "shen_daffodil_fireworks_01": "laugh",
	"shen_daffodil_wheel_01": "smug", "shen_daffodil_outro_01": "calm", "shen_daffodil_outro_02": "sly",
	"shen_daffodil_outro_03": "sly", "shen_daffodil_outro_04": "proud", "shen_daffodil_outro_05": "sinister",
	"shen_daffodil_outro_06": "proud", "shen_daffodil_outro_07": "sinister",
	"shen_heitmann_intro_01": "proud", "shen_heitmann_intro_02": "smug", "shen_heitmann_intro_03": "proud",
	"shen_heitmann_intro_04": "sly", "shen_heitmann_intro_05": "sinister",
	"shen_heitmann_power_01": "angry", "shen_heitmann_house_01": "calm",
	"shen_heitmann_watch_01": "sly", "shen_heitmann_watch_02": "smug", "shen_heitmann_watch_03": "sly",
	"shen_heitmann_watch_04": "smug", "shen_heitmann_watch_05": "sly", "shen_heitmann_watch_off_01": "angry",
	"shen_boss_intro_01": "proud", "shen_boss_intro_02": "sly", "shen_boss_intro_03": "laugh",
	"shen_boss_intro_04": "sinister", "shen_boss_phase_01": "sinister", "shen_boss_phase_02": "angry",
	"shen_boss_phase_03": "sinister", "shen_boss_order_01": "sinister", "shen_boss_grab_01": "manic",
	"shen_boss_hurt_01": "angry", "shen_boss_hurt_02": "angry", "shen_boss_hurt_03": "sinister",
	"shen_boss_taunt_01": "sinister", "shen_boss_taunt_02": "manic", "shen_boss_taunt_03": "sinister",
	"shen_boss_wreck_you_01": "laugh", "shen_boss_wreck_you_02": "sinister", "shen_boss_game_over_01": "manic",
	"shen_boss_defeat_01": "angry", "shen_fx_wreck_01": "angry", "shen_fx_laugh_small_01": "laugh",
	"shen_fx_laugh_big_01": "manic",
	"shen_ending_01": "calm", "shen_ending_02": "proud", "shen_ending_03": "calm",
	"shen_ending_04": "sinister", "shen_ending_05": "manic", "shen_ending_stinger_01": "sly",
	"shen_true_ending_01": "calm", "shen_true_ending_02": "laugh", "shen_true_ending_03": "proud",
	"shen_true_ending_04": "sinister", "shen_true_ending_05": "sly", "shen_true_ending_06": "smug",
	"shen_retry_01": "smug", "shen_retry_02": "sly",
}

## Lord Shen's lines (the Level 8 fight and the end's turn).
const LORD := ["shen_boss_intro_04", "shen_boss_phase_01", "shen_boss_phase_02", "shen_boss_phase_03",
	"shen_boss_order_01", "shen_boss_grab_01", "shen_boss_hurt_01", "shen_boss_hurt_02", "shen_boss_hurt_03",
	"shen_boss_taunt_01", "shen_boss_taunt_02", "shen_boss_taunt_03", "shen_boss_wreck_you_01",
	"shen_boss_wreck_you_02", "shen_boss_game_over_01", "shen_boss_defeat_01", "shen_fx_wreck_01",
	"shen_fx_hit_01", "shen_fx_hit_02", "shen_fx_hit_03", "shen_fx_hit_big_01", "shen_ending_04", "shen_ending_05"]


## [face texture or null, lord?] for a line: null when it isn't Shen talking
## (Eliza, the facility computer, a toast) or the art's missing.
static func for_line(id: String, title: String) -> Array:
	var t := title.to_upper()
	var lord := LORD.has(id) or t.begins_with("LORD SHEN")
	if not (id.begins_with("shen_") or t.begins_with("SHEN") or lord):
		return [null, false]
	var face := str(FACE.get(id, ""))
	if face == "":
		face = "sinister" if lord else ("proud" if "_intro_" in id else ("sly" if "_outro_" in id else "smug"))
	var p := DIR % face
	return [load(p) if ResourceLoader.exists(p) else null, lord]
