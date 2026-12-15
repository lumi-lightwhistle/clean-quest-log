"""The picked XP bar (..\\CQL-session-prompts\\10-xp-bar\\final\\FINAL.md) as game textures (docs/history/THEMES-PLAN.md 8.1).

Masters: FINAL's art/ copied once into tools/art-src/themes/<theme>/xp/ (the source of truth from then on). Runtime
TGAs in Media/Themes/<theme>/ (32-bit, straight alpha, power of two): the crests, the fill columns (X3 Ice for the
ready part since the design round's build D), the level 60 stone channel, and the art drawn here (the lit crest's halo, core and pulse, the crest diamond's fill, the
interval teeth, the D4 divider and the bar's own tube, xp_bar). The dashed notch, the dashed diamond and hud_b's fill
(xp_notch, xp_diamond, xp_fill_b) went at the user's word, 12 Dec; the selected quest's dash tile and the glint's band
(xp_dash, xp_glint) on 14 Dec, with the selected quest's part of the bar.

    python tools/themes/xp_final.py          copy the masters if missing, write the TGAs
    python tools/themes/xp_final.py --check  build in memory, compare with the TGAs on disk byte for byte
"""
import os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw
from common import ART, MEDIA, ROOT, rs

FINAL = ROOT.parent / "CQL-session-prompts" / "10-xp-bar" / "final" / "art"
# the design round's X3 Ice (..\CQL-session-prompts\18-test-and-polish\design-round\BUILD-PICKS.md, build D): the ready
# fill recoloured from hud_b's luminance, cut from the mock's art
ROUND = ROOT.parent / "CQL-session-prompts" / "18-test-and-polish" / "design-round" / "site" / "art"
MASTER_DIR = {"dr_b_ice.png": ROUND}
XP = ART / "xp"
# texture: (master, size): crests 28 x 28 units
FROM_MASTER = {
    "xp_crest_off": ("crest_off.png", (128, 128)),
    "xp_crest_on": ("crest_on.png", (128, 128)),
    "xp_crest_s60": ("crest_s60.png", (128, 128)),
    "xp_fill_p": ("hud_p.png", (4, 16)),
    "xp_fill_g": ("hud_g.png", (4, 16)),
    "xp_fill_i": ("dr_b_ice.png", (4, 16)),  # X3 Ice: the ready part (design round build D)
    "xp_stone60": ("s60_fill.png", (2048, 32)),  # drawn 640 x 12 units a repeat (the mock's background-size)
}
S = 8  # px per unit for the drawn masks
F = 12.0  # the fill's height (Layout.xpf)
DIAMOND = 14.0 * 0.6  # the crest diamond's half-diagonal: 60 % of the crest's (D 14)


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


def canvas(wu, hu):
    im = Image.new("RGBA", (int(round(wu * S)), int(round(hu * S))), (255, 255, 255, 0))
    return im, ImageDraw.Draw(im)


def diamond_fill():
    """The crest's diamond (its fill; the crest and its dashes are no longer drawn): DIAMOND from its centre to
    each point, in a box 1 unit wider each side, white."""
    sz = 2 * DIAMOND + 2
    im, d = canvas(sz, sz)
    c = sz / 2
    pts = [(c, c - DIAMOND), (c + DIAMOND, c), (c, c + DIAMOND), (c - DIAMOND, c)]
    d.polygon([(x * S, y * S) for x, y in pts], fill=(255, 255, 255, 255))
    return np.asarray(im).astype(np.float32)


# The bar's own texture (the user's pick, 14 Dec 2026: a soft rounded tube in the style of ElvUI's Melli, drawn here
# from our own profile; EllesmereUI's file is all rights reserved, so nothing is taken from it). Greyscale, tinted by
# the Lua per part: a dark top edge easing up to full light a little below the middle, then rolling off to a softer
# dark bottom edge, as a tube lit from above. Uniform along x. TUBE_TOP / TUBE_BOT: the edges' light; TUBE_PEAK: where
# it is brightest (0 top, 1 bottom).
TUBE_W, TUBE_H = 256, 32
TUBE_TOP, TUBE_BOT, TUBE_PEAK = 0.68, 0.76, 0.76


def tube_profile(n=TUBE_H):
    """The light of each of n rows, top to bottom: a cos^2 ease from each edge to the peak (flat at the edges and at
    the peak, so no row stands out as a line)."""
    t = (np.arange(n) + 0.5) / n
    up = TUBE_TOP + (1 - TUBE_TOP) * np.cos(np.pi / 2 * (TUBE_PEAK - t) / TUBE_PEAK) ** 2
    dn = TUBE_BOT + (1 - TUBE_BOT) * np.cos(np.pi / 2 * (t - TUBE_PEAK) / (1 - TUBE_PEAK)) ** 2
    return np.where(t <= TUBE_PEAK, up, dn)


def tube():
    out = np.full((TUBE_H, TUBE_W, 4), 255.0, np.float32)
    out[..., :3] = np.round(tube_profile() * 255)[:, None, None]
    return out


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


# The interval marks (the intervals round 3, 13 Dec 2026, the user's pick: ..\CQL-session-prompts\25-xp-intervals\,
# "Smooth wedge", a medium triangle, the border's own rows mirrored): a tooth grown out of the border, the top one from
# the footer's gold seam, the bottom one from the frame's bronze rail. Its base covers the border's dark line, which
# runs on round the tooth as its outline; two faces lit from the left with a bevel inside the outline; the tip cut
# where it is under 2 px wide. In screen pixels at 1.8 a unit (the Lua draws it at its own pixel size, so it is
# crisp at any width); 8 x 8 samples a pixel, as the mock's canvas.
TOOTH_W, TOOTH_D, TOOTH_N = 7.0, 10.0, 16  # half-width at the base, depth from the border (px), the image's side
SEAM_ROWS = [(106, 80, 37), (188, 152, 82), (169, 134, 71), (95, 70, 30)]  # the seam's rows, top to bottom
RAIL_ROWS = [(139, 93, 46), (162, 111, 62), (170, 110, 54), (159, 103, 50), (218, 156, 92), (179, 128, 74),
             (100, 63, 24), (87, 51, 12), (93, 57, 17)]  # the rail's rows, down from its top
TOOTH_LINE = (21, 15, 6)  # the border's dark line


def tooth(top):
    """One tooth, base at the image's top (top) or bottom edge, centred across its 16 px."""
    w, d, n, k, ol = TOOTH_W, TOOTH_D, TOOTH_N, 8, 0.9
    rows = [SEAM_ROWS[3], SEAM_ROWS[2], SEAM_ROWS[1], SEAM_ROWS[2], SEAM_ROWS[3]] if top else RAIL_ROWS
    rows = np.array(rows, np.float32)
    vcut = d * (1 - 1 / w)
    s = (np.arange(n * k) + 0.5) / k
    xx, yy = np.meshgrid(s, s)
    u = xx - n / 2
    v = yy if top else n - yy
    hw = w * np.clip(1 - v / d, 0, None)
    a = hw - np.abs(u)
    inside = (v >= 0) & (v <= vcut) & (a >= 0)
    e = np.minimum(a / np.sqrt(1 + (w / d) ** 2), vcut - v)
    f = np.clip(v / d, 0, 1) * (len(rows) - 1)
    i = np.clip(np.floor(f).astype(int), 0, len(rows) - 2)
    t = (f - i)[..., None]
    col = rows[i] * (1 - t) + rows[i + 1] * t
    col *= np.where(u < 0, 1.12, 0.84)[..., None]
    col *= np.where(e < ol + 1, np.where(u < 0, 1.22, 0.86), 1)[..., None]
    col = np.minimum(col, 255)
    col = np.where((e < ol)[..., None], np.array(TOOTH_LINE, np.float32), col)
    cov = inside.astype(np.float32)
    acc = (col * cov[..., None]).reshape(n, k, n, k, 3).sum(axis=(1, 3))
    c = cov.reshape(n, k, n, k).sum(axis=(1, 3))
    out = np.zeros((n, n, 4), np.float32)
    out[..., :3] = np.where(c[..., None] > 0, acc / np.maximum(c, 1)[..., None], 0)
    out[..., 3] = c / (k * k) * 255
    return out


# The game-look bar's divider (D4, the user's pick, 14 Dec 2026; ..\\CQL-session-prompts\\xp-game-bar\\dividers.html): 5 x 23
# screen pixels, drawn 1:1 from the footer seam's lit bronze (top) through the bar to the bottom lip's (bottom),
# lifted a little in its top third as the lip is lit; across: dark edge, lit, brightest, mid, dark edge. In the top-left
# of an 8 x 32 texture (the Lua's texture coordinates take 5 x 23).
DIV_W, DIV_H = 5, 23
DIV_TOP, DIV_BOT = (178, 138, 72), (168, 118, 56)
DIV_ACROSS = (0.42, 0.88, 1.12, 0.78, 0.38)


def divider():
    a = np.zeros((32, 8, 4), np.float32)
    for y in range(DIV_H):
        t = y / (DIV_H - 1)
        lift = 1 + 0.18 * max(0.0, 1 - abs(t - 0.3) / 0.3)
        c = [(DIV_TOP[i] * (1 - t) + DIV_BOT[i] * t) * lift for i in range(3)]
        for x, f in enumerate(DIV_ACROSS):
            a[y, x, :3] = [min(255.0, int(v * f)) for v in c]
            a[y, x, 3] = 255
    return a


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
    # the level moment's crest pulse (dr.css .cpulse): radial-gradient(closest-side, rgba(190,255,160,.75),
    # rgba(120,240,100,.25) 55%, transparent), drawn with screen blending (ADD here); the Lua sets its opacity
    out["xp_pulse"] = radial(64, [(0, (190, 255, 160, .75)), (.55, (120, 240, 100, .25)), (1, (120, 240, 100, 0))])
    out["xp_bar"] = tube()
    out["xp_diamond_fill"] = rs(diamond_fill(), 128, 128)
    out["xp_tooth_seam"] = tooth(True)
    out["xp_tooth_rail"] = tooth(False)
    out["xp_divider"] = divider()
    return {k: bleed(v) for k, v in out.items()}


def main(check):
    XP.mkdir(parents=True, exist_ok=True)
    if not check:
        for master, _ in FROM_MASTER.values():
            if not (XP / master).exists():
                shutil.copyfile(MASTER_DIR.get(master, FINAL) / master, XP / master)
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
