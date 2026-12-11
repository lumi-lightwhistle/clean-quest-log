"""Assemble the Default frame from the painted pieces at game size (1.8 px per unit) around the real window
(tools/themes/base.png, the classic build with the drawer open), Full and Trimmed.

Every piece is placed by a measured anchor in its own pixels (a cut edge's band, the ring's hole) mapped onto a
place in window units; GEOM collects the resulting box of each piece in units, for T1's theme table.
Trimmed: the same pieces at 0.85, the inner edges fixed (content never moves). Default has no extras (all cut 11 Dec)."""
import json, sys
import numpy as np
from PIL import Image
from common import *

CHOICE = json.load(open(ART / "choice.json"))  # piece -> chosen variant file in src/
SHOT = load(BASE)[..., :3]
H, W = SHOT.shape[:2]

# The frame's bands in units (outer, inner): the top band and the left rail come from the top-left corner,
# whose ring is centred on the book (the book can't move); the others from the concept.
RING = (25.3, 25.8, 25.4)  # the book's centre and the ring's inner radius (u)


def piece(name):
    return load(SRC / ("%s.png" % CHOICE[name]))


def place(cv, a, s, ax, ay, u, v, geom, key, k=1.0):
    """Scale sprite a by s (unit per sprite px) * k, put its px (ax, ay) on unit (u, v); record its box."""
    ss = s * k
    w, h = a.shape[1] * ss, a.shape[0] * ss
    u0, v0 = u - ax * ss, v - ay * ss
    cv.put(rs(a, w * P, h * P), X(u0), Y(v0))
    geom[key] = [round(u0, 2), round(v0, 2), round(w, 2), round(h, 2)]


def hole(a):
    """Centre and radius (px) of the enclosed transparent hole."""
    from split import small_label
    lab, n = small_label(a[..., 3] < 20, 2)
    best = None
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) < 500 or ys.min() == 0 or xs.min() == 0 or ys.max() >= a.shape[0] - 1 or xs.max() >= a.shape[1] - 1:
            continue
        r = ((xs.max() - xs.min()) + (ys.max() - ys.min())) / 4
        if best is None or r < best[2]:
            best = ((xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, r)
    return best


# ------------------------------------------------------------------------------------------------ the main frame
TOP, LEFT, RIGHT, BOT = (-12.0, 30.0), (-8.0, 12.0), (830.0, 850.0), (553.0, 578.0)
K = 12  # measure bands this many px in from a sprite's cut edge


def band(a, axis, at):
    """Alpha run across the sprite: axis 'col' = run down column `at`, 'row' = run along row `at`."""
    A = a[..., 3]
    return run(A[:, at]) if axis == "col" else run(A[at, :])


def put_xy(cv, a, sx, sy, ax, ay, u, v, geom, key, k=1.0, pivot=None):
    """Scale a by (sx, sy) unit/px, put its px (ax, ay) on (u, v). k shrinks about `pivot` (units) for Trimmed."""
    if pivot is not None and k != 1.0:
        u = pivot[0] + (u - pivot[0]) * k
        v = pivot[1] + (v - pivot[1]) * k
    sx, sy = sx * k, sy * k
    w, h = a.shape[1] * sx, a.shape[0] * sy
    u0, v0 = u - ax * sx, v - ay * sy
    cv.put(rs(a, w * P, h * P), X(u0), Y(v0))
    geom[key] = [round(u0, 2), round(v0, 2), round(w, 2), round(h, 2)]
    return u0, v0, w, h


# The frame is one design mirrored about its centre: the top-right corner is the top-left mirrored (its ring painted
# out into a plain elbow, mirror_tr.py), the bottom-right is the bottom-left mirrored, and every right-hand rail is
# the left-hand one mirrored. So both sides, both top corners and both bottom corners match exactly.
# Each corner's rails are cut at a plain stretch (sprite px) and continued past the cut by mirror-tiling the stretch
# just before it, so a rail is the corner's own metal and wood: no step, no change of tone at the join. The two
# continuations of one side meet cross-faded (under the plaque on top, under the boss at the foot, at the left
# side's best match on the sides, the right side at the same height).
# rail: (axis, direction away from the corner, cut, stretch length)
CUTS = {
    "tl": {"top": ("x", +1, 730, 250), "left": ("y", +1, 890, 300)},
    "bl": {"left": ("y", -1, 280, 200), "bottom": ("x", +1, 570, 270)},
}
# the quest chain's right-hand corners are shorter (the drawer is 261 units tall): cut higher on the same sprites
DCUTS = {
    "tr": {"top": None, "right": ("y", +1, 700, 200)},
    "br": {"bottom": None, "right": ("y", -1, 600, 80)},
}
MIRROR = {"tr": "tl", "br": "bl"}  # the right-hand corner: the left-hand one's sprite and cuts, mirrored


def sprite(name):
    """The corner's painting: tl, bl and tr as chosen (tr = the mirrored, ring-less top-left), br = bl mirrored."""
    if name == "br":
        return flip_h(piece("corner_bl"))
    return piece("corner_" + name)


def mirror_cuts(cuts, w):
    out = {}
    for side, (axis, d, c, L) in cuts.items():
        side = {"left": "right", "right": "left"}.get(side, side)
        out[side] = (axis, -d, w - c, L) if axis == "x" else (axis, d, c, L)
    return out


for _r, _l in MIRROR.items():
    CUTS[_r] = mirror_cuts(CUTS[_l], piece("corner_" + _l).shape[1])

# The top rail runs plain (the user, 11 Dec: the repeated notches looked busy and duplicated): the corner keeps its
# one spike, and past the cut the rail is one plain tile repeated straight (not mirrored, so the wood never folds).
# Its plank is the long knot-free stretch before the cut, made periodic by cross-fading its ends; its moulding and
# lower lip, which carry the rising ribbon in that stretch, come from the short flat stretch just before the cut,
# levelled and mirror-tiled to the same length. The corner's last columns ease into the tile's last columns, so the
# corner -> tile join is the tile's own wrap. Rows (sprite px): the dark lines above and below the plank.
PLAIN = {"short": 22, "period": 220, "overlap": 30, "rows": (116, 211), "blend": 4, "ease": 8, "ease_plank": 30}
PLAIN_CUTS = {CUTS["tl"]["top"], CUTS["tr"]["top"]}
for _n, _d in DCUTS.items():
    for _s, _v in list(_d.items()):
        if _v is None:
            _d[_s] = CUTS[_n][_s]
FADE = 16.0  # units of cross-fade where two continuations meet


def corner_fit(name, bands, k=1.0):
    """(sprite, sx, sy, ax, ay, u, v): scale from the corner's own bands, anchored at the outer edges."""
    top, left, right, bot = bands
    a = sprite(name)
    h, w = a.shape[:2]
    if name == "tl":
        r, q = band(a, "row", h - K), band(a, "col", w - K)
        return a, (left[1] - left[0]) / (r[1] - r[0]), (top[1] - top[0]) / (q[1] - q[0]), r[0], q[0], left[0], top[0]
    if name == "tr":
        r, q = band(a, "row", h - K), band(a, "col", K)
        return a, (right[1] - right[0]) / (r[1] - r[0]), (top[1] - top[0]) / (q[1] - q[0]), r[1], q[0], right[1], top[0]
    if name == "bl":
        r, q = band(a, "row", K), band(a, "col", w - K)
        return a, (left[1] - left[0]) / (r[1] - r[0]), (bot[1] - bot[0]) / (q[1] - q[0]), r[0], q[1], left[0], bot[1]
    r, q = band(a, "row", K), band(a, "col", K)
    return a, (right[1] - right[0]) / (r[1] - r[0]), (bot[1] - bot[0]) / (q[1] - q[0]), r[1], q[1], right[1], bot[1]


def cut_corner(a, cuts):
    """The corner with everything past each cut made transparent; at a plain top cut its last few columns ease into
    the plain rail's moulding and lip (the plank is untouched)."""
    a = a.copy()
    for axis, d, c, L in cuts.values():
        if (axis, d, c, L) in PLAIN_CUTS:
            a = ease_plain(a, c) if d > 0 else flip_h(ease_plain(flip_h(a), a.shape[1] - c))

        if axis == "x":
            if d > 0: a[:, c:, 3] = 0
            else: a[:, :c, 3] = 0
        else:
            if d > 0: a[c:, :, 3] = 0
            else: a[:c, :, 3] = 0
    return a


def put_cut(cv, a, cuts, sx, sy, u0, v0, geom, key):
    """The corner cut at its rails' cut points, cropped to its pixels, placed with the sprite's top-left at (u0, v0)."""
    c = cut_corner(a, cuts)
    ys, xs = np.nonzero(c[..., 3] > 0)
    c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    put_xy(cv, c, sx, sy, 0, 0, u0 + xs.min() * sx, v0 + ys.min() * sy, geom, key)
    geom["crop_" + key] = [int(xs.min()), int(ys.min())]
    return c


def level(sec, ref, band):
    """Shear a short horizontal stretch so its mouldings run level: each column's vertical offset against the column
    at the cut (`ref`, kept as is) is measured on the moulding rows, a straight line is fitted through the offsets,
    and every column is shifted back by it (sub-pixel). Mirror-tiling a tilted stretch would make the lines zigzag."""
    lum = sec[..., :3].mean(axis=2) * sec[..., 3] / 255.0
    n = sec.shape[1]
    j0 = ref % n
    y = np.arange(sec.shape[0], dtype=np.float32)
    refc = lum[band, j0]
    shifts = np.arange(-6, 6.01, 0.25)
    off = []
    for j in range(n):
        best = min(shifts, key=lambda t: np.abs(np.interp(y[band] + t, y, lum[:, j]) - refc).sum())
        off.append(best)
    slope = np.polyfit(np.arange(n) - j0, np.array(off), 1)[0]
    out = np.empty_like(sec)
    for j in range(n):
        t = slope * (j - j0)
        for ch in range(4):
            out[:, j, ch] = np.interp(y + t, y, sec[:, j, ch])
    return out


def plank_weight(h):
    """Per row: 1 on the plank, 0 on the moulding and lip, ramped over PLAIN["blend"] rows."""
    r0, r1 = PLAIN["rows"]
    b = PLAIN["blend"]
    y = np.arange(h, dtype=np.float32)
    return np.clip((y - (r0 - b)) / (2 * b), 0, 1) * np.clip(((r1 + b) - y) / (2 * b), 0, 1)


def plain_tile(a, c):
    """The plain top-rail tile for a cut at column c with the rail running right (d = +1); see PLAIN."""
    S, L, o = PLAIN["short"], PLAIN["period"], PLAIN["overlap"]
    r0, r1 = PLAIN["rows"]
    short = a[:, c - S:c]
    top_ = level(short, S - 1, slice(0, r0))
    lip_ = level(short, S - 1, slice(r1, short.shape[0]))
    rows = np.arange(short.shape[0])[:, None, None]
    short = np.where(rows < (r0 + r1) // 2, top_, lip_)
    mean = short.mean(axis=1, keepdims=True)
    flat = mean + (short - mean) * 0.5  # dead level, half the hammered texture
    mould = tile(flip_h(flat), L, 0)  # L is a multiple of 2S: ends on flat's last column, starts on its mirror
    strip = a[:, c - L - o:c]
    w = np.clip((np.arange(L, dtype=np.float32) + 0.5) / o, 0, 1)[None, :, None]
    w = w * w * (3 - 2 * w)
    plank = strip[:, :L] * w + strip[:, L:L + o][:, np.minimum(np.arange(L), o - 1)] * (1 - w)
    pw = plank_weight(a.shape[0])[:, None, None]
    return plank * pw + mould * (1 - pw)


def ease_plain(a, c):
    """The corner's last columns before a plain top cut (rail running right) eased into the tile's last columns."""
    T = plain_tile(a, c)
    L = T.shape[1]
    pw = plank_weight(a.shape[0])[:, None]
    E, Ep = PLAIN["ease"], PLAIN["ease_plank"]
    for k in range(max(E, Ep)):
        e = np.clip(1 - k / E, 0, 1) * (1 - pw) + np.clip(1 - k / Ep, 0, 1) * pw
        a[:, c - 1 - k] = a[:, c - 1 - k] * (1 - e) + T[:, L - 1 - k] * e
    return a


def stretch(a, axis, d, c, L):
    """The stretch just before the cut (sprite px), as cut from the sprite; the top rail's is the plain tile."""
    if (axis, d, c, L) in PLAIN_CUTS:
        return plain_tile(a, c) if d > 0 else flip_h(plain_tile(flip_h(a), a.shape[1] - c))
    if axis == "x":
        return a[:, c - L:c] if d > 0 else a[:, c:c + L]
    return a[c - L:c] if d > 0 else a[c:c + L]


def continuation(sec, axis, d, length_px, periodic=False):
    """Pixels running away from the cut, laid out in screen order (left to right / top to bottom). periodic: the
    stretch repeats straight (the plain top tile), a copy's far end against the cut on the right-to-left side."""
    ax = 0 if axis == "x" else 1
    if periodic:
        n = sec.shape[1] if ax == 0 else sec.shape[0]
        reps = int(np.ceil(length_px / n)) + 1
        long = np.concatenate([sec] * reps, axis=1 - ax)
        if d > 0:
            return long[:, :length_px] if ax == 0 else long[:length_px]
        return long[:, -length_px:] if ax == 0 else long[-length_px:]
    flip = flip_h if axis == "x" else flip_v
    away = tile(flip(sec) if d > 0 else sec, length_px, ax)
    return away if d > 0 else flip(away)


def fade(strip, axis, at0, at1):
    """Ramp the strip's alpha from 0 at px at0 to 1 at px at1 along axis (at0 > at1 ramps the other way)."""
    n = strip.shape[1] if axis == "x" else strip.shape[0]
    i = np.arange(n, dtype=np.float32)
    w = np.clip((i - at0) / (at1 - at0), 0, 1)
    strip = strip.copy()
    strip[..., 3] *= w[None, :] if axis == "x" else w[:, None]
    return strip


def rail_pair(cv, geom, key, A, B, meet=None):
    """Two corners' continuations along one side, cross-faded where they meet. With meet=None the meeting point is
    searched in the side's middle 60% for the window where the two strips look most alike (silhouette and tone),
    so the fade leaves no ghost. A and B: (sprite, sx, sy, u0, v0, (axis, d, c, L)), u0, v0 the sprite's top-left."""
    lay = []
    for a, sx, sy, u0, v0, (axis, d, c, L) in (A, B):
        sec = stretch(a, axis, d, c, L)
        sp = rs(sec, sec.shape[1] * sx * P, sec.shape[0] * sy * P)
        cut = (X(u0 + c * sx)) if axis == "x" else (Y(v0 + c * sy))
        lay.append((sp, axis, d, cut, X(u0), Y(v0), (axis, d, c, L) in PLAIN_CUTS))
        halves = geom.setdefault("_halves", {}).setdefault(key, [])
        halves.append({"cut": round(u0 + c * sx if axis == "x" else v0 + c * sy, 2), "dir": d,
                       "across": round(v0 if axis == "x" else u0, 2),
                       "seg": [round(sp.shape[1] / P, 2), round(sp.shape[0] / P, 2)]})
    axis = lay[0][1]
    lo, hi = sorted((lay[0][3], lay[1][3]))  # canvas px between the two cuts, along the rail
    lo, hi = int(np.floor(lo)), int(np.ceil(hi))
    n = hi - lo
    # the across-rail extent of the buffer covers both strips
    if axis == "x":
        c0 = int(min(l[5] for l in lay)); c1 = int(max(l[5] + l[0].shape[0] for l in lay)) + 1
    else:
        c0 = int(min(l[4] for l in lay)); c1 = int(max(l[4] + l[0].shape[1] for l in lay)) + 1
    bufs = []
    for sp, ax_, d, cut, x0, y0, per in lay:
        st = continuation(sp, ax_, d, n + 4, per)
        buf = np.zeros(((c1 - c0), n, 4) if axis == "x" else (n, (c1 - c0), 4), np.float32)
        tmp = Canvas(buf.shape[1], buf.shape[0])
        if axis == "x":
            px = 0 if d > 0 else n - st.shape[1]
            tmp.put(st, px + (int(round(cut)) - lo if d > 0 else int(round(cut)) - hi), int(round(y0)) - c0)
        else:
            py = 0 if d > 0 else n - st.shape[0]
            tmp.put(st, int(round(x0)) - c0, py + (int(round(cut)) - lo if d > 0 else int(round(cut)) - hi))
        bufs.append(tmp.a)
    first_is_lo = lay[0][3] <= lay[1][3]
    Alo, Ahi = (bufs[0], bufs[1]) if first_is_lo else (bufs[1], bufs[0])
    f = int(round(FADE * P))
    if meet is None:
        pa = lambda z: np.concatenate([z[..., :3] * z[..., 3:4] / 255.0, z[..., 3:4]], axis=-1)
        dif = np.abs(pa(Alo) - pa(Ahi)).sum(axis=(0, 2) if axis == "x" else (1, 2))
        cs = np.concatenate([[0], np.cumsum(dif)])
        best, bi = None, None
        for i in range(int(n * 0.2), int(n * 0.8) - f):
            sc = cs[i + f] - cs[i]
            if best is None or sc < best:
                best, bi = sc, i
        m0 = bi
        meet_u = (lo + m0 + f / 2 - (100.2 if axis == "x" else 55.6)) / P
    else:
        m0 = int(round((X(meet) if axis == "x" else Y(meet)) - lo - f / 2))
        meet_u = meet
    w = np.clip((np.arange(n, dtype=np.float32) - m0) / f, 0, 1)
    w = w * w * (3 - 2 * w)  # smoothstep
    w = w[None, :, None] if axis == "x" else w[:, None, None]
    pl = Alo[..., 3:4] / 255.0 * (1 - w); ph = Ahi[..., 3:4] / 255.0 * w
    al = pl + ph
    rgb = (Alo[..., :3] * pl + Ahi[..., :3] * ph) / np.maximum(al, 1e-4)
    out = np.concatenate([rgb, al * 255.0], axis=-1)
    if axis == "x":
        cv.put(out, lo, c0)
    else:
        cv.put(out, c0, lo)
    geom[key] = {"meet": round(float(meet_u), 1), "fade": FADE, "halves": geom["_halves"].pop(key),
                 "how": "each half = its corner's stretch, mirror-tiled away from the cut; cross-faded at meet"}


def frame(cv, geom, k=1.0):
    """k = 1 Full; k = 0.85 Trimmed: every band keeps its inner edge, thickness and overhang scale by k."""
    def b(lo, hi, inner_hi):  # a band scaled about its inner edge
        return (hi - (hi - lo) * k, hi) if inner_hi else (lo, lo + (hi - lo) * k)
    bands = top, left, right, bot = b(*TOP, True), b(*LEFT, True), b(*RIGHT, False), b(*BOT, False)
    fit = {}
    for n in ("tl", "tr", "bl", "br"):
        a, sx, sy, ax, ay, u, v = corner_fit(n, bands)
        if not 0.85 < sx / sy < 1.15:
            print("warning: corner %s squashed %.2f" % (n, sx / sy))
        fit[n] = (a, sx, sy, u - ax * sx, v - ay * sy)
    R = lambda n, side: fit[n] + (CUTS[n][side],)
    end = lambda n, side: fit[n][4] + CUTS[n][side][2] * fit[n][2]
    # every rail is its two corners' own rails carried on (mirror-tiled, so no step at the cut); the halves
    # meet under the plaque, under the boss, and half way down each side
    rail_pair(cv, geom, "rail_top", R("tl", "top"), R("tr", "top"), 418.0)
    rail_pair(cv, geom, "rail_bottom", R("bl", "bottom"), R("br", "bottom"), 418.0)
    rail_pair(cv, geom, "rail_left", R("tl", "left"), R("bl", "left"))
    rail_pair(cv, geom, "rail_right", R("tr", "right"), R("br", "right"), geom["rail_left"]["meet"])
    boss(cv, geom, bot, k)
    for n, (a, sx, sy, u0, v0) in fit.items():
        put_cut(cv, a, CUTS[n], sx, sy, u0, v0, geom, "corner_" + n)
    return top, left, right, bot


def boss(cv, geom, bot, k=1.0):
    """The bottom rail's centre ornament, cut from the painted rail (its thin rail ends faded out)."""
    rb = piece("rail_bottom")
    al = rb[..., 3]
    cnt = (al > 128).sum(axis=0)
    cols = np.nonzero(cnt > np.median(cnt) + 3)[0]
    x0, x1 = cols.min() - 20, cols.max() + 20
    a = rb[:, x0:x1].copy()
    f = 30
    ramp = np.ones(a.shape[1]); ramp[:f] = np.linspace(0, 1, f); ramp[-f:] = np.linspace(1, 0, f)
    a[..., 3] *= ramp[None, :]
    q = band(rb, "col", K)
    s = (bot[1] - bot[0]) / (q[1] - q[0]) * 0.9  # about the concept's size
    put_xy(cv, a, s, s, a.shape[1] / 2, (q[0] + q[1]) / 2, 418, (bot[0] + bot[1]) / 2, geom, "rail_bottom_boss")


# ------------------------------------------------------------------------------------------------ the quest chain
DR = (824.0, 70.0, 1086.0, 331.1)  # the drawer's visible box, open (Layout.drawer x 574 + slide 250, y 70; the shot)
CH = 0.75  # its border is the main frame's at this scale


def drawer(cv, geom, k=1.0):
    """The main frame's right-hand corners at 0.75, cut shorter (DCUTS): the top-right on top, the bottom-right at
    the foot, their right rails meeting as on the main frame (the same height share as the main right side), the
    top and foot rails continued left under the main window."""
    x0, y0, x1, y1 = DR
    side = (RIGHT[1] - RIGHT[0]) * CH * k  # 15 units
    foot = (BOT[1] - BOT[0]) * CH * k  # 18.75 units
    inset = 0.45  # share of the top and foot bands that sits inside the drawer's box
    yb = y1 + foot * (1 - inset)
    yt = y0 - foot * (1 - inset)
    xo = x1  # the right rail sits inside the box: the tab's label starts 2 units past it
    fits = {}
    for n, yy, top in (("tr", yt, True), ("br", yb, False)):
        a = sprite(n)
        h, w = a.shape[:2]
        r = band(a, "row", h - K if top else K)
        q = band(a, "col", K)
        sx = side / (r[1] - r[0])
        sy = foot / (q[1] - q[0])
        u0 = xo - r[1] * sx
        v0 = yy - (q[0] if top else q[1]) * sy
        fits[n] = (a, sx, sy, u0, v0)
    for key, n, side_ in (("chain_rail_top", "tr", "top"), ("chain_rail_bottom", "br", "bottom")):
        a, sx_, sy_, u0, v0 = fits[n]
        axis, d, c, L = DCUTS[n][side_]
        sec = stretch(a, axis, d, c, L)
        sp = rs(sec, sec.shape[1] * sx_ * P, sec.shape[0] * sy_ * P)
        cut_u = u0 + c * sx_
        length = int(round((cut_u - (x0 - 4)) * P))
        st = continuation(sp, axis, d, length, (axis, d, c, L) in PLAIN_CUTS)
        cv.put(st, X(cut_u) - st.shape[1], Y(v0))
        geom[key] = {"cut": round(cut_u, 2), "dir": d, "across": round(v0, 2), "to": x0 - 4,
                     "seg": [round(sp.shape[1] / P, 2), round(sp.shape[0] / P, 2)],
                     "how": "edge_%s mirrored, at 0.75, mirror-tiled left from the cut" % side_}
    # the right rail: meet at the same share of the way down as the main right side
    mr = geom["rail_right"]
    ct, cb = mr["halves"][0]["cut"], mr["halves"][1]["cut"]
    share = (mr["meet"] - ct) / (cb - ct)
    t_end = fits["tr"][4] + DCUTS["tr"]["right"][2] * fits["tr"][2]
    b_end = fits["br"][4] + DCUTS["br"]["right"][2] * fits["br"][2]
    rail_pair(cv, geom, "chain_rail_right", fits["tr"] + (DCUTS["tr"]["right"],), fits["br"] + (DCUTS["br"]["right"],),
              t_end + (b_end - t_end) * share)
    for n in ("tr", "br"):
        a, sx, sy, u0, v0 = fits[n]
        put_cut(cv, a, DCUTS[n], sx, sy, u0, v0, geom, "chain_corner_" + n)
    # the crest gem, small, on the top rail's centre
    cr = piece("crest")
    w = 70 * k
    s = w / cr.shape[1]
    put_xy(cv, cr, s, s, cr.shape[1] / 2, cr.shape[0] / 2, (x0 + 12 + x1) / 2, yt + foot / 2 - 1, geom, "chain_crest")


def tab(cv, geom, k=1.0):
    """The side tab: Layout.tab (260, 12) 26 x 124 in the drawer; the painted strap's dark panel on the label."""
    a = piece("tab")
    put_xy(cv, a, 26.0 / a.shape[1], 124.0 / a.shape[0], 0, 0, DR[0] + 260, DR[1] + 12, geom, "chain_tab")


# ------------------------------------------------------------------------------------------------ the XP bar
XPB = (14.0, 516.0, 822.0, 526.0)  # Layout.xpb: (14, 516) 808 x 10; the frame's channel is fitted to it


def xp(cv, geom, k=1.0):
    """Left cap + tube from the painting, mirrored for the right cap, a plain stretch of tube tiled between."""
    a = piece("xp")
    al = a[..., 3]
    col = al[:, 900] > 128
    e = np.nonzero(np.diff(col.astype(int)))[0]
    c0, c1 = e[1] + 1, e[2] + 1  # the channel's rows
    row = al[(c0 + c1) // 2] > 128
    cx = np.nonzero(np.diff(row.astype(int)))[0][1] + 1  # the channel's rounded left end
    s = (XPB[3] - XPB[1]) / (c1 - c0)
    cut = cx + 300  # the cap and a little tube
    cap = a[:, :cut]
    vy = XPB[1] - c0 * s
    tube = rs(a[:, 600:1200], 600 * s * P, a.shape[0] * s * P)
    geom["seg_xp_tube"] = [round(tube.shape[1] / P, 2), round(tube.shape[0] / P, 2)]
    ua, ub = XPB[0] + 250 * s, XPB[2] - 250 * s
    cv.put(tile(tube, int(round((ub - ua) * P)) + 8, 0, overlap=int(3 * P)), X(ua) - 4, Y(vy))
    put_xy(cv, cap, s, s, cx, c0, XPB[0], XPB[1], geom, "xp_cap_left")
    put_xy(cv, flip_h(cap), s, s, cut - cx, c0, XPB[2], XPB[1], geom, "xp_cap_right")
    geom["xp_tube"] = [round(ua, 2), round(vy, 2), round(ub - ua, 2), round(a.shape[0] * s, 2)]
    # the goal marker, unlit, on the right cap
    t = piece("tick")
    h = 18.0
    s2 = h / t.shape[0]
    put_xy(cv, t, s2, s2, t.shape[1] / 2, t.shape[0] / 2, XPB[2] + 5.5, (XPB[1] + XPB[3]) / 2, geom, "xp_goal_tick")


# ------------------------------------------------------------------------------------------------ the extras (Full only)
EXTRAS = {  # piece: (height in units, anchor in the sprite as fractions, unit point it lands on)
    # none: the user cut the candles, quill and coins, then the lantern (11 Dec); Full = the frame at full thickness
}


def extras(cv, geom):
    for name, (h, (fx, fy), (u, v)) in EXTRAS.items():
        a = piece(name)
        s = h / a.shape[0]
        put_xy(cv, a, s, s, a.shape[1] * fx, a.shape[0] * fy, u, v, geom, name)


def crest(cv, geom, k=1.0):
    c = piece("crest")
    w = 100 * k
    s = w / c.shape[1]
    put_xy(cv, c, s, s, c.shape[1] / 2, c.shape[0] * 0.62, 418, -6.5, geom, "crest")


def plaque(cv, geom, top, k=1.0):
    a = piece("plaque")
    w = 230 * k
    s = w / a.shape[1]
    put_xy(cv, a, s, s, a.shape[1] / 2, 150, 418, 14.8, geom, "plaque")


def compose(full=True):
    k = 1.0 if full else 0.85
    cv = Canvas(W, H)
    geom = {}
    top, left, right, bot = TOP, LEFT, RIGHT, BOT
    fr = Canvas(W, H)
    frame(fr, geom, k)  # first, for the right side's meeting point, which the drawer's right rail follows
    drawer(cv, geom, k)
    cv.put(fr.a, 0, 0)  # the main frame over the drawer's left end
    plaque(cv, geom, top, k)
    crest(cv, geom, k)
    tab(cv, geom, k)
    xp(cv, geom, k)
    art = cv.a
    a = art[..., 3:4] / 255.0
    out = SHOT * (1 - a) + art[..., :3] * a
    km = keep_mask(SHOT)[..., None]
    out = out * (1 - km) + SHOT * km
    if full:  # the extras hang over the content (T1: a non-interactive layer above it)
        ex = Canvas(W, H)
        extras(ex, geom)
        a = ex.a[..., 3:4] / 255.0
        out = out * (1 - a) + ex.a[..., :3] * a
    return out, geom


def keep_mask(shot):
    """The shot's pixels that stay on top of the art: content, text, controls (as 4-frame-art/compose.py)."""
    h, w = shot.shape[:2]
    m = np.zeros((h, w), np.float32)
    M = shot.max(axis=2) / 255.0

    def rect(u0, v0, u1, v1):
        ys, xs = slice(int(Y(v0)), int(np.ceil(Y(v1)))), slice(int(X(u0)), int(np.ceil(X(u1))))
        m[ys, xs] = 1.0

    def keyed(u0, v0, u1, v1, lo, hi):
        ys, xs = slice(int(Y(v0)), int(np.ceil(Y(v1)))), slice(int(X(u0)), int(np.ceil(X(u1))))
        m[ys, xs] = np.maximum(m[ys, xs], np.clip((M[ys, xs] - lo) / (hi - lo), 0, 1))

    rect(12, 32, 829.4, 502.6)  # toolbar, list, page
    keyed(12, 502.6, 826, 514.6, 0.16, 0.34)  # XP labels
    rect(14, 516, 822, 526)  # the XP fill
    for b in [(6.1, 533.2, 133.4, 552.6), (138.4, 533.2, 265.7, 552.6), (270.7, 533.2, 398, 552.6),
              (695, 533.2, 828.2, 552.6)]:
        rect(*b)
    keyed(388.0, 5.0, 452.5, 23.5, 0.20, 0.40)  # the title's letters
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - X(25.3), yy - Y(25.8)) / P
    m = np.maximum(m, np.clip(25.6 - d, 0, 1))  # the book
    d = np.hypot(xx - X(46.5), yy - Y(45.7)) / P
    m = np.maximum(m, np.clip(9.8 - d, 0, 1))  # its badge
    rect(812.6, 4.8, 833.0, 23.8)  # close box
    keyed(851.0, 76.0, 1080.0, 326.0, 0.17, 0.36)  # the drawer's text (not the old border under the rail)
    ys, xs = slice(int(Y(156.5)), int(Y(170.5))), slice(int(X(851)), int(X(1060)))
    m[ys, xs] = np.maximum(m[ys, xs], np.clip((shot[ys, xs, 0] / 255.0 - 0.22) / 0.2, 0, 1))
    rect(869.4, 290.9, 971.4, 301.2)  # Show on map
    keyed(1072.0, 84.0, 1100.0, 210.0, 0.30, 0.55)  # the tab's label and arrow
    return m


if __name__ == "__main__":
    for full in (True, False):
        out, geom = compose(full)
        name = "full" if full else "trimmed"
        to_img(out).save(work("out", "%s.png" % name))
        json.dump(geom, open(work("out", "geom-%s.json" % name), "w"), indent=1)
        print("saved", work("out", "%s.png" % name))
