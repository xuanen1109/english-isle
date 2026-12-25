# Otter animation loops: keyframed poses, frame timing, render jobs and animated WebP assembly.
# Most of each loop is a still hold; the otter blinks, tilts its head or flicks its tail now and then,
# so only a few frames change, and only in a small area.
import math, os
def ss(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
def track(keys):
    """smoothstep between (time, value) keys; holds before the first and after the last"""
    if callable(keys): return keys
    k = sorted(keys)
    def f(t):
        if not k: return 0.0
        if t <= k[0][0]: return k[0][1]
        for (t0, v0), (t1, v1) in zip(k, k[1:]):
            if t <= t1: return v0 + (v1 - v0) * ss((t - t0) / (t1 - t0))
        return k[-1][1]
    return f
def blink(c, w=0.12, top=0.92): return [(c - w, 0.0), (c, top), (c + w, 0.0)]
WAG = 0.4  # seconds per tail wag when happy
LOOPS = {
    # standing, looking around now and then
    'idle': dict(L=7.0, mood=0, tracks=dict(
        blink=blink(1.72) + blink(3.82),
        hr=[(2.60, 0), (3.20, 0.07), (4.40, 0.07), (5.00, 0)],
        hy=[(2.60, 0), (3.20, 0.09), (4.40, 0.09), (5.00, 0)],
        hp=[(2.60, 0), (3.20, -0.025), (4.40, -0.025), (5.00, 0)],
        tip=[(5.30, 0), (5.55, 1.0), (5.85, -0.7), (6.10, 0)],
        mid=[(5.38, 0), (5.63, 0.6), (5.93, -0.4), (6.18, 0)],
        lift=[(5.30, 0), (5.55, 0.6), (5.85, 0.3), (6.10, 0)]),
        segs=[(0, 1.60, None), (1.60, 1.88, 0.04), (2.60, 3.20, 0.08), (3.70, 3.98, 0.04), (4.40, 5.00, 0.08), (5.30, 6.26, 0.08)]),
    # happy: the tail wags (the page rocks and bobs the whole picture)
    'joy': dict(L=1.6, mood=1, tracks=dict(
        tip=lambda t: math.sin(2 * math.pi * t / WAG),
        mid=lambda t: 0.6 * math.sin(2 * math.pi * (t - 0.06) / WAG),
        lift=lambda t: 0.35 + 0.25 * abs(math.sin(2 * math.pi * t / WAG))),
        segs=[(0, 1.6, 0.08)]),
    # happy face (answer badge): a quick head wiggle, then a short hold
    'joyface': dict(L=2.4, mood=1, tracks=dict(
        hr=[(0.0, 0), (0.18, 0.085), (0.42, -0.07), (0.64, 0.035), (0.80, 0)],
        hp=[(0.0, 0), (0.18, -0.03), (0.42, -0.015), (0.80, 0)]),
        segs=[(0, 0.84, 0.06)]),
    # face close-up (chat avatar): a blink every four seconds
    'blink': dict(L=4.0, mood=0, tracks=dict(blink=blink(2.84)),
        segs=[(0, 2.72, None), (2.72, 2.96, 0.04)]),
    # sad: a slow blink
    'sad': dict(L=4.8, mood=2, tracks=dict(blink=blink(2.16, 0.24)),
        segs=[(0, 1.92, None), (1.92, 2.46, 0.06)]),
}
def times(name):
    lp = LOOPS[name]; ts = {0.0}
    for a, b, st in lp['segs']:
        if st:
            k = 0
            while a + k * st < b - 1e-6:
                ts.add(round(a + k * st, 4)); k += 1
            ts.add(round(b, 4))
        else:
            ts.add(round(a, 4))
    return sorted(t for t in ts if t < lp['L'] - 1e-6)
def pose(name, t):
    lp = LOOPS[name]; tr = {k: track(v) for k, v in lp['tracks'].items()}
    g = lambda k: round(tr[k](t), 5) if k in tr else 0.0
    return {"uMood": lp['mood'], "uAnim": 1, "uHead": [g('hr'), g('hy'), g('hp')],
            "uTail": [g('tip'), g('mid'), g('lift')], "uBlink": g('blink'), "uBreath": 0.0, "uBody": [0.0, 0.0]}
def frames(name):
    """[(pose, duration_ms)] with runs of the same pose merged"""
    lp = LOOPS[name]; ts = times(name)
    ms = [round(t * 1000) for t in ts] + [round(lp['L'] * 1000)]
    out = []
    for i, t in enumerate(ts):
        p, d = pose(name, t), ms[i + 1] - ms[i]
        if out and out[-1][0] == p: out[-1] = (p, out[-1][1] + d)
        else: out.append((p, d))
    if len(out) > 1 and out[-1][0] == out[0][0]:  # the loop ends where it starts: fold the tail into the first frame
        out[0] = (out[0][0], out[0][1] + out[-1][1]); out.pop()
    return out
def key(p): return repr(sorted(p.items()))
def job_frames(name, outdir, extra=None):
    """render list for the unique poses of a loop, and the frame -> file map"""
    uniq, files = {}, []
    for p, _ in frames(name):
        k = key(p)
        if k not in uniq: uniq[k] = (f"{outdir}/p{len(uniq):02d}.png", p)
        files.append(uniq[k][0])
    return [{"out": f, "u": dict(p, **(extra or {}))} for f, p in uniq.values()], files
def webp(name, files, out, quality=82, alpha=None, crop=None, size=None):
    from PIL import Image
    import numpy as np
    durs = [d for _, d in frames(name)]
    cache, ims = {}, []
    for f in files:
        if f not in cache:
            im = Image.open(f).convert('RGBA')
            if crop: im = im.crop(crop)
            if size: im = im.resize(size, Image.LANCZOS)
            if alpha is not None:
                a = np.asarray(im).copy(); a[..., 3] = (a[..., 3] * alpha).round().astype('uint8'); im = Image.fromarray(a)
            cache[f] = im
        ims.append(cache[f])
    ims[0].save(out, 'WEBP', save_all=True, append_images=ims[1:], duration=durs, loop=0,
                quality=quality, method=6, minimize_size=True, lossless=False)
    return os.path.getsize(out)
if __name__ == '__main__':
    for n in LOOPS:
        fr = frames(n); jf, files = job_frames(n, 'x')
        print(n, len(fr), 'frames,', len(jf), 'unique poses,', sum(d for _, d in fr), 'ms; durations', [d for _, d in fr])
