#!/usr/bin/env python3
"""(Nov 26, Rauel) Swap the levels' plain 3D lettering for the painted signs.

sign_swaps.json lists every sign label (scene, node path, its text, the
painted sign's id, and its drawn box [x, y, w, h] measured by
measure_labels.gd) and the two redundant ones to remove. Each Label3D
becomes a SignArt node (scripts/sign_art.gd) with the same name, place and
draw distance, as wide as the lettering was and centred where it was.
Run from the repo root:  python3 tools/signs/swap_signs.py [scene filter]
"""
import json, re, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from tscn_labels import labels

ROOT = os.getcwd()
data = json.load(open(os.path.join(os.path.dirname(__file__), 'sign_swaps.json')))
only = sys.argv[1] if len(sys.argv) > 1 else ''
uid = open('scripts/sign_art.gd.uid').read().strip()

def num(v):
    s = ('%.4f' % v).rstrip('0').rstrip('.')
    return s if s not in ('-0', '') else '0'

by_scene = {}
for s in data['swap']:
    by_scene.setdefault(s['scene'], {'swap': [], 'remove': []})['swap'].append(s)
for s in data['remove']:
    by_scene.setdefault(s['scene'], {'swap': [], 'remove': []})['remove'].append(s)

total = 0
for scene, todo in sorted(by_scene.items()):
    if only and only not in scene:
        continue
    txt = open(scene).read()
    had_script = 'path="res://scripts/sign_art.gd"' in txt
    found = {(l['parent'], l['name']): l for l in labels(txt)}
    edits = []
    for s in todo['swap']:
        name = s['path'].split('/')[-1]
        parent = '/'.join(s['path'].split('/')[:-1]) or '.'
        l = found.get((parent, name))
        if l is None:
            if not had_script:
                print('MISSING', scene, s['path'])
            continue   # (already swapped on an earlier run)
        p = l['props']
        x, y, w, h = s['box']
        body = []
        for k in ('transform', 'visible'):
            if k in p:
                body.append('%s = %s' % (k, p[k]))
        body.append('script = ExtResource("sign_art")')
        body.append('sign_id = "%s"' % s['id'])
        body.append('width = %s' % num(w))
        cx, cy = x + w / 2.0, y + h / 2.0
        body.append('words = Rect2(%s, %s, %s, %s)' % (num(cx), num(cy), num(w), num(h)))
        if abs(cx) > 1e-4 or abs(cy) > 1e-4:
            body.append('center = Vector2(%s, %s)' % (num(cx), num(cy)))
        if 'billboard' in p and p['billboard'].strip() != '0':
            body.append('billboard = %s' % p['billboard'].strip())
        if p.get('double_sided', 'true').strip() == 'false' or s.get('back'):
            body.append('two_sided = false')   # (the back of a pair: each side its own)
        if 'visibility_range_end' in p:
            body.append('vis_end = %s' % p['visibility_range_end'].strip())
        head = '[node name="%s" type="Node3D" parent="%s"%s]\n' % (l['name'], l['parent'], l['extra'])
        edits.append((l['span'], head + '\n'.join(body) + '\n\n'))
    for s in todo['remove']:
        name = s['path'].split('/')[-1]
        parent = '/'.join(s['path'].split('/')[:-1]) or '.'
        l = found.get((parent, name))
        if l is None:
            print('MISSING (remove)', scene, s['path'])
            continue
        edits.append((l['span'], ''))
    for (a, b), new in sorted(edits, key=lambda e: -e[0][0]):
        txt = txt[:a] + new + txt[b:]
    # The script, after the last ext_resource.
    if edits and any(e[1] for e in edits) and not had_script:
        last = [m.end() for m in re.finditer(r'\[ext_resource [^\n]*\]\n', txt)]
        line = '[ext_resource type="Script" uid="%s" path="res://scripts/sign_art.gd" id="sign_art"]\n' % uid
        at = last[-1] if last else txt.index('\n\n') + 2
        txt = txt[:at] + line + txt[at:]
    # Sub-resources nothing uses any more (the lettering's fonts and such).
    while True:
        dropped = False
        for m in list(re.finditer(r'\[sub_resource type="[^"]+" id="([^"]+)"\]\n(?:(?!\[)[^\n]*\n)*', txt)):
            if 'SubResource("%s")' % m.group(1) not in txt:
                txt = txt[:m.start()] + txt[m.end():]
                dropped = True
                break
        if not dropped:
            break
    # The front of a back-to-back pair (its twin within a metre, the same
    # sign) shows only its own side.
    def origin(body):
        m = re.search(r'transform = Transform3D\(([^)]*)\)', body)
        return [float(v) for v in m.group(1).split(',')][9:12] if m else [0.0, 0.0, 0.0]
    for s in todo['swap']:
        if not s.get('back'):
            continue
        name = s['path'].split('/')[-1]
        parent = '/'.join(s['path'].split('/')[:-1]) or '.'
        me = re.search(r'\[node name="%s" type="Node3D" parent="%s"[^\n]*\]\n((?:(?!\[)[^\n]*\n)*)' % (re.escape(name), re.escape(parent)), txt)
        if me is None:
            continue
        o = origin(me.group(1))
        best = None
        for m in re.finditer(r'\[node name="([^"]+)" type="Node3D" parent="%s"[^\n]*\]\n((?:(?!\[)[^\n]*\n)*)' % re.escape(parent), txt):
            body = m.group(2)
            if m.group(1) == name or 'sign_id = "%s"\n' % s['id'] not in body:
                continue
            d = sum((a - b) ** 2 for a, b in zip(origin(body), o)) ** 0.5
            if d < 1.0 and (best is None or d < best[0]):
                best = (d, m)
        if best and 'two_sided = false' not in best[1].group(2):
            m = best[1]
            txt = txt[:m.end(2)].rstrip('\n') + '\ntwo_sided = false\n\n' + txt[m.end():]
    open(scene, 'w').write(txt)
    total += len(edits)
    print('%-45s %3d swapped, %d removed' % (scene, len(todo['swap']), len(todo['remove'])))
print('total edits', total)
