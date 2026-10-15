# Builds the ambience loops / cheer one-shots from Rauel's recordings.
# usage: python3 -I build.py <name> [<name>...]   (or "all")
import sys, json, subprocess, numpy as np
from scipy.io import wavfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfiltfilt
RAW="/tmp/claude-0/bp/sounds/raw/Game SOunds/"
OUT="/tmp/claude-0/-home-claude/552ec338-3a74-5f3c-b939-6263c1a9207f/scratchpad/amb/out/"
SR=44100
# name: src, segs [(a,b)], xf (loop seam s), xin (splice s), hp, lp, lufs, mode(loop|oneshot), stereo, walla, tame_db, limit_db, align_band
JOBS={
 "waves_loop":   dict(src="Beach waves and gulls", segs=[(0.4,26.6)], xf=1.0, hp=50, lufs=-19.5),
 "gulls_loop":   dict(src="Beach waves and gulls", segs=[(1.0,19.5)], xf=1.0, hp=1300, lufs=None),
 "river_loop":   dict(src="River or Stream", segs=[(7.0,27.8)], xf=1.0, hp=50, lufs=-19.2),
 "swamp_loop":   dict(src="Pond at dusk", segs=[(0.3,23.8)], xf=1.0, hp=80, lufs=-21.2, align=(2300,3600)),
 "highway_loop": dict(src="Highway from overpass", segs=[(3.0,33.0)], xf=1.0, hp=35, lufs=-19.3),
 "park_loop":    dict(src="Park with Birds", segs=[(0.25,29.2)], xf=1.0, hp=100, lufs=-24.0),
 "trees_loop":   dict(src="Wind in trees", segs=[(22.5,36.8),(40.5,52.4)], xf=1.0, xin=0.8, hp=120, lufs=-24.0),
 "woods_night_loop": dict(src="woods at night", segs=[(22.2,37.3),(44.7,50.6)], xf=0.8, xin=0.5, hp=120, lufs=-24.0, align=(3400,4300)),
 "garage_loop":  dict(src="Parking garage", segs=[(0.5,20.2)], xf=1.0, hp=40, lufs=-24.0),
 "mall_loop":    dict(src="Mall interior murmur", segs=[(0.4,15.9),(17.5,27.6)], xf=1.0, xin=0.6, hp=90, lp=5500, lufs=-24.0, tame_db=3.0),
 "school_loop":  dict(src="Inside the school", segs=[(0.3,20.6)], xf=1.0, hp=150, lp=4500, lufs=-24.0, walla=-3.0, tame_db=3.0),
 "field_loop":   dict(src="School Field", segs=[(0.3,21.4)], xf=1.0, hp=120, lufs=-24.0, limit_db=-6.0),
 "skatepark_loop": dict(src="SKatepark", segs=[(1.6,14.3),(20.5,38.9)], xf=0.8, xin=0.4, hp=60, lufs=-24.0, limit_db=-5.0),
 "fountain_loop": dict(src="Fountain sounds", segs=[(0.3,14.1)], xf=0.8, hp=60, lufs=-24.0),
 "crowd_cheer":  dict(src="Cheering", segs=[(1.6,6.4)], mode="oneshot", stereo=True, hp=90, lufs=-13.0, fin=0.04, fout=1.4),
 "crowd_cheer_big": dict(src="Group Cheering", segs=[(0.0,7.0)], mode="oneshot", stereo=True, hp=120, lufs=-13.5, fin=0.012, fout=2.6),
}
def decode(src, hp, lp):
    af=[]
    if hp: af.append(f"highpass=f={hp}:poles=2")
    if lp: af.append(f"lowpass=f={lp}:poles=2")
    args=["ffmpeg","-v","error","-i",RAW+src+".wav"]+(["-af",",".join(af)] if af else [])+["-f","f32le","-ac","2","-"]
    return np.frombuffer(subprocess.run(args,capture_output=True,check=True).stdout,np.float32).reshape(-1,2).astype(np.float64)
def band_env(y, band):
    sos=butter(4,band,btype="band",fs=SR,output="sos"); e=np.abs(sosfiltfilt(sos,y)); return uniform_filter1d(e,int(0.02*SR))
def best_shift(y, a, b, n, band, rng=0.35):
    # shift b (end of piece) so the band envelope after b matches the envelope after a (rhythm continuity)
    if band is None: return b
    e=band_env(y,band); ia=int(a*SR); ref=e[ia:ia+n]; best=(-9,b)
    for d in np.arange(-rng,rng,0.002):
        ib=int((b+d)*SR); seg=e[ib:ib+n]
        if ib<0 or ib+n>len(e): continue
        c=np.corrcoef(ref,seg)[0,1]
        if c>best[0]: best=(c,b+d)
    print(f"   align: end {b:.3f}->{best[1]:.3f} env corr {best[0]:.2f}")
    return best[1]
def ep_fade(n):  # equal-power
    t=(np.arange(n)+0.5)/n; return np.cos(t*np.pi/2), np.sin(t*np.pi/2)
def lufs_of(x):
    tmp=OUT+"_tmp_meas.wav"; write(tmp,x)
    r=subprocess.run(["ffmpeg","-nostats","-i",tmp,"-af","ebur128=peak=true","-f","null","-"],capture_output=True,text=True).stderr
    I=float(r.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0]); P=float(r.split("True peak:")[1].split("Peak:")[1].split("dBFS")[0])
    return I,P
def write(path,x):
    x=np.clip(x,-1,1); d=(np.random.rand(*x.shape)-np.random.rand(*x.shape))/32768.0
    wavfile.write(path,SR,np.clip(np.round((x+d)*32767),-32768,32767).astype(np.int16))
def circ_smooth(v,n):
    return uniform_filter1d(v,max(1,n),mode="wrap")
def build(name):
    j=JOBS[name]; print("==",name,j["src"],j["segs"])
    s=decode(j["src"],j.get("hp"),j.get("lp"))
    stereo=j.get("stereo",False)
    y=s if stereo else s.mean(1)
    if j.get("mode")=="oneshot":
        a,b=j["segs"][0]; out=y[int(a*SR):int(b*SR)].copy()
        fi=int(j["fin"]*SR); fo=int(j["fout"]*SR)
        ramp_in=np.sin(np.linspace(0,np.pi/2,fi))**2; ramp_out=np.cos(np.linspace(0,np.pi/2,fo))**2
        out[:fi]*= ramp_in[:,None] if stereo else ramp_in
        out[-fo:]*= ramp_out[:,None] if stereo else ramp_out
    else:
        xf=int(j["xf"]*SR); xin=int(j.get("xin",0.5)*SR); band=j.get("align")
        segs=list(j["segs"])
        # pieces with tails; splices crossfaded
        pieces=[]
        for i,(a,b) in enumerate(segs):
            nxt_a = segs[i+1][0] if i+1<len(segs) else segs[0][0]
            tail = xin if i+1<len(segs) else xf
            b=best_shift(y,nxt_a,b,tail,band) if band else b
            pieces.append(y[int(a*SR):int(b*SR)+tail])
        cat=pieces[0]
        for p in pieces[1:]:
            fo,fi=ep_fade(xin); cat=np.concatenate([cat[:-xin], cat[-xin:]*fo+p[:xin]*fi, p[xin:]])
        L=len(cat)-xf; out=cat[:L].copy(); fo,fi=ep_fade(xf)
        out[:xf]=cat[L:L+xf]*fo+cat[:xf]*fi
        if j.get("walla"):
            # thicken the crowd with the loop played backwards under it (adds no words, masks the nearest
            # talkers; a shifted forward copy would make the loop repeat every L/3)
            out=out+10**(j["walla"]/20)*np.roll(out[::-1],len(out)//2)
        if j.get("tame_db"):
            env=np.sqrt(circ_smooth(out**2,int(0.35*SR)))
            thr=np.median(env)*10**(j["tame_db"]/20)
            g=np.minimum(1.0,thr/np.maximum(env,1e-9))**0.7
            out=out*circ_smooth(g,int(0.1*SR))
    # loudness
    tgt=j.get("lufs")
    I,P=lufs_of(out)
    if tgt is None:
        tgt=I
    out=out*10**((tgt-I)/20)
    lim=j.get("limit_db")
    if lim is not None or True:
        # peak limit: keep sample peaks under limit (default -1.5 dBFS)
        thr=10**((lim if lim is not None else -1.5)/20) if lim is not None else 10**(-1.5/20)
        a=np.abs(out) if not stereo else np.abs(out).max(1)
        if a.max()>thr:
            g=np.minimum(1.0,thr/np.maximum(a,1e-9)); w=int(0.004*SR)
            g=minimum_filter1d(g,w*2+1,mode="wrap"); g=circ_smooth(g,w)
            g=minimum_filter1d(g,w,mode="wrap")
            out=out*(g[:,None] if stereo else g)
            I2,_=lufs_of(out); out=out*10**((tgt-I2)/20)
    I,P=lufs_of(out)
    write(OUT+name+".wav",out)
    print(f"   -> {len(out)/SR:.2f}s  I={I:.1f} LUFS  TP={P:.1f} dBTP  {'stereo' if stereo else 'mono'}")
    return out
names=sys.argv[1:]
if names==["all"]: names=list(JOBS)
for n in names: build(n)
