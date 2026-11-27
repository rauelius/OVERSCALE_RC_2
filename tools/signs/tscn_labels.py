import re
BLOCK=re.compile(r'^\[node name="([^"]+)" type="Label3D" parent="([^"]+)"([^\n]*)\]\n((?:(?!\[)[^\n]*\n)*)',re.M)
def unq(v):
    v=v.strip()
    if v.startswith('"') and v.endswith('"'):
        return bytes(v[1:-1],'utf-8').decode('unicode_escape').encode('latin-1').decode('utf-8')
    return v
def labels(text):
    out=[]
    for m in BLOCK.finditer(text):
        props={}
        body=m.group(4)
        # multi-line strings: text may contain \n escapes only (tscn writes "\n" literally as newline? handle quoted spans)
        for pm in re.finditer(r'^(\w[\w/]*) = ("(?:[^"\\]|\\.)*"|[^\n]*)$',body,re.M|re.S):
            props[pm.group(1)]=pm.group(2)
        out.append({'name':m.group(1),'parent':m.group(2),'extra':m.group(3),'props':props,'span':(m.start(),m.end()),'text':unq(props.get('text','""'))})
    return out
