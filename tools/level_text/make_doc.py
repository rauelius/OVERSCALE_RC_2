import json,collections,sys,re
sys.path.insert(0,'tools/level_text')
rows=json.load(open(sys.argv[1]))
src=open('tools/level_text/classify.py').read()
ns={}; exec(src.split('def kind')[0].replace('rows=json.load(open(sys.argv[1]))',''),ns)
exec('def kind'+src.split('def kind')[1].split('by=collections')[0],ns)
kind=ns['kind']
OVR={"SHUTTLE LOOP":"safety","SHUTTLE TO":"safety","BUS STOP":"safety","RETURN SHUTTLE":"safety","EAT":"store","! MUDSLIDE !":"safety","⚠ FIRE ⚠":"safety",
 "POOL CLOSED":"safety","DRAWBRIDGE · RAMP IT":"safety","ROULETTE · TIME THE GAP":"safety","FLIPPERS · TIME IT!":"safety","ARCADE ▸":"store","I-84 ▶":"safety","LOOP RAMP  1/4 MILE":"safety","BERLIN TPKE  67":"safety","D O N ' T":"safety"}
TYPES=[("place","Place, building and attraction names","A logo or painted sign per name, in the level's style. These are the biggest wins."),
 ("store","Store, food and stand signs","Shop and food signs. Many repeat across levels (PIZZA, TOYS, SHOES, ICE CREAM), so one shared sheet of generic shop signs covers most of them; the named shops get their own."),
 ("banner","Banners, posters and ads","Banners, marquees, school spirit signs, ad boards."),
 ("vehicle","Writing on vehicles","Livery decals on the buses, shuttles, the cargo plane and the drones."),
 ("safety","Road, safety and direction signs","A kit of real-looking signs: road signs, warning signs, door signs, arrows. Many repeat (EXIT, PARKING, DANGER, STAFF ONLY)."),
 ("mark","Painted markings and numbers","Runway numbers, scoreboard numbers, years, arrows painted on the ground. Some could stay as text; the runway and scoreboard ones would look better as painted decals.")]
NAMES={"tracks":"Racing","basher":"Basher Park","battle":"Battlesville","soccar":"WheelBall"}
def level_title(s):
    m,l=s.split('/',1)
    if m=='battle' and l.startswith('tour/'): return "Story Mode (Connecticut Tour): "+l[5:]
    return NAMES[m]+": "+l
groups=collections.defaultdict(lambda: collections.defaultdict(lambda: collections.defaultdict(lambda:[0,set()])))
tour=collections.defaultdict(lambda: collections.defaultdict(lambda:[0,set()]))
allk=collections.defaultdict(lambda:[0,set()])
for r in rows:
    t=r['text'].replace('\n',' / ').strip()
    if not t: continue
    where=r['parent'].split('/',1)[1] if '/' in r['parent'] else r['parent']
    where=re.sub(r'@\w+@\d+','',where).strip('/') or '(level root)'
    if r['scene'].startswith('battle/tour/'):
        e=tour[r['scene']][t]; e[0]+=1; e[1].add(where); continue
    k=OVR.get(t) or kind(t)
    e=groups[k][r['scene']][t]; e[0]+=1; e[1].add(where)
    a=allk[(k,t)]; a[0]+=1; a[1].add(r['scene'])
out=[]
P=out.append
nlab=len(rows); nscene=len({r['scene'] for r in rows})
P("# Overscale RC: every plain-text sign in the levels")
P("")
P("*Oct 24, 2026, by the game chat, for the art studio chat. Rauel asked for this after seeing plain text on the cargo plane and the storefronts: \"GPT can make textures and logos and stuff. Why wasn't that in the asset request?\" It wasn't, because no one had listed the text in the levels, and the Oct 11 request (`claude/asset-requests-oct11.md`, item 7) chose blank sign boards with the names written in by code. This is that missing list.*")
P("")
P("## What this is")
P("")
P(f"The levels show **{nlab} pieces of plain text** in {nscene} scenes (Godot `Label3D` nodes: flat computer text floating on a wall, a sign board or a vehicle). Each one could become a picture: a logo, a painted sign, a decal or a texture. Below, they're grouped by type, then by level. Repeats are merged (\"x3\" means it appears 3 times). \"Where\" is the part of the level it sits in (the level's group names), so the game chat can find it to swap.")
P("")
P("Not counted here: text the game makes while you play (item boxes' \"?\", pickups' +, », !, ★, the drivers' name tags, the Tour's \"CT 1/8\" items). Those are game markers and should stay text. A few runtime signs are listed at the end.")
P("")
P("**Nothing here has been asked for yet.** Rauel decides which groups to make, and in what order.")
P("")
P("## Counts")
P("")
P("| Type | Pieces of text | Different texts |")
P("|---|---|---|")
for k,title,_ in TYPES:
    n=sum(e[0] for s in groups[k].values() for e in s.values()); u=len({t for s in groups[k].values() for t in s})
    P(f"| {title} | {n} | {u} |")
n=sum(e[0] for s in tour.values() for e in s.values()); u=len({t for s in tour.values() for t in s})
P(f"| Story Mode (Tour) signs: clues, puzzles and set dressing | {n} | {u} |")
P("")
P("## A suggested way to turn this into requests (Rauel to choose)")
P("")
P("1. **Shared shop sign sheet.** The generic shop and food names that repeat across levels (list below). One or two ChatGPT sheets of signs with the words painted in, each sign cut out by the game chat. Covers most of the mall, Meriden Square, I-84 and the town streets.")
P("2. **Shared safety and road sign kit.** EXIT, PARKING, STAFF ONLY, DANGER, SLOW, THIN ICE, arrows and so on, as real-looking sign plates.")
P("3. **Hero signs per level.** The place and building names (the first table under each level): logos and big painted signs in each level's style, like the track logos.")
P("4. **Vehicle livery.** MARKHAM AIR FREIGHT on the cargo plane, SCHOOL BUS, FESTIVAL SHUTTLE, NUTMEG AIR on the airliner, the Falcon Field drones.")
P("5. **Banners and ads.** OVERSCALE RC, FULL SEND and 1/18 CHAMPIONSHIP banners at the dirt stadium, the Spartans spirit signs, marquees.")
P("6. **Painted markings.** Runway numbers, scoreboards, years on monuments: decals, or keep as text.")
P("7. **Story Mode signs.** Many are puzzle clues (\"GOLDEN FLOWER PLANTING ORDER\", \"WIND THE CLOCK III · IX · VI\"). They need to stay readable and may change with the story, so one idea is a printed-board look with the words still drawn by the game. Rauel's call.")
P("")
P("Rules carried over from `claude/asset-wishlist.md`: no real brands, fictional names for real businesses, the toy-diorama style, transparent PNGs, and the raw pictures kept in Assets3 for the AI disclosure.")
P("")
P("## For Rauel to check before any art is made")
P("")
P("- **Possible real names still in signs** (the earlier rename list may not have covered them): MYSTIC PIZZA and MYSTIC SEAPORT (Mythic Bay Aquarium track), LES' ICE CREAM and BELLA LUNA PIZZA (Hubbard Park), HALLORAN'S (Meriden Square), SCOVILL BRASS and the PALACE theatre (I-84 Waterbury), ROUND HILL CLUB (Greenwich), NEWS 18 (Hubbard Park), the MERIDEN SPARTANS (High School), CHESHIRE HIGH SCHOOL, BARTLEM PARK, FARMINGTON CANAL TRAIL, SLEEPING GIANT, CHESTER–HADLYME FERRY, MEIGS POINT and the town and park names. Public places may be fine; businesses and schools may need made-up names.")
P("- **Two odd spellings:** \"FUNH HOUSE\" (Battlesville Daffodil and the Tour's Daffodil) looks like a typo for FUN HOUSE. \"EMERGEN Y\" (Merry Wall Hospital) is probably a sign with a letter fallen off, on purpose; a picture could show that properly.")
P("- **MERIDEN MARKHAM** on the airport hangar was kept in the Oct 24 renames.")
P("")
# shared lists
shared=collections.defaultdict(list)
for (k,t),(n,sc) in allk.items():
    if len(sc)>=2: shared[k].append((t,n,len(sc)))
P("## Repeated across levels (good candidates for shared sheets)")
P("")
for k,title,_ in TYPES:
    if not shared[k]: continue
    items=sorted(shared[k],key=lambda x:(-x[2],x[0]))
    P(f"**{title}:** " + ", ".join(f"{t} ({sc} levels)" for t,n,sc in items))
    P("")
P("## By type, then by level")
P("")
order=lambda s:(['tracks','basher','battle','soccar'].index(s.split('/')[0]),s)
for k,title,blurb in TYPES:
    P(f"### {title}")
    P("")
    P(blurb)
    P("")
    for s in sorted(groups[k],key=order):
        items=sorted(groups[k][s].items(),key=lambda x:(-x[1][0],x[0]))
        P(f"**{level_title(s)}**")
        P("")
        P("| Text | Where |")
        P("|---|---|")
        for t,(n,w) in items:
            tt=t.replace('|','/')
            P(f"| {tt}{' (x%d)'%n if n>1 else ''} | {', '.join(sorted(w))[:90]} |")
        P("")
P("### Story Mode (Connecticut Tour) signs")
P("")
P("The Tour levels are copies of Battlesville arenas with story props, so they repeat the arena's signs and add their own. Many are clues or objectives.")
P("")
for s in sorted(tour):
    items=sorted(tour[s].items(),key=lambda x:(-x[1][0],x[0]))
    P(f"**{level_title(s)}:** " + "; ".join(f"{t.replace('|','/')}{' (x%d)'%n if n>1 else ''}" for t,(n,w) in items))
    P("")
P("## Text the game makes while you play (not counted above)")
P("")
P("- The I-84 station wagon's bumper sticker: \"45 MPH IS PLENTY\" (`scripts/traffic_look.gd`).")
P("- The Tour's Merry Den Mall show banners: \"MERRY DEN MALL RC GRAND PRIX\" and \"WHEELBALL · MALL LEAGUE\" (`scripts/battle/tour/mall_show.gd`).")
P("- Basher Park career props: the mall \"DIRECTORY\" board and a \"NO RC DRIVING\" sign (`scripts/stunt/career_prop.gd`); the High School's \"LUNCH TABLE 1-5\" markers (career goals, best kept as text).")
P("- The WheelBall field's kickoff \"3\" (`scripts/soccar/soc_field.gd`), and game markers: item boxes, pickups, name tags. Keep as text.")
P("")
P("## How the list was made")
P("")
P("Every `Label3D` node in `scenes/**/*.tscn`, read by `tools/level_text/` (from the repo root: `python3 tools/level_text/list_labels.py /tmp/labels.json`, then `python3 tools/level_text/make_doc.py /tmp/labels.json out.md`). Types are sorted by keyword and checked by eye, so a few may sit in a neighbouring type. Rerun it after level changes.")
open(sys.argv[2],'w').write("\n".join(out)+"\n")
print(len(out),"lines")
