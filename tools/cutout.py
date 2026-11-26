"""Takes the background out of a head-and-hands sprite sheet and cuts it into separate sprites.

  python tools/cutout.py "<sheet.png>" "<out folder>"

1. Background: every pixel close to the sheet's background colour (the most common colour)
   becomes transparent; pixels a little closer fade out, so the edges stay soft. The sprites
   have dark outlines, so this doesn't eat into them. Their baked-in shadows go too (the game
   draws its own).
2. Sprites: what's left is grouped into blobs (a sprite plus its effects, like speed lines or a
   spark, counts as one). Text labels and the sheet's panel borders are dropped: blobs that are
   very long and thin, or made of letter-sized bits in a row.
3. Saves <out>/clean.png (the whole sheet, background gone, labels gone) and one PNG per sprite,
   numbered row by row, plus <out>/preview.png (every sprite numbered, on a checkerboard).
"""
import os
import sys
from collections import Counter

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
im = Image.open(src).convert('RGBA')
a = np.array(im).astype(int)
rgb = a[..., :3]

bg = np.array(Counter(map(tuple, rgb.reshape(-1, 3)[::5])).most_common(1)[0][0])
dist = np.sqrt(((rgb - bg) ** 2).sum(-1))
# Fully gone under HARD, fading in up to SOFT.
HARD, SOFT = 16.0, 34.0
alpha = np.clip((dist - HARD) / (SOFT - HARD), 0.0, 1.0)
fg = alpha > 0.5

# Text: letters are small separate bits, all one colour, the opposite of the background (pale on
# a dark sheet, near-black on a white one). Drop those before grouping.
light_bg = bg.mean() > 128
pieces, pn = ndimage.label(fg, structure=np.ones((3, 3)))
for i, sl in enumerate(ndimage.find_objects(pieces), start=1):
    h = sl[0].stop - sl[0].start
    w = sl[1].stop - sl[1].start
    if h > 26 or w > 30:
        continue
    px = rgb[sl][pieces[sl] == i]
    spread = (px.max(-1) - px.min(-1)).mean()
    if spread > 30:
        continue  # Coloured: a spark or an effect, not a letter.
    tone = px.mean()
    if (light_bg and tone < 90) or (not light_bg and tone > 150):
        fg[sl] &= pieces[sl] != i

# Blobs: merge nearby bits (a fist and its speed lines) into one sprite.
merged = ndimage.binary_dilation(fg, iterations=3)
lab, n = ndimage.label(merged)
keep = np.zeros(fg.shape, bool)
boxes = []
for i, sl in enumerate(ndimage.find_objects(lab), start=1):
    h = sl[0].stop - sl[0].start
    w = sl[1].stop - sl[1].start
    part = (lab[sl] == i) & fg[sl]
    count = part.sum()
    if count < 120:
        continue  # Specks.
    if (w > 260 and h < 24) or (h > 260 and w < 24) or w > 700 or h > 700:
        continue  # Panel borders and long rules.
    # Text that got through as whole words: a short blob with no colour in it at all (labels are
    # white, black or both; a sprite always has some colour: its spread is 15 or more).
    px = rgb[sl][part]
    if h < 60 and (px.max(-1) - px.min(-1)).mean() < 11:
        continue
    boxes.append((sl[0].start, sl[1].start, sl[0].stop, sl[1].stop, i))
    keep[sl] |= (lab[sl] == i)

clean = a.copy()
clean[..., 3] = (alpha * 255).astype(int) * (keep & fg | (keep & (alpha > 0))).astype(int)
clean_img = Image.fromarray(clean.astype(np.uint8), 'RGBA')
clean_img.save(os.path.join(out, 'clean.png'))

# Row by row: sort by the box's middle, grouping boxes whose middles are within a row height.
boxes.sort(key=lambda b: (b[0] + b[2]) / 2)
rows, cur = [], []
for b in boxes:
    mid = (b[0] + b[2]) / 2
    if cur and mid - (cur[-1][0] + cur[-1][2]) / 2 > 40:
        rows.append(cur)
        cur = []
    cur.append(b)
if cur:
    rows.append(cur)
crops = []
for r in rows:
    for b in sorted(r, key=lambda b: b[1]):
        y0, x0, y1, x1, i = b
        piece = clean_img.crop((x0, y0, x1, y1))
        crops.append(piece)
        piece.save(os.path.join(out, 'sprite_%03d.png' % len(crops)))

# Preview: a checkerboard so the transparency shows, every sprite numbered.
cols = 10
cell = 150
prev = Image.new('RGB', (cols * cell, ((len(crops) + cols - 1) // cols) * (cell + 16)), (200, 200, 200))
d = ImageDraw.Draw(prev)
for y in range(0, prev.height, 10):
    for x in range(0, prev.width, 10):
        if (x // 10 + y // 10) % 2:
            d.rectangle([x, y, x + 9, y + 9], fill=(160, 160, 170))
for k, c in enumerate(crops):
    t = c.copy()
    t.thumbnail((cell - 10, cell - 10))
    x = (k % cols) * cell
    y = (k // cols) * (cell + 16)
    prev.paste(t, (x + 5, y + 16), t)
    d.text((x + 4, y + 2), str(k + 1), fill=(200, 0, 0))
prev.save(os.path.join(out, 'preview.png'))
print('background', tuple(bg), '-> sprites:', len(crops))
