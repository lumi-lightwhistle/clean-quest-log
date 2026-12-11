"""Shared helpers: paths, unit <-> base-shot px (base.png, 1.8 px per unit), image ops, edge measurements.

Paths (every script runs from any folder): the theme is $CQL_THEME, default "default".
  ART   tools/art-src/themes/<theme>/  masters (what the TGAs are made from), manifest.json, geom-*.json,
        choice.json (which painted variant each piece uses), src/ (the raw paintings, every variant),
        ref/ (the concept, its registration and the crops Codex saw), prompts/ (the Codex prompts)
  MEDIA Media/Themes/<theme>/          the runtime TGAs
  WORK  tools/themes/work/<theme>/     scratch, not in git: out/ (mock renders, geometry), gen/ (Codex sheets), logs/
"""
import os
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]  # the add-on folder
THEME = os.environ.get("CQL_THEME", "default")
ART = ROOT / "tools" / "art-src" / "themes" / THEME
SRC = ART / "src"
REF = ART / "ref"
MEDIA = ROOT / "Media" / "Themes" / THEME
WORK = HERE / "work" / THEME
BASE = HERE / "base.png"  # the in-game shot of the open window, white behind it, at the user's scale


def work(*parts):
    """A path under WORK, its folder made."""
    p = WORK.joinpath(*parts)
    p.parent.mkdir(parents=True, exist_ok=True)
    return p


P = 1.8  # base shot px per unit


def X(u): return 100.2 + P * u
def Y(v): return 55.6 + P * v


def load(path):
    return np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)


def to_img(a):
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def rs(a, w, h):
    """Resize premultiplied, so transparent pixels don't bleed dark into the edges."""
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    al = a[..., 3:4] / 255.0
    pm = np.concatenate([a[..., :3] * al, a[..., 3:4]], axis=2)
    r = _rs_float(pm, w, h)
    al2 = np.clip(r[..., 3:4], 0, 255) / 255.0
    rgb = np.where(al2 > 1e-3, r[..., :3] / np.maximum(al2, 1e-3), 0)
    return np.concatenate([np.clip(rgb, 0, 255), np.clip(r[..., 3:4], 0, 255)], axis=2)


def _rs_float(a, w, h):
    chans = [np.asarray(Image.fromarray(a[..., c].astype(np.float32), mode="F").resize((w, h), Image.LANCZOS))
             for c in range(a.shape[2])]
    return np.dstack(chans)


def flip_h(a): return a[:, ::-1].copy()
def flip_v(a): return a[::-1].copy()
def rot_cw(a): return np.rot90(a, -1).copy()
def rot_ccw(a): return np.rot90(a, 1).copy()


def run(profile, thr=128):
    """First and last index where an alpha profile is >= thr."""
    idx = np.nonzero(profile >= thr)[0]
    return (int(idx.min()), int(idx.max()) + 1) if len(idx) else (None, None)


def tile(seg, length, axis, overlap=0):
    """Repeat seg along axis (0 = x, 1 = y) to `length` px, alternate copies mirrored, cross-faded over `overlap`."""
    n = seg.shape[1] if axis == 0 else seg.shape[0]
    other = seg.shape[0] if axis == 0 else seg.shape[1]
    out = np.zeros((other, length, 4) if axis == 0 else (length, other, 4), np.float32)
    pos, flip = 0, False
    while pos < length:
        s = (flip_h(seg) if axis == 0 else flip_v(seg)) if flip else seg
        put_along(out, s, pos, axis, overlap if pos else 0)
        pos += n - overlap
        flip = not flip
    return out


def put_along(out, s, pos, axis, fade):
    L = out.shape[1] if axis == 0 else out.shape[0]
    n = s.shape[1] if axis == 0 else s.shape[0]
    k = min(n, L - pos)
    if k <= 0:
        return
    seg = s[:, :k] if axis == 0 else s[:k]
    w = np.ones(k, np.float32)
    fade = min(fade, k)
    if fade:
        w[:fade] = np.linspace(0, 1, fade + 2)[1:-1]
    w = w[None, :, None] if axis == 0 else w[:, None, None]
    dst = out[:, pos:pos + k] if axis == 0 else out[pos:pos + k]
    a_s = seg[..., 3:4] / 255.0 * w
    a_d = dst[..., 3:4] / 255.0
    a_o = a_s + a_d * (1 - a_s)
    rgb = (seg[..., :3] * a_s + dst[..., :3] * a_d * (1 - a_s)) / np.maximum(a_o, 1e-4)
    res = np.concatenate([rgb, a_o * 255], axis=2)
    if axis == 0:
        out[:, pos:pos + k] = res
    else:
        out[pos:pos + k] = res


class Canvas:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.float32)

    def put(self, s, x, y):
        """Composite sprite s (float RGBA) with its top-left at canvas px (x, y), clipped."""
        x, y = int(round(x)), int(round(y))
        H, W = self.a.shape[:2]
        h, w = s.shape[:2]
        x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
        if x0 >= x1 or y0 >= y1:
            return
        src = s[y0 - y:y1 - y, x0 - x:x1 - x]
        dst = self.a[y0:y1, x0:x1]
        a_s = src[..., 3:4] / 255.0
        a_d = dst[..., 3:4] / 255.0
        a_o = a_s + a_d * (1 - a_s)
        rgb = (src[..., :3] * a_s + dst[..., :3] * a_d * (1 - a_s)) / np.maximum(a_o, 1e-4)
        self.a[y0:y1, x0:x1] = np.concatenate([rgb, a_o * 255], axis=2)
