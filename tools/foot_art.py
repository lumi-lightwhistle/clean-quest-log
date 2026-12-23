"""The art at the foot of a panel (the textures round, docs/decisions/panel-texture.md): seven shapes, each traced as smooth
strokes over a piece of the game's own art, so they are sharp at any size. tools/make_art.py writes them (Media/Foot*).

  scroll  QuestFrame/QuestMapLog, the empty log's scroll      roll   the same scroll, set into the corners
  web     the same file, its two lower corners                leaf   Store/Store-Main, the panel's lower corner
  curl    Calendar/Holidays/Calendar_DefaultHoliday           fine   AchievementFrame/UI-Achievement-Guild
  carve   Garrison/GarrisonLandingPage, the page's corner

Each is one picture of four maps, white with the map as its alpha, two by two:
  F the shape                              A its slopes that face up
  B its slopes that face down, and the     C a soft shadow under it
    lip of light under them
UI/Frame/FootArt.lua colours them: pressed in, A is dark and B light; raised, A is light and B dark, over C.
Sizes are the design page's pixels, 1.8 a unit; a shape is drawn on a band as wide as the list (597) at twice that, and its left
half kept (the game mirrors it; the cobwebs' two corners differ, so both are kept, side by side). BOX here and L.foot in
Core/Layout/Textures.lua hold the same numbers.
"""
import numpy as np
from PIL import Image, ImageDraw

Z, W = 2, 597
CELL = 256

# ---------------------------------------------------------------------------------------------------- the strokes
# Each a line of (x, y, half its width) in the pixels of the game's picture.
SCROLL = [
    [(84.2, 256, 4.2), (81, 254.3, 5.8), (74.5, 252.6, 5), (68, 255, 4.8), (64.8, 261, 5.2), (66.2, 267.6, 4.4),
     (70.5, 271.4, 3.5), (76.5, 273, 3.1), (83.5, 272.4, 3.2), (90, 271, 2.9), (96, 269.4, 2.3), (102, 268, 1.8),
     (109, 267.1, 1.4), (117, 267, 1.3), (124, 267.7, 1.3), (129.3, 269.5, 1.45), (133, 272.4, 1.6),
     (134.4, 275.8, 1.5), (133.4, 278.8, 1.15), (131.4, 280.9, 0.7), (129, 282.6, 0.2)],
    [(121.6, 260, 3.9), (119.8, 257.6, 4.8), (121.8, 254.9, 4.4), (126, 254.6, 4), (130.6, 256.4, 3.9),
     (134.6, 260.2, 3.5), (138.2, 265.6, 3), (140.7, 271, 2.5), (141.8, 276.6, 2.1), (141.4, 282.4, 1.7),
     (139.4, 287.6, 1.4), (136, 291.8, 1.2), (131.8, 294.4, 1), (128, 294.8, 0.75), (125.6, 294, 0.5),
     (124, 293, 0.15)],
]

LEAF = [
    [(11.5, 444.5, 0.2), (14, 449, 0.9), (19, 451.7, 1.1), (26, 452.3, 1.2), (33, 451.3, 1.35), (41, 449, 1.6),
     (48, 446, 1.9), (54, 443.2, 2), (60, 442.2, 1.8), (65, 443.4, 1.5), (68.5, 446.2, 1.15), (70.2, 450, 0.75),
     (70, 453.4, 0.15)],
    [(51.5, 440.6, 0.15), (56, 438.2, 1.3), (61, 437.6, 2), (66, 440, 2.1), (71, 444, 2), (76, 448.5, 1.85),
     (82, 453.4, 1.75), (88, 457.2, 1.65), (96, 459.5, 1.45), (105, 460.3, 1.2), (113, 459.7, 1.05),
     (119, 460.1, 0.85), (124, 462, 0.5), (128, 464.3, 0.1)],
    [(36, 434.2, 0.3), (38.5, 436.2, 0.95), (41.6, 435, 1.15), (42.8, 431.4, 1.2), (41, 427.8, 1.1), (37.5, 426.3, 1),
     (33.8, 428, 0.95), (31.4, 432, 0.95), (31.2, 437, 1.15), (33.6, 441.4, 1.5), (38, 444.4, 1.75),
     (44, 445.6, 1.75), (50, 444.8, 1.3)],
    [(84.4, 436.6, 0.1), (85.2, 441.5, 1), (87.5, 445.9, 1.45), (91, 450, 1.5), (96, 453.4, 1.2), (101, 455.6, 0.8),
     (107, 457.2, 0.1)],
    [(8.4, 392.6, 0.1), (10.5, 398, 1), (13.5, 403, 1.35), (15.8, 409, 1.5), (16.8, 415, 1.4), (16.4, 420.5, 1.3),
     (14, 426, 1.4), (11, 432, 1.35), (8.7, 438, 0.9), (7.7, 442.5, 0.1)],
    [(16.6, 419, 0.9), (18.4, 426, 1.2), (20.5, 430.4, 1.2), (23, 432.8, 0.9), (26, 433, 0.15)],
    [(24.1, 423.6, 0.1), (25.5, 427.2, 1), (27.2, 431, 0.1)],
    [(10, 381.6, 0.1), (13.4, 386, 1), (15.6, 392, 0.1)],
    [(20.6, 440.4, 1.5), (20.9, 440.6, 1.6)],
    [(22.8, 435.4, 0.1), (26, 439, 1.35), (27.6, 444.4, 0.1)],
    [(16.8, 440.6, 0.1), (18.2, 444.4, 0.9), (21.4, 445.8, 0.85), (24.4, 444, 0.1)],
    [(45.3, 432.8, 0.1), (47.3, 435.6, 0.95), (48.9, 438.8, 0.1)],
    [(60.8, 451.8, 0.1), (63.5, 453.6, 0.9), (66.8, 454.7, 0.1)],
    [(41, 439.4, 0.1), (44.5, 440.4, 0.85), (48, 438.3, 0.1)],
]

CURL = [
    [(35, 214.6, 0.3), (41, 211, 2.6), (46, 205, 4.4), (48, 197, 5.7), (44.5, 190, 6.3), (37, 187.2, 6.5),
     (28, 189.6, 6.3), (19.5, 195.6, 5.8), (14, 204, 5.2), (11.5, 214, 4.8), (10.4, 227, 4.7), (10.5, 241, 5),
     (12.4, 255, 5.5), (16.4, 268, 6.1), (22.6, 280.6, 6.5), (30.4, 292, 6.6), (38.2, 302, 6.1), (43.4, 311, 5),
     (43.2, 319, 3.7), (38.6, 324, 2), (32.6, 325.4, 0.2)],
    [(35, 316, 0.3), (28, 315.6, 2.6), (20.4, 317.4, 4), (14.4, 323, 5.3), (12.6, 332, 6.5), (16.6, 341.4, 7.6),
     (25, 347.6, 8.2), (35.4, 348, 8.2), (46, 344, 8), (57, 338.8, 7.8), (69, 335.2, 7.8), (81, 334.4, 7.7),
     (94, 336.6, 7.2), (108, 341, 6.4), (122, 345.8, 5.4), (137, 349.8, 4.2), (152, 351.8, 3), (166, 351.4, 1.9),
     (180, 349, 0.2)],
]

ARM = [
    [(467, 53.4, 0.2), (467.8, 55.6, 0.8), (469.6, 55.4, 0.95), (470.8, 53.4, 0.95), (470, 51.3, 0.9),
     (467.5, 50.5, 0.95), (464.5, 51.8, 1.1), (462.4, 55, 1.2), (461.7, 60, 1.2), (462.1, 65, 1.1), (463.5, 70, 1),
     (465.2, 74.4, 0.95), (467, 78, 0.9), (470, 80.8, 0.9), (472.6, 83.4, 0.9), (474.3, 86, 0.9)],
    [(468.6, 81.6, 0.1), (465.2, 84.6, 1), (462.8, 89, 0.9), (461.8, 94, 0.1)],
]

SPINE = [
    [(473.2, 87.1, 0.1), (470, 90.3, 1.3), (466, 94.3, 1.05), (461.6, 98.7, 0.1)],
]

TWIRL = [
    [(619.4, 371.6, 1), (616.9, 367, 1.15), (616.5, 361.4, 1.05), (618.6, 357.2, 0.95), (622, 354.8, 0.8),
     (625, 354.6, 0.15)],
    [(622, 373.4, 0.9), (624.8, 370, 1), (625.4, 366.2, 1), (623.6, 363.8, 0.95), (621, 364.4, 0.85),
     (620.2, 366.8, 0.75), (621.8, 368.2, 0.5)],
    [(625, 366, 0.8), (626, 363.4, 0.7), (625.6, 360.6, 0.1)],
    [(648.6, 414.4, 0.9), (651.6, 411.8, 1), (655.6, 411.2, 1), (658, 413, 0.95), (657.6, 415.8, 0.85),
     (655.4, 417, 0.75), (653.6, 415.8, 0.5)],
    [(655.8, 411.4, 0.8), (658.6, 410.8, 0.7), (661.4, 411.4, 0.1)],
    [(650.6, 418.4, 1), (654.4, 421.6, 1.15), (659.4, 422, 1.05), (663.4, 419.6, 0.95), (666, 416.6, 0.8),
     (666.6, 413.8, 0.15)],
    [(657, 424.6, 0.8), (664, 424.4, 0.95), (671, 423, 0.7), (677, 424.6, 0.1)],
    [(616.8, 359, 0.9), (616.4, 353, 0.95), (617.4, 347, 0.7), (616.4, 341, 0.1)],
]

WEB_LEFT = [
    [(3.5, 451.4, 0.2), (9, 444, 0.8), (16, 436, 1), (23, 428.5, 1.1), (27, 421.4, 1), (28.6, 417.6, 1.15),
     (31.5, 411, 0.85), (34.4, 405, 0.45), (36.6, 400.6, 0.05)],
    [(4.5, 458.6, 0.2), (11, 454.6, 0.5), (17, 451.5, 0.8), (24, 447, 1.1), (31, 442, 1.1), (37, 437, 1.15),
     (41, 434.8, 0.65), (48.4, 431.6, 0.05)],
    [(2.5, 401.5, 0.3), (8, 402.7, 0.45), (14, 405, 0.55), (19.5, 410, 0.65), (22.6, 414.8, 0.75), (28.6, 417.6, 1),
     (32.8, 421, 0.6), (35.6, 426, 0.65), (36.4, 432, 0.8), (37, 437, 1), (39.4, 442, 0.7), (40.8, 448, 0.65),
     (41, 455, 0.6), (40.5, 460, 0.4), (39.6, 465, 0.1)],
    [(2.6, 420.4, 0.3), (9, 425, 0.45), (14, 429, 0.6), (19.6, 432.2, 0.9), (21.3, 437, 0.75), (21.7, 442, 0.75),
     (24, 447, 1), (25.1, 452, 0.75), (25, 458, 0.7), (24, 462, 0.35), (23.4, 466, 0.1)],
    [(2.6, 438, 0.2), (5.5, 441.5, 0.45), (9, 443.8, 0.7), (9.2, 448.4, 0.5), (11.7, 454, 0.55), (12.6, 458.6, 0.35),
     (11.4, 466, 0.1)],
    [(7.5, 424.6, 0.2), (10.5, 431, 0.35), (13.6, 437, 0.3)],
    [(17, 451.5, 0.8), (16.6, 456, 0.6), (15.5, 462, 0.35), (14.8, 466, 0.1)],
    [(27.5, 445, 0.6), (30.6, 447.6, 0.55), (33, 453, 0.55), (35, 458, 0.6), (35.2, 464.4, 0.1)],
    [(1.5, 366, 0.1), (3, 374, 0.25), (4.6, 383, 0.35), (4, 392, 0.3), (3, 401.6, 0.4), (2.2, 411, 0.05)],
]

WEB_RIGHT = [
    [(265.4, 425, 0.05), (269, 431, 0.45), (272, 436.8, 0.8), (274, 439.6, 1.15), (277, 444.6, 0.7),
     (280.5, 450.3, 0.8), (282.8, 455.2, 0.1)],
    [(287, 433.2, 0.15), (283, 434.4, 0.3), (279, 436.3, 0.65), (274, 439.6, 1.1), (271, 443, 1), (267, 448.6, 1.15),
     (263, 454, 1), (258.8, 459, 1), (257.2, 463, 0.45), (256.8, 466.4, 0.1)],
    [(251.4, 436.6, 0.05), (255, 438.8, 0.7), (260, 442.8, 0.75), (267, 448.6, 1.1), (270, 451.8, 0.75),
     (273.5, 454.2, 0.55), (276.3, 456.3, 0.8), (279.4, 458.2, 0.1)],
    [(245.6, 454.8, 0.05), (250, 456, 0.35), (254, 457.6, 0.7), (258.8, 459, 0.9), (263.5, 459.8, 0.45),
     (268, 459.8, 0.45), (272, 461, 0.8), (279.6, 461.8, 0.05)],
    [(287, 446.6, 0.15), (283.5, 448.3, 0.35), (280.5, 450.3, 0.7), (276.3, 456.3, 0.75), (273, 460.6, 0.5)],
]
BODY_FOOT = [(615.6, 425.4), (658, 425.4), (652, 422)]
BODY = [[(651, 419.6), (649.4, 417), (648.6, 414.4)],
    [(648.6, 414.4), (645.4, 412.2), (642, 409), (639, 404.5), (637.2, 399.5), (636.8, 395), (638, 392), (641.4, 389.6)],
    [(641.4, 389.6), (637, 390.5), (632, 389.2), (627.6, 386.6), (624.6, 382), (622.9, 377.4), (622, 373.4)],
    [(622, 373.4), (618.6, 371.6), (616.4, 368), (615.6, 363)]]
HOLE = [(618.2, 378.4), (620.6, 384), (623.6, 390), (626.8, 396.4)]
HOLES = [
    [(618.4, 404), (620, 401.6), (624, 400.8), (628, 402), (629.6, 404.6), (626.6, 407.8), (623.4, 410.4), (620, 410.8),
     (618.4, 408), (618.4, 404)],
    [(632, 409.2), (634, 412), (635.4, 416.4), (634, 419.6), (629.4, 421.2), (625.4, 420.4), (623.8, 417.4), (626.8, 413.4),
     (630, 410.4), (632, 409.2)],
    [(639.2, 413.8), (642, 416.6), (645.2, 420.4), (641, 421.2), (637, 421), (638, 417), (639.2, 413.8)]]


# ---------------------------------------------------------------------------------------------------- drawing
def blur(a, s):
    n = int(s * 4 + 2)
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / s) ** 2)
    k /= k.sum()
    a = np.pad(a, n, mode="edge")

    def rows(m):
        return np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 0, m)
    return rows(rows(a).T).T[n:-n, n:-n]


def path(points, step=0.25):
    """A smooth line through the points, its width with it."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        n = max(2, int(np.hypot(*(c - b)[:2]) / step))
        t = np.arange(n)[:, None] / n
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                          + (3 * b - a - 3 * c + d) * t ** 3))
    q = np.vstack(out + [p[-2:-1]])
    q[:, 2] = np.maximum(q[:, 2], 0)
    return q


def draw(strokes, high):
    """The strokes (in the page's pixels, y down from the band's top) as a shape: 0 to 1."""
    d = np.full((high * Z, W * Z), 99.0)
    for q in strokes:
        for x, y, r in q * Z:
            m = r + 3
            x0, x1 = max(0, int(x - m)), min(W * Z, int(x + m) + 2)
            y0, y1 = max(0, int(y - m)), min(high * Z, int(y + m) + 2)
            if x1 > x0 and y1 > y0:
                yy, xx = np.mgrid[y0:y1, x0:x1] + 0.5
                v = d[y0:y1, x0:x1]
                np.minimum(v, np.hypot(xx - x, yy - y) - r, out=v)
    return np.clip(0.5 - d, 0, 1)


def put(raw, k, ox, base, high, up=0.0, wide=1.0):
    """The strokes k times as big, ox at the band's left, base `up` over its foot."""
    return [np.column_stack([(q[:, 0] - ox) * k, high - up - (base - q[:, 1]) * k, q[:, 2] * k * wide])
            for q in map(path, raw)]


def corner(arms, spine):
    """One arm, the same over the corner's diagonal, and what lies on the diagonal."""
    a = [path(p) for p in arms]
    return a + [q[:, [1, 0, 2]] for q in a] + [path(p) for p in spine]


# ---------------------------------------------------------------------------------------------------- the shapes
def scroll(high):
    k = 2.42
    return draw([np.column_stack([W / 2 - (146.6 - q[:, 0]) * k, high - 46 - (296 - q[:, 1]) * k, q[:, 2] * k])
                 for q in map(path, SCROLL)], high)


def roll(high):
    k = 2.0
    end = [(123, 267.4, 1.4), (129, 270.2, 1.35), (133.6, 275, 1.15), (137.6, 282.4, 0.1)]
    arm = [np.column_stack([138.5 - q[:, 0], 283.4 - q[:, 1], q[:, 2]]) for q in [path(SCROLL[0][:14] + end)]]
    arm += [q[:, [1, 0, 2]] for q in arm] + [path([(16.5, 16.5, 0.1), (21.5, 21.5, 2.1), (29, 29, 0.1)])]
    return draw([np.column_stack([q[:, 0] * k + 5, high - 5 - q[:, 1] * k, q[:, 2] * k]) for q in arm], high)


def leaf(high):
    return draw(put(LEAF, 1.92, 5.2, 466, high, 6, 1.06), high)


def curl(high):
    return draw(put(CURL, 0.98, 0, 362, high, 4), high)


def fine(high):
    def to(p):
        return [(x - 460, 100.3 - y, r) for x, y, r in p]
    lines = corner([to(p) for p in ARM], [to(p) for p in SPINE])
    return draw([np.column_stack([q[:, 0] * 2.9 + 4, high - 6 - q[:, 1] * 2.9, q[:, 2] * 2.9]) for q in lines], high)


def carve(high):
    k = 2.35

    def line(p):
        return path([(x, y, 0) for x, y in p])[:, :2]

    def to(p):
        return [(((x - 615.6) * k + 3) * Z * 3, (high - 4 - (425.4 - y) * k) * Z * 3) for x, y in p]
    im = Image.new("L", (W * Z * 3, high * Z * 3))
    d = ImageDraw.Draw(im)
    d.polygon(to(np.vstack([BODY_FOOT] + [line(p) for p in BODY])), fill=255)
    for hole in [np.vstack([line(HOLE), [(618.4, 396.4)]])] + [line(p) for p in HOLES]:
        d.polygon(to(hole), fill=0)
    a = np.asarray(im.resize((W * Z, high * Z), Image.BOX), float) / 255
    return np.maximum(a, draw(put(TWIRL, k, 615.6 - 3 / k, 425.4, high, 4), high))


def web(high):
    k = 2.15
    right = [np.column_stack([W - (288 - q[:, 0]) * k, high - (466 - q[:, 1]) * k, q[:, 2] * k * 0.92])
             for q in map(path, WEB_RIGHT)]
    return draw(put(WEB_LEFT, k, 1, 466, high, 0, 0.92) + right, high)


# How high its band is, how round its relief, and what of the band is kept: x0, x1, y0 (down to the foot, or y1).
BOX = {
    "scroll": (scroll, 200, 11, (78, 298.5, 30, 166)),
    "roll": (roll, 190, 9, (0, 166, 22, 190)),
    "web": (web, 220, 4, (0, 104, 0, 220)),
    "leaf": (leaf, 170, 6, (0, 240, 0, 170)),
    "curl": (curl, 190, 13, (0, 182, 4, 190)),
    "fine": (fine, 170, 6, (0, 156, 12, 170)),
    "carve": (carve, 208, 8, (0, 152, 0, 208)),
}
WEB_OTHER = (493, 597, 0, 220)


# ---------------------------------------------------------------------------------------------------- the maps
def shift(a, dy, dx=0):
    z = np.zeros_like(a)
    h, w = a.shape
    z[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
    return z


def relief(m, r):
    """How far inside the shape, rounded over, then lit from above: the slopes facing up, and those facing down."""
    d = np.full(m.shape, float(r))
    p = np.pad(m, r + 1)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            far = np.hypot(dx, dy)
            if far <= r:
                o = p[r + 1 + dy:r + 1 + dy + m.shape[0], r + 1 + dx:r + 1 + dx + m.shape[1]]
                np.minimum(d, np.where(o < 0.98, np.maximum(far + o - 0.5, 0), r), out=d)
    u = np.clip(blur(d * (m > 0.5), 0.8) / r, 0, 1)
    gy, gx = np.gradient(blur(r * np.sqrt(1 - (1 - u) ** 2), 1.3))
    s = gy * 0.92 + gx * 0.38
    lip, rim = np.clip(shift(m, 3, 1) - m, 0, 1), np.clip(shift(m, -2) - m, 0, 1)
    up = np.clip(np.clip(s, 0, 1.4) / 1.15 * m + rim * 0.25, 0, 1)
    return up, np.clip(np.clip(-s, 0, 1.4) / 1.5 * m + blur(lip, 0.8) * 0.95, 0, 1)


def cells(m, round_, box, wide):
    """The four maps of one piece of the band, each CELL high and `wide` across."""
    pad = 24  # what lies past the piece shades it too
    x0, x1, y0, y1 = (int(round(v * Z)) for v in box)
    m = np.pad(m, pad)[y0:y1 + 2 * pad, x0:x1 + 2 * pad]
    a, b = relief(m, round_)
    c = shift(blur(m, 4), 6) * (1 - m)
    out = []
    for v in (m, a, b, c):
        v = v[pad:-pad, pad:-pad].astype("f4")
        out.append(np.asarray(Image.fromarray(v, "F").resize((wide, CELL), Image.BICUBIC), float))
    return out


def picture(name):
    """The shape's texture: RGBA 0 to 1, 2 x 2 cells."""
    shape, high, round_, box = BOX[name]
    m = shape(high)
    if name == "scroll":  # the page has its other half beside it
        m = np.maximum(m, m[:, ::-1])
    if name == "web":
        left, right = (cells(m, round_, b, CELL // 2) for b in (box, WEB_OTHER))
        four = [np.hstack(pair) for pair in zip(left, right)]
    else:
        four = cells(m, round_, box, CELL)
    out = np.ones((2 * CELL, 2 * CELL, 4))
    out[..., 3] = np.clip(np.vstack([np.hstack(four[:2]), np.hstack(four[2:])]), 0, 1)
    return out
