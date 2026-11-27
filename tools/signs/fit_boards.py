#!/usr/bin/env python3
"""(Nov 26) Puts the board fit (fit_boards.gd's JSON) back into the level
scenes: each sign's width, center and depth. Run after swap_signs.py, from
the repo root:  python3 tools/signs/fit_boards.py /tmp/fit_boards.json"""
import json, re, sys

data = json.load(open(sys.argv[1] if len(sys.argv) > 1 else '/tmp/fit_boards.json'))

def num(v):
    s = ('%.4f' % v).rstrip('0').rstrip('.')
    return s if s not in ('-0', '') else '0'

total = 0
for scene, signs in sorted(data.items()):
    if not signs:
        continue
    txt = open(scene).read()
    for path, s in signs.items():
        name = path.split('/')[-1]
        parent = '/'.join(path.split('/')[:-1]) or '.'
        m = re.search(r'(\[node name="%s" type="Node3D" parent="%s"[^\n]*\]\n)((?:(?!\[)[^\n]*\n)*)'
                      % (re.escape(name), re.escape(parent)), txt)
        if m is None or 'sign_id = ' not in m.group(2):
            print('MISSING', scene, path)
            continue
        body = [l for l in m.group(2).rstrip('\n').split('\n')
                if not re.match(r'(width|center|depth) = ', l)]
        at = next(i for i, l in enumerate(body) if l.startswith('sign_id = ')) + 1
        new = ['width = %s' % num(s['width'])]
        cx, cy = s['center']
        if abs(cx) > 1e-4 or abs(cy) > 1e-4:
            new.append('center = Vector2(%s, %s)' % (num(cx), num(cy)))
        if abs(s['depth']) > 1e-4:
            new.append('depth = %s' % num(s['depth']))
        body[at:at] = new
        txt = txt[:m.start(2)] + '\n'.join(body) + '\n\n' + txt[m.end(2):]
        total += 1
    open(scene, 'w').write(txt)
print('signs written', total)
