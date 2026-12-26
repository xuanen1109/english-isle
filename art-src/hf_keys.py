#!/usr/bin/env python3
"""Makes the starting pictures that the AI clips in hf/ were made from.

usage (from this folder):  python3 hf_keys.py
needs Node with Playwright (and its Chromium), and Python with NumPy and Pillow.
Writes out/hf/key-idle.png, key-joy.png and key-sad.png (1080x1080).

Each is the 3D otter (the same camera as the app's sprites) on the flat studio colour that
hf_sprites.py cuts it out from. The joy picture is shrunk to 80% with room above, so the hops fit
in the frame; the app shows that clip 1.25x larger, which puts it where the others are.
"""
import json, os, subprocess
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out', 'hf')
CAM = {"uCam": [0.9, 1.45, 7.0], "uTgt": [0.15, 0.83, 0.0], "uFov": 17.5}
BACKDROP = np.array([156, 195, 208], np.float32)
S = 1080


def render(mood):
    png = os.path.join(OUT, f'otter-{mood}-{S}.png')
    subprocess.run(['node', os.path.join(HERE, 'run.js'), 'otter_sdf.glsl,sprite.glsl', png, str(S), str(S), '3',
                    json.dumps({"uMood": mood, **CAM})], check=True)
    return np.asarray(Image.open(png).convert('RGBA')).astype(np.float32)


def on_backdrop(rgba):
    a = rgba[..., 3:4] / 255
    return Image.fromarray((rgba[..., :3] * a + BACKDROP * (1 - a)).round().clip(0, 255).astype(np.uint8))


os.makedirs(OUT, exist_ok=True)
for name, mood in (('idle', 0), ('sad', 2)):
    on_backdrop(render(mood)).save(os.path.join(OUT, f'key-{name}.png'))

# joy: fade the floor shadow out near the left and right edges (it runs into them), shrink to 80%
A = render(1)
rgb, al = A[..., :3], A[..., 3]
shadow = (rgb.max(2) < 60) & (al < 230)
x = np.arange(S)[None, :]
al = np.where(shadow, al * np.clip(np.minimum(x, S - 1 - x) / 110, 0, 1), al)
w = round(S * 0.8)
pm = np.dstack([rgb * al[..., None] / 255, al])
small = np.asarray(Image.fromarray(pm.round().clip(0, 255).astype(np.uint8), 'RGBA').resize((w, w), Image.LANCZOS)).astype(np.float32)
canvas = np.zeros((S, S, 4), np.float32)
canvas[226:226 + w, (S - w) // 2:(S - w) // 2 + w] = small[:S - 226]
Image.fromarray((canvas[..., :3] + BACKDROP * (1 - canvas[..., 3:4] / 255)).round().clip(0, 255).astype(np.uint8)).save(os.path.join(OUT, 'key-joy.png'))
print('wrote', ', '.join(f'out/hf/key-{n}.png' for n in ('idle', 'joy', 'sad')))
