#!/usr/bin/env python3
"""Turns the AI-animated otter clips into the app's animated sprites.

The clips in hf/ were made with Higgsfield (MAGI-2 model) from this folder's own 3D renders:
each one starts and ends on the same rendered picture, so it loops without a seam.
See hf/README.md for how each clip was made.

usage (from this folder):  python3 hf_sprites.py [idle] [joy] [sad]     (default: all three)
needs ffmpeg, NumPy and Pillow. Writes ../art/live/otter-0.webp (idle), otter-1.webp (joy)
and otter-2.webp (sad).

How a clip becomes a sprite:
  - the otter is cut out of the flat studio backdrop by colour: a pixel that is a lighter or darker
    copy of the backdrop is floor, one far from every shade of it is otter, in between is soft edge
  - darker-than-backdrop pixels become soft black, so whiskers and the floor shadow are kept
  - anything enclosed by the otter's outline (eyes, nose, mouth) is made solid, in its own colour
  - brief flicker from video grain is removed by a 5-frame median wherever a pixel only wobbles;
    real motion passes through unchanged
  - every 2nd frame of the 25 fps clip is kept (12.5 fps); the idle and sad loops rest a moment
    on their first frame
"""
import glob, os, subprocess, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get('SPRITE_OUT') or os.path.join(HERE, '..', 'art', 'live')   # SPRITE_OUT: write elsewhere
# key: (sprite, clip, size in px, rest on the first frame in ms, WebP quality)
SPRITES = {
    'idle': ('otter-0', 'hf/idle.mp4', 300, 1000, 66),
    # the joy clip was made from the picture shrunk to 80% with room above for the hops;
    # the app shows it 1.25x larger (CSS: .otter.j), which puts it exactly where the others are
    'joy': ('otter-1', 'hf/joy.mp4', 340, 0, 66),
    'sad': ('otter-2', 'hf/sad.mp4', 300, 600, 66),
}
BACKDROP = (155, 195, 208)   # the flat studio colour the clips were made on
WORK = 720                   # frames are cut out at this size, then scaled down
STEP = 2                     # keep every 2nd frame of the 25 fps clip
T0, T1 = 0.035, 0.11         # colour distance from the backdrop's shades: all floor .. all otter
SH, OFF = 0.85, 0.06         # strength of the soft black; fainter shading than OFF (the floor's rim) is dropped


def blur(x, n=1):
    """n passes of a 3x3 box blur, edges repeated."""
    for _ in range(n):
        p = np.pad(x, [(1, 1), (1, 1)] + [(0, 0)] * (x.ndim - 2), mode='edge')
        x = sum(p[i:i + x.shape[0], j:j + x.shape[1]] for i in range(3) for j in range(3)) / 9
    return x


def enclosed(af):
    """Pixels the otter's outline encloses: flood the outside from the corners (at half size)."""
    h, w = af.shape
    m = Image.fromarray(np.where(af > 0.5, 0, 255).astype(np.uint8)).resize((w // 2, h // 2), Image.BOX)
    m = m.point(lambda v: 255 if v > 127 else 0)
    for xy in ((0, 0), (w // 2 - 1, 0), (0, h // 2 - 1), (w // 2 - 1, h // 2 - 1)):
        if m.getpixel(xy) == 255:
            ImageDraw.floodfill(m, xy, 128)
    return np.asarray(m.resize((w, h), Image.NEAREST)) == 255


def steady(X, limit):
    """5-frame median (the loop wraps) wherever a pixel only wobbles by less than `limit`."""
    n, out = len(X), np.empty_like(X)
    for t in range(n):
        win = X[[(t + k) % n for k in range(-2, 3)]]
        med = np.median(win, 0)
        out[t] = np.where(win.max(0) - win.min(0) < limit, med, X[t])
    return out


def cut(frame_files):
    B = np.array(BACKDROP, np.float32) / 255
    AF, DK, COL = [], [], []
    for f in frame_files:
        C = np.asarray(Image.open(f).convert('RGB')).astype(np.float32) / 255
        s = (C @ B) / (B @ B)                                     # the backdrop shade nearest this pixel
        r = blur(np.linalg.norm(C - s[..., None] * B, axis=2))    # how far it is from any shade of it
        t = np.clip((r - T0) / (T1 - T0), 0, 1)
        af = t * t * (3 - 2 * t)
        dk = np.clip((1 - blur(s, 2)) * SH - OFF, 0, 0.75)
        F = np.where(af[..., None] > 0.02, (C - (1 - af[..., None]) * (s[..., None] * B)) / np.maximum(af[..., None], 0.02), 0)
        e = blur(enclosed(af).astype(np.float32)) > 0.05
        AF.append(np.where(e, 1.0, af))
        DK.append(np.where(e, 0.0, dk))
        COL.append(np.clip(np.where(e[..., None], C, F), 0, 1))
    return steady(np.stack(AF), 0.6), steady(np.stack(DK), 0.3), COL


def sprite_frame(af, dk, F, size):
    a = af + dk * (1 - af)
    rgb = np.where(a[..., None] > 0, F * af[..., None] / np.maximum(a[..., None], 1e-4), 0)
    pm = np.dstack([rgb * a[..., None], a])                       # scaled down premultiplied, for clean edges
    im = Image.fromarray((pm * 255).round().clip(0, 255).astype(np.uint8), 'RGBA').resize((size, size), Image.LANCZOS)
    q = np.asarray(im).astype(np.float32)
    al = q[..., 3]
    q[..., :3] = np.where(al[..., None] > 0, q[..., :3] * 255 / np.maximum(al[..., None], 1), 0)
    q[..., 3] = np.where(al < 4, 0, np.where(al > 251, 255, np.round(al / 8) * 8))   # fewer soft levels compress better
    return Image.fromarray(q.clip(0, 255).round().astype(np.uint8), 'RGBA')


def build(key, keep=None):
    name, clip, size, hold, quality = SPRITES[key]
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(HERE, clip), '-vf',
                        f'scale={WORK}:{WORK}:flags=lanczos', os.path.join(tmp, '%03d.png')], check=True)
        files = sorted(glob.glob(os.path.join(tmp, '*.png')))[:-1]   # the last frame repeats the first
        AF, DK, COL = cut(files)
    frames = [sprite_frame(AF[i], DK[i], COL[i], size) for i in range(0, len(files), STEP)]
    if keep:
        os.makedirs(keep, exist_ok=True)
        for i, im in enumerate(frames):
            im.save(os.path.join(keep, f'{i:03d}.png'))
    ms = round(1000 * STEP / 25)
    out = os.path.join(OUT, name + '.webp')
    frames[0].save(out, 'WEBP', save_all=True, append_images=frames[1:], duration=[ms + hold] + [ms] * (len(frames) - 1),
                   loop=0, quality=quality, alpha_quality=60, method=6, minimize_size=True)
    print(f'{name}.webp: {len(frames)} frames, {size}px, {os.path.getsize(out) // 1024} KB')


if __name__ == '__main__':
    keep = os.environ.get('KEEP_FRAMES')       # optional folder to keep the sprite's frames in, for checking
    for k in sys.argv[1:] or list(SPRITES):
        build(k, keep and os.path.join(keep, k))
