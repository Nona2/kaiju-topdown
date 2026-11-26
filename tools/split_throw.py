"""Splits art/skullheadthrowmaster.png into the grey thrower and the brown victim.

Brown (saturated) pixels are the victim, grey ones the thrower. Black outlines and claws (too
dark to tell) go to the nearest coloured pixel. Small grey specks inside the brown body (its
highlights) are moved to the victim.
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

ART = sys.argv[1]
src = np.array(Image.open(ART + '/skullheadthrowmaster.png').convert('RGBA'))
a = src.astype(int)
op = a[..., 3] > 0
mx = a[..., :3].max(-1)
mn = a[..., :3].min(-1)
dark = op & (mx < 40)
brown = op & ~dark & ((mx - mn) > 20)
grey = op & ~dark & ~brown

# Pale patches mostly ringed by brown are the victim's: its skull (split up by orange seams) and
# highlights. The thrower's skull sits in the thrower's grey body instead.
pale = grey & (mx >= 150)  # Skulls and highlights; the bodies are mid-grey (~123).
comp, n = ndimage.label(pale)
speck = np.zeros_like(grey)
objs = ndimage.find_objects(comp)
for i, sl in enumerate(objs, start=1):
    pad = tuple(slice(max(s.start - 4, 0), s.stop + 4) for s in sl)
    me = comp[pad] == i
    ring = ndimage.binary_dilation(me, iterations=3) & ~me & op[pad]
    nb = brown[pad][ring].sum()
    if nb > 0 and nb >= 0.4 * ring.sum():
        speck[pad] |= me
brown |= speck
grey &= ~speck

# Dark pixels: whichever coloured pixel is nearest.
labels = np.zeros(op.shape, np.int8)
labels[grey] = 1
labels[brown] = 2
_, (iy, ix) = ndimage.distance_transform_edt(labels == 0, return_indices=True)
nearest = labels[iy, ix]
victim = brown | (dark & (nearest == 2))
thrower = grey | (dark & (nearest == 1))

for name, mask in (('thrower', thrower), ('victim', victim)):
    out = src.copy()
    out[~mask] = 0
    Image.fromarray(out).save(f'{ART}/skullhead_throw_{name}.png', optimize=True)
    # Game size: a quarter, like skullhead_td.png (cells 96 x 54).
    small = Image.fromarray(out).resize((960, 270), Image.Resampling.LANCZOS)
    small.save(f'{ART}/skullhead_throw_{name}_td.png', optimize=True)
print('thrower px', thrower.sum(), 'victim px', victim.sum(), 'specks', speck.sum())
