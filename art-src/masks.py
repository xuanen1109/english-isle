# Small mask helpers on numpy boolean arrays (no scipy here).
import numpy as np
def dilate(m, it=1):
    m = m.copy()
    for _ in range(it):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:] | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
    return m
def linked(m, seed):
    """the parts of m connected (8-way) to the seed mask"""
    s = m & seed
    while True:
        n = dilate(s) & m
        if (n == s).all(): return s
        s = n
def components(m):
    """label 8-connected components; returns (labels, sizes) using a plain flood fill"""
    h, w = m.shape
    lab = np.zeros((h, w), np.int32); sizes = [0]
    ys, xs = np.nonzero(m)
    for y, x in zip(ys, xs):
        if lab[y, x]: continue
        n = len(sizes); lab[y, x] = n; st = [(y, x)]; c = 0
        while st:
            cy, cx = st.pop(); c += 1
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not lab[ny, nx]:
                        lab[ny, nx] = n; st.append((ny, nx))
        sizes.append(c)
    return lab, sizes
