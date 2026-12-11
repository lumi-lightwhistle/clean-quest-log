"""The picked XP bar (..\\CQL-session-prompts\\10-xp-bar\\final\\FINAL.md) as game textures (THEMES-PLAN.md 8.1).

Masters: FINAL's art/ copied once into tools/art-src/themes/<theme>/xp/ (the source of truth from then on). Runtime
TGAs in Media/Themes/<theme>/ (32-bit, straight alpha, power of two): the one-piece rims (no joins to drift apart),
the crests, the fill columns, the divider, the level 60 stone channel, and four white or tinted masks drawn here
(the lit crest's halo and core, the dashed notch round the crest's point, the dashed diamond and its fill).

    python tools/themes/xp_final.py          copy the masters if missing, write the TGAs
    python tools/themes/xp_final.py --check  build in memory, compare with the TGAs on disk byte for byte
"""
import os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw
from common import ART, MEDIA, ROOT, rs

FINAL = ROOT.parent / "CQL-session-prompts" / "10-xp-bar" / "final" / "art"
XP = ART / "xp"
# texture: (master, size): the rim art covers x 17-822, 30 units tall (5.4 px per unit); crests 28 x 28 units
FROM_MASTER = {
    "xp_rim": ("r9_thick_crest.png", (2048, 128)),
    "xp_rim60": ("s60_thick_crest.png", (2048, 128)),
    "xp_crest_off": ("crest_off.png", (128, 128)),
    "xp_crest_on": ("crest_on.png", (128, 128)),
    "xp_crest_s60": ("crest_s60.png", (128, 128)),
    "xp_fill_p": ("hud_p.png", (4, 16)),
    "xp_fill_b": ("hud_b.png", (4, 16)),
    "xp_fill_g": ("hud_g.png", (4, 16)),
    "xp_div": ("hud_div.png", (8, 16)),
    "xp_stone60": ("s60_fill.png", (2048, 32)),  # drawn 640 x 12 units a repeat (the mock's background-size)
}
S = 8  # px per unit for the drawn masks
F, N = 12.0, 6.0  # the fill's height and the notch's depth (Layout.xpf)
DASH, GAP, STROKE = 2.6, 1.8, 1.0  # the mock's stroke-dasharray and width, units
DIAMOND = 14.0 * 0.6  # the dashed diamond's half-diagonal: 60 % of the crest's (D 14)


def tga_bytes(a):
    import struct
    h, w = a.shape[:2]
    px = np.clip(np.round(a), 0, 255).astype(np.uint8)
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    return head + px[::-1, :, [2, 1, 0, 3]].tobytes()


def load(p):
    return np.asarray(Image.open(p).convert("RGBA")).astype(np.float32)


def bleed(a):
    """Transparent pixels take their visible neighbours' colour (no dark fringe under bilinear filtering)."""
    out = a.copy()
    for _ in range(8):
        al = out[..., 3] > 0
        acc = np.zeros(out.shape[:2] + (3,)); n = np.zeros(out.shape[:2])
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            sh = np.roll(np.roll(out, dy, 0), dx, 1); m = np.roll(np.roll(al, dy, 0), dx, 1)
            acc += sh[..., :3] * m[..., None]; n += m
        fill = (~al) & (n > 0) & (out[..., :3].sum(axis=2) == 0)
        out[fill, :3] = acc[fill] / n[fill, None]
    return out


def dashed(draw, pts, closed):
    """A dashed polyline (DASH on, GAP off, the phase carried round the corners), STROKE wide, white."""
    segs = list(zip(pts, pts[1:] + (pts[:1] if closed else [])))
    phase, on = 0.0, True
    for (x0, y0), (x1, y1) in segs:
        L = np.hypot(x1 - x0, y1 - y0)
        t = 0.0
        while t < L:
            step = min((DASH if on else GAP) - phase, L - t)
            if on:
                a, b = t / L, (t + step) / L
                draw.line([((x0 + (x1 - x0) * a) * S, (y0 + (y1 - y0) * a) * S),
                           ((x0 + (x1 - x0) * b) * S, (y0 + (y1 - y0) * b) * S)], fill=(255, 255, 255, 255),
                          width=int(round(STROKE * S)))
            t += step
            phase += step
            if phase >= (DASH if on else GAP) - 1e-6:
                phase, on = 0.0, not on


def canvas(wu, hu):
    im = Image.new("RGBA", (int(round(wu * S)), int(round(hu * S))), (255, 255, 255, 0))
    return im, ImageDraw.Draw(im)


def notch():
    """The dashed V round the crest's point: the fill box's last N units, 0.5 in from its edges (the mock's svg)."""
    im, d = canvas(N, F)
    i = 0.5
    dashed(d, [(N - i * 1.4, i), (i * 1.4, F / 2), (N - i * 1.4, F - i)], False)
    return np.asarray(im).astype(np.float32)


def diamond(fill):
    sz = 2 * DIAMOND + 2
    im, d = canvas(sz, sz)
    c = sz / 2
    pts = [(c, c - DIAMOND), (c + DIAMOND, c), (c, c + DIAMOND), (c - DIAMOND, c)]
    if fill:
        d.polygon([(x * S, y * S) for x, y in pts], fill=(255, 255, 255, 255))
    else:
        dashed(d, pts, True)
    return np.asarray(im).astype(np.float32)


def radial(n, stops):
    """A square radial gradient (closest-side): stops = [(t, (r, g, b, a))], t from the centre (0) to the edge (1)."""
    y, x = np.mgrid[0:n, 0:n] + 0.5
    t = np.clip(np.hypot(x - n / 2, y - n / 2) / (n / 2), 0, 1)
    out = np.zeros((n, n, 4), np.float32)
    ts = [s[0] for s in stops]
    for c in range(4):
        out[..., c] = np.interp(t, ts, [s[1][c] for s in stops])
    out[..., 3] *= 255
    return out


def textures():
    out = {}
    for name, (master, (w, h)) in FROM_MASTER.items():
        a = load(XP / master)
        r = rs(a, w, h)
        r[..., 3] = np.where(r[..., 3] >= 252, 255, r[..., 3])
        r[r[..., 3] < 1] = 0
        out[name] = r
    # the mock's halo(cx, cy, 46, .55) and core(cx, cy, 10): radial gradients drawn with screen blending (ADD here)
    out["xp_halo"] = radial(128, [(0, (150, 255, 130, .55)), (.45, (90, 230, 80, .55 * .45)), (1, (90, 230, 80, 0))])
    out["xp_core"] = radial(64, [(0, (235, 255, 220, .75)), (.6, (160, 255, 140, .25)), (1, (160, 255, 140, 0))])
    out["xp_notch"] = rs(notch(), 64, 128)
    out["xp_diamond"] = rs(diamond(False), 128, 128)
    out["xp_diamond_fill"] = rs(diamond(True), 128, 128)
    return {k: bleed(v) for k, v in out.items()}


def main(check):
    XP.mkdir(parents=True, exist_ok=True)
    if not check:
        for master, _ in FROM_MASTER.values():
            if not (XP / master).exists():
                shutil.copyfile(FINAL / master, XP / master)
    bad = 0
    for name, a in textures().items():
        path = MEDIA / (name + ".tga")
        data = tga_bytes(a)
        if check:
            same = path.exists() and path.read_bytes() == data
            bad += not same
            print("%-6s %s" % ("same" if same else "DIFFER", name))
        else:
            path.write_bytes(data)
            print("%-16s %dx%d" % (name, a.shape[1], a.shape[0]))
    if check:
        print("xp_final --check: %s" % ("all same" if not bad else "%d differ" % bad))
        sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main(len(sys.argv) > 1 and sys.argv[1] == "--check")
