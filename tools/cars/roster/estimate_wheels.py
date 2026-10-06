"""First guess at wheel positions for the roster cars, from the body's side
silhouette: the low edge of the body dips to the ground where a tyre is
baked in, and rises into an arch where a wheel well is empty.
Prints JSON {car: {front_z, rear_z, radius, track, baked}} to stdout."""
import sys, glob, os, json
import numpy as np, trimesh

def analyse(path):
    m = trimesh.load(path, force='mesh')
    v = m.vertices
    hw = (v[:, 0].max() - v[:, 0].min()) * 0.5
    outer = v[np.abs(v[:, 0]) > hw * 0.55]
    bins = np.linspace(-0.5, 0.5, 201)
    idx = np.digitize(outer[:, 2], bins)
    prof = np.full(len(bins) + 1, np.nan)
    for i in range(len(prof)):
        ys = outer[idx == i, 1]
        if len(ys):
            prof[i] = ys.min()
    zc = np.concatenate([[bins[0]], (bins[:-1] + bins[1:]) * 0.5, [bins[-1]]])
    out = {}
    for half, lo, hi in (('front', -0.48, -0.05), ('rear', 0.05, 0.48)):
        sel = (zc > lo) & (zc < hi) & ~np.isnan(prof)
        z, y = zc[sel], prof[sel]
        ground = y < 0.012
        if ground.sum() >= 3:
            # baked tyre on the ground: centre of the contact run, radius from
            # how high the outer points reach right above it
            zg = z[ground]
            c = (zg.min() + zg.max()) * 0.5
            near = outer[np.abs(outer[:, 2] - c) < 0.02]
            r = np.clip(np.percentile(near[:, 1], 30) * 0.5 if len(near) else 0.06, 0.04, 0.12)
            out[half] = (float(c), float(r), True)
        else:
            # empty arch: the run of high low-edge values
            thr = np.nanmin(y) + 0.6 * (np.nanmax(y) - np.nanmin(y))
            hi_run = z[y > thr]
            if len(hi_run) == 0:
                out[half] = (float((lo + hi) / 2), 0.06, False)
                continue
            c = (hi_run.min() + hi_run.max()) * 0.5
            w = hi_run.max() - hi_run.min()
            r = float(np.clip(w * 0.42, 0.04, 0.12))
            out[half] = (float(c), r, False)
    r = (out['front'][1] + out['rear'][1]) * 0.5
    return {"front_z": round(out['front'][0], 3), "rear_z": round(out['rear'][0], 3),
            "radius": round(r, 3), "track": round(hw * 0.86, 3),
            "baked": bool(out['front'][2] or out['rear'][2])}

if __name__ == '__main__':
    res = {}
    for p in sorted(glob.glob(sys.argv[1] + '/*/*.glb')):
        if 'LOD' in p:
            continue
        res[os.path.basename(p)[:-4]] = analyse(p)
    print(json.dumps(res, indent=1))
