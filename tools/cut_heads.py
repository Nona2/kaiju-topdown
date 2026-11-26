"""Cuts the head sprites out of a green-screen head sheet (the layout of the head-and-hands
characters' sheets: 5 rows of front faces - idle, move, take hit, attack / roar, hurt - then the
"turn to directions" block: up, up right, right, down right; two rows) and saves the ones the game
uses.

  python tools/cut_heads.py "<sheet.png>" "<out folder>" [key_lo key_hi]

Saves head_s (front), head_n (the sheet's "up": also a front view, there's no back of the
head), head_ne / head_se (up right, both rows), head_e (right: whichever of the two is least
covered in green effect), face_hit and face_roar (front faces for being hit and roaring), plus
preview.png.

The background is keyed out by its distance from the sheet's background colour, with the lime
fringe the green screen leaves on the edges taken off (bright lime pixels near an edge), and each
head is the biggest blob in its box (loose effect bits are dropped).
"""
import os
import sys
from collections import Counter

import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
# Optional: how far from the background colour a pixel starts to show, and is solid (a green head
# on a green screen needs these low, or holes get keyed out of it).
KEY_LO, KEY_HI = (float(sys.argv[3]), float(sys.argv[4])) if len(sys.argv) > 4 else (45.0, 95.0)
os.makedirs(out, exist_ok=True)
im = Image.open(src).convert('RGBA')
a = np.array(im).astype(float)
rgb = a[..., :3]
bg = np.array(Counter(map(tuple, rgb.reshape(-1, 3)[::7].astype(int))).most_common(1)[0][0], float)
dist = np.sqrt(((rgb - bg) ** 2).sum(-1))

# Find the heads: big blobs, taller than a line of text.
fg = ndimage.binary_opening(dist > 60, iterations=2)
lab, _ = ndimage.label(fg)
blobs = []
for i, sl in enumerate(ndimage.find_objects(lab), start=1):
    h = sl[0].stop - sl[0].start
    w = sl[1].stop - sl[1].start
    if (lab[sl] == i).sum() > 5000 and h > 70:
        blobs.append(((sl[0].start + sl[0].stop) / 2, (sl[1].start + sl[1].stop) / 2, sl))
# The faces: the first five rows (middles within 40 px make a row), each left to right.
blobs.sort()
rows, cur = [], []
for b in blobs:
    if cur and b[0] - cur[-1][0] > 40:
        rows.append(sorted(cur, key=lambda b: b[1]))
        cur = []
    cur.append(b)
rows.append(sorted(cur, key=lambda b: b[1]))
idle, move, hit, roar, hurt = rows[:5]
faces_end = max(b[2][0].stop for b in hurt) + 20


def split(sl):
    """Two heads touching one above the other: cut at the thinnest row near the middle."""
    h = sl[0].stop - sl[0].start
    if h < 150:
        return [sl]
    prof = fg[sl].sum(1)
    lo, hi = int(h * 0.35), int(h * 0.65)
    cut_y = sl[0].start + lo + int(np.argmin(prof[lo:hi]))
    return [(slice(sl[0].start, cut_y), sl[1]), (slice(cut_y, sl[0].stop), sl[1])]


# The turn block: sorted into its four columns (up, up right, right, down right) by where they
# sit across the sheet, top one first. (The banner and the rubble are too wide to be a head.)
W = a.shape[1]
cols = {0: [], 1: [], 2: [], 3: []}
for b in blobs:
    sl = b[2]
    w = sl[1].stop - sl[1].start
    if b[0] < faces_end or w > 200:
        continue
    frac = b[1] / W
    col = min(range(4), key=lambda c: abs(frac - [0.19, 0.36, 0.52, 0.75][c]))
    for part in split(sl):
        cols[col].append(part)
for c in cols:
    cols[c].sort(key=lambda sl: sl[0].start)
up, up_right, right = cols[0], cols[1], cols[2]
assert up and up_right and right, {c: len(v) for c, v in cols.items()}


def cut(sl, pad=8):
    y0, y1 = max(sl[0].start - pad, 0), min(sl[0].stop + pad, a.shape[0])
    x0, x1 = max(sl[1].start - pad, 0), min(sl[1].stop + pad, a.shape[1])
    c = rgb[y0:y1, x0:x1].copy()
    d = dist[y0:y1, x0:x1]
    alpha = np.clip((d - KEY_LO) / (KEY_HI - KEY_LO), 0.0, 1.0)
    # Keep the biggest blob only.
    body, n = ndimage.label(alpha > 0.5)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(body), body, range(1, n + 1))
        keep = body == (np.argmax(sizes) + 1)
        keep = ndimage.binary_dilation(keep, iterations=2)
        alpha *= keep
    # The lime fringe: near the edge, bright pixels much greener than they are red or blue.
    edge = ndimage.binary_dilation(alpha < 0.99, iterations=3)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    lime = edge & (g > 120) & (g > 1.35 * np.maximum(r, b)) & (d < 90)  # (not a green head's own edge)
    alpha[lime] = 0.0
    # Pull the last of the green out of what's left on the edge.
    edge2 = ndimage.binary_dilation(alpha < 0.99, iterations=2) & (alpha > 0)
    g[edge2] = np.minimum(g[edge2], np.maximum(r[edge2], b[edge2]) * 1.1)
    alpha = ndimage.grey_erosion(alpha, size=(2, 2))
    img = np.dstack([c, alpha * 255.0]).clip(0, 255).astype(np.uint8)
    out_im = Image.fromarray(img, 'RGBA')
    return out_im.crop(out_im.getbbox())


def greenness(sl):
    c = rgb[sl]
    m = dist[sl] > 60
    r, g, b = c[..., 0][m], c[..., 1][m], c[..., 2][m]
    return float(((g > 1.3 * np.maximum(r, b)) & (g > 90)).mean())


picks = {
    'head_s': idle[0][2],
    'head_n': up[0],
    'head_ne': up_right[0],
    'head_se': up_right[-1],
    'head_e': min(right, key=greenness),
    'face_hit': hit[1][2],
    'face_roar': min(roar, key=lambda b: b[2][1].stop - b[2][1].start)[2],  # (not two run together)
}
saved = []
for name, sl in picks.items():
    p = cut(sl)
    p.save(os.path.join(out, name + '.png'))
    saved.append(p)

prev = Image.new('RGBA', (sum(p.width for p in saved) + 10 * len(saved), max(p.height for p in saved) + 10), (90, 90, 110, 255))
x = 5
for p in saved:
    prev.paste(p, (x, 5), p)
    x += p.width + 10
prev.save(os.path.join(out, 'preview.png'))
print(os.path.basename(src), 'faces', [len(r) for r in rows[:5]], 'turns', [len(v) for v in cols.values()], '-> saved', len(saved))
