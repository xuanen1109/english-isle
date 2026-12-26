# Renders the otter's keyframed animation loops (the face close-ups and the otter on the island) and
# writes the animated WebP files the app loads (../art/live/). The big otter's loops come from hf_sprites.py.
# Run render.sh first: the island otter's patches are cut out against its island pictures (out/final/).
# Needs Node with Playwright (and its Chromium), and Python with Pillow and NumPy. Takes about 30 minutes.
import json, os, subprocess, sys
import numpy as np
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, H)
import anim
from masks import dilate, components
O, A = os.path.join(H, 'out'), os.path.normpath(os.path.join(H, '..', 'art', 'live'))
OTTER = {"uCam": [0.9, 1.45, 7.0], "uTgt": [0.15, 0.83, 0.0], "uFov": 17.5}
FACE = {"uCam": [0.32, 1.40, 4.0], "uTgt": [0.02, 1.22, 0.0], "uFov": 21}
ISLAND = {"uCam": [0.0, 2.21, 11.0], "uV": 0.567, "uShift": -0.0815}
NS = [0, 15, 30, 60, 90, 120, 150]
# the window around the island otter that gets rendered again, in pixels of the 2640x606 island picture
X0, Y0, W, WH, FW, FH = 1126, 162, 402, 288, 2640, 606
# file, loop (anim.LOOPS), camera, size, WebP quality
# The whole-body sprites (otter-0, -1, -2) are AI-animated from the renders now: hf_sprites.py makes them.
# Their keyframed loops are still in anim.LOOPS ('idle', 'joy', 'sad'); add them back here to render those instead.
SPRITES = [('face-0', 'blink', FACE, 240, 82), ('face-1', 'joyface', FACE, 240, 76), ('face-2', 'sad', FACE, 240, 82)]

def run(name, shaders, w, h, base, frames):
    job = os.path.join(O, f'job-{name}.json')
    json.dump({"shaders": shaders, "W": w, "H": h, "AA": 3, "base": base, "frames": frames}, open(job, 'w'))
    r = subprocess.run(['node', os.path.join(H, 'runseq.js'), job], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stderr or r.stdout)
    print(name, r.stdout.strip().splitlines()[-1])

os.makedirs(O, exist_ok=True); os.makedirs(A, exist_ok=True)

# 1. the otter by itself: whole body, and the face close-up
for f, loop, cam, size, q in SPRITES:
    frames, files = anim.job_frames(loop, os.path.join(O, 'anim', f))
    run(f, 'otter_sdf.glsl,sprite.glsl', size, size, cam, frames)
    print(f'  {f}.webp', round(anim.webp(loop, files, os.path.join(A, f + '.webp'), quality=q) / 1024, 1), 'KB')

# 2. the otter on the island. Island pictures that look the same around the otter share one patch.
def crop(k):
    im = Image.open(os.path.join(O, 'final', f'isl-{k}.png')).convert('RGB')
    return np.asarray(im.crop((X0, Y0, X0 + W, Y0 + WH))).astype(int)
keys = [f'{s}-{t}' for t in 'dn' for s in range(7)]
crops = {k: crop(k) for k in keys}
groups = []
for k in keys:
    g = next((g for g in groups if g[0][-1] == k[-1] and np.abs(crops[g[0]] - crops[k]).max() <= 2), None)
    if g: g.append(k)
    else: groups.append([k])
frames, files = [], {}
for g in groups:
    s, t = g[0].split('-')
    fr, files[g[0]] = anim.job_frames('idle', os.path.join(O, 'anim', 'ov-' + g[0]), {"uN": NS[int(s)], "uNight": int(t == 'n')})
    frames += fr
run('island-otter', 'otter_sdf.glsl,island.glsl', W, WH, dict(ISLAND, uOff=[X0, FH - Y0 - WH], uFull=[FW, FH]), frames)

# one soft mask for every patch: whatever the motion changes, widened and feathered
ch = np.zeros((WH, W), bool); mx = np.zeros((WH, W), int)
for g in groups:
    for f in sorted(set(files[g[0]])):
        a = np.asarray(Image.open(f).convert('RGB')).astype(int)
        for k in g:
            d = np.abs(a - crops[k]).max(2); ch |= d > 3; mx = np.maximum(mx, d)
lab, sizes = components(ch)
keep = np.zeros_like(ch)
for i in range(1, len(sizes)):
    if sizes[i] >= 30: keep |= lab == i
near = dilate(keep, 8)  # small bits count only next to the otter: lone specks are ray-stepping noise
for i in range(1, len(sizes)):
    if sizes[i] < 30 and (near & (lab == i)).any(): keep |= lab == i
core = dilate(keep, 6); alpha = core.astype(float); prev = core
for k in range(1, 6):
    nxt = dilate(prev); alpha[nxt & ~prev] = 1 - k / 6; prev = nxt
ys, xs = np.nonzero(alpha > 0)
bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
assert bx0 > 0 and by0 > 0 and bx1 < W and by1 < WH, 'the motion reaches the edge of the window: make the window bigger'
for g in groups:
    n = anim.webp('idle', files[g[0]], os.path.join(A, f'ot-{g[0]}.webp'), quality=80,
                  alpha=alpha[by0:by1, bx0:bx1], crop=(bx0, by0, bx1, by1))
    print(f'  ot-{g[0]}.webp', round(n / 1024, 1), 'KB, for', ' '.join(g))
ax, ay, w = X0 + bx0, Y0 + by0, bx1 - bx0
ovg = {t: [next(int(g[0].split('-')[0]) for g in groups if f'{s}-{t}' in g) for s in range(7)] for t in 'dn'}
print('\nKeep these two lines of the app in step with the patches:')
print(f'  .scene .ot{{left:{ax / FW * 100:.4f}%;top:{ay / FH * 100:.4f}%;width:{w / FW * 100:.4f}%;...}}')
print('  const OVG=' + json.dumps(ovg, separators=(',', ':')) + ';')
