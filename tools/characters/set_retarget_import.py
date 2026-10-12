"""Turn on Godot's humanoid retargeting for one imported GLB.

usage: python3 tools/characters/set_retarget_import.py <file.glb.import> <skeleton node path> <res://bone_map.tres>

Writes the skeleton's import options into the .import file's _subresources:
rename bones to SkeletonProfileHumanoid names, make the skeleton a unique
node called GeneralSkeleton, and fix the rest poses (overwrite axis + fix
silhouette, which turns the MakeHuman A-pose into the profile's T-pose so
clips authored on a T-pose rig line up). The mesh is not changed.
"""
import re
import sys

imp, skel, bone_map = sys.argv[1:4]
opts = {
    "retarget/bone_map": f'Resource("{bone_map}")',
    "retarget/bone_renamer/rename_bones": "true",
    "retarget/bone_renamer/unique_node/make_unique": "true",
    "retarget/bone_renamer/unique_node/skeleton_name": '"GeneralSkeleton"',
    "retarget/remove_tracks/except_bone_transform": "false",
    "retarget/remove_tracks/unimportant_positions": "true",
    "retarget/remove_tracks/unmapped_bones": "false",
    "retarget/rest_fixer/apply_node_transforms": "true",
    "retarget/rest_fixer/normalize_position_tracks": "true",
    "retarget/rest_fixer/reset_all_bone_poses_after_import": "true",
    "retarget/rest_fixer/retarget_method": "1",
    "retarget/rest_fixer/keep_global_rest_on_leftovers": "true",
    "retarget/rest_fixer/fix_silhouette/enable": "true",
    "retarget/rest_fixer/fix_silhouette/threshold": "15.0",
    "retarget/rest_fixer/fix_silhouette/base_height_adjustment": "0.0",
}
body = ",\n".join(f'"{k}": {v}' for k, v in opts.items())
sub = '_subresources={\n"nodes": {\n"PATH:%s": {\n%s\n}\n}\n}' % (skel, body)
text = open(imp).read()
text, n = re.subn(r"^_subresources=\{.*?^\}$|^_subresources=\{\}$", lambda m: sub, text, count=1, flags=re.M | re.S)
if n != 1:
    sys.exit("no _subresources line in " + imp)
open(imp, "w").write(text)
print("retarget on:", imp)
