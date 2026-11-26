"""Makes the colour variants' sprite sheets from the originals.

  Red / Purple / Gold / Pink Kaiju: the green kaiju with every colour's hue turned.
  Marship / Crimson Skull / Jade Skull: Skull Head (grey) tinted: each grey is multiplied by a tint, so the
             whites stay light and the shading stays.

Run from the project folder:  python tools/recolor.py art
"""
import sys
import numpy as np
from PIL import Image

ART = sys.argv[1]


def hue_shift(src, dst, shift):
    im = Image.open(f'{ART}/{src}').convert('RGBA')
    a = np.array(im)
    hsv = np.array(Image.fromarray(a[..., :3]).convert('HSV')).astype(int)
    hsv[..., 0] = (hsv[..., 0] + int(shift * 255)) % 256
    rgb = np.array(Image.fromarray(hsv.astype(np.uint8), 'HSV').convert('RGB'))
    out = np.dstack([rgb, a[..., 3]])
    Image.fromarray(out.astype(np.uint8), 'RGBA').save(f'{ART}/{dst}', optimize=True)


def tint(src, dst, col):
    a = np.array(Image.open(f'{ART}/{src}').convert('RGBA')).astype(float)
    grey = a[..., :3].mean(-1, keepdims=True) / 255.0
    # Darks and mids take the tint; the lightest parts lean back toward white.
    light = np.clip((grey - 0.6) / 0.4, 0, 1)
    rgb = grey * np.array(col) * (1 - light * 0.5) + grey * light * 0.5
    out = np.dstack([np.clip(rgb * 255, 0, 255), a[..., 3]])
    Image.fromarray(out.astype(np.uint8), 'RGBA').save(f'{ART}/{dst}', optimize=True)


# Red Kaiju.
hue_shift('fiverrtopdown.png', 'variant_red_kaiju.png', -0.22)
hue_shift('green_portrait.png', 'variant_red_kaiju_portrait.png', -0.22)
# Marship.
MARSHIP = (0.45, 0.8, 1.15)
tint('skullhead_td.png', 'variant_marship_td.png', MARSHIP)
tint('skullhead_throw_thrower_td.png', 'variant_marship_throw_thrower_td.png', MARSHIP)
tint('skullhead_portrait.png', 'variant_marship_portrait.png', MARSHIP)
# Purple Kaiju and Gold Kaiju.
hue_shift('fiverrtopdown.png', 'variant_purple_kaiju.png', 0.53)
hue_shift('green_portrait.png', 'variant_purple_kaiju_portrait.png', 0.53)
hue_shift('fiverrtopdown.png', 'variant_gold_kaiju.png', -0.12)
hue_shift('green_portrait.png', 'variant_gold_kaiju_portrait.png', -0.12)
# Pink Kaiju.
hue_shift('fiverrtopdown.png', 'variant_pink_kaiju.png', 0.62)
hue_shift('green_portrait.png', 'variant_pink_kaiju_portrait.png', 0.62)
# Crimson Skull and Jade Skull.
for name, col in (('crimson_skull', (1.25, 0.45, 0.4)), ('jade_skull', (0.55, 1.15, 0.6))):
    tint('skullhead_td.png', f'variant_{name}_td.png', col)
    tint('skullhead_throw_thrower_td.png', f'variant_{name}_throw_thrower_td.png', col)
    tint('skullhead_portrait.png', f'variant_{name}_portrait.png', col)
print('ok')
