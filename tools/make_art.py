"""Makes every shipped texture in Media/ (PLAN.md 4.14). Not installed with the add-on.

    python tools/make_art.py           write Media/*.tga
    python tools/make_art.py --check   every TGA present, 32-bit, descriptor 8, expected size, and regenerating it
                                       gives the same bytes (exit 1 otherwise)

Sources:
- tools/art-src/*.png: the mock's own SVG art (--a-* custom properties, the tracked check, the tab chevron),
  rasterised at 4x by tools/rasterise_svgs.js in the Browser pane; here averaged 4x4 down to the TGA size.
- Gradients, vignettes, the XP bar mask, frame ring and glow and the dashes are computed from the
  mock's CSS with numpy, supersampled 4x. MOD textures bake 1 - a + a x colour so that a multiply matches CSS
  mix-blend-mode: multiply.
- Cog.tga is CleanQuestTracker's Media/Settings.tga (the user's own art), copied byte for byte from the copy kept in
  tools/art-src/Settings.tga. PartyIcon.tga is CleanQuestTracker's Media/PartyIcon.tga (its party badge's icon; the
  chain rows' party count, 12 Dec 2026), likewise from tools/art-src/PartyIcon.tga. Search.tga is CleanQuestTracker's
  Media/Search.tga (its search glass; the list header's search, 13 Dec 2026), likewise from tools/art-src/Search.tga.
- EliteIcon.tga is the mock's ico_elite.png (the game's own group icon), used only if the atlas is missing; read from
  the copy kept in tools/art-src/ico_elite.png.
- SectionPlate.tga is the panes build's frame plate (../CQL-session-prompts/17-build-handoff/art/sections/, cut
  from the window's own background art), copied to tools/art-src/SectionPlate.tga and written here as 32-bit.
Every outside input is kept in tools/art-src/ (copied byte for byte in R1), so --check needs no sibling project.
TGAs: 32-bit, uncompressed, stored bottom-up (descriptor 8), straight alpha. Single-colour art the game tints is white.
"""
import os
import struct
import sys

import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
MEDIA = os.path.join(ROOT, "Media")
SRC = os.path.join(TOOLS, "art-src")
MOCK_ASSETS = SRC  # holds ico_elite.png, copied from the mock's assets folder
CQT_COG = os.path.join(SRC, "Settings.tga")  # copied from Clean Quest Tracker's Media folder
COPIES = {"Cog": CQT_COG, "PartyIcon": os.path.join(SRC, "PartyIcon.tga"),
          "Search": os.path.join(SRC, "Search.tga")}  # byte-for-byte copies
SS = 4


# ---------------------------------------------------------------------------------------------------- helpers
def tga_bytes(rgba):
    """rgba: float array (h, w, 4) in 0..1, top row first. Returns TGA bytes (bottom-up, descriptor 8)."""
    h, w, _ = rgba.shape
    px = np.clip(np.round(rgba * 255.0), 0, 255).astype(np.uint8)
    bgra = px[::-1, :, [2, 1, 0, 3]]
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    return header + bgra.tobytes()


def down(img, f=SS):
    """Average f x f blocks of a straight-alpha RGBA image in premultiplied space."""
    h, w, _ = img.shape
    pre = img.copy()
    pre[..., :3] *= pre[..., 3:4]
    pre = pre.reshape(h // f, f, w // f, f, 4).mean(axis=(1, 3))
    a = pre[..., 3:4]
    rgb = np.where(a > 1e-6, pre[..., :3] / np.maximum(a, 1e-6), 0.0)
    return bleed(np.concatenate([rgb, a], axis=2))


def bleed(img, passes=6):
    """Give fully transparent pixels the colour of their visible neighbours, so bilinear filtering in game doesn't
    pull black into soft edges."""
    out = img.copy()
    for _ in range(passes):
        a = out[..., 3]
        empty = a <= 0.0
        if not empty.any():
            break
        acc = np.zeros(out.shape[:2] + (3,))
        cnt = np.zeros(out.shape[:2])
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            sh = np.roll(np.roll(out, dy, axis=0), dx, axis=1)
            vis = sh[..., 3] > 0.0
            if dy:
                vis[0 if dy > 0 else -1, :] = False
            if dx:
                vis[:, 0 if dx > 0 else -1] = False
            acc += sh[..., :3] * vis[..., None]
            cnt += vis
        fill = empty & (cnt > 0)
        out[..., :3][fill] = acc[fill] / cnt[fill][:, None]
        out[..., 3][fill] = 1e-9  # filled: counts as visible for the next pass
    out[..., 3][out[..., 3] < 1e-6] = 0.0
    return out


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def grid(wu, hu, wpx, hpx, f=SS, ox=0.0, oy=0.0):
    """Unit coordinates of pixel centres for a (hpx*f, wpx*f) supersampled image covering wu x hu units from (ox, oy)."""
    xs = ox + (np.arange(wpx * f) + 0.5) / (wpx * f) * wu
    ys = oy + (np.arange(hpx * f) + 0.5) / (hpx * f) * hu
    return np.meshgrid(xs, ys)


def rrect_sdf(x, y, x0, y0, x1, y1, r):
    """Signed distance to a rounded rectangle (negative inside)."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
    outside = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    inside = np.minimum(np.maximum(qx, qy), 0)
    return outside + inside - r


def cover(sdf):
    """Hard coverage of a shape from its SDF at supersample resolution (averaged later)."""
    return (sdf <= 0).astype(np.float64)


def blur(a, sx, sy):
    """Separable Gaussian blur with sigmas in pixels (edge values extended)."""
    def k(s):
        if s <= 0:
            return np.array([1.0])
        r = int(np.ceil(3 * s))
        t = np.arange(-r, r + 1)
        g = np.exp(-(t * t) / (2 * s * s))
        return g / g.sum()
    kx, ky = k(sx), k(sy)
    px, py = len(kx) // 2, len(ky) // 2
    b = np.pad(a, ((py, py), (px, px)), mode="edge")
    b = np.apply_along_axis(lambda row: np.convolve(row, kx, mode="valid"), 1, b)
    b = np.apply_along_axis(lambda col: np.convolve(col, ky, mode="valid"), 0, b)
    return b


def solid(rgb, alpha):
    h, w = alpha.shape
    out = np.zeros((h, w, 4))
    out[..., :3] = rgb
    out[..., 3] = alpha
    return out


def radial_mod(wu, hu, wpx, hpx, rx_pct, ry_pct, cx_pct, cy_pct, stops, inset=None):
    """CSS radial-gradient(rx% ry% at cx% cy%, stops) composited under an optional inset box-shadow, baked for a MOD
    (multiply) blend: 1 - a + a x colour, alpha 1. stops: [(t, (r,g,b) 0..255, a)]; interpolated premultiplied."""
    x, y = grid(wu, hu, wpx, hpx)
    t = np.hypot((x - wu * cx_pct) / (wu * rx_pct), (y - hu * cy_pct) / (hu * ry_pct))
    pre = np.zeros(x.shape + (4,))
    ts = [s[0] for s in stops]
    for ch in range(4):
        vals = [(np.array(s[1]) / 255.0 * s[2])[ch] if ch < 3 else s[2] for s in stops]
        pre[..., ch] = np.interp(t, ts, vals)
    if inset:
        spread, sigma, rgb, a0 = inset
        box = cover(rrect_sdf(x, y, spread, spread, wu - spread, hu - spread, 0.0))
        pxu = wpx * SS / wu
        sh = a0 * (1.0 - blur(box, sigma * pxu, sigma * (hpx * SS / hu)))
        col = np.array(rgb) / 255.0
        # inset shadow painted over the background (premultiplied "over")
        for ch in range(3):
            pre[..., ch] = col[ch] * sh + pre[..., ch] * (1 - sh)
        pre[..., 3] = sh + pre[..., 3] * (1 - sh)
    a = pre[..., 3]
    rgb = np.where(a[..., None] > 1e-9, pre[..., :3] / np.maximum(a[..., None], 1e-9), 0)
    mod = 1.0 - a[..., None] + a[..., None] * rgb
    img = np.concatenate([mod, np.ones(a.shape + (1,))], axis=2)
    return img.reshape(hpx, SS, wpx, SS, 4).mean(axis=(1, 3))


# ---------------------------------------------------------------------------------------------------- textures
def from_svg(name):
    def make():
        im = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"), dtype=np.float64) / 255.0
        return down(im)
    return make


def xp_streak():
    # linear-gradient(90deg, transparent, rgba(255,255,255,.7) 50%, transparent), 48 wide; white for ADD
    x, _ = grid(1.0, 1.0, 64, 8)
    a = 0.7 * (1.0 - np.abs(2 * x - 1.0))
    img = solid(np.ones(3), a)
    return down(img)


def xp_glow():
    # The outline's ::after (inset -2, radius 4): box-shadow 0 0 5px 1px rgba(150,228,255,.9),
    # inset 0 0 3px rgba(150,228,255,.8). Texture: 32 x 32 units at 2 px/unit; the glow box sits at (6,6.5)-(26,25.5)
    # (20 x 19 units); the game uses 14-unit caps left and right and stretches the middle.
    wu = hu = 32.0
    wpx = hpx = 64
    x, y = grid(wu, hu, wpx, hpx)
    pxu = wpx * SS / wu
    box = cover(rrect_sdf(x, y, 6, 6.5, 26, 25.5, 4))
    spread = cover(rrect_sdf(x, y, 5, 5.5, 27, 26.5, 5))
    outer = 0.9 * blur(spread, 2.5 * pxu, 2.5 * pxu) * (1 - box)
    inner = 0.8 * (1 - blur(box, 1.5 * pxu, 1.5 * pxu)) * box
    a = 1 - (1 - outer) * (1 - inner)
    return down(solid(hexrgb("96e4ff"), a))


def v_gradient(stops):
    def make():
        _, y = grid(1.0, 1.0, 4, 32)
        ts = [s[0] for s in stops]
        img = np.zeros(y.shape + (4,))
        for ch in range(3):
            img[..., ch] = np.interp(y, ts, [hexrgb(s[1])[ch] for s in stops])
        img[..., 3] = 1.0
        return img.reshape(32, SS, 4, SS, 4).mean(axis=(1, 3))
    return make


def xp_mask():
    # The 808 x 10 pill (radius 5) drawn into 1024 x 16; white, alpha = coverage.
    x, y = grid(808.0, 10.0, 1024, 16)
    a = cover(rrect_sdf(x, y, 0, 0, 808, 10, 5))
    return down(solid(np.ones(3), a))


def xp_frame():
    # Covers (-2,-2)-(810,12) of the bar: rings 0 0 0 1px #6f5634, 0 0 0 2px rgba(0,0,0,.75) outside the pill, and
    # the inset 0 1px 2px #000 shadow inside it (drawn under the fills, which cover it where they are).
    wu, hu, wpx, hpx = 812.0, 14.0, 1024, 32
    x, y = grid(wu, hu, wpx, hpx, ox=-2.0, oy=-2.0)
    pill = cover(rrect_sdf(x, y, 0, 0, 808, 10, 5))
    r1 = cover(rrect_sdf(x, y, -1, -1, 809, 11, 6))
    r2 = cover(rrect_sdf(x, y, -2, -2, 810, 12, 7))
    ring1 = r1 * (1 - pill)
    ring2 = r2 * (1 - r1)
    shifted = cover(rrect_sdf(x, y, 0, 1, 808, 11, 5))
    pxu_x, pxu_y = wpx * SS / wu, hpx * SS / hu
    inset = (1 - blur(shifted, 1.0 * pxu_x, 1.0 * pxu_y)) * pill
    rgb = np.zeros(x.shape + (3,))
    rgb[ring1 > 0] = hexrgb("6f5634")
    a = ring1 + ring2 * 0.75 + inset
    pre = np.concatenate([rgb * a[..., None], a[..., None]], axis=2)
    pre = pre.reshape(hpx, SS, wpx, SS, 4).mean(axis=(1, 3))
    al = pre[..., 3:4]
    out = np.concatenate([np.where(al > 1e-9, pre[..., :3] / np.maximum(al, 1e-9), 0), al], axis=2)
    return bleed(out)


def dash():
    # 1-unit dashes, 3 on / 3 off; 16 px = one 6-unit period, tiled with texture coordinates. White, tinted #e8f6fb.
    x, _ = grid(6.0, 1.0, 16, 4)
    a = (x < 3.0).astype(np.float64)
    return down(solid(np.ones(3), a))


def page_burn():
    return radial_mod(422.2, 434.0, 256, 256, 1.25, 1.08, 0.46, 0.42,
                      [(0.0, (255, 255, 255), 0.0), (0.56, (255, 255, 255), 0.0), (0.80, (160, 92, 36), 0.32),
                       (1.0, (96, 46, 12), 0.7)],
                      inset=(2.0, 4.0, (110, 55, 15), 0.5))


def stone_edges():
    return radial_mod(834.0, 539.0, 256, 256, 1.18, 0.96, 0.5, 0.42,
                      [(0.0, (255, 255, 255), 0.0), (0.58, (255, 255, 255), 0.0), (0.88, (70, 46, 24), 0.5),
                       (1.0, (40, 24, 10), 0.78)])


def path_dot():
    # repeating-linear-gradient(#7d766a 0 1.5px, transparent 1.5px 3.5px): one 3.5-unit period in 16 px, 2 units wide.
    _, y = grid(2.0, 3.5, 4, 16)
    a = (y < 1.5).astype(np.float64)
    return down(solid(np.ones(3), a))


def swatch_dash():
    # .sw.s3: 9 x 9, radius 2, 1px dashed #e8f6fb (as the outline), on 16 x 16 at 16/9 px per unit.
    x, y = grid(9.0, 9.0, 16, 16)
    outer = rrect_sdf(x, y, 0, 0, 9, 9, 2)
    border = (outer <= 0) & (outer > -1.0)
    along = np.where(np.abs(y - 4.5) > np.abs(x - 4.5), x, y)
    a = (border & ((along % 6.0) < 3.0)).astype(np.float64)
    return down(solid(hexrgb("e8f6fb"), a))


def gold_seam():
    # The sections' gold seam (BUILD-BRIEF section 1): 3.4 units across, black 15 % / #6b4f22 20 % / #c9a35a 25 % /
    # #6b4f22 25 % / black 15 %, area-averaged into 8 texels so a 6-pixel seam samples every band. Light runs across x;
    # horizontal seams turn it with texture coordinates.
    x, _ = grid(1.0, 1.0, 8, 8)
    bands = [(0.15, "000000"), (0.35, "6b4f22"), (0.60, "c9a35a"), (0.85, "6b4f22"), (1.01, "000000")]
    img = np.zeros(x.shape + (4,))
    lo = 0.0
    for hi, col in bands:
        img[(x >= lo) & (x < hi), :3] = hexrgb(col)
        lo = hi
    img[..., 3] = 1.0
    return down(img)


def bead(fill, ring=None, ring_w=0.0, rim=None, rim_w=0.0):
    # The chain rows' beads (quest-chain option C round 4, the mock's .bead): an 8-unit disc, filled or a ring
    # (border-box: the ring inside the 8) on a dark fill, with an optional rim outside (box-shadow spread). Drawn on
    # a 9.6-unit square (the disc and a 0.8 rim) in 32 px, centred.
    x, y = grid(9.6, 9.6, 32, 32)
    d = np.sqrt((x - 4.8) ** 2 + (y - 4.8) ** 2)
    img = np.zeros(x.shape + (4,))
    if rim:
        on = d <= 4.0 + rim_w
        img[on, :3] = hexrgb(rim)
        img[on, 3] = 1.0
    on = d <= 4.0
    img[on, :3] = hexrgb(fill)
    img[on, 3] = 1.0
    if ring:
        band = on & (d > 4.0 - ring_w)
        img[band, :3] = hexrgb(ring)
    return down(img)


def seg_dist(x, y, ax, ay, bx, by):
    """Distance from each point to the segment a-b."""
    dx, dy = bx - ax, by - ay
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(x - (ax + t * dx), y - (ay + t * dy))


def bead2(box, px, r, fill, ring=None, ring_w=0.0, rim=None, rim_w=0.0, halo=None, tick=None):
    # The chain's beads after the beads round (the user's picks, 13 Dec 2026; the playground's bead()): a disc of
    # radius r centred on a `box`-unit square in px, a dark rim outside it, or a ring inside it on a dark fill; a gold
    # halo (radius r + 2.2, 0.9 wide, 85 %) round yours; a done bead's tick (the playground's path, k = r / 4,
    # 1.1k wide with round ends) in `tick`. A numbered bead's digit is a font string over it.
    x, y = grid(box, box, px, px)
    c = box / 2
    d = np.sqrt((x - c) ** 2 + (y - c) ** 2)
    img = np.zeros(x.shape + (4,))
    if halo:
        on = np.abs(d - (r + 2.2)) <= 0.45
        img[on, :3] = hexrgb(halo)
        img[on, 3] = 0.85
    if rim:
        on = d <= r + rim_w
        img[on, :3] = hexrgb(rim)
        img[on, 3] = 1.0
    on = d <= r
    img[on, :3] = hexrgb(fill)
    img[on, 3] = 1.0
    if ring:
        img[on & (d > r - ring_w), :3] = hexrgb(ring)
    if tick:
        k = r / 4
        pts = [(c - 2.1 * k, c + 0.1 * k), (c - 0.6 * k, c + 1.6 * k), (c + 2.2 * k, c - 1.6 * k)]
        dist = np.minimum(seg_dist(x, y, *pts[0], *pts[1]), seg_dist(x, y, *pts[1], *pts[2]))
        img[dist <= max(0.9, 1.1 * k) / 2, :3] = hexrgb(tick)
    return down(img)


def path_dash():
    # The rail ahead of you (the beads round, 13 Dec 2026): dashes 3 on / 2 off, one 5-unit period in 16 px, 2 units
    # wide. White, tinted; each gap's texture coordinates fit a whole number of dashes (UI/Drawer/ChainBeads.lua).
    _, y = grid(2.0, 5.0, 4, 16)
    a = (y < 3.0).astype(np.float64)
    return down(solid(np.ones(3), a))


def map_area():
    # The map's objective area (the mock's .area): an ellipse filled with a radial red, rgba(150,24,8) at 30 % in the
    # middle, 18 % at 75 %, 6 % at the rim, and a 0.8-unit dashed rim rgba(110,14,4,.85); drawn on a 40-unit square in
    # 128 px and stretched to each area's box in game (the dashes stretch with it).
    x, y = grid(40.0, 40.0, 128, 128)
    d = np.sqrt((x - 20.0) ** 2 + (y - 20.0) ** 2) / 20.0
    a = np.interp(d, [0.0, 0.75, 1.0], [0.30, 0.18, 0.06])
    a = np.where(d <= 1.0, a, 0.0)
    img = np.zeros(x.shape + (4,))
    img[..., :3] = np.array([150, 24, 8]) / 255.0
    img[..., 3] = a
    ang = np.arctan2(y - 20.0, x - 20.0)
    dash = ((ang + np.pi) * 20.0 % 4.0) < 2.2
    rim = (d <= 1.0) & (d > 1.0 - 0.8 / 20.0) & dash
    img[rim, :3] = np.array([110, 14, 4]) / 255.0
    img[rim, 3] = 0.85
    return down(img)


def map_pointer():
    # A pin held on the map's edge points the way it lies (the mock's .ea:after): a gold #ffd100 wedge 4.5 long and 6.4
    # across, pointing right, with a dark edge; on an 8-unit square in 32 px, rotated in game.
    x, y = grid(8.0, 8.0, 32, 32)
    tip, base, half = 6.25, 1.75, 3.2
    t = (x - base) / (tip - base)
    inside = (t >= 0) & (t <= 1) & (np.abs(y - 4.0) <= half * (1 - t))
    edge = (t >= -0.12) & (t <= 1.08) & (np.abs(y - 4.0) <= half * (1 - t) + 0.55) & ~inside
    img = np.zeros(x.shape + (4,))
    img[edge, :3] = 0.0
    img[edge, 3] = 0.75
    img[inside, :3] = hexrgb("ffd100")
    img[inside, 3] = 1.0
    return down(img)



def section_plate():
    im = Image.open(os.path.join(SRC, "SectionPlate.tga")).convert("RGBA")
    return np.asarray(im, dtype=np.float64) / 255.0


def cap_line():
    # The pane headers' foot line (header-ux round 2, the mock's .capline): 2.22 units down, black 25 % / #9a7a44 50 %
    # / black 25 % (1 / 2 / 1 px at 1.8 px per unit), drawn as one texture like the seam so it keeps its gold when it
    # lands between pixels. Light runs down y; it is stretched across the header.
    _, y = grid(1.0, 1.0, 8, 8)
    img = np.zeros(y.shape + (4,))
    img[(y >= 0.25) & (y < 0.75), :3] = hexrgb("9a7a44")
    img[..., 3] = 1.0
    return down(img)


def copied_png(name, size):
    # A header-ux round 2 cut (../CQL-session-prompts/11-header/work/art2.py: from the game's own close box), kept
    # in tools/art-src: drawn into the top-left of a size x size canvas (the button face is 36 px, the client wants
    # powers of two; the code crops it with texture coordinates), its clear pixels bled.
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    out = np.zeros((size, size, 4))
    a = np.asarray(im, dtype=np.float64) / 255.0
    out[: a.shape[0], : a.shape[1]] = a
    return bleed(out)


def lock_glyph(unlocked, size=64):
    # The lock beside the cog (13 Dec 2026, the pane-size round's M3): a padlock in the cog glyph's own style
    # (tools/art-src/g_cog.png: gold lit #f6d430 at the top to #eab416 at the foot, a black copy 3 px down and right
    # under it, the same 6..60 box of the 64 canvas), shut, or open with its shackle lifted and swung left. Drawn at
    # 4x and averaged down; the keyhole is clear.
    from PIL import ImageDraw
    k = 4 * size // 64
    S = size * 4

    def shape():
        m = Image.new("L", (S, S), 0)
        d = ImageDraw.Draw(m)
        bx0, by0, bx1, by1 = 12 * k, 30 * k, 52 * k, 58 * k  # the body
        d.rounded_rectangle((bx0, by0, bx1, by1), radius=5 * k, fill=255)
        lift = 7 * k if unlocked else 0
        shift = -9 * k if unlocked else 0
        cx, top, r_out, r_in = 32 * k + shift, 8 * k - lift, 15 * k, 8 * k  # the shackle: a ring, cut at its middle
        ring = Image.new("L", (S, S), 0)
        rd = ImageDraw.Draw(ring)
        rd.rounded_rectangle((cx - r_out, top, cx + r_out, by0 + 4 * k), radius=r_out, fill=255)
        rd.rounded_rectangle((cx - r_in, top + (r_out - r_in), cx + r_in, by0 + 4 * k), radius=r_in, fill=0)
        if unlocked:  # the right leg ends above the body
            rd.rectangle((cx + r_in, by0 - 9 * k - lift // 2, cx + r_out + 1, by0 + 4 * k), fill=0)
        m = Image.fromarray(np.maximum(np.asarray(m), np.asarray(ring)))
        d = ImageDraw.Draw(m)
        d.ellipse((28 * k, 38 * k, 36 * k, 46 * k), fill=0)  # the keyhole
        d.polygon(((30 * k, 44 * k), (34 * k, 44 * k), (35 * k, 52 * k), (29 * k, 52 * k)), fill=0)
        return np.asarray(m, dtype=np.float64) / 255.0

    a = shape()
    sh = np.zeros_like(a)
    o = 3 * k
    sh[o:, o:] = a[:-o, :-o]
    ys = np.linspace(0, 1, S)[:, None] * np.ones((1, S))
    top, foot = np.array([246, 212, 48]) / 255.0, np.array([234, 181, 20]) / 255.0
    rgb = top[None, None, :] * (1 - ys[..., None]) + foot[None, None, :] * ys[..., None]
    alpha = np.maximum(a, sh)
    col = (rgb * a[..., None]) / np.maximum(alpha[..., None], 1e-6)  # the gold over the black shadow
    big = np.dstack([col, alpha])
    small = big.reshape(size, 4, size, 4, 4).mean(axis=(1, 3))
    rgbp = small[..., :3] * small[..., 3:4]
    out = np.zeros((size, size, 4))
    out[..., 3] = small[..., 3]
    out[..., :3] = rgbp / np.maximum(small[..., 3:4], 1e-6)
    return bleed(out)


def grip_pill(w=16, h=64):
    # The grab pill on each draggable border while the lock is open (13 Dec 2026, after M3): a dark capsule with a
    # rim and three ridges at its middle, the grip of a handle, in Edit Mode's blue (Colors.lua editBlue, the same day;
    # gold before). Drawn at 4x and averaged down.
    from PIL import ImageDraw
    k = SS
    W, H = w * k, h * k
    rim = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rim).rounded_rectangle((0, 0, W - 1, H - 1), radius=W // 2, fill=255)
    body = Image.new("L", (W, H), 0)
    b = int(1.6 * k)
    ImageDraw.Draw(body).rounded_rectangle((b, b, W - 1 - b, H - 1 - b), radius=W // 2 - b, fill=255)
    ridge = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(ridge)
    for i in (-1, 0, 1):
        cy = H // 2 + i * 7 * k
        d.rounded_rectangle((4 * k, cy - k, W - 1 - 4 * k, cy + k), radius=k, fill=255)
    a_rim, a_body, a_ridge = (np.asarray(m, dtype=np.float64) / 255.0 for m in (rim, body, ridge))
    gold, dark = np.array([0x3f, 0xb0, 0xff]) / 255.0, np.array([21, 17, 12]) / 255.0  # gold: the rim's colour, blue
    rgb = np.where(a_body[..., None] > 0.5, dark, gold) * np.ones((H, W, 3))
    rgb = rgb * (1 - a_ridge[..., None]) + gold * a_ridge[..., None]
    alpha = a_rim * np.where(a_body > 0.5, np.maximum(0.88, a_ridge), 1.0)
    return down(np.dstack([rgb, alpha]))


def resize_arrow(w=64, h=32):
    # The pointer over a draggable border (13 Dec 2026): a left-right arrow in the cog glyph's gold with a black
    # outline, drawn by the add-on just above the pointer's tip (CursorBlank, a clear cursor, showed black in game: unused).
    from PIL import ImageDraw, ImageFilter
    k = SS
    W, H = w * k, h * k
    cy, head, shaft = H // 2, 12 * k, 3.2 * k
    pts = [(2 * k, cy), (2 * k + head, cy - 11 * k), (2 * k + head, cy - shaft), (W - 2 * k - head, cy - shaft),
           (W - 2 * k - head, cy - 11 * k), (W - 2 * k, cy), (W - 2 * k - head, cy + 11 * k),
           (W - 2 * k - head, cy + shaft), (2 * k + head, cy + shaft), (2 * k + head, cy + 11 * k)]
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    ring = m.filter(ImageFilter.MaxFilter(2 * int(1.5 * k) + 1))
    a, o = (np.asarray(x, dtype=np.float64) / 255.0 for x in (m, ring))
    ys = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    top, foot = np.array([246, 212, 48]) / 255.0, np.array([234, 181, 20]) / 255.0
    rgb = (top[None, None, :] * (1 - ys[..., None]) + foot[None, None, :] * ys[..., None]) * a[..., None]
    return down(np.dstack([rgb, np.maximum(a, o)]))


def blank(w, h):
    return np.zeros((h, w, 4))


def elite_icon():
    im = Image.open(os.path.join(MOCK_ASSETS, "ico_elite.png")).convert("RGBA")
    im = im.resize((32 * SS, 32 * SS), Image.Resampling.BICUBIC)
    return down(np.clip(np.asarray(im, dtype=np.float64) / 255.0, 0, 1))


# name -> (maker, width, height); a maker of None means a byte-for-byte copy (COPIES: Cog, PartyIcon, Search).
TEXTURES = {
    "XPCap": (from_svg("cap"), 32, 32),
    "XPStreak": (xp_streak, 64, 8),
    "XPGlow": (xp_glow, 64, 64),
    "XPPurple": (v_gradient([(0.0, "b64bd0"), (0.45, "8f1ca8"), (1.0, "5d0f74")]), 4, 32),
    "XPBlue": (v_gradient([(0.0, "9ee6f7"), (0.45, "3fc7eb"), (1.0, "1f8fb3")]), 4, 32),
    "XPBarMask": (xp_mask, 1024, 16),
    "XPBarFrame": (xp_frame, 1024, 32),
    "Dash": (dash, 16, 4),
    "RuleKnot": (from_svg("knot"), 64, 16),
    "RuleEnd": (from_svg("end"), 16, 16),
    "PageBurn": (page_burn, 256, 256),
    "StoneEdges": (stone_edges, 256, 256),
    "PathDot": (path_dot, 4, 16),
    "PathRing": (from_svg("ring"), 16, 16),
    "Seal": (from_svg("seal"), 64, 64),
    "CornerGuard": (from_svg("corner"), 32, 32),
    "TitleKnot": (from_svg("gknot"), 64, 16),
    "ChainLink": (from_svg("link"), 32, 32),
    "TrackedCheck": (from_svg("check"), 16, 16),
    "Chevron": (from_svg("chevron"), 16, 16),
    "SwatchDash": (swatch_dash, 16, 16),
    "DungeonIcon": (from_svg("dungeon"), 32, 32),
    "PvPIcon": (from_svg("pvp"), 32, 32),
    "EliteIcon": (elite_icon, 32, 32),
    "Cog": (None, 64, 64),
    "GoldSeam": (gold_seam, 8, 8),
    "BeadDone": (lambda: bead("3f9c3f", rim="0d250d", rim_w=0.8), 32, 32),
    "BeadCurrent": (lambda: bead("ffd100", rim="2a1a00", rim_w=0.8), 32, 32),
    "BeadNext": (lambda: bead("15110c", ring="ffd100", ring_w=1.4), 32, 32),
    "BeadLater": (lambda: bead("15110c", ring="7d766a", ring_w=1.2), 32, 32),
    "BeadDoneTick": (lambda: bead2(9.6, 32, 4, "3f9c3f", rim="0d250d", rim_w=0.8, tick="0b2a0b"), 32, 32),
    "BeadCurrentHalo": (lambda: bead2(14.4, 48, 4, "ffd100", rim="2a1a00", rim_w=0.8, halo="ffd100"), 48, 48),
    "BeadNumDone": (lambda: bead2(14.4, 48, 6, "3f9c3f", rim="0d250d", rim_w=0.8), 48, 48),
    "BeadNumCurrent": (lambda: bead2(19.2, 64, 6, "ffd100", rim="2a1a00", rim_w=0.8, halo="ffd100"), 64, 64),
    "BeadNumLater": (lambda: bead2(14.4, 48, 6, "15110c", ring="7d766a", ring_w=1.1), 48, 48),
    "PathDash": (path_dash, 4, 16),
    "SectionPlate": (section_plate, 1024, 512),
    "CapLine": (cap_line, 8, 8),
    "RedSquare": (lambda: copied_png("rbtn", 64), 64, 64),
    "GlyphCog": (lambda: copied_png("g_cog", 64), 64, 64),
    "GlyphMinus": (lambda: copied_png("g_minus", 64), 64, 64),
    "GlyphPlus": (lambda: copied_png("g_plus", 64), 64, 64),
    "GlyphLock": (lambda: lock_glyph(False), 64, 64),
    "GlyphUnlock": (lambda: lock_glyph(True), 64, 64),
    "GripPill": (grip_pill, 16, 64),
    "ResizeArrow": (resize_arrow, 64, 32),
    "CursorBlank": (lambda: blank(32, 32), 32, 32),
    "MapArea": (map_area, 128, 128),
    "MapPointer": (map_pointer, 32, 32),
    "PartyIcon": (None, 64, 64),
    "Search": (None, 64, 64),
}


def build(name):
    maker, w, h = TEXTURES[name]
    if maker is None:
        return open(COPIES[name], "rb").read()
    img = maker()
    assert img.shape == (h, w, 4), (name, img.shape)
    return tga_bytes(img)


def check():
    bad = []
    for name, (_, w, h) in TEXTURES.items():
        path = os.path.join(MEDIA, name + ".tga")
        if not os.path.exists(path):
            bad.append(f"{name}: missing")
            continue
        data = open(path, "rb").read()
        tw, th = struct.unpack("<HH", data[12:16])
        if data[2] != 2 or data[16] != 32 or data[17] != 8:
            bad.append(f"{name}: type {data[2]}, {data[16]}-bit, descriptor {data[17]} (want 2, 32, 8)")
        if (tw, th) != (w, h):
            bad.append(f"{name}: {tw}x{th}, want {w}x{h}")
        if len(data) != 18 + tw * th * 4:
            bad.append(f"{name}: {len(data)} bytes, want {18 + tw * th * 4}")
        if build(name) != data:
            bad.append(f"{name}: regenerating gives different bytes")
    extra = sorted(f for f in os.listdir(MEDIA) if f.endswith(".tga") and f[:-4] not in TEXTURES)
    for f in extra:
        bad.append(f"{f}: not made by this script")
    for line in bad:
        print("FAIL", line)
    print(f"art check: {len(TEXTURES) - len({b.split(':')[0] for b in bad})}/{len(TEXTURES)} textures OK")
    return 1 if bad else 0


def main():
    if "--check" in sys.argv:
        return check()
    os.makedirs(MEDIA, exist_ok=True)
    for name in TEXTURES:
        data = build(name)
        with open(os.path.join(MEDIA, name + ".tga"), "wb") as fh:
            fh.write(data)
        print("wrote", name, len(data))
    return 0


if __name__ == "__main__":
    sys.exit(main())
