"""Turn a raw transparent render into an item icon like the others: fit to
256x256, a thick dark outline and a soft coloured glow.
python3 tools/finish_icon.py raw.png out.png [r,g,b glow]"""
import sys
from PIL import Image, ImageFilter, ImageChops
raw = Image.open(sys.argv[1]).convert("RGBA")
glow_rgb = tuple(int(v) for v in (sys.argv[3] if len(sys.argv) > 3 else "255,120,40").split(","))
im = raw.crop(raw.getchannel("A").getbbox())
k = 210 / max(im.size)
im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
canvas.alpha_composite(im, ((256 - im.width) // 2, (256 - im.height) // 2))
a = canvas.getchannel("A")
outline = a.filter(ImageFilter.MaxFilter(11))
glow = outline.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(8))
out = Image.new("RGBA", (256, 256), glow_rgb + (0,))
out.putalpha(glow.point(lambda v: int(v * 0.75)))
dark = Image.new("RGBA", (256, 256), (12, 12, 16, 0))
dark.putalpha(outline)
out.alpha_composite(dark)
out.alpha_composite(canvas)
out.save(sys.argv[2])
