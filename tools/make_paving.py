"""Draws tex/paving.png, the cobbles of the streets: red is each stone's tone, green the joints, blue its rounded edge.
It repeats without a seam. Run it with any Python that has numpy and Pillow: python tools/make_paving.py"""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE, CELLS = 512, 14
rng = np.random.default_rng(4)
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE * CELLS
best = np.full((SIZE, SIZE), 9.0)
second = best.copy()
tone = np.zeros((SIZE, SIZE))
at = rng.uniform(0.18, 0.82, (CELLS, CELLS, 2))
tones = rng.uniform(0.0, 1.0, (CELLS, CELLS))
for j in range(-1, CELLS + 1):
    for i in range(-1, CELLS + 1):
        shift = 0.5 * (j % 2)  # laid in rows, half a stone apart
        cx = i + shift * 0.7 + at[j % CELLS, i % CELLS, 0] * 0.7
        cy = j + at[j % CELLS, i % CELLS, 1] * 0.7
        d = np.maximum(np.abs(x - cx) * 0.93, np.abs(y - cy) * 1.05) * 0.45 + np.hypot(x - cx, (y - cy) * 1.1) * 0.55
        near = d < best
        second = np.where(near, best, np.minimum(second, d))
        tone = np.where(near, tones[j % CELLS, i % CELLS], tone)
        best = np.where(near, d, best)
gap = second - best


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


joint = 1 - step(0.05, 0.13, gap)
edge = step(0.06, 0.34, gap)
grain = rng.normal(0, 0.03, (SIZE, SIZE))
out = np.stack([np.clip(tone * 0.9 + 0.05 + grain, 0, 1), joint, edge], -1)
path = Path(__file__).resolve().parent.parent / "tex" / "paving.png"
Image.fromarray((out * 255).astype(np.uint8)).save(path, optimize=True)
print(path, path.stat().st_size // 1024, "KB")
