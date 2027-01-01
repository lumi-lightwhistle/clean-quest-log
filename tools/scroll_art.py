"""The pictures of the scroll bars (round 92, docs/decisions/scroll-bar.md; Core/ScrollBar.lua, Core/ScrollThread.lua), called by
tools/make_art.py. The sizes are the approved films' pixels, 1.8 a unit. All white or black: the add-on tints them.

- groove(wide, lit): the crease pressed in the page, in three pieces down: its end, its middle, its other end. wide: what it is
  more of round the bar or the thread; lit: its far lip's light (to be added), else its shade.
- hole(lit): one that the thread goes through, its dark or the light on its lower lip.
- bar(), bar_lit(): the plain bar in three pieces, its soft shade under it; the glow in it, soft up and down.
- thread(shade): one stitch in every state, a cell each: LEVELS heights off the page; in each cut off after 1 to FULL px (a thread's
  end that came so far up to there), whole, or begun after 1 to FULL - 1 px. shade: what falls on the page under it.
- strand(): a piece of its twist, to be repeated.
"""
import numpy as np

FULL, LEVELS, COLS, ROWS = 34, 6, 42, 10  # a stitch, px; the cells
STATES = 2 * FULL
TOP, RADIUS, NEAR = 21.0, 2.3, 0.112  # how far a loop comes off the page; the thread's half width; how much more of it a px nearer
BRIGHT = 1.386  # the brightest a tint can make it
CAP, MID = 24, 2  # a groove's pieces, px
SS = 3


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def points(x0, x1, y0, y1, w, h, ss=SS):
    """x, y at ss x ss points in each pixel of a w x h picture of that piece of the page."""
    x = x0 + (np.arange(w * ss) + 0.5) / (w * ss) * (x1 - x0)
    y = y0 + (np.arange(h * ss) + 0.5) / (h * ss) * (y1 - y0)
    return np.meshgrid(x, y)


def mean(a, ss=SS):
    h, w = a.shape
    return a.reshape(h // ss, ss, w // ss, ss).mean((1, 3))


def picture(light, alpha):
    return np.dstack([np.clip(light, 0, 1)] * 3 + [np.clip(alpha, 0, 1)])


# ---------------------------------------------------------------------------------------------------- the groove
def crease(x, y, wide, way=1):
    """Its shade and its light where it begins at y = 0, or (way -1) ends there; wide: 0 to 1.12 at each y."""
    r, deep, rim = 4.4, 1.45, 0.18

    def depth(x, y):
        xx = x / (1 + 0.5 * wide)
        q = np.hypot(xx, (np.minimum(y, r - 3) - (r - 3)) * 0.62 if y.min() < 0 and not np.any(wide) else 0) / r
        h = -np.where(q < 1, (np.cos(np.pi * np.clip(q, 0, 1)) + 1) / 2, 0) + rim * 0.5 * np.exp(-((q - 1.12) / 0.2) ** 2)
        return h * (1 + 0.5 * wide)
    h, e = depth(x, y), 0.25
    gx = (depth(x + e, y) - depth(x - e, y)) / (2 * e)
    gy = (depth(x, y + e) - depth(x, y - e)) / (2 * e)
    q, f = (gx * 0.92 + way * gy * 0.40) * deep, np.clip(-h, 0, 1.5)
    shade = f * 0.52 + np.abs(np.clip(q, -1, 1)) * 0.20 + np.clip(-q, 0, 1) * 0.07
    near = np.clip(1 - f * 2.6, 0, 1)
    return np.clip(np.clip(shade, 0, 1) * 0.98, 0, 0.95), np.clip(q, 0, 1) * near * 1.5 + np.clip(-q, 0, 1) * near * 0.35


def groove(wide, lit):
    def piece(way):
        """Down from its end (1), up to it (-1), its middle (0)."""
        y0, y1 = (-12, 12) if wide else (-8, 16)
        h = 2 * (CAP if way else MID)
        x, y = points(-10, 10, y0, y1, 40, h)
        if way < 0:  # (the light still comes from above)
            y = y[::-1]
        if not way:
            y = np.full_like(y, 99.0)
        if not wide:
            shade, light = crease(x, y, 0.0 * y, way or 1)
        else:
            s0, l0 = crease(x, np.full_like(y, 99.0), 0.0 * y)
            s1, l1 = crease(x, np.full_like(y, 99.0), 1.12 * smooth((y + 10) / 22))
            shade = np.clip(1 - (1 - s1) / (1 - s0), 0, 1)
            light = np.clip(l1 - l0 * (1 - shade), 0, None)
        return mean(light / 1.5 if lit else shade)
    a = np.vstack([piece(1), piece(0), piece(-1)])
    return picture(np.full_like(a, 1.0 if lit else 0.0), a)


def hole(lit):
    x, y = points(-5, 5, -5, 5, 40, 40)
    r, d = 2.5, np.hypot(x, y)
    a = mean(0.5 * np.exp(-(((d - r * 1.15) / 0.8) ** 2)) * np.clip(y / r, 0, 1) if lit else 0.99 * np.exp(-(((d / r) ** 2) ** 1.8)))
    return picture(np.full_like(a, 1.0 if lit else 0.0), a)


# ---------------------------------------------------------------------------------------------------- the plain bar
ROUND = 2.6  # its half width, and its ends': half a circle


def bar():
    def piece(way):
        h = 2 * (34 if way else MID)
        x, y = points(-8, 8, -4, 30, 32, h)
        y = y[::-1] if way < 0 else y if way else np.full_like(y, 99.0)
        half = ROUND
        off = np.hypot(x, np.minimum(y - half, 0))
        cover = np.clip(0.5 - (off - half) * 2, 0, 1)
        down = 0.6 * (1 if way >= 0 else -1)
        far = np.hypot(x, np.minimum(y - down - half, 0)) - half
        under = np.clip(0.9 - far * 0.55, 0, 1) * 0.5
        n = np.clip(np.where(y < half, off * np.where(x + 0.26 < 0, -1, 1), x) / half, -1, 1)  # its sides' shade goes round its ends
        k = (0.68 + 0.52 * np.exp(-(((n + 0.10) / 0.55) ** 2)) - 0.04 * np.clip(n, 0, 1)) * (0.9 + 0.1 * smooth(y / 26))
        a = cover + under * (1 - cover)
        return mean(k / 1.25 * cover) / np.maximum(mean(a), 1e-4), mean(a)
    got = [piece(1), piece(0), piece(-1)]
    return picture(np.vstack([g[0] for g in got]), np.vstack([g[1] for g in got]))


def bar_lit():
    x, y = points(-4, 4, 0, 1, 16, 64)
    across = np.clip(0.5 - (np.abs(x) - ROUND + 0.4) * 1.2, 0, 1) * (0.68 + 0.52 * np.exp(-(((x / ROUND + 0.10) / 0.55) ** 2))) / 1.2
    a = mean(across * np.exp(-(((y - 0.5) / 0.19) ** 2)) * smooth(np.minimum(y, 1 - y) / 0.06))  # clear at both ends: what lies past them is
    return picture(np.ones_like(a), a)


# ---------------------------------------------------------------------------------------------------- the thread
def stitch(height, y0, y1, ends):
    """Points along it from y0 to y1 of its FULL px: y, how far off the page, its half width; ends: which of the two is a thread's end."""
    y = np.linspace(y0, y1, max(8, int((y1 - y0) * 2.3)))
    u = np.clip(y / FULL, 0, 1)
    e = np.minimum(u, 1 - u) * FULL
    z = (-1.9 + 3.7 * np.sqrt(np.clip(1 - (1 - np.clip(e / 8.5, 0, 1)) ** 2, 0, 1))
         + height * TOP * np.sin(np.pi * u) ** 0.46)
    r = np.full(len(y), RADIUS)
    for end, far in ((0, y - y0), (1, y1 - y)):
        if ends == end:
            r = r * (0.62 + 0.38 * smooth(far / 9))
    zz = 30 * (1 - np.exp(-np.clip(z, 0, None) / 30))
    return y, z, zz, r * (1 + NEAR / RADIUS * zz) * (0.32 + 0.68 * smooth((z + 1.3) / 3.0))


def body_cell(y, z, zz, r):
    """Lit as the round thing it is, from above and in front."""
    X, Y = points(-6, 6, -7, 41, 24, 96)
    at = y - 0.16 * zz
    D = (X[..., None] ** 2 + (Y[..., None] - at) ** 2) / r ** 2
    top = np.where(D < 1.25, zz + np.where(z < 0, z, 0) + r * np.sqrt(np.clip(1 - D, 0, 1)) - np.clip(D - 1, 0, 1) * 40, -99)
    i = top.argmax(-1)
    d = np.sqrt(np.take_along_axis(D, i[..., None], -1)[..., 0])
    ri = r[i]
    cover = np.where(top.max(-1) > -90, np.clip(0.5 + (1 - d) * ri * 1.6, 0, 1), 0) * np.clip((z[i] + 0.9) / 0.9, 0, 1)
    dy, dz = np.gradient(at), np.gradient(zz)
    long = np.hypot(dy, dz) + 1e-6
    ty, tz = (dy / long)[i], (dz / long)[i]
    nx = np.clip(X / ri, -1, 1)
    c = np.sqrt(np.clip(1 - nx * nx, 0, 1))
    ny, nz = -tz * c * np.sign(ty + 1e-9), np.abs(ty) * c
    w = np.clip(np.abs(tz) * 1.3 - 0.55, 0, 1)  # where it points at you its round end shows
    ny = ny * (1 - w) + (Y - at[i]) / ri * w
    nz = nz * (1 - w) + np.sqrt(np.clip(1 - d * d, 0, 1)) * w
    up = zz[i]
    lit = np.clip(-0.52 * ny + 0.85 * nz, 0.50 * np.clip(up / 6, 0, 1), 1)
    shine = np.clip(-0.30 * ny + 0.95 * nz, 0, 1) ** 18
    n = np.clip(up / TOP, 0, 1)
    q = (0.24 + 0.60 * lit + 0.24 * n + shine * (0.16 + 0.30 * n)) * (0.35 + 0.65 * smooth(np.clip(z[i] + 0.4, 0, 2.4) / 2.4))
    a = mean(cover)
    return mean(np.clip(q * 1.232 / BRIGHT, 0, 1) * cover) / np.maximum(a, 1e-4), a


def shade_cell(y, z, zz, r):
    X, Y = points(-8, 8, -7, 57, 16, 64, 2)
    on, soft = z > -0.6, 0.8 + 0.20 * zz
    far = np.sqrt(X[..., None] ** 2 + (Y[..., None] - (y + 0.9 + 0.5 * zz)) ** 2)
    g = (np.clip((r * 0.85 + soft - far) / (2 * soft), 0, 1) ** 1.2 / (1 + 0.045 * zz))[..., on]
    return mean(g.max(-1), 2) if on.any() else np.zeros((64, 16))


def thread(shade):
    w, h = (16, 64) if shade else (24, 96)
    light, alpha = np.zeros((ROWS * h, COLS * w)), np.zeros((ROWS * h, COLS * w))
    for level in range(LEVELS):
        for state in range(STATES):
            cut = (0, state + 1, 1) if state < FULL else (0, FULL, None) if state == FULL else (state - FULL, FULL, 0)
            form = stitch(level / (LEVELS - 1), *cut)
            got = (0, shade_cell(*form)) if shade else body_cell(*form)
            n = level * STATES + state
            at = np.s_[n // COLS * h:(n // COLS + 1) * h, n % COLS * w:(n % COLS + 1) * w]
            light[at], alpha[at] = got
    return picture(light, alpha)


def strand():
    x, y = points(-1, 1, 0, 1, 16, 16, 4)
    twist = np.sin(2 * np.pi * (y + x * 0.33))
    a = mean(np.clip((twist - 0.25) * 3, 0, 1) * np.sqrt(np.clip(1 - x * x, 0, 1)), 4)
    return picture(np.zeros_like(a), a)
