"""The Finale's Earth (Nov 10, 2026): Rauel's reference picture is a round map
of the world centred on the North Pole, Antarctica its white rim. This makes
one from public-domain land data: the GLOBE 1 km dataset (NOAA), through the
global-land-mask package (MIT; its data file, globe_combined_mask_compressed.npz).

  pip download global-land-mask --no-deps -d <dir>; unzip the .whl into <pkgdir>
  python3 -I tools/make_earth_map.py <pkgdir> assets/finale/earth_map.jpg

Azimuthal equidistant: the distance from the centre is 90 minus the latitude,
Greenwich straight down. Sea blue (lighter near coasts), land green, desert
inland round the tropics, tundra to the north, ice at both ends; past the
South Pole (the map's edge) all white.
"""
import sys, numpy as np
sys.path.insert(0, sys.argv[1])
from global_land_mask import globe
from PIL import Image, ImageFilter
N = 2048
y, x = np.mgrid[0:N, 0:N]
u = (x + 0.5) / N * 2 - 1
v = (y + 0.5) / N * 2 - 1
r = np.sqrt(u * u + v * v)
lat = 90.0 - np.clip(r, 0, 1) * 180.0
lon = np.degrees(np.arctan2(u, v))          # Greenwich down the image (like the reference)
land = globe.is_land(lat.clip(-89.99, 89.99), ((lon + 180) % 360) - 180)
rng = np.random.default_rng(7)
noise = np.array(Image.fromarray((rng.random((256, 256)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)).astype(float) / 255.0
img = np.zeros((N, N, 3))
# Sea: deep blue, lighter toward the coasts.
lm = Image.fromarray((land * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))
near = np.array(lm).astype(float) / 255.0
sea = np.array([0.07, 0.24, 0.48]) * (1 - near[..., None] * 0.4) + np.array([0.18, 0.5, 0.62]) * near[..., None] * 0.4
img[:] = sea
alat = np.abs(lat)
green = np.array([0.22, 0.42, 0.16])
dark = np.array([0.12, 0.3, 0.12])
tan = np.array([0.72, 0.6, 0.38])
tundra = np.array([0.45, 0.45, 0.32])
inland = np.array(Image.fromarray((land * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(28))).astype(float) / 255.0
band = np.exp(-((alat - 24.0) / 9.0) ** 2)
desert = np.clip((band * inland * 1.6 + (noise - 0.5) * 0.8 - 0.55) * 3.0, 0, 1)
col = green * (1 - noise[..., None] * 0.4) + dark * noise[..., None] * 0.4
col = col * (1 - desert[..., None]) + tan * desert[..., None]
tk = np.clip((lat - 55.0) / 12.0 + (noise - 0.5) * 0.6, 0, 1)[..., None]
col = col * (1 - tk) + tundra * tk
ice = (lat > 72) | (lat < -60)
col = np.where(ice[..., None], np.array([0.95, 0.96, 0.98]), col)
img = np.where(land[..., None], col, img)
# Sea ice round the poles.
img = np.where(((lat > 80) & ~land)[..., None], np.array([0.9, 0.93, 0.96]), img)
# Past the South Pole (the edge of the map): white.
img = np.where((r >= 1.0)[..., None], np.array([0.95, 0.96, 0.98]), img)
Image.fromarray((img.clip(0, 1) * 255).astype(np.uint8)).save(sys.argv[2], quality=90)
print("saved", sys.argv[2])
