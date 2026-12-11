"""split.py [sheet ...]: split each Codex sheet in work/<theme>/gen/ into its variants, saved as
art-src/themes/<theme>/src/<job>_<n>.png. Snaps alpha >= 240 to 255, drops specks, trims to the alpha box.
Cells: 'h2' left/right halves, 'v2' upper/lower halves, 'g4' 2 x 2 grid, 'cc' connected components (the extras)."""
import sys, glob, os
import numpy as np
from common import SRC, WORK, work
from PIL import Image, ImageDraw
from collections import deque


def label(mask):
    """4-connected components of a bool mask: (labels, n)."""
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    n = 0
    for y0, x0 in zip(*np.nonzero(mask)):
        if lab[y0, x0]:
            continue
        n += 1
        lab[y0, x0] = n
        q = deque([(y0, x0)])
        while q:
            y, x = q.popleft()
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    q.append((yy, xx))
    return lab, n


def small_label(mask, f=4):
    """Label on a downsampled mask (any pixel set in each f x f block), then scale the labels back up."""
    h, w = mask.shape
    m = mask[:h - h % f, :w - w % f].reshape(h // f, f, w // f, f).any(axis=(1, 3))
    lab, n = label(m)
    big = np.zeros((h, w), np.int32)
    big[:h - h % f, :w - w % f] = np.repeat(np.repeat(lab, f, 0), f, 1)
    return big * mask, n

CELLS = {"corner_tl": "h2", "corner_tr": "h2", "corner_bl": "h2", "corner_br": "h2", "rail_top": "v2",
         "rail_bottom": "v2", "rail_side": "h2", "plaque": "v2", "crest_tick": "g4", "tab": "h2", "xp": "v2",
         "extras": "cc"}


def snap(a):
    a = a.copy()
    al = a[..., 3]
    al[al >= 240] = 255
    # drop specks: alpha components smaller than 0.2% of the biggest
    lab, n = small_label(al > 8, 2)
    if n > 1:
        sizes = np.bincount(lab.ravel(), minlength=n + 1)[1:]
        keep = np.isin(lab, 1 + np.nonzero(sizes >= sizes.max() * 0.002)[0])
        al[~keep] = 0
    a[..., 3] = al
    a[al == 0, :3] = 0
    return a


def trim(a):
    ys, xs = np.nonzero(a[..., 3] > 8)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def cells(a, kind):
    h, w = a.shape[:2]
    if kind == "h2":
        return [a[:, :w // 2], a[:, w // 2:]]
    if kind == "v2":
        return [a[:h // 2], a[h // 2:]]
    if kind == "g4":
        return [a[:h // 2, :w // 2], a[:h // 2, w // 2:], a[h // 2:, :w // 2], a[h // 2:, w // 2:]]
    lab, n = small_label(a[..., 3] > 8, 12)
    out = []
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) == 0:
            continue
        sub = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        sub[..., 3] = sub[..., 3] * (lab[ys.min():ys.max() + 1, xs.min():xs.max() + 1] == i)
        if sub.shape[0] * sub.shape[1] > 0.002 * h * w:
            out.append((xs.min(), sub))
    return [s for _, s in sorted(out, key=lambda t: t[0])]


def checker(w, h, s=16):
    y, x = np.mgrid[0:h, 0:w]
    c = (((x // s) + (y // s)) % 2) * 40 + 180
    return np.dstack([c, c, c, np.full_like(c, 255)]).astype(np.uint8)


def main(jobs):
    os.makedirs(SRC, exist_ok=True)
    for f in sorted(glob.glob(str(WORK / "gen" / "*.png"))):
        name = os.path.splitext(os.path.basename(f))[0]
        job = name.rstrip("0123456789").rstrip("_")
        if jobs and name not in jobs:
            continue
        a = np.asarray(Image.open(f).convert("RGBA"))
        al = a[..., 3]
        print(name, a.shape, "alpha: 0=%.1f%% 255=%.1f%% mid=%.1f%%" % (
            100 * (al == 0).mean(), 100 * (al == 255).mean(), 100 * ((al > 0) & (al < 255)).mean()))
        for i, c in enumerate(cells(a, CELLS.get(job, "cc"))):
            c = trim(snap(c))
            Image.fromarray(c).save(SRC / ("%s_%d.png" % (name, i + 1)))
            print("  %s_%d %dx%d" % (name, i + 1, c.shape[1], c.shape[0]))


if __name__ == "__main__":
    main(sys.argv[1:])
