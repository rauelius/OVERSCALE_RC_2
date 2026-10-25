import re,glob,json,sys
rows=[]
for p in sorted(glob.glob('scenes/**/*.tscn',recursive=True)):
    s=open(p).read()
    for b in re.split(r'(?=^\[)',s,flags=re.M):
        m=re.match(r'\[node name="([^"]+)" type="Label3D" parent="([^"]*)"',b)
        if not m: continue
        t=re.search(r'^text = "((?:[^"\\]|\\.)*)"',b,re.M|re.S)
        fs=re.search(r'^font_size = (\d+)',b,re.M)
        tr=re.search(r'^transform = Transform3D\(([^)]*)\)',b,re.M)
        pos=[round(float(x),1) for x in tr.group(1).split(',')[9:12]] if tr else None
        mod=re.search(r'^modulate = Color\(([^)]*)\)',b,re.M)
        rows.append(dict(scene=p[7:-5],name=m.group(1),parent=m.group(2),text=t.group(1).replace('\\n',' / ') if t else '',size=int(fs.group(1)) if fs else 32,pos=pos))
json.dump(rows,open(sys.argv[1],'w'),indent=0)
print(len(rows))
import collections
c=collections.Counter(r['scene'] for r in rows); print(c.most_common())
