"""The ring-less top-right corner: the chosen top-left corner mirrored, its ring painted out by Codex.

Codex got ref/crops/tr_inpaint.png (the mirrored top-left with the ring as a magenta disc, made with the numbers in
ref/tr_inpaint.json) and prompts/corner_tr_mirror.txt, and painted src/corner_tr_mirror_<v>.png. Only the disc and a
feathered ring round it are taken from that painting; every other pixel is the top-left mirrored, so the two top
corners and their rails match exactly. Writes src/corner_tr_m.png (choice.json: corner_tr -> corner_tr_m).
Usage: python mirror_tr.py [variant]   (default b)"""
import json, sys
import numpy as np
from common import *

INNER, OUTER = 14, 34  # px past the disc's radius: all Codex inside INNER, blended to the template by OUTER


def build(v="b"):
    meta = json.load(open(REF / "tr_inpaint.json"))
    t = flip_h(load(SRC / ("%s.png" % meta["src"])))
    h, w = t.shape[:2]
    g = load(SRC / ("corner_tr_mirror_%s.png" % v))
    g = rs(g, g.shape[1] / meta["scale"], g.shape[0] / meta["scale"])[:h, :w]
    # Codex keeps the template's place to a pixel or so: find the offset on the silhouette outside the disc
    cx, cy, R = meta["hole"]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - cx, yy - cy)
    out = d > R + OUTER
    best = None
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            gs = np.roll(np.roll(g, dy, 0), dx, 1)
            e = np.abs(t[..., 3] - gs[..., 3])[out].mean()
            if best is None or e < best[0]:
                best = (e, dx, dy)
    g = np.roll(np.roll(g, best[2], 0), best[1], 1)
    m = np.clip((R + OUTER - d) / (OUTER - INNER), 0, 1)
    # the top rail's stretch (left of the ring, mirrored) stays the template's, so the right half of the top rail is
    # the left half's exact mirror: Codex only from 24 px past it
    import assemble as A
    tl_cut, tl_len = A.CUTS["tl"]["top"][2], A.CUTS["tl"]["top"][3]
    edge = w - (tl_cut - tl_len)  # the stretch's far end, mirrored
    m = m * np.clip((xx - edge) / 24.0, 0, 1)
    m = (m * m * (3 - 2 * m))[..., None]
    pa = lambda z: np.concatenate([z[..., :3] * z[..., 3:4] / 255.0, z[..., 3:4]], -1)
    pm = pa(t) * (1 - m) + pa(g) * m
    al = pm[..., 3:4]
    rgb = np.where(al > 0.5, pm[..., :3] * 255.0 / np.maximum(al, 1e-3), 0)
    res = np.concatenate([rgb, al], -1)
    to_img(res).save(SRC / "corner_tr_m.png")
    print("corner_tr_m from variant %s, offset %+d %+d, silhouette diff %.4f" % (v, best[1], best[2], best[0] / 255))


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else "b")
