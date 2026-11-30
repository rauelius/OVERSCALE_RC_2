extends Node
## Background music, plus menu click sounds. Registered as an autoload
## called "Music". The menu and the races each have their own track; scenes
## call play_track("menu") / play_track("race") and the music crossfades.
## Restarting a race keeps the race track going instead of starting over.

const TRACKS := {
	"menu": "res://assets/music/clipped_riff.mp3",
	# (Nov 22, Rauel: design/nov22-save-slots.md, Q34/Q37) The save screen's
	# song ("SAVE_ATTEMPT_22", 0:51), looping. Not in the Music Lounge (Q35).
	"saves": "res://assets/music/save_screen.ogg",
	# (Nov 10) The Finale race against Ernesto, and the True Credits' song
	# (in Music Lounge once he's beaten: RhythmUnlocks; always in Godot).
	"finale": "res://assets/music/una_vox_finale.mp3",
	"true_shift": "res://assets/music/its_a_true_shift.mp3",
	# (Nov 12, Rauel) Ernesto's blessing after you beat him (the Finale's
	# winning scenes), in place of the menu's song.
	"hard_won": "res://assets/music/hard_won_friendship.mp3",
	"race": "res://assets/music/good_disasters.mp3",       # Backyard Canyon (and the arena)
	"stadium": "res://assets/music/off_script_hoedown.mp3",  # Dirt Stadium
	"park": "res://assets/music/no_brakes_basic.mp3",        # Hubbard Park
	"cheshire": "res://assets/music/broken_like_were_human.mp3",
	"elm_city": "res://assets/music/just_smile_for_the_heathens.mp3",
	"mall": "res://assets/music/beautiful_trade.mp3",           # Meriden Square
	"city_hall": "res://assets/music/flower_in_the_wrong_garden.mp3",
	"beach": "res://assets/music/aquarium_hell.mp3",            # Hammonasset Beach
	"castle": "res://assets/music/sanctuary_closed.mp3",        # Gillette Castle
	"dudleytown": "res://assets/music/bury_the_bright_one.mp3",
	"jester": "res://assets/music/where_is_my_head.mp3",
	"falcon": "res://assets/music/paper_lies.mp3",
	"i84": "res://assets/music/tricks_are_for_kids.mp3",
	"swamp": "res://assets/music/daemons.mp3",
	"casino": "res://assets/music/sparks_for_stars.mp3",
	"aquarium": "res://assets/music/upgraded_kicks.mp3",
	"wadsworth": "res://assets/music/read_past_commas.mp3",
	"berlin": "res://assets/music/you_gotta_believe.mp3",
	"zenleaf": "res://assets/music/small_things_hard_lessons.mp3",
	"hospital": "res://assets/music/they_didnt_come_with_me.mp3",
	"powder": "res://assets/music/want_you_toxic.mp3",
	"silver": "res://assets/music/life_on_pause.mp3",
	"kidd": "res://assets/music/physics_won.mp3",
	"pantheon": "res://assets/music/hero_in_a_box.mp3",
	"clinton": "res://assets/music/salt_and_honey.mp3",
	# Basher Park (bp_<level id>), Battlesville (bv_<arena id>, bv_menu) and
	# Soc-Car (sc_<arena name in snake case>), Rauel's lists, Oct 11.
	"bp_airport": "res://assets/music/no_chain_came_with_me.mp3",
	"bp_high_school": "res://assets/music/done_just_existing.mp3",
	"bp_mall": "res://assets/music/spark_in_the_rain.mp3",
	"bp_meriden_skatepark": "res://assets/music/physics_doesnt_pray.mp3",
	"bp_east_haven": "res://assets/music/comfort_is_a_cage.mp3",
	"bp_daffodil": "res://assets/music/hold_the_spark.mp3",
	"bp_cheshire_skatepark": "res://assets/music/porch_light_war.mp3",
	"bp_orange": "res://assets/music/comfort_leased.mp3",
	"bp_twain": "res://assets/music/the_mask_fits_heavy.mp3",
	"bv_rooftop": "res://assets/music/crush_it.mp3",
	"bv_missile_site": "res://assets/music/gold_doesnt_rust.mp3",
	"bv_washington_park": "res://assets/music/psychic_socials.mp3",
	"bv_trailer_park": "res://assets/music/the_cabin_has_ears.mp3",
	"bv_hartford": "res://assets/music/hero_with_a_body_count.mp3",
	"bv_powder_ridge": "res://assets/music/i_crashed_my_own_memorial.mp3",
	"bv_daffodil": "res://assets/music/better_than_that.mp3",
	"bv_heitmann": "res://assets/music/spark_beyond_the_flesh.mp3",
	"bv_menu": "res://assets/music/snap_push.mp3",
	"sc_trinity_stadium": "res://assets/music/the_ghost_story_holds.mp3",
	"sc_butternut_hollow_park": "res://assets/music/spark_with_a_gas_tank.mp3",
	"sc_spartans_field": "res://assets/music/such_a_pretty_reason.mp3",
	"sc_middletown_industrial": "res://assets/music/visible.mp3",
	"sc_cresponia_coliseum": "res://assets/music/edit_to_life.mp3",
	"sc_neo_canada": "res://assets/music/dont_look_back_elvis.mp3",
	"sc_meriden_transfer_station": "res://assets/music/teenagers_stink.mp3",
	"sc_mystic_aquarium": "res://assets/music/dead_to_the_world.mp3",
	"sc_vandrek_observatory": "res://assets/music/not_just_the_ride.mp3",
	"sc_wallingford_farm": "res://assets/music/concord_night.mp3",
	"sc_secret_temple": "res://assets/music/golden_cages.mp3",
	"sc_east_haven_beaches": "res://assets/music/basic_little_apocalypse.mp3",
	# (Nov 3, Rauel) The bosses' own songs: boss_<driver id> (play_level).
	"boss_samantha": "res://assets/music/no_rematch.mp3",
	"boss_olivia": "res://assets/music/you_had_to_ask.mp3",
	"boss_casandra": "res://assets/music/queen_below.mp3",
	"boss_wilson": "res://assets/music/dead_man_driving.mp3",
	"boss_snakes": "res://assets/music/tidying_the_narrative.mp3",
	"boss_eliza": "res://assets/music/car_orphanage.mp3",
	"boss_shen": "res://assets/music/pinky_finger_genius.mp3",
	"boss_thenny": "res://assets/music/no_cap_2_brakes.mp3",
	"boss_vice_dean": "res://assets/music/remote_control.mp3",
	"boss_grey": "res://assets/music/the_data_is_clean.mp3",   # (Nov 25, Rauel: Grey, Cheshire's boss)
	"boss_saint_germain": "res://assets/music/the_seat_of_earth.mp3",   # (Nov 19, Rauel: his secret race)
	"all_roads_back_home": "res://assets/music/all_roads_back_home.mp3",
	# (Nov 28, Rauel) Each mode's credits song (ModeCredits), in the Lounge
	# once its credits have played.
	"credits_racing": "res://assets/music/after_the_finish_line.mp3",
	"credits_battlesville": "res://assets/music/still_here_in_the_smoke.mp3",
	"credits_basher": "res://assets/music/one_more_run.mp3",
	"credits_wheelball": "res://assets/music/bigger_than_the_sky.mp3",
	# (Nov 21, Rauel) Each mode's menu song (the main menu keeps "menu"):
	# its page on the main menu and its setup screens (MODE_SONGS).
	"theme_racing": "res://assets/music/the_viento_circuit.mp3",
	"theme_basher": "res://assets/music/concrete_combo.mp3",
	"theme_wheelball": "res://assets/music/scoring_jams.mp3",
	"theme_battlesville": "res://assets/music/wreckage_run.mp3",
	"theme_lounge": "res://assets/music/amped_up.mp3",   # (Nov 20, Rauel: the "Preparing graphics" screen's loop)
	# (Nov 21, Rauel) The story scenes' songs: each character (or crew) has
	# one (StoryPlayer.CINE_SONGS), at the game's music level (CINE_DB).
	"cine_almost": "res://assets/music/almost_got_this.mp3",
	"cine_crowns": "res://assets/music/grand_prix_of_crowns.mp3",
	"cine_grounds": "res://assets/music/grounds_for_trouble.mp3",
	"cine_house": "res://assets/music/the_house_of_viento.mp3",
	"cine_noah": "res://assets/music/nothing_to_see_here.mp3",
	"cine_olivia": "res://assets/music/unauthorized_experiment.mp3",
	"cine_reality": "res://assets/music/reality_has_left_the_building.mp3",
	"cine_showing_up": "res://assets/music/showing_up_anyway.mp3",
	"cine_sin": "res://assets/music/sin_in_the_pines.mp3",
	"cine_skill": "res://assets/music/skill_issue.mp3",
	"cine_study": "res://assets/music/save_me_a_seat.mp3",
	"cine_supersonic": "res://assets/music/crowns_at_supersonic_speed.mp3",
	"cine_wisdom": "res://assets/music/the_wisdom_between_worlds.mp3",
	"cine_wreckage": "res://assets/music/wreckage_protocol.mp3",
}
## Shown on the main menu.
const CREDITS := {
	"menu": "Music: \"Clipped Riff\" by Rauel Crespo",
	"finale": "Music: \"Una Vox - Finale\" by Rauel Crespo",
	"true_shift": "Music: \"It's a True Shift\" by Rauel Crespo",
	"hard_won": "Music: \"Hard-Won Friendship\" by Rauel Crespo",
	"race": "Music: \"Good Disasters\" by Rauel Crespo",
	"stadium": "Music: \"Off-Script Hoedown\" by Rauel Crespo",
	"park": "Music: \"No Brakes, Basic\" by Rauel Crespo",
	"cheshire": "Music: \"Broken Like We're Human\" by Rauel Crespo",
	"elm_city": "Music: \"Just Smile for the Heathens\" by Rauel Crespo",
	"mall": "Music: \"Beautiful Trade\" by Rauel Crespo",
	"city_hall": "Music: \"Flower in the Wrong Garden\" by Rauel Crespo",
	"beach": "Music: \"Aquarium Hell\" by Rauel Crespo",
	"castle": "Music: \"Sanctuary Closed\" by Rauel Crespo",
	"dudleytown": "Music: \"Bury the Bright One\" by Rauel Crespo",
	"jester": "Music: \"Where Is My Head\" by Rauel Crespo",
	"falcon": "Music: \"Paper Lies\" by Rauel Crespo",
	"i84": "Music: \"Tricks Are for Kids\" by Rauel Crespo",
	"swamp": "Music: \"Daemons\" by Rauel Crespo",
	"casino": "Music: \"Sparks for Stars\" by Rauel Crespo",
	"aquarium": "Music: \"Upgraded Kicks\" by Rauel Crespo",
	"wadsworth": "Music: \"Read Past Commas\" by Rauel Crespo",
	"berlin": "Music: \"You Gotta Believe\" by Rauel Crespo",
	"zenleaf": "Music: \"Small Things & Hard Lessons\" by Rauel Crespo",
	"hospital": "Music: \"They Didn't Come With Me\" by Rauel Crespo",
	"powder": "Music: \"Want You Toxic\" by Rauel Crespo",
	"silver": "Music: \"Life on Pause\" by Rauel Crespo",
	"kidd": "Music: \"Physics Won\" by Rauel Crespo",
	"pantheon": "Music: \"Hero in a Box\" by Rauel Crespo",
	"clinton": "Music: \"Salt & Honey\" by Rauel Crespo",
	"bp_airport": "Music: \"No Chain Came With Me\" by Rauel Crespo",
	"bp_high_school": "Music: \"Done Just Existing\" by Rauel Crespo",
	"bp_mall": "Music: \"Spark in the Rain\" by Rauel Crespo",
	"bp_meriden_skatepark": "Music: \"Physics Doesn't Pray\" by Rauel Crespo",
	"bp_east_haven": "Music: \"Comfort Is a Cage\" by Rauel Crespo",
	"bp_daffodil": "Music: \"Hold the Spark\" by Rauel Crespo",
	"bp_cheshire_skatepark": "Music: \"Porch Light War\" by Rauel Crespo",
	"bp_orange": "Music: \"Comfort Leased\" by Rauel Crespo",
	"bp_twain": "Music: \"The Mask Fits Heavy\" by Rauel Crespo",
	"bv_rooftop": "Music: \"Crush It\" by Rauel Crespo",
	"bv_missile_site": "Music: \"Gold Doesn't Rust\" by Rauel Crespo",
	"bv_washington_park": "Music: \"Psychic Socials\" by Rauel Crespo",
	"bv_trailer_park": "Music: \"The Cabin Has Ears\" by Rauel Crespo",
	"bv_hartford": "Music: \"Hero With a Body Count\" by Rauel Crespo",
	"bv_powder_ridge": "Music: \"I Crashed My Own Memorial\" by Rauel Crespo",
	"bv_daffodil": "Music: \"Better Than That\" by Rauel Crespo",
	"bv_heitmann": "Music: \"Spark beyond the Flesh\" by Rauel Crespo",
	"bv_menu": "Music: \"Snap / Push\" by Rauel Crespo",
	"sc_trinity_stadium": "Music: \"The Ghost Story Holds\" by Rauel Crespo",
	"sc_butternut_hollow_park": "Music: \"Spark With a Gas Tank\" by Rauel Crespo",
	"sc_spartans_field": "Music: \"Such a Pretty Reason\" by Rauel Crespo",
	"sc_middletown_industrial": "Music: \"Visible\" by Rauel Crespo",
	"sc_cresponia_coliseum": "Music: \"Edit to Life\" by Rauel Crespo",
	"sc_neo_canada": "Music: \"Don't Look Back, Elvis\" by Rauel Crespo",
	"sc_meriden_transfer_station": "Music: \"Teenagers Stink\" by Rauel Crespo",
	"sc_mystic_aquarium": "Music: \"Dead to the World\" by Rauel Crespo",
	"sc_vandrek_observatory": "Music: \"Not Just the Ride\" by Rauel Crespo",
	"sc_wallingford_farm": "Music: \"Concord Night\" by Rauel Crespo",
	"sc_secret_temple": "Music: \"Golden Cages\" by Rauel Crespo",
	"sc_east_haven_beaches": "Music: \"Basic Little Apocalypse\" by Rauel Crespo",
	"boss_samantha": "Music: \"No Rematch\" by Rauel Crespo",
	"boss_olivia": "Music: \"You Had to Ask\" by Rauel Crespo",
	"boss_casandra": "Music: \"Queen Below\" by Rauel Crespo",
	"boss_wilson": "Music: \"Dead Man Driving\" by Rauel Crespo",
	"boss_snakes": "Music: \"Tidying the Narrative\" by Rauel Crespo",
	"boss_saint_germain": "Music: \"The Seat of Earth\" by Rauel Crespo",
	"all_roads_back_home": "Music: \"All Roads Back Home\" by Rauel Crespo",
	"credits_racing": "Music: \"After the Finish Line\" by Rauel Crespo",
	"credits_battlesville": "Music: \"Still Here in the Smoke\" by Rauel Crespo",
	"credits_basher": "Music: \"One More Run\" by Rauel Crespo",
	"credits_wheelball": "Music: \"Bigger Than the Sky\" by Rauel Crespo",
	"theme_racing": "Music: \"The Viento Circuit\" by Rauel Crespo",
	"theme_basher": "Music: \"Concrete Combo\" by Rauel Crespo",
	"theme_wheelball": "Music: \"Scoring Jams\" by Rauel Crespo",
	"theme_battlesville": "Music: \"Wreckage Run\" by Rauel Crespo",
	"theme_lounge": "Music: \"Amped Up\" by Rauel Crespo",
	"cine_almost": "Music: \"Almost Got This\" by Rauel Crespo",
	"cine_crowns": "Music: \"Grand Prix of Crowns\" by Rauel Crespo",
	"cine_grounds": "Music: \"Grounds for Trouble\" by Rauel Crespo",
	"cine_house": "Music: \"The House of Viento\" by Rauel Crespo",
	"cine_noah": "Music: \"Nothing to See Here\" by Rauel Crespo",
	"cine_olivia": "Music: \"Unauthorized Experiment\" by Rauel Crespo",
	"cine_reality": "Music: \"Reality Has Left the Building\" by Rauel Crespo",
	"cine_showing_up": "Music: \"Showing Up Anyway\" by Rauel Crespo",
	"cine_sin": "Music: \"Sin in the Pines\" by Rauel Crespo",
	"cine_skill": "Music: \"Skill Issue\" by Rauel Crespo",
	"cine_study": "Music: \"Save Me a Seat\" by Rauel Crespo",
	"cine_supersonic": "Music: \"Crowns at Supersonic Speed\" by Rauel Crespo",
	"cine_wisdom": "Music: \"The Wisdom Between Worlds\" by Rauel Crespo",
	"cine_wreckage": "Music: \"Wreckage Protocol\" by Rauel Crespo",
	"boss_eliza": "Music: \"Car Orphanage\" by Rauel Crespo",
	"boss_shen": "Music: \"Pinky Finger Genius\" by Rauel Crespo",
	"boss_thenny": "Music: \"No Cap 2 Brakes\" by Rauel Crespo",
	"boss_vice_dean": "Music: \"Remote Control\" by Rauel Crespo",
	"boss_grey": "Music: \"The Data Is Clean\" by Rauel Crespo",
}
## (Nov 4, Rauel: "Music is priority") was -4: the music sits on top of the
## effects at 100%; the Settings sliders still change the balance.
const BASE_DB := 0.0
## (Nov 4) Every song evened out to TARGET_LUFS (Suno's masters differ by
## up to 4.6 dB): LUFS is each file's integrated loudness, measured with
## ffmpeg's ebur128 (re-measure when a song is added:
##   ffmpeg -nostats -i <file> -filter_complex ebur128 -f null -).
## The files are untouched; the player's level makes up the difference.
const TARGET_LUFS := -15.0
const LUFS := {
	"after_the_finish_line.mp3": -14.2,
	"still_here_in_the_smoke.mp3": -14.1,
	"one_more_run.mp3": -13.8,
	"bigger_than_the_sky.mp3": -14.2,
	"save_screen.ogg": -14.9,
	"aquarium_hell.mp3": -13.8,
	"hard_won_friendship.mp3": -16.0,
	"basic_little_apocalypse.mp3": -13.0,
	"beautiful_trade.mp3": -14.4,
	"better_than_that.mp3": -13.5,
	"broken_like_were_human.mp3": -14.6,
	"bury_the_bright_one.mp3": -12.9,
	"car_orphanage.mp3": -16.1,
	"clipped_riff.mp3": -16.6,
	"comfort_is_a_cage.mp3": -13.7,
	"comfort_leased.mp3": -13.9,
	"concord_night.mp3": -13.3,
	"crush_it.mp3": -12.5,
	"daemons.mp3": -12.6,
	"dead_man_driving.mp3": -16.8,
	"dead_to_the_world.mp3": -13.2,
	"done_just_existing.mp3": -13.0,
	"dont_look_back_elvis.mp3": -14.8,
	"edit_to_life.mp3": -13.5,
	"flower_in_the_wrong_garden.mp3": -13.4,
	"gold_doesnt_rust.mp3": -14.0,
	"golden_cages.mp3": -13.9,
	"good_disasters.mp3": -13.1,
	"hero_in_a_box.mp3": -13.8,
	"hero_with_a_body_count.mp3": -13.5,
	"hold_the_spark.mp3": -13.6,
	"i_crashed_my_own_memorial.mp3": -13.1,
	"just_smile_for_the_heathens.mp3": -13.1,
	"life_on_pause.mp3": -13.2,
	"no_brakes_basic.mp3": -13.2,
	"no_cap_2_brakes.mp3": -16.4,
	"no_chain_came_with_me.mp3": -13.4,
	"no_rematch.mp3": -16.3,
	"not_just_the_ride.mp3": -12.5,
	"off_script_hoedown.mp3": -13.7,
	"paper_lies.mp3": -13.5,
	"physics_doesnt_pray.mp3": -13.6,
	"physics_won.mp3": -13.6,
	"pinky_finger_genius.mp3": -16.3,
	"porch_light_war.mp3": -13.4,
	"psychic_socials.mp3": -12.2,
	"queen_below.mp3": -15.7,
	"read_past_commas.mp3": -13.8,
	"remote_control.mp3": -16.4,
	"salt_and_honey.mp3": -13.7,
	"sanctuary_closed.mp3": -12.9,
	"small_things_hard_lessons.mp3": -13.3,
	"snap_push.mp3": -13.6,
	"spark_beyond_the_flesh.mp3": -13.1,
	"spark_in_the_rain.mp3": -13.0,
	"spark_with_a_gas_tank.mp3": -13.9,
	"sparks_for_stars.mp3": -14.0,
	"such_a_pretty_reason.mp3": -13.4,
	"teenagers_stink.mp3": -12.9,
	"the_cabin_has_ears.mp3": -14.4,
	"the_ghost_story_holds.mp3": -12.9,
	"the_mask_fits_heavy.mp3": -13.6,
	"the_seat_of_earth.mp3": -15.0,
	"all_roads_back_home.mp3": -16.8,
	"the_viento_circuit.mp3": -16.3,
	"concrete_combo.mp3": -15.8,
	"scoring_jams.mp3": -15.1,
	"wreckage_run.mp3": -15.3,
	"amped_up.mp3": -15.8,
	"almost_got_this.mp3": -15.5,
	"grand_prix_of_crowns.mp3": -16.8,
	"grounds_for_trouble.mp3": -15.6,
	"the_house_of_viento.mp3": -15.1,
	"nothing_to_see_here.mp3": -16.1,
	"unauthorized_experiment.mp3": -16.2,
	"reality_has_left_the_building.mp3": -16.3,
	"showing_up_anyway.mp3": -16.0,
	"sin_in_the_pines.mp3": -15.6,
	"skill_issue.mp3": -11.7,
	"save_me_a_seat.mp3": -16.3,
	"crowns_at_supersonic_speed.mp3": -16.6,
	"the_wisdom_between_worlds.mp3": -15.5,
	"wreckage_protocol.mp3": -16.4,
	"they_didnt_come_with_me.mp3": -14.1,
	"tidying_the_narrative.mp3": -16.3,
	"tricks_are_for_kids.mp3": -13.7,
	"upgraded_kicks.mp3": -13.4,
	"visible.mp3": -13.5,
	"want_you_toxic.mp3": -14.5,
	"where_is_my_head.mp3": -13.5,
	"you_gotta_believe.mp3": -12.9,
	"you_had_to_ask.mp3": -16.0,
}
const FADE_TIME := 2.0   # (Nov 21, Rauel: 2 s; was 1.2)
## (Nov 21) The menu songs, and which one a mode's screens play: the main
## menu's page for a mode, and the screens it shares with the others
## (driver select, difficulty, the join screen) play `mode_song`.
const MODE_SONGS := {"racing": "theme_racing", "basher": "theme_basher", "soccar": "theme_wheelball",
	"battle": "theme_battlesville", "music": "theme_lounge", "music_battles": "theme_lounge"}
var mode_song := "menu"
## The story scenes' songs against the game's music. (Nov 21: -10 dB, "to
## add flavor"; Nov 22, Rauel: "barely there", back to the level the old
## story song had: the full music level, dipping 8 dB under a voice.)
const CINE_DB := 0.0
## A menu song (or a story scene's song) left less than RESUME_WITHIN seconds
## ago picks up where it was.
const RESUME_WITHIN := 120.0
var _left_at := {}        # track -> [position, time left]

## The track that's playing ("menu", "race" or "").
var current := ""
var player: AudioStreamPlayer
var _old: AudioStreamPlayer   # the track fading out
var _fade_tween: Tween
var _ui: AudioStreamPlayer
var _ui_move: AudioStream
var _ui_confirm: AudioStream
var _duck_tween: Tween
var _gain := 0.0   # the playing song's evening-out (dB)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	player.volume_db = BASE_DB
	add_child(player)
	_old = AudioStreamPlayer.new()
	_old.bus = "Music"
	add_child(_old)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "SFX"
	_ui.volume_db = -6.0 + MENU_LIFT_DB
	add_child(_ui)
	_ui_move = load("res://assets/sfx/ui_move.wav")
	_ui_confirm = load("res://assets/sfx/ui_confirm.wav")


## A level's song, or its boss's. (Nov 13, Rauel: "BOSS music is only played
## during boss encounters. Only.") The boss's song plays only when
## `boss_fight` names the boss being faced right now: the cup's boss race
## in Racing's story (race_manager) and the tour's boss level in
## BattlesVille (battle_manager). Everywhere else, always the level's own
## song. (It used to come back every 3rd play of the level once the boss
## was beaten, since Nov 3: that's gone.) `level` is kept for the callers.
## (Nov 3, Rauel) T-Henny and Vice Dean's songs open in the Music Lounge by
## banking the park's target score: Meriden Skatepark and Cheshire Circuit.
## (Nov 19) Their boss songs also play in those parks' Career competitions
## (StuntManager), where they're on the leaderboard.
## (Nov 25, Rauel: "3 bosses. T-Henny then Grey and lastly Vice Dean.")
const BOSS_LEVELS := {"bp_meriden_skatepark": "thenny", "bp_cheshire_skatepark": "grey", "bp_twain": "vice_dean"}


func play_level(own: String, _level: String, boss_fight := "") -> void:
	if boss_fight != "" and _has_song("boss_" + boss_fight):
		play_track("boss_" + boss_fight)
		return
	play_track(own)


## Where `boss` is faced: a racing track id, bv_<arena> or bp_<park> ("" if
## nowhere).
static func level_of(boss: String) -> String:
	for k in BOSS_LEVELS:
		if str(BOSS_LEVELS[k]) == boss:
			return str(k)
	for i in mini(GrandPrix.CUPS.size(), StoryRacing.BOSSES.size()):
		if str(StoryRacing.BOSSES[i].id) == boss:
			return str((GrandPrix.CUPS[i].tracks as Array)[-1])
	if boss == StoryRacing.SECRET_BOSS:   # (Nov 19: St. Germain's secret race)
		return StoryRacing.SECRET_TRACK
	for l in CTTour.LEVELS:
		if str(l.get("boss", "")) == boss:
			return "bv_" + str(l.id)
	return ""


## (The Demo leaves out the songs of bosses it doesn't have.)
static func _has_song(key: String) -> bool:
	return TRACKS.has(key) and ResourceLoader.exists(str(TRACKS[key]))


## The boss faced at `level` ("" for none).
static func boss_of(level: String) -> String:
	if BOSS_LEVELS.has(level):
		return str(BOSS_LEVELS[level])
	for i in mini(GrandPrix.CUPS.size(), StoryRacing.BOSSES.size()):
		if str((GrandPrix.CUPS[i].tracks as Array)[-1]) == level:
			return str(StoryRacing.BOSSES[i].id)
	for l in CTTour.LEVELS:
		if str(l.get("boss", "")) != "" and "bv_" + str(l.id) == level:
			return str(l.boss)
	return ""


## Beaten for good: their unlock is saved (beating a boss unlocks them); in
## the developer build, everyone counts as beaten (unless `dev_counts` is
## false: the Music Lounge's unlocks, which open everything in dev anyway).
static func beaten(boss: String, dev_counts := true) -> bool:
	if dev_counts and Edition.is_dev():
		return true
	var lvl := level_of(boss)
	if lvl.begins_with("bp_"):
		return RhythmUnlocks.basher_goal(lvl.trim_prefix("bp_"), "score")
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	return bool(cfg.get_value("drivers", boss, false))


## Switch to a track ("menu" or "race"), crossfading from the old one.
func play_track(name: String) -> void:
	if name == current or not TRACKS.has(name):
		return
	# (MP3 or OGG: both loop. OGG files can carry their own loop point.)
	var stream := load(TRACKS[name]) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var now := Time.get_ticks_msec() / 1000.0
	if current != "" and player.playing and (current == "menu" or MODE_SONGS.values().has(current) or current.begins_with("cine_")):
		_left_at[current] = [player.get_playback_position(), now]
	var from := 0.0
	if _left_at.has(name) and now - float(_left_at[name][1]) < RESUME_WITHIN:
		from = float(_left_at[name][0])
	current = name
	if _fade_tween:
		_fade_tween.kill()
	if _duck_tween:
		_duck_tween.kill()
	# The playing track moves to _old and fades out; the new one fades in.
	if player.playing:
		_old.stream = player.stream
		_old.volume_db = player.volume_db
		_old.play(player.get_playback_position())
	player.stream = stream
	player.volume_db = -40.0
	player.play(from)
	_fade_tween = create_tween().set_parallel()
	_gain = song_gain(str(TRACKS[name])) + (CINE_DB if name.begins_with("cine_") else 0.0)
	_fade_tween.tween_property(player, "volume_db", BASE_DB + _gain, FADE_TIME)
	if _old.playing:
		_fade_tween.tween_property(_old, "volume_db", -60.0, FADE_TIME)
		_fade_tween.chain().tween_callback(_old.stop)


## (Nov 21) The menu song for a mode ("racing", "basher", "soccar",
## "battle", "music"; anything else: the main menu's), remembered for the
## screens the modes share.
func play_mode(mode: String) -> void:
	mode_song = str(MODE_SONGS.get(mode, "menu"))
	play_track(mode_song)


## The level that evens out the song at `path` (dB; 0 if not measured).
static func song_gain(path: String) -> float:
	var f := path.get_file()
	if not LUFS.has(f):
		return float(EXTRA_DB.get(f, 0.0))
	return clampf(TARGET_LUFS - float(LUFS[f]), -6.0, 3.0) + float(EXTRA_DB.get(f, 0.0))


## (Nov 27, Rauel: St. Germain's boss song "seems very low compared to the
## other songs"; "a bit louder" than the others.) It swings much more than
## the others (quiet passages 5 dB under its middle, LRA 7.6 against 1.5 to
## 3), so evened out it still sounds quiet: on top of the evening out.
## (Nov 29, Rauel: Snakes' and St. Germain's races were "noticeably the
## lowest": +3 dB more each.)
const EXTRA_DB := {
	"the_seat_of_earth.mp3": 7.0,
	"tidying_the_narrative.mp3": 3.0,
}
## (Nov 29, Rauel) The effects bus is 8 dB lower at 100% now; the menu clicks
## stay as loud as they were.
const MENU_LIFT_DB := 8.0


## (Nov 23, Rauel) Fade the menu song away to silence and stop it (it picks
## up where it left off if it's started again within RESUME_WITHIN).
func fade_away(seconds := 1.0) -> void:
	if current == "" or not player.playing:
		current = ""
		return
	var now := Time.get_ticks_msec() / 1000.0
	_left_at[current] = [player.get_playback_position(), now]
	current = ""
	if _fade_tween:
		_fade_tween.kill()
	if _duck_tween:
		_duck_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(player, "volume_db", -60.0, seconds)
	_fade_tween.tween_callback(player.stop)


## 0.0 = silent, 1.0 = normal.
func set_volume(amount: float) -> void:
	player.volume_db = linear_to_db(maxf(amount, 0.0001)) + BASE_DB + _gain


## Lower the music for a moment (e.g. while the crowd roars).
func duck(seconds: float, amount_db := -8.0) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(player, "volume_db", BASE_DB + _gain + amount_db, 0.3)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_property(player, "volume_db", BASE_DB + _gain, 1.2)


## Give every button under `root` a click when focused and pressed.
func add_menu_sounds(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		var button := b as BaseButton
		button.focus_entered.connect(func(): _click(_ui_move))
		if not button.has_meta("no_confirm_sound"):
			button.pressed.connect(func(): _click(_ui_confirm))


## A one-off menu sound from assets/sfx (on its own player, so it doesn't
## cut off the clicks).
func play_sfx(sound: String, db := -4.0) -> void:
	var path := "res://assets/sfx/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = db + MENU_LIFT_DB
	p.stream = load(path)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _click(stream: AudioStream) -> void:
	_ui.stream = stream
	_ui.play()
