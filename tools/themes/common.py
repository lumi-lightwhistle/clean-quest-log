"""Paths and the resize helper for xp_final.py (the XP bar's art). The theme is $CQL_THEME, default "default".
  ART    tools/art-src/themes/<theme>/  the masters (xp/)
  MEDIA  Media/Themes/<theme>/          the runtime TGAs
"""
import os
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]  # the add-on folder
THEME = os.environ.get("CQL_THEME", "default")
ART = ROOT / "tools" / "art-src" / "themes" / THEME
MEDIA = ROOT / "Media" / "Themes" / THEME


def rs(a, w, h):
    """Resize premultiplied, so transparent pixels don't bleed dark into the edges."""
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    al = a[..., 3:4] / 255.0
    pm = np.concatenate([a[..., :3] * al, a[..., 3:4]], axis=2)
    r = np.dstack([np.asarray(Image.fromarray(pm[..., c].astype(np.float32), mode="F").resize((w, h), Image.LANCZOS))
                   for c in range(pm.shape[2])])
    al2 = np.clip(r[..., 3:4], 0, 255) / 255.0
    rgb = np.where(al2 > 1e-3, r[..., :3] / np.maximum(al2, 1e-3), 0)
    return np.concatenate([np.clip(rgb, 0, 255), np.clip(r[..., 3:4], 0, 255)], axis=2)
