# Character animations

| File | Source | Licence |
|---|---|---|
| `ual/UAL1_Standard.glb` | Quaternius, "Universal Animation Library [Standard]" (in-place version), from Rauel's `Universal_Animation_LibraryStandard.zip`. 43 clips on a 65-bone Unreal-style mannequin. | CC0 1.0 (`ual/License.txt`). No credit required; a courtesy credit "Animations by Quaternius" is suggested. |
| `ual_library.res` | The same 43 clips retargeted to Godot's humanoid bone names, built by `tools/characters/build_anim_library.gd`. | CC0 1.0 |
| `makehuman_bone_map.tres`, `ual_bone_map.tres` | Bone maps from the MakeHuman rig and the mannequin to Godot's SkeletonProfileHumanoid, written by `tools/characters/make_bone_maps.gd`. | Ours |

Use on any character: `ap.add_animation_library("ual", load("res://assets/animations/ual_library.res"))`, then `ap.play("ual/Jog_Fwd")`. Clip names lose the `_Loop` suffix on import (looping clips are flagged as loops).

Clips: A_TPose, Crouch_Fwd, Crouch_Idle, Dance, Death01, Driving, Fixing_Kneeling, Hit_Chest, Hit_Head, Idle, Idle_Talking, Idle_Torch, Interact, Jog_Fwd, Jump, Jump_Land, Jump_Start, PickUp_Table, Pistol_Aim_Down, Pistol_Aim_Neutral, Pistol_Aim_Up, Pistol_Idle, Pistol_Reload, Pistol_Shoot, Punch_Cross, Punch_Jab, Push, Roll, Sitting_Enter, Sitting_Exit, Sitting_Idle, Sitting_Talking, Spell_Simple_Enter, Spell_Simple_Exit, Spell_Simple_Idle, Spell_Simple_Shoot, Sprint, Swim_Fwd, Swim_Idle, Sword_Attack, Sword_Idle, Walk, Walk_Formal. There is no wave clip.

**Adding a new driver** (built from Mara or Rowan): run `python3 tools/characters/face_plus_z.py in.glb assets/models/characters/<name>.glb`, import once, run `python3 tools/characters/set_retarget_import.py assets/models/characters/<name>.glb.import <Root>_Humanoid/Skeleton3D res://assets/animations/makehuman_bone_map.tres`, import again, add the file to `CHARS` in `tools/tests/character_anim_check.gd` and run it.

## Garage dances (Oct 27, 2026)
| File | What | License |
|---|---|---|
| `dances_mixamo.res` | The garage dancers' moves (`scripts/tripo_dancer.gd`): 19 Mixamo dances Rauel picked (Assets3 `mixamo-animations/dance-and-music/`, taken from `3d-models/chase/chase_dances.glb`) and Mixamo's `Idle` (from `3d-models/jozi/jozi_animated.glb`). Built by `tools/dance/extract_mixamo_dances.gd`. Replaces the dance-studio sets (`dances_female.res`, `dances_male.res`), which looked too stiff. | Adobe Mixamo: free in Rauel's games, commercial OK; don't share the raw files. |

## Basher Park story clips (Nov 25, 2026)
| File | What | License |
|---|---|---|
| `story/<set>.res` | Clips from Rauel's animation library (`G:\Claude-Code\3D Animations 2026`), one small set per park, only the clips the story uses (lists: `design/story/basher_clips_<set>.tsv`). Built by `tools/story/build_story_clips.gd`; played on the cast's models by `scripts/story/story_actor.gd`. `test.res` holds the 10 test clips. The raw files go in `story_src/` by hand and are never committed. | Same as the garage dances: free in Rauel's games, commercial OK; don't share the raw files. |
