"""Side-by-side sheet: each original photo next to what the app made of it.
Usage: python3 tool/contact_sheet.py <out.png>"""
import glob, os, sys
from PIL import Image, ImageDraw

cell = 150
names = sorted({os.path.basename(f).rsplit('.', 1)[0] for f in glob.glob('test/photos/*.jpg') + glob.glob('test/photos/*.png')})
rows = []
for n in names:
    src = (glob.glob(f'test/photos/{n}.jpg') + glob.glob(f'test/photos/{n}.png'))[0]
    outs = sorted(glob.glob(f'build/photo_report/{n}-*.png'))
    rows.append((n, src, outs))
cols = 1 + max((len(o) for _, _, o in rows), default=1)
per_row = 4  # photo groups per sheet row
group_w = cols * cell
sheet = Image.new('RGB', (group_w * per_row, cell * ((len(rows) + per_row - 1) // per_row)), (200, 170, 200))
d = ImageDraw.Draw(sheet)
for i, (n, src, outs) in enumerate(rows):
    gx, gy = (i % per_row) * group_w, (i // per_row) * cell
    for j, path in enumerate([src] + outs):
        im = Image.open(path).convert('RGBA')
        im.thumbnail((cell - 8, cell - 8))
        x, y = gx + j * cell + (cell - im.width) // 2, gy + (cell - im.height) // 2
        sheet.paste(im, (x, y), im)
    d.text((gx + 4, gy + 2), n, fill=(0, 0, 0))
sheet.save(sys.argv[1])
