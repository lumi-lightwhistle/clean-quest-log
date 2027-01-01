"""Makes every shipped texture in Media/ (PLAN.md 4.14). Not installed with the add-on.

    python tools/make_art.py [NAME ...]   write Media/ (all of it, or those) and, with no name, the icon's PNGs in docs/
    python tools/make_art.py --check      every picture present once, at its size, and the one made again here: pixel for pixel,
                                          but for NEAR's and PACKED's, which are as close as those say (exit 1 otherwise)

How each is stored (a .blp or a .tga): tools/pictures.py. Below they are called by name alone.

Sources:
- tools/art-src/*.png: the mock's own SVG art (--a-* custom properties, the tracked check),
  rasterised at 4x by tools/rasterise_svgs.js in the Browser pane; here averaged 4x4 down to their size.
- Gradients, vignettes, the XP bar mask, frame ring and glow and the dashes are computed from the
  mock's CSS with numpy, supersampled 4x. MOD textures bake 1 - a + a x colour so that a multiply matches CSS
  mix-blend-mode: multiply.
- PartyIcon is CleanQuestTracker's Media/PartyIcon.tga (its party badge's icon; the
  chain rows' party count, 12 Dec 2026), likewise from tools/art-src/PartyIcon.tga.
- The XP bar's tube: see "the XP bar" below.
- MedalRing is Codex's painted bronze medallion ring (../CQL-session-prompts/33-rewards/gen/out/medal.png, trimmed
  and squared into tools/art-src/medal_ring.png; the rewards round, 14 Dec 2026).
- Scroll* (the scroll bars' groove, bar and thread; round 92, docs/decisions/scroll-bar.md) are computed by tools/scroll_art.py.
- MedalSeat (the well a medallion stands in, its line) is computed here (round 63, docs/decisions/medallions.md).
- CountBadge is Codex's painted count disc (../CQL-session-prompts/35-rewards-pin/gen/out/badge_disc.png, trimmed
  and squared into tools/art-src/count_disc.png; the pinned-rewards round, 14 Dec 2026).
- SurfGlow and SurfEdge (the smooth panels' light and side shade), ButtonFace, ButtonRim, GlyphClose and GlyphMax
  (the buttons in a look's own colours) are computed here (round 44, docs/decisions/colours.md), as is TitleDown.
- LitGlow, LitRing and *Halo (a title bar's button in use, 31 Dec 2026, docs/decisions/header.md) are computed here.
- RedUp and RedDown (the title bar's buttons, docs/decisions/header.md) are the game's red button cut square: atlases
  128-RedButton-Left and -Right (-c60; -Pressed), the first 88 px of the one, the last 20 of the other, 108 high, and 7 px of
  their shadow round them, at 68 px: twice the 30 px button and its shadow (the game's file has no smaller copies: drawn
  straight from it, it is grainy).
- TileCollections, TileSandstone, CornerShade and CornerShadeChain (the backgrounds of the textures round,
  23 Dec 2026, docs/decisions/panel-texture.md) are the game's own art as the light of one colour, for each look to tint:
  Interface/Collections/CollectionsBackgroundTile and the shadow in Interface/Collections/Collections,
  Interface/HelpFrame/DarkSandstone-Tile (tools/art-src/tile_*.png, collections_corner.png). HeadStone (the marks in a carved
  heading; round 70, docs/decisions/carved-lines.md) is computed from the first.
- List* (the pictures worked into the quest list's stone; round 67, 24 Dec 2026, docs/decisions/panel-texture.md) are
  the game's closed book (Interface/QuestFrame/QuestMapLogAtlas), its own lines and shading alone, and its Alliance and
  Horde crests and banners as old cuts worn by age, drawn in that round (tools/art-src/list_*.png).
- PageShade (the soft brown over the quest page's paper, docs/decisions/page.md, "The paper") is computed from the game's
  Spellbook page, atlas spellbook-page-right-c60-2x in file 8116704 (tools/art-src/spell_page.png: the part that shows, small).
- PlaceArt (the headings of the battlegrounds and of WoW Forever's own dungeons, docs/decisions/panel-texture.md) is
  the game's own art, small: loading screens 7963775, 7963782, 7963781, 7963777, 8423398 and Interface/PVPFrame/PvpBg-*-ToastBG
  (tools/art-src/place_*.png).
- SoftBox*, SoftTick, FoldArrow (the list's box and arrow), Here*, Card* (your zone's tag, button and card) and PathArrow, PathCut, PathShade (the path over the map) are
  computed here (rounds 44 and 71, docs/decisions/list.md, path.md).
- SortIcon (the list header's sort button: an arrow and three lines in the map pin's gold) is drawn by us (tools/art-src/
  sort_arrow.png, 4x its 36 px); GripDots (the six dots its panel's groups are dragged by) is computed here (round 54,
  docs/decisions/list-sort.md).
- DungeonMark and RaidMark (the portals by a dungeon's and a raid's name) are drawn by us after the quest log's own, three arms and
  four, sharp and without their brown (tools/art-src/dungeon_mark.png, raid_mark.png, 4x; docs/decisions/zone-headings.md): 60 px,
  twice the 30 they show at.
- GlassIcon, ClearIcon, GlyphMinus and GlyphPlus (the header's search glass, its field's X, its fold button) are computed
  here in the sort icon's hand: the same gold, light edge, dark edge and soft dark outline (round 60, docs/decisions/header.md).
- PageMap* (the masks of the map behind the quest page's title) are computed here (round 61, docs/decisions/page-head.md).
- ShadeRamp and MapRing (the map highlight) are computed here (round 44 part 5, docs/decisions/map-light.md).
- MapAskQuestie and MapAskBlizzard: the map-icons question's card pictures (UI/Map/MapAskArt.lua),
  in-game shots of 17 Dec 2026 (Lumi, Un'Goro Crater round Marshal's Refuge, Pawn Captures Queen picked; Questie only,
  Blizzard only), cut 1:1 at 1.8 px a unit into tools/art-src/ask_*.png (the prototype round's crops).
- AddonIcon, the add-on list's icon (the .toc's IconTexture), is a quill in a brass compass ring on
  stitched blue leather (tools/art-src/addon_icon.png; docs/decisions/readme.md, "The add-on's icon"). This script
  also writes its PNGs for CurseForge and the README (docs/icon-400.png, docs/icon.png at 512, docs/icon-128.png).
Every outside input is kept in tools/art-src/ (copied byte for byte in R1), so --check needs no sibling project.
Straight alpha. Single-colour art the game tints is white.
"""
import os
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import lowprio
import pictures
import scroll_art

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
MEDIA = os.path.join(ROOT, "Media")
SRC = os.path.join(TOOLS, "art-src")
# Stored smaller than exact (tools/pictures.py), each compared with the exact one at full size as the window shows it (docs/rework.md,
# stage 5): the usual and the worst difference it may have, of 255.
NEAR = {"PageBurn"}
PACKED = {"HeadStone": (1, 6), "ListBook": (1, 6), "ListLionTop": (1, 6), "ListLionSide": (1.1, 6), "ListLionBanner": (1, 6),
          "ListSignTop": (1, 6), "ListSignSide": (1, 6), "ListSignBanner": (1, 6), "PlaceArt": (4, 21), "MapAskQuestie": (4.5, 28),
          "MapAskBlizzard": (4, 20), "ScrollThread": (4, 20), "ScrollShade": (4.1, 16)}
# byte-for-byte copies from Clean Quest Tracker: PartyIcon and the rounded boxes (BadgePill, BadgePillEdge) of its 0.10.1, the party
# pill's round ends (PillDisc, PillHole: its PoiPill and PoiPillHole) of its 2.3.0
COPIES = {"PartyIcon": os.path.join(SRC, "PartyIcon.tga"),
          "BadgePill": os.path.join(SRC, "BadgePill.tga"), "BadgePillEdge": os.path.join(SRC, "BadgePillEdge.tga"),
          "PillDisc": os.path.join(SRC, "PillDisc.tga"), "PillHole": os.path.join(SRC, "PillHole.tga")}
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


def page_burn():
    return radial_mod(422.2, 434.0, 256, 256, 1.25, 1.08, 0.46, 0.42,
                      [(0.0, (255, 255, 255), 0.0), (0.56, (255, 255, 255), 0.0), (0.80, (160, 92, 36), 0.32),
                       (1.0, (96, 46, 12), 0.7)],
                      inset=(2.0, 4.0, (110, 55, 15), 0.5))


# The quest page's paper (round 57, docs/decisions/page.md, "The paper"): how grey the game's Spellbook page is made and how
# much of it is added to itself at its left and right edge (Core/Layout.lua, L.page.paper; Core/Colors.lua, C.paperLift).
PAGE_GREY, PAGE_LIFT = 0.14, ((0.2, 0.111, 0.0), (0.417, 0.575, 0.49))
PAGE_TOP = (221, 173, 104)  # as light as the paper gets


def page_shade(n=64):
    """The soft brown over the paper's bright middle: laid over the page's own slow light (tools/art-src/spell_page.png, the
    part of the game's page that shows, small) it leaves no channel lighter than PAGE_TOP."""
    a = np.asarray(Image.open(os.path.join(SRC, "spell_page.png")).convert("RGB"), float) / 255.0
    a += ((a @ [0.299, 0.587, 0.114])[..., None] - a) * PAGE_GREY
    x = ((np.arange(a.shape[1]) + 0.5) / a.shape[1])[None, :, None]
    a *= 1 + np.array(PAGE_LIFT[0]) * (1 - x) + np.array(PAGE_LIFT[1]) * x
    r = np.arange(-32, 33)
    g = np.exp(-0.5 * (r / 10.4) ** 2)
    for axis in (0, 1):
        pad = [(32, 32) if i == axis else (0, 0) for i in range(3)]
        a = np.apply_along_axis(lambda v: np.convolve(v, g / g.sum(), "valid"), axis, np.pad(a, pad, "reflect"))
    top, soft = np.array(PAGE_TOP) / 255.0, 0.028
    cut = soft * np.log1p(np.exp((a - top) / soft))  # what goes from each channel, softly
    alpha = 1.1 * (cut / a).max(-1)
    rgb = a - cut / np.maximum(alpha, 1e-6)[..., None]
    img = np.dstack([rgb, alpha])
    img = np.dstack([np.asarray(Image.fromarray(img[..., i].astype(np.float32)).resize((n, n), Image.BICUBIC)) for i in range(4)])
    return np.clip(img, 0, 1)


def page_foot(h=32):
    # A mask: the paper over the end of the page's text, clear at its top and whole at its foot (UI/Page/PagePane.lua).
    a = np.ones((h, 8, 4))
    a[..., 3] = (np.arange(h) / (h - 1))[:, None]
    return a


def gold_seam():
    # The sections' gold seam (BUILD-BRIEF section 1): 3.4 units across, black 15 % / dim 20 % / gold 25 % / dim 25 % /
    # black 15 %; grey (the gold white, the dim #6b4f22's share of #c9a35a), tinted C.seam; area-averaged into 8 texels so a 6-pixel seam samples every band. Light runs across x;
    # horizontal seams turn it with texture coordinates.
    x, _ = grid(1.0, 1.0, 8, 8)
    bands = [(0.15, "000000"), (0.35, "7c7c7c"), (0.60, "ffffff"), (0.85, "7c7c7c"), (1.01, "000000")]
    img = np.zeros(x.shape + (4,))
    lo = 0.0
    for hi, col in bands:
        img[(x >= lo) & (x < hi), :3] = hexrgb(col)
        lo = hi
    img[..., 3] = 1.0
    return down(img)


def surf_glow(n=128):
    # The smooth panels' light (round 44, the prototype's --sf): an ellipse 118 % of the panel wide and 480 px high about
    # a point 80 px over its top edge, full at its middle, 0.14 / 0.46 of that 56 % out, gone at 84 %. White; the texture
    # spans the panel's width and 323 px (L.surf.glowH) down from its top.
    x, y = grid(1.0, 323.2, n, n)
    r = np.sqrt(((x - 0.5) / 1.18) ** 2 + ((y + 80.0) / 480.0) ** 2)
    a = np.interp(r, [0.0, 0.56, 0.84, 9.0], [1.0, 0.14 / 0.46, 0.0, 0.0])
    return down(solid(np.ones(3), a))


def panel_tile(name):
    # A smooth stone of the game's, tinted by the panels' code (Core/TextureRules.lua): its light alone, white at its
    # brightest. L.tex.tile.mean holds each one's mean (Core/Layout/Textures.lua).
    a = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGB"), float)
    v = a @ [0.299, 0.587, 0.114]
    v = v / v.max()
    return np.dstack([v, v, v, np.ones_like(v)])


def head_stone(w=1024, h=256, k=0.62):
    """The marks in the stone of a carved heading (L.headCarve.marks): the Collections window's stone at `k` of its size, its light
    parts white and its dark ones black by their alpha, over any colour. Pieces of it turned and shifted at random (one seed), each
    faded into the next, so nothing repeats along a heading."""
    def soft(a, s):
        n = int(np.ceil(3 * s))
        return blur(np.pad(a, n, mode="symmetric"), s, s)[n:-n, n:-n]
    g = np.asarray(Image.open(os.path.join(SRC, "tile_collections.png")).convert("RGB")).astype(float).mean(2)
    g, n = blur(np.tile(g, (3, 3)), 0.7, 0.7)[256:512, 256:512], round(256 * k)
    big = Image.fromarray(np.tile(g, (3, 3)).astype("float32")).resize((3 * n, 3 * n), Image.LANCZOS)
    t = np.asarray(big)[n:2 * n, n:2 * n].astype(float)
    t = t / t.mean() - 1
    rng, lap = np.random.default_rng(3), int(n * 0.35)
    out, over, x = np.zeros((h, w)), np.zeros((1, w)), -lap
    fade = np.ones(n)
    fade[:lap] = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, lap))
    fade[-lap:] = fade[:lap][::-1]
    while x < w:
        p = np.roll(t, (rng.integers(n), rng.integers(n)), (0, 1))
        p = np.tile(p[:, ::-1] if rng.random() < 0.4 else p, (h // n + 2, 1))[:h]
        a, b = max(0, x), min(w, x + n)
        out[:, a:b] += (p * fade)[:, a - x:b - x]
        over[:, a:b] += fade[a - x:b - x]
        x += n - lap
    d = out / np.maximum(over, 1e-3)
    d = (d - 0.55 * soft(d, 14)) * 3.2  # less of its broad light and dark, more of its cracks
    lit = (d >= 0).astype(float)
    return np.dstack([lit, lit, lit, np.where(d < 0, np.minimum(-d, 0.5), np.minimum(d * 0.22, 0.4))])


PLACES = ("place_dalaran.png", "place_lordaeron.png", "place_thanes.png", "place_wetlands.png", "place_warsong.png",
          "place_arathi.png", "place_alterac.png", "place_darkspear.png")


def place_art():
    """The paintings of the places with none bright enough in the game's journal (L.headPlace.at), a row of 256 x 64 each:
    four of WoW Forever's own dungeons and its own battleground (their loading screens) and the older battlegrounds
    (PVPFrame/PvpBg-*-ToastBG), each made as bright as the journal's are drawn."""
    out = np.zeros((512, 256, 4))
    out[..., 3] = 1
    for i, name in enumerate(PLACES):
        im = Image.open(os.path.join(SRC, name)).convert("RGB")
        a = np.asarray(im.resize((256, 64), Image.BOX) if im.size != (256, 64) else im, float) / 255
        light = (a @ [0.299, 0.587, 0.114])[11:53].mean()
        out[i * 64:i * 64 + 64, :, :3] = np.minimum(1, a * min(2.6, 0.3725 / light))
    return out


def fitted(a, w, h):
    return np.asarray(Image.fromarray(a.astype("f4"), "F").resize((w, h), Image.LANCZOS), float)


def list_art(name, w, h):
    """A picture worked into the list's stone, the size of the list (594 x 837 px): black, `dark` strong, and over it the
    look's light, `light` strong, as one texture. Its alpha is both, its grey how much of that is the light, so the panel's
    code tints it with the light alone (UI/Frame/SurfaceArt.lua)."""
    im = Image.open(os.path.join(SRC, name + ".png"))
    a = np.asarray(im, float) / 255.0
    if im.mode == "LA":  # the book: its dark, its light
        dark, light = a[..., 0], a[..., 1]
    else:  # an engraving: its shape, its slopes in shadow, its slopes in light; 70 % strong
        dark = 0.7 * (1.0 - (1.0 - 0.3 * a[..., 0]) * (1.0 - 0.85 * a[..., 1]))
        light = 0.7 * 0.7 * a[..., 2]
    alpha = np.clip(fitted(1.0 - (1.0 - dark) * (1.0 - light), w, h), 0.0, 1.0)
    lit = np.clip(fitted(light, w, h) / np.maximum(alpha, 1e-4), 0.0, 1.0)
    return np.dstack([lit, lit, lit, alpha])


def corner_shade(wide, n=128):
    # The Collections window's shadow round its inside: its corner (146 px, drawn 200 of the design page's) on all four
    # corners of a panel `wide` such pixels across; down, a half of the picture is a corner's height (L.tex.shade).
    q = np.asarray(Image.open(os.path.join(SRC, "collections_corner.png")).convert("RGBA"), float)[..., 3] / 255.0
    q = np.clip((q - q[-1, -1]) / (q.max() - q[-1, -1]), 0.0, 1.0) * q.max()
    x = np.interp((np.arange(n) + 0.5) / n * wide, [0.0, 200.0], [0.0, 145.0])
    right = np.interp((n - np.arange(n) - 0.5) / n * wide, [0.0, 200.0], [0.0, 145.0])
    x = np.minimum(x, right)
    y = np.linspace(0.0, 145.0, n // 2)

    def lerp(v, t, axis):
        i = np.minimum(np.floor(t).astype(int), 144)
        f = (t - i).reshape((-1, 1) if axis == 0 else (1, -1))
        return np.take(v, i, axis) * (1 - f) + np.take(v, i + 1, axis) * f
    half = lerp(lerp(q, y, 0), x, 1)
    return solid(np.ones(3), np.vstack([half, half[::-1]]))


def surf_edge(n=64):
    # The shade inside a smooth panel's side (the prototype's inset 0 0 46px): the blurred half-plane, its edge at the
    # left, full there and gone by 46 px (L.surf.edgeW). Black by its tint.
    from math import erf
    x, _ = grid(46.0, 1.0, n, 4)
    a = 1.0 - np.vectorize(erf)(x / 23.0 / np.sqrt(2.0))
    return down(solid(np.ones(3), a))


def button_part(rim, n=64):
    # Our own button for the looks that don't keep Blizzard's red (Core/ButtonArt.lua), drawn to the red button's
    # own profile (28 px high in game): a metal edge 2 px wide, lit from the top left, a dark line, a bright line under
    # the top, a body that darkens to the foot; its corners cut. The face is stored at half brightness (the bright line is
    # 1.7 of the body) and both are grey: tinted. Whole for a square, 20 / 64 ends for a wide one.
    H = 28.0
    x, y = grid(H, H, n, n)
    cut = 3.2
    sides = {"t": y, "l": x, "b": H - y, "r": H - x}
    corners = {"tl": (x + y - cut) / 2 ** 0.5, "tr": (H - x + y - cut) / 2 ** 0.5,
               "bl": (x + H - y - cut) / 2 ** 0.5, "br": (2 * H - x - y - cut) / 2 ** 0.5}
    every = {**sides, **corners}
    d = np.min(np.stack(list(every.values())), axis=0)
    if rim:
        light = {"t": 0.8, "l": 0.52, "b": 0.27, "r": 0.4, "tl": 0.86, "tr": 0.7, "bl": 0.4, "br": 0.32}
        near = np.argmin(np.stack(list(every.values())), axis=0)
        g = np.array([light[k] for k in every])[near]
        g = g * np.interp(d, [0.0, 0.5, 1.3, 2.3, 2.6], [0.25, 0.6, 1.0, 0.8, 0.3])
        a = ((d >= 0.0) & (d < 2.6)).astype(np.float64)
        return down(np.dstack([g, g, g, a]))
    body = np.interp(y / H, [0.0, 0.13, 0.155, 0.19, 0.215, 0.25, 0.32, 0.5, 0.62, 0.72, 0.82, 0.88, 1.0],
                     [1.0, 1.1, 1.4, 1.65, 1.5, 1.08, 0.93, 1.0, 1.04, 0.95, 0.72, 0.45, 0.4])
    side = np.interp(np.minimum(x, H - x), [2.6, 3.6, 7.0], [0.45, 0.75, 1.0])
    g = 0.5 * body * side * np.interp(d, [2.4, 3.0, 3.8], [0.05, 0.12, 1.0])
    return down(np.dstack([g, g, g, (d >= 1.8).astype(np.float64)]))


def sign_glyph(kind, size=64):
    # The close box's cross and the maximise button's arrow (UI/Header/TitleBar.lua, UI/Frame/Mode.lua) for the looks
    # with our own buttons, in the cog glyph's style: gold lit from the top, a black copy 3 px down and right.
    from PIL import ImageDraw
    k, S = 4, size * 4
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)

    def bar(x0, y0, x1, y1, w):
        d.line((x0 * k, y0 * k, x1 * k, y1 * k), fill=255, width=w * k)
        for x, y in ((x0, y0), (x1, y1)):
            d.ellipse(((x - w / 2) * k, (y - w / 2) * k, (x + w / 2) * k, (y + w / 2) * k), fill=255)

    if kind == "close":
        bar(15, 15, 49, 49, 11)
        bar(49, 15, 15, 49, 11)
    else:
        bar(14, 50, 42, 22, 10)
        d.polygon([(26 * k, 8 * k), (56 * k, 8 * k), (56 * k, 38 * k)], fill=255)
    a = np.asarray(m, dtype=np.float64) / 255.0
    sh = np.zeros_like(a)
    sh[3 * k:, 3 * k:] = a[:-3 * k, :-3 * k]
    ys = np.linspace(0, 1, S)[:, None, None] * np.ones((1, S, 1))
    top, foot = np.array([246, 212, 48]) / 255.0, np.array([234, 181, 20]) / 255.0
    alpha = np.maximum(a, sh)
    col = (top * (1 - ys) + foot * ys) * a[..., None] / np.maximum(alpha[..., None], 1e-6)
    return down(np.dstack([col, alpha]))


def cap_line():
    # The pane headers' foot line (header-ux round 2, the mock's .capline): 2.22 units down, black 25 % / white 50 % /
    # black 25 % (1 / 2 / 1 px at 1.8 px per unit), tinted C.capLine; drawn as one texture like the seam so it keeps its
    # gold when it lands between pixels. Light runs down y; it is stretched across the header.
    _, y = grid(1.0, 1.0, 8, 8)
    img = np.zeros(y.shape + (4,))
    img[(y >= 0.25) & (y < 0.75), :3] = 1.0
    img[..., 3] = 1.0
    return down(img)


def copied_png(name, size):
    # A header-ux round 2 cut (../CQL-session-prompts/11-header/work/art2.py: from the game's own close box), kept
    # in tools/art-src: drawn into the top-left of a size x size canvas (the button face is 36 px; the code crops it
    # with texture coordinates), its clear pixels bled.
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    out = np.zeros((size, size, 4))
    a = np.asarray(im, dtype=np.float64) / 255.0
    out[: a.shape[0], : a.shape[1]] = a
    return bleed(out)


def even(img):
    """Rows added under it, like its last, up to a multiple of 4 (a packed picture's blocks): the add-on shows it without them."""
    return np.concatenate([img, np.repeat(img[-1:], -len(img) % 4, 0)])


def shot(name):
    # A game shot kept in tools/art-src, as it is: opaque.
    a = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"), dtype=np.float64) / 255.0
    return a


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


def chain_pair(n=64, ss=512):
    """The chain icon (14 Dec 2026, the chain panel round, ../CQL-session-prompts/31-chain-panel/, the user's pick
    "Two links, gold"): two gold links at 45 degrees that really interlock, a dark outline and a soft shadow, fitted to
    the square with 4 % free. Drawn at ss px with Pillow, then fitted and resampled to n (the playground's glyphs.py)."""
    from PIL import ImageChops, ImageDraw, ImageFilter
    import math
    pal = [(255, 236, 160), (240, 196, 92), (196, 140, 46), (122, 78, 22)]

    def stadium(w, h, r):
        m = Image.new("L", (ss, ss), 0)
        x0, y0 = (ss - w) / 2, (ss - h) / 2
        ImageDraw.Draw(m).rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=r, fill=255)
        return m

    def ring(w, h, t):
        return ImageChops.subtract(stadium(w, h, min(w, h) / 2), stadium(w - 2 * t, h - 2 * t, min(w - 2 * t, h - 2 * t) / 2))

    def place(mask, dx, dy):
        return ImageChops.offset(mask.rotate(45, resample=Image.BICUBIC, center=(ss / 2, ss / 2)), int(dx), int(dy))

    y, x = np.mgrid[0:ss, 0:ss].astype(np.float64)
    t = np.clip((x + y) / (2 * ss), 0, 1) * (len(pal) - 1)
    i = np.minimum(t.astype(int), len(pal) - 2)
    f = (t - i)[..., None]
    P = np.array(pal, dtype=np.float64)
    grad = (P[i] + (P[i + 1] - P[i]) * f).astype(np.uint8)

    def metal(mask):
        g = Image.fromarray(grad, "RGB")
        edge = ImageChops.subtract(mask, mask.filter(ImageFilter.MinFilter(13)))
        lit = ImageChops.subtract(edge, ImageChops.offset(mask, 6, 6).point(lambda v: 255 - v))
        g = Image.composite(Image.new("RGB", (ss, ss), (255, 246, 214)), g, lit.point(lambda v: v * 0.55))
        out = g.convert("RGBA")
        out.putalpha(mask)
        return out

    def outline(mask, w):
        img = Image.new("RGBA", (ss, ss), (20, 12, 4, 0))
        img.putalpha(mask.filter(ImageFilter.MaxFilter(w * 2 + 1)))
        return img

    d = 250 * 0.5 / 2 / math.sqrt(2)
    a, b = place(ring(250, 132, 34), -d, d), place(ring(250, 132, 34), d, -d)
    img = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    sh = ImageChops.offset(ImageChops.lighter(a, b), 10, 10).filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(10))
    shadow = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    shadow.putalpha(sh.point(lambda v: int(v * 0.75)))
    img.alpha_composite(shadow)
    for m in (a, b):
        img.alpha_composite(outline(m, 11))
        img.alpha_composite(metal(m))
    cut = Image.new("L", (ss, ss), 0)
    ImageDraw.Draw(cut).polygon([(0, 0), (ss, 0), (0, ss)], fill=255)
    over = ImageChops.multiply(ImageChops.multiply(a, cut), b.filter(ImageFilter.MaxFilter(23)))
    img.alpha_composite(outline(over, 7))
    img.alpha_composite(metal(over))
    x0, y0, x1, y1 = img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    side = int(max(x1 - x0, y1 - y0) / 0.92)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    sq = img.crop((int(cx - side / 2), int(cy - side / 2), int(cx - side / 2) + side, int(cy - side / 2) + side))
    sq = sq.resize((n, n), Image.Resampling.LANCZOS)
    return bleed(np.asarray(sq, dtype=np.float64) / 255.0)


def soft_shadow(n=32):
    """A white quarter of a soft shadow (14 Dec 2026, the chain panel over the map): the panel's corner at the texture's
    top-left, alpha (1 - d / n)^2 out to n px; its first row (or column) is the shadow along an edge."""
    m = n * SS
    y, x = np.mgrid[0:m, 0:m] + 0.5
    d = np.minimum(1.0, np.sqrt(x * x + y * y) / m)
    img = np.ones((m, m, 4))
    img[..., 3] = (1 - d) ** 2
    return down(img)


def chevron(size=32):
    """The page's arrows (round 44, 22 Dec 2026: UI/Map/MapBack.lua, UI/Page/PageGoals.lua): a plain ">" 8 x 14 px,
    2.2 px strokes with round ends, in the middle of its texture, white."""
    y, x = (np.mgrid[0:size * SS, 0:size * SS] + 0.5) / SS - size / 2  # px from the middle

    def stroke(x0, y0, x1, y1):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        return np.hypot(x - x0 - t * dx, y - y0 - t * dy) - 1.1

    a = cover(np.minimum(stroke(-2.9, -5.9, 2.9, 0), stroke(2.9, 0, -2.9, 5.9)))
    return down(np.dstack([np.ones_like(a)] * 3 + [a]))


# The list's soft parts and the world path's arrows (round 44 part 4, 22 Dec 2026, docs/decisions/list.md, header.md), in
# the approved picture's pixels. Only + - * / and square roots, which every processor rounds alike: no arctan2, cos, exp
# or hypot (their last digit differs, and --check compares bytes).
def ss_grid(wpx, hpx, w, h):
    """x, y in picture pixels at the supersampled points of a w x h texture showing wpx x hpx of them."""
    y, x = np.mgrid[0:h * SS, 0:w * SS] + 0.5
    return x * (wpx / (w * SS)), y * (hpx / (h * SS))


def round_box(x, y, half, r):
    """Signed distance to a square of half-side `half` round (0, 0), its corners `r`; negative inside."""
    qx, qy = np.abs(x) - (half - r), np.abs(y) - (half - r)
    ox, oy = np.maximum(qx, 0), np.maximum(qy, 0)
    return np.sqrt(ox * ox + oy * oy) + np.minimum(np.maximum(qx, qy), 0) - r


def ease(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def head_icon(shape):
    """A 36 px icon of the list header as the sort icon is drawn: shape(x, y) its signed distance and its top and foot, for the
    gold's shade; 1 px of light at its upper edges, 1 px of dark at its lower ones, a soft dark outline."""
    n = 576  # 8 x 72
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / 16
    d, top, foot = shape(x, y)
    v = np.clip((y - top) / (foot - top), 0, 1)[..., None]
    face = np.array([252, 213, 33.0]) * (1 - v) + np.array([249, 192, 23.0]) * v
    face = np.where((shape(x, y - 1)[0] > 0)[..., None], np.array([253, 224, 81.0]), face)
    face = np.where((shape(x, y + 1)[0] > 0)[..., None], np.array([202, 142, 19.0]), face)
    inside = d <= 0
    rgb = np.where(inside[..., None], face, np.array([24, 14, 4.0])) / 255
    return down(np.dstack([rgb, np.where(inside, 1, np.clip(1 - d / 1.9, 0, 1) ** 1.3 * 0.85)]), 8)


def bar(x, y, ax, ay, bx, by, r):
    """Signed distance to a round-ended bar, `r` half its width."""
    t = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
    return np.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)) - r


def glass_shape(x, y):
    cx, cy = 16.2, 15.8
    ring = np.abs(np.hypot(x - cx, y - cy) - 6.6) - 1.6
    return np.minimum(ring, bar(x, y, cx + 6.3, cy + 6.3, cx + 10, cy + 10, 2.1)), cy - 8.2, cy + 12


def clear_shape(x, y):
    a, b = 18 - 4.8, 18 + 4.8
    return np.minimum(bar(x, y, a, a, b, b, 1.35), bar(x, y, b, a, a, b, 1.35)), 12, 24


def sign_shape(plus):
    """The fold button's minus and plus: 17 px long, 4 thick, on whole pixels."""
    def shape(x, y):
        d = bar(x, y, 11.5, 18, 24.5, 18, 2.0)
        return (np.minimum(d, bar(x, y, 18, 11.5, 18, 24.5, 2.0)), 9.3, 26.7) if plus else (d, 14, 22)
    return shape


def white(a):
    return down(np.dstack([np.ones_like(a)] * 3 + [a]))


def icon_rim(n=64):
    """The edge of a reward's icon in the quest chain (round 49, 23 Dec 2026, docs/decisions/chain-panel.md), white: 2 px
    of a 39 px box with 5 px corners, 4 px inside it."""
    x, y = ss_grid(39.0, 39.0, n, n)
    x, y = x - 19.5, y - 19.5
    return white(((round_box(x, y, 19.5, 5.0) <= 0) & (round_box(x, y, 17.5, 4.0) > 0)).astype(np.float64))


def soft_box(part, n=64):
    """The tick box, 25 px with 7 px corners: "fill" (black: 36 %, a shade 2 px down and 4 px soft inside its top; 3/4 of
    the texture), "edge" (its 1.4 px line, white, the same size) or "glow" (white, 9 px soft, outside it only; the
    texture 47 px wide)."""
    wide = 47.0 if part == "glow" else 25.0 * 4 / 3
    x, y = ss_grid(wide, wide, n, n)
    x, y = x - wide / 2, y - wide / 2
    d = round_box(x, y, 12.5, 7.0)
    if part == "edge":
        return white(((d <= 0) & (d > -1.4)).astype(np.float64))
    if part == "glow":
        return white((d > 0) * (1 - ease((d + 9.0) / 18.0)))
    shade = ease((round_box(x, y - 2.0, 12.5, 7.0) + 4.0) / 8.0)
    a = (d <= 0) * (1 - (1 - 0.36) * (1 - 0.65 * shade))
    return down(np.dstack([np.zeros_like(a)] * 3 + [a]))


def here_well(part, n=64):
    """Your zone's tag and header button (round 47, 22 Dec 2026, docs/decisions/zone-first.md): a 28 px box, 8 px corners,
    in the middle of 32 px (cut in nine: 12 px corners): "fill" (black: 42 %, a shade 2 px down and 4 px soft inside its
    top) or "edge" (its 1.4 px line, white)."""
    x, y = ss_grid(32.0, 32.0, n, n)
    x, y = x - 16.0, y - 16.0
    d = round_box(x, y, 14.0, 8.0)
    if part == "edge":
        return white(((d <= 0) & (d > -1.4)).astype(np.float64))
    shade = ease((round_box(x, y - 2.0, 14.0, 8.0) + 4.0) / 8.0)
    a = (d <= 0) * (1 - (1 - 0.42) * (1 - 0.55 * shade))
    return down(np.dstack([np.zeros_like(a)] * 3 + [a]))


def here_lit(part, n=64):
    """The button lit, a 36 px box with 9 px corners: "light" (white, inside it: full a little over the middle, a sixth
    from 20 px out) or "glow" (white, 7 px soft, outside it only; the texture 50 px wide)."""
    wide = 50.0 if part == "glow" else 36.0
    x, y = ss_grid(wide, wide, n, n)
    x, y = x - wide / 2, y - wide / 2
    d = round_box(x, y, 18.0, 9.0)
    if part == "glow":
        return white((d > 0) * (1 - ease((d + 7.0) / 14.0)))
    out = np.clip(np.sqrt(x * x + (y + 1.8) * (y + 1.8)) / 20.0, 0, 1)
    return white((d <= 0) * (1 - out * 5.0 / 6.0))


def cut_box(x, y, half, cut):
    """Distance to a square of half-side `half` round (0, 0), its corners cut off by `cut`, as the red buttons'; negative inside."""
    x, y = np.abs(x), np.abs(y)
    return np.maximum(np.maximum(x, y) - half, (x + y - (2 * half - cut)) / 2 ** 0.5)


def lit_ring(part, n=96):
    """A title bar's button in use (docs/decisions/header.md), white, 46 px with the 30 px button in its middle: "ring", 2.2 px on its
    rim, or "glow", from there 7.5 px out and 3.5 px in."""
    x, y = ss_grid(46.0, 46.0, n, n)
    x, y = x - 23.0, y - 23.0
    if part == "ring":
        d = cut_box(x, y, 15.0, 4.4)
        return white(((d <= 0) & (d > -2.2)).astype(np.float64))
    d = cut_box(x, y, 14.0, 3.6)
    return white(np.where(d > 0, np.clip(1 - d / 7.5, 0, 1) ** 2, np.clip(1 + d / 3.5, 0, 1) ** 1.8))


def glyph_halo(name):
    """The soft light round a lit button's icon, white: the icon without its black copy, spread by 5 of its 64; the texture twice as wide
    as the icon's, at half its fineness."""
    a = build(name) / 255.0
    n = a.shape[0]
    a = np.pad(a[..., 3] * np.clip(a[..., :3].max(-1) * 1.3, 0, 1), n // 2)
    at = np.arange(a.shape[0])
    k = np.exp(-0.5 * ((at[:, None] - at[None, :]) / (5.0 * n / 64)) ** 2)
    k /= k[len(at) // 2].sum()
    a = np.clip(k @ a @ k * 1.9, 0, 1)
    return down(np.dstack([np.ones_like(a)] * 3 + [a]), 2)


def title_down(n=64):
    """The dark over a pressed button of the title bar in a look that colours its buttons (docs/decisions/header.md), 30 px with
    9 px corners: black, more under its top, a little light inside its foot, 2 px in."""
    x, y = ss_grid(30.0, 30.0, n, n)
    x, y = x - 15.0, y - 15.0
    t, inside = (y + 15.0) / 30.0, round_box(x, y, 13.0, 7.0) <= 0
    foot = inside & (round_box(x, y + 1.0, 13.0, 7.0) > 0)
    rgb, a = np.zeros(x.shape + (3,)), np.zeros_like(x)  # premultiplied
    for colour, share in ((0.0, 0.36 + 0.0 * t), (0.0, 0.45 * np.clip(1 - t / 0.3, 0, 1) ** 1.4),
                          (np.array([1.0, 0.95, 0.85]), 0.10 * foot)):
        rgb = rgb * (1 - share[..., None]) + share[..., None] * colour
        a = a * (1 - share) + share
    a = a[..., None]
    return down(np.dstack([rgb / np.maximum(a, 1e-6), a * (round_box(x, y, 15.0, 9.0) <= 0)[..., None]]))


def grip_dots():
    """The dots a group in the sort panel is dragged by, two by three (white; 14 x 24 px, twice that here)."""
    x, y = ss_grid(14.0, 24.0, 28, 48)
    a = np.zeros_like(x)
    for cx in (3.5, 10.5):
        for cy in (4.5, 12.0, 19.5):
            a = np.maximum(a, ((x - cx) ** 2 + (y - cy) ** 2 <= 2.1 ** 2).astype(np.float64))
    return white(a)


def here_card(part, n=64):
    """The card your zone lies on, 9 px corners: "rim" (the light round its edge, just inside it, white: a line 2 of 64
    across, its corners 18; cut in nine at 27 and drawn at half its size, a screen pixel) or "shade" (its shadow, black: 5 px
    down, 1 px wider, 12 px soft, none under the card itself; the card 28 of 64 px, 27 px corners)."""
    x, y = ss_grid(64.0, 64.0, n, n)
    x, y = x - 32.0, y - 32.0
    if part == "rim":
        d = round_box(x, y, 32.0, 18.0)
        return white(((d <= 0) & (d > -2.0)).astype(np.float64))
    d = round_box(x, y, 14.0, 9.0)
    a = (d > 0) * (1 - ease((round_box(x, y - 5.0, 15.0, 10.0) + 12.0) / 24.0))
    return down(np.dstack([np.zeros_like(a)] * 3 + [a]))


def card_corner(foot, n=32):
    """A mask: 10 px at your card's top right corner (its foot's, turned over), white where the card is, its 9 px corner
    round; its left column and the row away from the corner whole, so they carry on over the rest (UI/List/HeadMap.lua)."""
    x, y = ss_grid(10.0, 10.0, n, n)
    dx, dy = np.maximum(x - 1.0, 0), np.maximum(9.0 - y, 0)
    a = white((dx * dx + dy * dy <= 81.0).astype(np.float64))
    return a[::-1] if foot else a


def here_fade(h=128):
    """A mask: the picture of your zone's heading going down its card behind the quests (UI/List/HeadMap.lua, K.MapDown), whole
    at its top and gone at its foot, as in the approved picture (23 Dec 2026)."""
    v = (np.arange(h * SS) + 0.5) / (h * SS)
    t = np.clip((v * 244 + 4.2) / 208.2, 0, 1)
    a = 1 - 0.93 * (t * t * (3 - 2 * t)) ** 0.8
    end = np.clip((1 - v) / 0.2, 0, 1)
    a = a * end * end * (3 - 2 * end)
    a[-SS:] = 0
    return white(np.repeat(a[:, None], 8 * SS, 1))


def page_map(part, w=128, h=64):
    """Masks of the map behind the quest page's title (UI/Page/PageMap.lua), as in the approved pictures (round 61, 23 Dec 2026):
    "ink", a zone's map in brown, in from its left and gone at its right end and foot; "light", its own colours over that, fewer
    lower down, by the words; "paint", a dungeon's painting. An explored map lies there twice: the first two allow for it."""
    x, y = ss_grid(1.0, 1.0, w, h)
    if part == "paint":
        return white(ease(x / 0.6) * ease((1 - x) / 0.10) * ease((1 - y) / 0.75))
    m = ease((x - 0.34) / 0.46) * ease((1 - x) / 0.05) * ease((1 - y) / 0.66)
    a = 0.65
    if part == "light":
        t = 0.30 + 0.70 * ease((0.80 - y) / 0.42)
        m, a = m * t * (0.72 + 0.20 * t) / 0.92, 0.92
    return white((1 - np.sqrt(1 - a * m)) / (1 - np.sqrt(1 - a)))


def page_map_edge(n=128):
    """A mask over a whole map, 24 px inside its torn edge: in over 70 px at its sides, 60 at its top and foot (of 1002 x 668)."""
    x, y = ss_grid(954.0, 620.0, n, n)
    return white(ease(np.minimum(x, 954 - x) / 70) * ease(np.minimum(y, 620 - y) / 60))


def page_map_spread(n=128):
    """A soft disc, whole to half way out: how far the colour has spread from the quest's place."""
    x, y = ss_grid(2.0, 2.0, n, n)
    return white(ease((1 - np.sqrt((x - 1) ** 2 + (y - 1) ** 2)) / 0.5))


def title_ring(w=128, h=64):
    """A mask: the title bar's stone where it meets the book's ring (UI/Frame/BarArt.lua), 96 x 48 px of the window from
    (80, 3.5): nothing on the ring, 53.5 px round (46.4, 47.5), whole 5 px outside it."""
    x, y = ss_grid(96.0, 48.0, w, h)
    dx, dy = x + 80.0 - 46.4, y + 3.5 - 47.5
    return white(ease((np.sqrt(dx * dx + dy * dy) - 53.5) / 5.0))


def groove(part, n=64):
    """The groove the quest chain's progress lies in (round 49, 23 Dec 2026, docs/decisions/chain-panel.md; UI/Frame/Groove.lua),
    10 px thick, cut in three along it, so a disc here, 20 px of it, two dots a pixel at the file's top left (the client has no
    smaller copies of an art: more dots than that come out jagged): "bed" (nearly black, a soft black rim of shadow round it),
    "rim" (its 1 px edge, white); or "light" (the soft light round your step, white, the whole file)."""
    size = 20.0 if part == "light" else 32.0
    x, y = ss_grid(size, size, n, n)
    x, y = x - 10.0, y - 10.0
    d = np.sqrt(x * x + y * y)
    if part == "rim":
        return white(((d > 5.0) & (d <= 6.0)).astype(np.float64))
    if part == "light":
        return white(np.clip(1 - d / 10.0, 0, 1) ** 2)
    under = np.sqrt(x * x + (y - 0.8) * (y - 0.8))
    a = np.where(d <= 5.5, 0.95, 0.30 * np.clip((8.6 - under) / 2.6, 0, 1))
    c = [np.where(d <= 5.5, v / 255.0, 0.0) for v in (17, 13, 9)]
    return down(np.dstack(c + [a]))


def groove_step(n=16):
    """A step in that groove, 6 px thick with 2 px corners, 1 px clear round it, two dots a pixel, cut in three along it: white."""
    x, y = ss_grid(8.0, 8.0, n, n)
    return white((round_box(x - 4.0, y - 4.0, 3.0, 2.0) <= 0).astype(np.float64))


def soft_tick(n=32):
    """The box's tick: two 3.6 strokes of a 20-wide square with round ends, white."""
    x, y = ss_grid(20.0, 20.0, n, n)

    def stroke(x0, y0, x1, y1):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        px, py = x - x0 - t * dx, y - y0 - t * dy
        return px * px + py * py <= 1.8 * 1.8

    return white((stroke(3.6, 10.8, 7.9, 15.2) | stroke(7.9, 15.2, 16.6, 5.2)).astype(np.float64))


def fold_arrow(n=32):
    """The soft arrow of a zone's heading and the path's menus: a solid triangle pointing down, 13 x 8 of a 20-wide
    square, white."""
    x, y = ss_grid(20.0, 20.0, n, n)
    half = 6.5 * (14.5 - y) / 8.0  # half its width at this height
    return white(((y >= 6.5) & (np.abs(x - 10.0) <= half)).astype(np.float64))


def path_arrow(n=64):
    """The light in a step of the world path, 48 px square: a 13 px notch in its left side, a 13 px point at its right (each
    cut from it by texture coordinates, the middle stretched between); whole at the foot, 0.12 at the top; grey: full at
    the top, 0.745 at 48 %, 0.525 at the foot; tinted (round 71, 24 Dec 2026, docs/decisions/path.md)."""
    x, y = ss_grid(48.0, 48.0, n, n)
    side = 13.0 * (1 - np.abs(y - 24.0) / 24.0)  # how far in the notch is, and the point out, at this height
    a = ((x >= side) & (x <= 35.0 + side)) * (0.12 + 0.88 * y / 48.0)
    g = np.interp(y / 48.0, [0.0, 0.48, 1.0], [1.0, 0.745, 0.525])
    return down(np.dstack([g, g, g, a]))


def path_cut(w=40, h=96):
    """The groove cut in the stone along a step's point, 20 x 48 px, as the one between the two headers: a black 2.1 px line at
    90 % and, 1.8 px after it, a 1.2 px lip of ns.C.headLip's grey at 50 %."""
    x, y = ss_grid(20.0, 48.0, w, h)
    point = 13.0 * (1 - np.abs(y - 24.0) / 24.0)
    lean = 24.0 / np.sqrt(24.0 * 24.0 + 13.0 * 13.0)
    dark, lip = (np.abs(x - 1.6 - point) * lean <= 1.05) * 0.9, (np.abs(x - 3.4 - point) * lean <= 0.6) * 0.5
    a = lip + dark * (1 - lip)
    k = np.where(a > 0, lip / np.maximum(a, 1e-6), 0.0)
    return down(np.dstack([k * 0.62, k * 0.6, k * 0.56, a]))


def path_shade(n=64):
    """The shade the book's ring casts on the path's red, 126 px across: 42 % to 53 px out, gone at 63. Black."""
    x, y = ss_grid(126.0, 126.0, n, n)
    x, y = x - 63.0, y - 63.0
    a = 0.42 * np.clip((63.0 - np.sqrt(x * x + y * y)) / 10.0, 0, 1)
    return down(np.dstack([np.zeros_like(a)] * 3 + [a]))


# The map highlight's parts (round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md), in the approved picture's pixels.
def shade_ramp(w=64, h=4):
    """The darkness by distance from what is lit: clear for the first quarter, full for the last, eased between (white,
    tinted; UI/Map/MapShade.lua cuts each piece of it by texture coordinates)."""
    x, _ = ss_grid(2.0, 1.0, w, h)
    return white(ease(x - 0.5))


def map_ring(n=128):
    """The ring round a person on the map: a 132 px circle, its line 2.5 px, a glow 22 px soft outside and inside, in a 176
    px square; tinted (the glow is a little warmer than the line)."""
    x, y = ss_grid(176.0, 176.0, n, n)
    x, y = x - 88.0, y - 88.0
    r = np.sqrt(x * x + y * y)
    line = ((r <= 66.0) & (r >= 63.5)) * 0.95
    glow = np.where(r > 66.0, 0.75 * (1 - ease((r - 66.0 + 22.0) / 44.0)),
                    np.where(r < 63.5, 0.45 * (1 - ease((63.5 - r + 22.0) / 44.0)), 0.0))
    a = line + glow
    warm = np.where(line > 0, 1.0, 0.0)
    return down(np.dstack([np.ones_like(a), 0.911 + 0.089 * warm, 0.643 + 0.357 * warm, a]))


def medal_ring(n=64):
    """Codex's bronze medallion ring (tools/art-src/medal_ring.png), averaged down to n px; the icon shows through its
    clear centre."""
    im = Image.open(os.path.join(SRC, "medal_ring.png")).convert("RGBA").resize((n * SS, n * SS), Image.LANCZOS)
    return down(np.asarray(im, dtype=np.float64) / 255.0)


def medal_seat(n=48):
    """The seat a medallion stands in (round 63, 23 Dec 2026), the ring 64 px across in a 96 px square: a black well 36.8
    from the middle, darkest at its top, and a line round it, brightest at its foot (white: tinted by what it pays). At
    half that size, as the picked picture showed it: larger, the line comes out thinner and harder."""
    x, y = ss_grid(96.0, 96.0, n, n)
    x, y = x - 48.0, y - 48.0
    r = np.sqrt(x * x + y * y)
    well = np.clip((36.8 - r) / 1.2 + 0.5, 0, 1) * (0.35 + 0.6 * np.clip(0.5 - y / 63.2, 0, 1))
    foot = np.clip((y / np.maximum(r, 1e-6) + 0.9) / 1.9, 0, 1)
    line = np.exp(-(((np.sqrt(x * x + (y - 0.4) ** 2) - 36.6) / 1.05) ** 2)) * (0.42 + 0.58 * foot)
    a = line + well * (1 - line)
    g = np.where(a > 1e-4, line / np.maximum(a, 1e-4), 1.0)
    return down(np.dstack([g, g, g, a]))


def count_badge(n=64):
    """The reputation medallion's count plate (the pinned-rewards round, 14 Dec 2026): Codex's dark enamel disc with an
    antique-gold rim (../CQL-session-prompts/35-rewards-pin/gen/out/badge_disc.png, trimmed and squared into
    tools/art-src/count_disc.png). Its rim (the outer 11.5 % of the radius) is too slim to read at 16 units, so the
    painting is remapped along the radius: the face to 0..80 %, the rim and its inner groove to 80..100 %. Averaged
    down to n px, with a soft shadow 1 px down; the count prints in white on its face."""
    src = np.asarray(Image.open(os.path.join(SRC, "count_disc.png")).convert("RGBA"), dtype=np.float64) / 255.0
    sn = src.shape[0]
    sc, sr = (sn - 1) / 2, 237.5  # the painted disc's centre and radius in the source (alpha > 1/2)
    m = n * SS
    y, x = np.mgrid[0:m, 0:m] + 0.5
    c, R = m / 2, m / 2 * 0.94
    dx, dy = x - c, y - c
    r = np.sqrt(dx ** 2 + dy ** 2) / R
    face, rim = 0.80, 0.885
    rs = np.where(r < face, r * rim / face, rim + (r - face) * (1 - rim) / (1 - face))
    k = np.where(r > 1e-6, rs / np.maximum(r, 1e-6), rim / face) * sr / R
    sx = np.clip(np.rint(sc + dx * k).astype(int), 0, sn - 1)
    sy = np.clip(np.rint(sc + dy * k).astype(int), 0, sn - 1)
    img = src[sy, sx]
    a = img[..., 3]
    sh = np.roll(blur(a, 0.8 * SS, 0.8 * SS), SS, axis=0) * 0.45
    out_a = a + sh * (1 - a)
    pre = img[..., :3] * a[..., None]
    rgb = np.where(out_a[..., None] > 1e-6, pre / np.maximum(out_a[..., None], 1e-6), 0.0)
    return down(np.concatenate([rgb, out_a[..., None]], axis=2))


# name -> (maker, width, height); a maker of None means a byte-for-byte copy (COPIES).
# ---------------------------------------------------------------------------------------------------- the XP bar
# Its tube (Media/Themes/default/: the frame goldens and tests/test_theme.lua record that path), moved from
# tools/themes/xp_final.py unchanged: it keeps that tool's 0..255 pipeline (its own bleed and TGA writer), so its bytes stay the same.


def xp_tga(a):
    h, w = a.shape[:2]
    px = np.clip(np.round(a), 0, 255).astype(np.uint8)
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    return head + px[::-1, :, [2, 1, 0, 3]].tobytes()


def xp_bleed(a):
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


# dark bottom edge, as a tube lit from above. Uniform along x. TUBE_TOP / TUBE_BOT: the edges' light; TUBE_PEAK: where
# it is brightest (0 top, 1 bottom).
TUBE_W, TUBE_H = 4, 32  # uniform along x, drawn stretched: 4 columns are as good as 256
TUBE_TOP, TUBE_BOT, TUBE_PEAK = 0.68, 0.76, 0.76


def tube_profile(n=TUBE_H):
    """The light of each of n rows, top to bottom: a cos^2 ease from each edge to the peak (flat at the edges and at
    the peak, so no row stands out as a line)."""
    t = (np.arange(n) + 0.5) / n
    up = TUBE_TOP + (1 - TUBE_TOP) * np.cos(np.pi / 2 * (TUBE_PEAK - t) / TUBE_PEAK) ** 2
    dn = TUBE_BOT + (1 - TUBE_BOT) * np.cos(np.pi / 2 * (t - TUBE_PEAK) / (1 - TUBE_PEAK)) ** 2
    return np.where(t <= TUBE_PEAK, up, dn)


def xp_tube():
    out = np.full((TUBE_H, TUBE_W, 4), 255.0, np.float32)
    out[..., :3] = np.round(tube_profile() * 255)[:, None, None]
    return out


def addon_icon(size=64):
    """The add-on list's icon (docs/decisions/readme.md, "The add-on's icon"): tools/art-src/addon_icon.png cropped flush
    to the painting, padded square, averaged down in premultiplied space, its clear pixels bled. The list draws it at 20 x 20 units."""
    im = Image.open(os.path.join(SRC, "addon_icon.png")).convert("RGBA")
    l, t, r, b = im.getchannel("A").getbbox()
    side = max(r - l, b - t)
    sq = Image.new("RGBA", (side, side))
    sq.paste(im.crop((l, t, r, b)), ((side - (r - l)) // 2, (side - (b - t)) // 2))
    small = sq.convert("RGBa").resize((size, size), Image.BOX).convert("RGBA")
    return bleed(np.asarray(small, dtype=np.float64) / 255.0)


def addon_icon_pngs():
    """The icon's PNGs outside the game, from the whole painting:
    the CurseForge avatar (400 x 400; CurseForge asks for that size and warns off WebP) and the README's 512 and 128."""
    im = Image.open(os.path.join(SRC, "addon_icon.png")).convert("RGBa")
    for n, name in ((400, "icon-400.png"), (512, "icon.png"), (128, "icon-128.png")):
        im.resize((n, n), Image.LANCZOS).convert("RGBA").save(os.path.join(ROOT, "docs", name), optimize=True)
        print("wrote docs/" + name)


TEXTURES = {
    "PageBurn": (page_burn, 256, 256),
    "PageShade": (page_shade, 64, 64),
    "PageFoot": (page_foot, 8, 32),
    "CornerGuard": (from_svg("corner"), 32, 32),
    "ChainLink": (chain_pair, 64, 64),
    "PvPIcon": (from_svg("pvp"), 32, 32),
    "GoldSeam": (gold_seam, 8, 8),
    "SurfGlow": (surf_glow, 128, 128),
    "SurfEdge": (surf_edge, 64, 4),
    "TileCollections": (lambda: panel_tile("tile_collections"), 256, 256),
    "TileSandstone": (lambda: panel_tile("tile_sandstone"), 256, 256),
    "HeadStone": (head_stone, 1024, 256),
    "ListBook": (lambda: list_art("list_book", 512, 1024), 512, 1024),
    "ListLionTop": (lambda: list_art("list_lion_top", 256, 512), 256, 512),
    "ListLionSide": (lambda: list_art("list_lion_side", 256, 512), 256, 512),
    "ListLionBanner": (lambda: list_art("list_lion_banner", 256, 512), 256, 512),
    "ListSignTop": (lambda: list_art("list_sign_top", 256, 512), 256, 512),
    "ListSignSide": (lambda: list_art("list_sign_side", 256, 512), 256, 512),
    "ListSignBanner": (lambda: list_art("list_sign_banner", 256, 512), 256, 512),
    "CornerShade": (lambda: corner_shade(597), 128, 128),
    "CornerShadeChain": (lambda: corner_shade(425), 128, 128),
    "PlaceArt": (place_art, 256, 512),
    "ButtonFace": (lambda: button_part(False), 64, 64),
    "ButtonRim": (lambda: button_part(True), 64, 64),
    "GlyphClose": (lambda: sign_glyph("close"), 64, 64),
    "GlyphMax": (lambda: sign_glyph("max"), 64, 64),
    "CapLine": (cap_line, 8, 8),
    "GlyphCog": (lambda: copied_png("g_cog", 64), 64, 64),
    "GlyphMinus": (lambda: head_icon(sign_shape(False)), 72, 72),
    "GlyphPlus": (lambda: head_icon(sign_shape(True)), 72, 72),
    "GlyphLock": (lambda: lock_glyph(False), 64, 64),
    "GlyphUnlock": (lambda: lock_glyph(True), 64, 64),
    "SoftShadow": (soft_shadow, 32, 32),
    "SoftBox": (lambda: soft_box("fill"), 64, 64),
    "SoftBoxEdge": (lambda: soft_box("edge"), 64, 64),
    "SoftBoxGlow": (lambda: soft_box("glow"), 64, 64),
    "SoftTick": (soft_tick, 32, 32),
    "FoldArrow": (fold_arrow, 32, 32),
    "Chevron": (chevron, 32, 32),
    "GrooveBed": (lambda: groove("bed"), 64, 64),
    "GrooveRim": (lambda: groove("rim"), 64, 64),
    "GrooveLight": (lambda: groove("light"), 64, 64),
    "GrooveStep": (groove_step, 16, 16),
    "IconRim": (icon_rim, 64, 64),
    "HereWell": (lambda: here_well("fill"), 64, 64),
    "HereEdge": (lambda: here_well("edge"), 64, 64),
    "HereLight": (lambda: here_lit("light"), 64, 64),
    "HereGlow": (lambda: here_lit("glow"), 64, 64),
    "SortIcon": (lambda: down(shot("sort_arrow"), 2), 72, 72),
    "GlassIcon": (lambda: head_icon(glass_shape), 72, 72),
    "ClearIcon": (lambda: head_icon(clear_shape), 72, 72),
    "GripDots": (grip_dots, 28, 48),
    "DungeonMark": (lambda: down(shot("dungeon_mark")), 60, 60),
    "RaidMark": (lambda: down(shot("raid_mark")), 60, 60),
    "CardRim": (lambda: here_card("rim"), 64, 64),
    "CardShade": (lambda: here_card("shade"), 64, 64),
    "CardCornerTop": (lambda: card_corner(False), 32, 32),
    "CardCornerFoot": (lambda: card_corner(True), 32, 32),
    "HereFade": (here_fade, 8, 128),
    "PageMapInk": (lambda: page_map("ink"), 128, 64),
    "PageMapLight": (lambda: page_map("light"), 128, 64),
    "PageMapPaint": (lambda: page_map("paint"), 128, 64),
    "PageMapEdge": (page_map_edge, 128, 128),
    "PageMapSpread": (page_map_spread, 128, 128),
    "TitleRing": (title_ring, 128, 64),
    "RedUp": (lambda: copied_png("red_up", 68), 68, 68),
    "RedDown": (lambda: copied_png("red_down", 68), 68, 68),
    "TitleDown": (title_down, 64, 64),
    "LitGlow": (lambda: lit_ring("glow"), 96, 96),
    "LitRing": (lambda: lit_ring("ring"), 96, 96),
    "GlyphCogHalo": (lambda: glyph_halo("GlyphCog"), 64, 64),
    "GlyphUnlockHalo": (lambda: glyph_halo("GlyphUnlock"), 64, 64),
    "FoldArrowHalo": (lambda: glyph_halo("FoldArrow"), 32, 32),
    "PathArrow": (path_arrow, 64, 64),
    "PathCut": (path_cut, 40, 96),
    "PathShade": (path_shade, 64, 64),
    "ShadeRamp": (shade_ramp, 64, 4),
    "MapRing": (map_ring, 128, 128),
    "MedalRing": (medal_ring, 64, 64),
    "MedalSeat": (medal_seat, 48, 48),
    "ScrollGroove": (lambda: scroll_art.groove(False, False), 40, 100),
    "ScrollGrooveLit": (lambda: scroll_art.groove(False, True), 40, 100),
    "ScrollWide": (lambda: scroll_art.groove(True, False), 40, 100),
    "ScrollWideLit": (lambda: scroll_art.groove(True, True), 40, 100),
    "ScrollHole": (lambda: scroll_art.hole(False), 40, 40),
    "ScrollHoleLit": (lambda: scroll_art.hole(True), 40, 40),
    "ScrollBar": (scroll_art.bar, 32, 140),
    "ScrollBarLit": (scroll_art.bar_lit, 16, 64),
    "ScrollThread": (lambda: scroll_art.thread(False), 1008, 960),
    "ScrollShade": (lambda: scroll_art.thread(True), 672, 640),
    "ScrollStrand": (scroll_art.strand, 16, 16),
    "CountBadge": (count_badge, 64, 64),
    "MapAskQuestie": (lambda: even(shot("ask_questie")), 540, 344),
    "MapAskBlizzard": (lambda: even(shot("ask_blizzard")), 540, 344),
    "AddonIcon": (addon_icon, 64, 64),
    "PartyIcon": (None, 64, 64),
    "BadgePill": (None, 32, 32),
    "BadgePillEdge": (None, 32, 32),
    "PillDisc": (None, 32, 32),
    "PillHole": (None, 32, 32),
    "Themes/default/xp_bar": (lambda: xp_tga(xp_bleed(xp_tube())), TUBE_W, TUBE_H),
}

def build(name):
    """The picture as made: its pixels, 8 bits each of red, green, blue and alpha, rows from the top."""
    maker, w, h = TEXTURES[name]
    img = open(COPIES[name], "rb").read() if maker is None else maker()
    if not isinstance(img, bytes):  # (else copied, or the XP bar's, written by its own pipeline)
        img = tga_bytes(img)
    pixels = pictures.read(img)
    assert pixels.shape == (h, w, 4), (name, pixels.shape)
    return pixels


def stored(name):
    return "packed" if name in PACKED else "near" if name in NEAR else "exact"


def paths(name):
    return [p for p in (os.path.join(MEDIA, name + end) for end in (".blp", ".tga")) if os.path.exists(p)]


def wrong(name):
    """What is wrong with the picture in Media/, or None."""
    lowprio.lower()
    have = paths(name)
    if len(have) != 1:
        return "there twice" if have else "missing"
    try:
        made, kept = build(name), pictures.read(open(have[0], "rb").read())
    except AssertionError as err:
        return str(err)
    if made.shape != kept.shape:
        return "%dx%d, want %dx%d" % (kept.shape[1::-1] + made.shape[1::-1])
    if name in PACKED:
        off = pictures.differs(made, kept)
        return None if all(o <= most for o, most in zip(off, PACKED[name])) else "%.1f and %.1f off the one made here" % off
    off = np.abs(made.astype(int) - kept).max()
    return None if off <= (pictures.NEAR if name in NEAR else 0) else "%d off the one made here" % off


def check():
    with ProcessPoolExecutor(lowprio.WORKERS) as ex:
        bad = [(name, why) for name, why in zip(TEXTURES, ex.map(wrong, TEXTURES)) if why]
    for name, why in bad:
        print("FAIL %s: %s" % (name, why))
    kept = {os.path.relpath(os.path.join(at, f), MEDIA).replace(os.sep, "/") for at, _, files in os.walk(MEDIA) for f in files}
    extra = sorted(f for f in kept if os.path.splitext(f)[0] not in TEXTURES)
    for f in extra:
        print("FAIL %s: not made by this script" % f)
    print(f"art check: {len(TEXTURES) - len(bad)}/{len(TEXTURES)} textures OK")
    return 1 if bad or extra else 0


def write(name):
    lowprio.lower()
    end, data = pictures.file(build(name), stored(name))
    for path in paths(name):
        os.remove(path)
    path = os.path.join(MEDIA, name + "." + end)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(data)
    return "%s.%s %d" % (name, end, len(data))


def main():
    if "--check" in sys.argv:
        return check()
    names = sys.argv[1:] or list(TEXTURES)
    with ProcessPoolExecutor(lowprio.WORKERS) as ex:
        for line in ex.map(write, names):
            print("wrote", line)
    if not sys.argv[1:]:
        addon_icon_pngs()
    return 0


if __name__ == "__main__":
    sys.exit(main())
