#!/bin/sh
# (Nov 26) Rebuilds the painted signs in the level scenes from the committed
# scenes before the swap: the swap (swap_signs.py), the node renames
# (Nov 26 renames), then the board fit (fit_boards.gd + fit_boards.py).
#   sh tools/signs/regen.sh <godot> [<git ref of the scenes before the swap>]
set -e
GODOT=${1:-godot}
REF=${2:-HEAD}
git checkout "$REF" -- scenes/
python3 tools/signs/swap_signs.py | tail -1
python3 - <<'EOF'
import re
for f, pairs in [('scenes/tracks/hubbard_park.tscn', [('LesIceCream', 'MoarsIceCream'), ('BellaLunaPizza', 'TonysLunarPizza')]),
                 ('scenes/battle/tour/washington_park.tscn', [('TokyoTowerPlaza', 'TokyoTowerIshPlaza'), ('TokyoTower', 'TokyoTowerIsh')])]:
    t = open(f).read()
    for a, b in pairs:
        t = re.sub(r'(?<=name=")%s(?=")' % a, b, t)
        t = re.sub(r'(?<=[/"])%s(?=[/"])' % a, b, t)
    open(f, 'w').write(t)
print('renamed nodes')
EOF
"$GODOT" --headless --path . -s tools/signs/fit_boards.gd -- /tmp/fit_boards.json 2>&1 | grep "scenes/" | awk '{b += $2; n += $5} END {print b " on boards, " n " nudged"}'
python3 tools/signs/fit_boards.py /tmp/fit_boards.json
