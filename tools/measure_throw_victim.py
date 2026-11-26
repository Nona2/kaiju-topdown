"""Prints, for each cell of art/skullhead_throw_victim_td.png, where the victim's body is
(relative to the thrower's anchor) and which way its head points, as a GDScript array for
skins.gd. Run after split_throw.py:  python tools/measure_throw_victim.py art
"""
import math
import sys
import numpy as np
from PIL import Image

ART = sys.argv[1]
W, H = 96, 54
ANCHOR = (50, 27)  # Thrower's body centre in a cell (same as skullhead_td.png).
v = np.array(Image.open(f'{ART}/skullhead_throw_victim_td.png').convert('RGBA')).astype(int)
rows = []
last_angle = math.pi  # Facing the thrower.
for i in range(42):
    r, c = divmod(i, 10)
    cell = v[r * H:(r + 1) * H, c * W:(c + 1) * W]
    alpha = cell[..., 3] > 128
    if alpha.sum() < 40:
        rows.append(None)
        continue
    ys, xs = np.nonzero(alpha)
    cx, cy = xs.mean(), ys.mean()
    # Head: the pale skull (or its light orange face); the body is darker brown.
    light = alpha & (cell[..., :3].max(-1) >= 150)
    if light.sum() >= 6:
        hy, hx = np.nonzero(light)
        dx, dy = hx.mean() - cx, hy.mean() - cy
        if dx * dx + dy * dy > 4:
            last_angle = math.atan2(dy, dx)
    rows.append((cx - ANCHOR[0], cy - ANCHOR[1], last_angle))

out = []
for i, row in enumerate(rows):
    if row is None:
        out.append('null')
    else:
        out.append('[Vector2(%.1f, %.1f), %.2f]' % row)
print('[' + ', '.join(out) + ']')
