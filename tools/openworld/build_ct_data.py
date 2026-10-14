#!/usr/bin/env python3
"""Builds the Story Mode test map's data: Connecticut's ground, highways,
towns and water, from public-domain sources (open-world job 1, Oct 14, 2026).

Sources (all public domain, US government works; credited in
assets/openworld/ct/SOURCES.md and the game credits):
  - USGS 3DEP 1 arc-second elevation tiles (GeoTIFF):
      USGS_1_n42w074.tif, USGS_1_n42w073.tif, USGS_1_n42w072.tif,
      USGS_1_n41w074.tif (optional: the n43 tiles for the strip north of 42 N)
  - US Census Bureau TIGER/Line 2024 shapefiles (zips, unopened):
      tl_2024_09_prisecroads.zip   highways and state routes
      tl_2024_09_cousub.zip        towns
      tl_2024_09170_roads.zip      every street in the South Central region
                                   (Meriden's streets)
      tl_2024_091?0_areawater.zip  lakes, rivers and the Sound (9 regions)
      tl_2024_us_coastline.zip     (optional; not needed by the game yet)

Output, in assets/openworld/ct/ (read by scripts/openworld/ow_map.gd):
  meta.json      the height grid's layout, the projection, what's in here
  heights.zst    the height grid: int16 quarter-metres, row by row from the
                 north edge, zstd-compressed (Godot: PackedByteArray.decompress)
  roads.json     highways and state routes, polylines in metres
  towns.json     towns: name, centre, simplified boundary
  water.json     lakes, rivers and coastal water: simplified outlines
  meriden.json   Meriden's streets (and its boundary)

Coordinates are metres from the middle of the state, on UTM zone 18N:
x east, z SOUTH (so north is -Z in Godot, the way the camera looks).

Usage:
  python3 -I tools/openworld/build_ct_data.py RAW_FOLDER      (the downloads)
  python3 -I tools/openworld/build_ct_data.py --synthetic     (made-up stand-in
      with the same layout, for building the game side before the data's in)
"""
import glob
import io
import json
import math
import os
import sys
import zipfile

import numpy as np
import zstandard
from pyproj import Transformer

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "openworld", "ct")
STEP = 45.0                     # height grid spacing, metres
# Connecticut's corners (lon, lat) plus a margin, for the grid.
LON_W, LON_E, LAT_S, LAT_N = -73.80, -71.70, 40.93, 42.10
TO_UTM = Transformer.from_crs("EPSG:4326", "EPSG:32618", always_xy=True)
TO_LL = Transformer.from_crs("EPSG:32618", "EPSG:4326", always_xy=True)
# Real town centres (lon, lat) used by the synthetic map and as fallbacks.
PLACES = {
    "Meriden": (-72.8070, 41.5382), "Hartford": (-72.6734, 41.7658),
    "Mystic": (-71.9665, 41.3543), "Greenwich": (-73.6282, 41.0262),
    "New Haven": (-72.9279, 41.3083), "Waterbury": (-73.0515, 41.5582),
    "Thompson": (-71.8626, 41.9587), "Bridgeport": (-73.1952, 41.1792),
    "Wallingford": (-72.8231, 41.4570), "Middletown": (-72.6506, 41.5623),
}
# Road classes (TIGER MTFCC): I limited-access highway, S other highway or
# state route, R ramp, L local street.
CLASS = {"S1100": "I", "S1200": "S", "S1630": "R", "S1400": "L"}


def centre():
    x, y = TO_UTM.transform((LON_W + LON_E) / 2.0, (LAT_S + LAT_N) / 2.0)
    return round(x / 1000.0) * 1000.0, round(y / 1000.0) * 1000.0


CX, CY = centre()


def to_game(lon, lat):
    """lon/lat arrays -> (x east, z south) metres from the centre."""
    x, y = TO_UTM.transform(lon, lat)
    return np.asarray(x) - CX, -(np.asarray(y) - CY)


def grid_layout():
    corners = [to_game(lo, la) for lo, la in [(LON_W, LAT_S), (LON_W, LAT_N), (LON_E, LAT_S), (LON_E, LAT_N)]]
    xs = [float(c[0]) for c in corners]
    zs = [float(c[1]) for c in corners]
    x0 = math.floor(min(xs) / STEP) * STEP
    z0 = math.floor(min(zs) / STEP) * STEP
    nx = int(math.ceil((max(xs) - x0) / STEP)) + 1
    nz = int(math.ceil((max(zs) - z0) / STEP)) + 1
    return x0, z0, nx, nz


def flat(coords):
    out = []
    for x, z in coords:
        out += [round(float(x), 1), round(float(z), 1)]
    return out


# ------------------------------------------------------------- real data

def read_dem(raw, x0, z0, nx, nz):
    import rasterio
    from scipy import ndimage
    xs = x0 + np.arange(nx) * STEP
    zs = z0 + np.arange(nz) * STEP
    gx, gz = np.meshgrid(xs, zs)
    lon, lat = TO_LL.transform(gx + CX, -gz + CY)
    h = np.full((nz, nx), np.nan, dtype=np.float32)
    covered = np.zeros((nz, nx), dtype=bool)
    tiles = sorted(glob.glob(os.path.join(raw, "**", "USGS_1_*.tif"), recursive=True))
    if not tiles:
        raise SystemExit("no USGS_1_*.tif elevation tiles in " + raw)
    for t in tiles:
        with rasterio.open(t) as src:
            a = src.read(1).astype(np.float32)
            nd = src.nodata
            left, top = src.transform.c, src.transform.f
            rx, ry = src.transform.a, -src.transform.e
            col = (lon - left) / rx
            row = (top - lat) / ry
            inside = (col >= 0) & (col < a.shape[1] - 1) & (row >= 0) & (row < a.shape[0] - 1)
            c0 = np.floor(col[inside]).astype(int)
            r0 = np.floor(row[inside]).astype(int)
            fc = col[inside] - c0
            fr = row[inside] - r0
            v00 = a[r0, c0]; v01 = a[r0, c0 + 1]; v10 = a[r0 + 1, c0]; v11 = a[r0 + 1, c0 + 1]
            v = (v00 * (1 - fc) + v01 * fc) * (1 - fr) + (v10 * (1 - fc) + v11 * fc) * fr
            bad = np.zeros_like(v, dtype=bool)
            for q in (v00, v01, v10, v11):
                bad |= (q < -100.0) if nd is None else ((q == nd) | (q < -100.0))
            v[bad] = np.nan
            hh = h[inside]
            take = np.isnan(hh)
            hh[take] = v[take]
            h[inside] = hh
            covered[inside] = True
        print("  elevation tile", os.path.basename(t))
    # Inside a tile with no value: sea. Outside every tile: copy the nearest
    # known ground (the strip north of 42 N, Long Island, Rhode Island).
    sea = covered & np.isnan(h)
    h[sea] = -4.0
    # The tiles give the Sound (and the coastal water) as exactly 0 m: the
    # same height as the game's sea surface. Below it, so it doesn't flicker.
    h[h <= 0.0] = -4.0
    unknown = np.isnan(h)
    if unknown.any():
        idx = ndimage.distance_transform_edt(unknown, return_distances=False, return_indices=True)
        h = h[tuple(idx)]
        print("  filled %.1f%% of the grid outside the tiles from the nearest ground" % (100.0 * unknown.mean()))
    print("  sea or no data inside the tiles: %.1f%%" % (100.0 * sea.mean()))
    return h, ["USGS 3DEP 1 arc-second: " + ", ".join(os.path.basename(t) for t in tiles)]


def shapes(raw, pattern):
    import shapefile
    found = sorted(glob.glob(os.path.join(raw, "**", pattern), recursive=True))
    for z in found:
        with zipfile.ZipFile(z) as zf:
            names = zf.namelist()
            base = [n for n in names if n.endswith(".shp")][0][:-4]
            r = shapefile.Reader(shp=io.BytesIO(zf.read(base + ".shp")), shx=io.BytesIO(zf.read(base + ".shx")), dbf=io.BytesIO(zf.read(base + ".dbf")))
            fields = [f[0] for f in r.fields[1:]]
            for sr in r.iterShapeRecords():
                yield os.path.basename(z), dict(zip(fields, sr.record)), sr.shape


def line_parts(shape):
    pts = shape.points
    parts = list(shape.parts) + [len(pts)]
    for i in range(len(parts) - 1):
        seg = pts[parts[i]:parts[i + 1]]
        if len(seg) >= 2:
            yield seg


def project_line(seg, tol):
    from shapely.geometry import LineString
    a = np.array(seg)
    x, z = to_game(a[:, 0], a[:, 1])
    ls = LineString(list(zip(x, z))).simplify(tol)
    return list(ls.coords)


def project_ring(seg, tol):
    from shapely.geometry import Polygon
    a = np.array(seg)
    x, z = to_game(a[:, 0], a[:, 1])
    p = Polygon(list(zip(x, z))).simplify(tol)
    if p.is_empty or p.geom_type != "Polygon":
        return None, 0.0
    return list(p.exterior.coords)[:-1], p.area


def read_roads(raw):
    roads = []
    for src, rec, shp in shapes(raw, "tl_*_09_prisecroads.zip"):
        k = CLASS.get(rec.get("MTFCC", ""), "S")
        for seg in line_parts(shp):
            roads.append({"k": k, "n": rec.get("FULLNAME", "") or "", "p": flat(project_line(seg, 3.0))})
    if not roads:
        raise SystemExit("no tl_*_09_prisecroads.zip in " + raw)
    print("  highways and routes: %d lines" % len(roads))
    return roads


def read_towns(raw):
    towns = []
    for src, rec, shp in shapes(raw, "tl_*_09_cousub.zip"):
        name = rec.get("NAME", "")
        if not name or name.startswith("County subdivisions not defined"):
            continue
        best, area = None, 0.0
        for seg in line_parts(shp):
            ring, a = project_ring(seg, 40.0)
            if ring and a > area:
                best, area = ring, a
        if best is None:
            continue
        cx = sum(p[0] for p in best) / len(best)
        cz = sum(p[1] for p in best) / len(best)
        if name in PLACES:      # the real town centre, not the middle of the town line
            gx, gz = to_game(*PLACES[name])
            cx, cz = float(gx), float(gz)
        towns.append({"n": name, "c": [round(cx, 1), round(cz, 1)], "ring": flat(best)})
    if "Mystic" not in [t["n"] for t in towns]:
        gx, gz = to_game(*PLACES["Mystic"])    # a village, not a town: a marker only
        towns.append({"n": "Mystic", "c": [round(float(gx), 1), round(float(gz), 1)], "ring": []})
    print("  towns: %d" % len(towns))
    return towns


def read_water(raw):
    water = []
    for src, rec, shp in shapes(raw, "tl_*_09*_areawater.zip"):
        for seg in line_parts(shp):
            ring, a = project_ring(seg, 15.0)
            if ring and a >= 40000.0:          # 4 ha and up
                water.append({"n": rec.get("FULLNAME", "") or "", "a": round(a), "ring": flat(ring)})
    print("  water areas of 4 ha and up: %d" % len(water))
    return water


def read_meriden(raw, towns):
    from shapely.geometry import LineString, Polygon
    mer = [t for t in towns if t["n"] == "Meriden"]
    if not mer or not mer[0]["ring"]:
        raise SystemExit("Meriden isn't in the towns file")
    r = mer[0]["ring"]
    poly = Polygon([(r[i], r[i + 1]) for i in range(0, len(r), 2)])
    area = poly.buffer(400.0)
    streets = []
    for src, rec, shp in shapes(raw, "tl_*_09170_roads.zip"):
        k = CLASS.get(rec.get("MTFCC", ""))
        if k is None:
            continue
        for seg in line_parts(shp):
            pts = project_line(seg, 2.0)
            ls = LineString(pts)
            if not ls.intersects(area):
                continue
            cut = ls.intersection(area)
            for g in getattr(cut, "geoms", [cut]):
                if g.geom_type == "LineString" and len(g.coords) >= 2:
                    streets.append({"k": k, "n": rec.get("FULLNAME", "") or "", "p": flat(g.coords)})
    if not streets:
        raise SystemExit("no Meriden streets: is tl_2024_09170_roads.zip there?")
    b = area.bounds
    print("  Meriden streets: %d" % len(streets))
    return {"streets": streets, "bounds": [round(v, 1) for v in b], "ring": r}


# -------------------------------------------------------- synthetic data

def synthetic(x0, z0, nx, nz):
    """Made-up ground with the real layout: hills rising to the north-west,
    the Sound to the south (below the real coast's latitude), real town
    centres, and straight-ish 'highways' between them."""
    rng = np.random.default_rng(7)
    xs = x0 + np.arange(nx) * STEP
    zs = z0 + np.arange(nz) * STEP
    gx, gz = np.meshgrid(xs, zs)
    lon, lat = TO_LL.transform(gx + CX, -gz + CY)
    h = 40.0 + (lat - 41.2) * 260.0 + (-72.0 - lon) * 60.0
    for _ in range(60):
        cx, cz = rng.uniform(xs[0], xs[-1]), rng.uniform(zs[0], zs[-1])
        r = rng.uniform(1500.0, 9000.0)
        h += rng.uniform(-60.0, 140.0) * np.exp(-((gx - cx) ** 2 + (gz - cz) ** 2) / (r * r))
    coast = 41.22 + 0.05 * np.sin(lon * 9.0) + (lon + 72.5) * 0.05
    h = np.where(lat < coast, -6.0, np.maximum(h, 2.0))
    def p(name):
        gx2, gz2 = to_game(*PLACES[name])
        return float(gx2), float(gz2)
    def road(a, b, k, n):
        (ax, az), (bx, bz) = p(a), p(b)
        pts = []
        for i in range(41):
            t = i / 40.0
            w = math.sin(t * math.pi * 3.0) * 900.0 * math.sin(t * math.pi)
            dx, dz = bx - ax, bz - az
            ln = math.hypot(dx, dz)
            pts.append((ax + dx * t - dz / ln * w, az + dz * t + dx / ln * w))
        return {"k": k, "n": n, "p": flat(pts)}
    roads = [road("New Haven", "Meriden", "I", "I- 91"), road("Meriden", "Hartford", "I", "I- 91"),
             road("Greenwich", "Bridgeport", "I", "I- 95"), road("Bridgeport", "New Haven", "I", "I- 95"),
             road("New Haven", "Mystic", "I", "I- 95"), road("Waterbury", "Meriden", "I", "I- 691"),
             road("Hartford", "Thompson", "I", "I- 84"), road("Wallingford", "Middletown", "S", "State Rte 68")]
    towns = []
    for n in PLACES:
        cx, cz = p(n)
        ring = [] if n == "Mystic" else flat([(cx + 4000 * math.cos(a), cz + 4000 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
        towns.append({"n": n, "c": [round(cx, 1), round(cz, 1)], "ring": ring})
    mx, mz = p("Meriden")
    streets = []
    for i in range(-6, 7):
        streets.append({"k": "L", "n": "Street %d" % i, "p": flat([(mx - 2400, mz + i * 400.0), (mx + 2400, mz + i * 400.0 + 120.0)])})
        streets.append({"k": "L", "n": "Avenue %d" % i, "p": flat([(mx + i * 400.0, mz - 2400), (mx + i * 400.0 - 150.0, mz + 2400)])})
    meriden = {"streets": streets, "bounds": [mx - 2800, mz - 2800, mx + 2800, mz + 2800], "ring": towns[0]["ring"]}
    water = [{"n": "Synthetic Pond", "a": 1e6, "ring": flat([(mx + 3000 + 600 * math.cos(a), mz - 1500 + 400 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)])}]
    return h.astype(np.float32), roads, towns, water, meriden


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    os.makedirs(OUT, exist_ok=True)
    x0, z0, nx, nz = grid_layout()
    print("grid %d x %d at %.0f m (%.0f x %.0f km)" % (nx, nz, STEP, nx * STEP / 1000, nz * STEP / 1000))
    if args[0] == "--synthetic":
        h, roads, towns, water, meriden = synthetic(x0, z0, nx, nz)
        sources = ["SYNTHETIC stand-in data (made up; not Connecticut)"]
        syn = True
    else:
        raw = args[0]
        h, sources = read_dem(raw, x0, z0, nx, nz)
        roads = read_roads(raw)
        towns = read_towns(raw)
        water = read_water(raw)
        meriden = read_meriden(raw, towns)
        sources += ["US Census Bureau TIGER/Line 2024: tl_2024_09_prisecroads, tl_2024_09_cousub, tl_2024_09170_roads, tl_2024_091x0_areawater"]
        syn = False
    q = np.clip(np.round(h * 4.0), -32768, 32767).astype("<i2")
    raw_bytes = q.tobytes()
    with open(os.path.join(OUT, "heights.zst"), "wb") as f:
        f.write(zstandard.ZstdCompressor(level=19).compress(raw_bytes))
    meta = {"version": 1, "synthetic": syn, "projection": "EPSG:32618 (UTM 18N), metres from the centre; x east, z south",
            "centre_utm": [CX, CY], "grid": {"x0": x0, "z0": z0, "step": STEP, "nx": nx, "nz": nz, "quarter_metres": True, "bytes": len(raw_bytes)},
            "height_range_m": [round(float(h.min()), 1), round(float(h.max()), 1)], "sources": sources}
    for name, data in [("meta.json", meta), ("roads.json", {"roads": roads}), ("towns.json", {"towns": towns}), ("water.json", {"water": water}), ("meriden.json", meriden)]:
        with open(os.path.join(OUT, name), "w") as f:
            json.dump(data, f, separators=(",", ":"))
    for n in sorted(os.listdir(OUT)):
        print("  %-14s %8.1f KB" % (n, os.path.getsize(os.path.join(OUT, n)) / 1024))


if __name__ == "__main__":
    main()
