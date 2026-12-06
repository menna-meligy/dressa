"""Draws the Dressa app icon (a hanger on clay red) at every size the
web, iOS and Android builds need. Run from the project root:
    python3 tool/make_icons.py
"""
import glob, re
from PIL import Image, ImageDraw

CLAY, PAPER = (178, 69, 47), (255, 247, 240)

def icon(px, pad=0.0):
    """pad: extra margin, for Android/web maskable icons that get cropped."""
    S = 1024
    im = Image.new("RGB", (S, S), CLAY)
    d = ImageDraw.Draw(im)
    scale = S / 100 * (1 - 2 * pad) * 0.92
    ox = S / 2 - 50 * scale
    oy = S / 2 - 49 * scale
    P = lambda x, y: (ox + x * scale, oy + y * scale)
    w = int(7 * scale)
    def line(pts):
        d.line([P(*p) for p in pts], fill=PAPER, width=w, joint="curve")
        for p in pts:
            x, y = P(*p)
            d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=PAPER)
    line([(50, 44), (12, 72), (88, 72), (50, 44), (50, 36)])
    x0, y0 = P(41, 18); x1, y1 = P(59, 36)
    d.arc([x0 - w / 2, y0 - w / 2, x1 + w / 2, y1 + w / 2], 180, 450, fill=PAPER, width=w)
    ex, ey = P(41, 27)
    d.ellipse([ex - w / 2, ey - w / 2, ex + w / 2, ey + w / 2], fill=PAPER)
    return im.resize((px, px), Image.LANCZOS)

for f, px in [("web/icons/Icon-192.png", 192), ("web/icons/Icon-512.png", 512), ("web/favicon.png", 64)]:
    icon(px).save(f)
for f, px in [("web/icons/Icon-maskable-192.png", 192), ("web/icons/Icon-maskable-512.png", 512)]:
    icon(px, pad=0.1).save(f)
for f in glob.glob("ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png"):
    icon(Image.open(f).size[0]).save(f)
for f in glob.glob("android/app/src/main/res/mipmap-*/ic_launcher.png"):
    icon(Image.open(f).size[0], pad=0.06).save(f)
print("icons written")
