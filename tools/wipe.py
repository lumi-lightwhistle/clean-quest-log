"""Makes the README's before/after wipes (docs/readme/wipe-list.webp, wipe-page.webp): the game's own map and quest log
(Clean Quest Log turned off for one /reload) against Clean Quest Log, the same quest (The Apes of Un'Goro), the same
scene, shot in one game turn (17 Dec 2026). The decision: docs/decisions/readme.md.

Each window is cut out of its 4K shot onto one dark background, the game's moved so both top frame edges and both
left frame edges sit on the same lines (the shorter window simply ends earlier). A thin gold line sweeps across:
left of it the game's window, right of it ours. It holds on the game's, sweeps, holds on ours, sweeps back, loops.

Usage: python tools/wipe.py cut <shots dir>   the four 4K shots (blz_list.png, cql_list.png, blz_page.png,
                                              cql_page.png) -> tools/readme-src/wipe_<pair>_<blz|cql>.webp
       python tools/wipe.py [--gif] [width]   tools/readme-src -> docs/readme/wipe-<pair>.webp (1536 wide; --gif
                                              adds a 1024-wide 256-colour GIF, one palette, each picture dithered
                                              once, about 1 MB)
The labels use Friz Quadrata, read from the mock's ../Clean Quest Log - Mockup/assets/friz.js (or --font a .ttf).
"""
import base64
import io
import os
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tools" / "readme-src"
OUT = ROOT / "docs" / "readme"
FRIZ_JS = ROOT.parent / "Clean Quest Log - Mockup" / "assets" / "friz.js"
PAIRS = ("list", "page")

# ----- The cut (4K pixels, measured on the shots) ------------------------------------------------------------------
# Frame L, T, R, B; the round icon (x, y, r); extra pieces (the game's two side tabs); the shift that lines it up.
WIN = {
    "blz": (27, 202, 1888, 1167, (72, 247, 53), [(1886, 305, 1982, 404), (1886, 408, 1982, 512)], (83, -54)),
    "cql": (110, 148, 1987, 1122, (152, 191, 53), [], (0, 0)),
}
BOX = (74, 112, 2092, 1148)  # both windows after the shift, and a margin
BG = (14, 12, 9)


def cut(shot, side):
    L, T, R, B, (ix, iy, ir), extra, (dx, dy) = WIN[side]
    im = Image.open(shot).convert("RGB")
    m = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(m)
    c, t = 9, 40  # corners bevelled as the frame's; the top-left hides behind the round icon, so it is cut wide
    d.polygon([(L + t, T), (R - c, T), (R, T + c), (R, B - c), (R - c, B), (L + c, B), (L, B - c), (L, T + t)], fill=255)
    d.ellipse((ix - ir, iy - ir, ix + ir, iy + ir), fill=255)
    for x0, y0, x1, y1 in extra:
        k = 10
        d.polygon([(x0, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0, y1)], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(0.6))
    moved, mask = Image.new("RGB", im.size, BG), Image.new("L", im.size, 0)
    moved.paste(im, (dx, dy))
    mask.paste(m, (dx, dy))
    out = Image.new("RGB", im.size, BG)
    out.paste(moved, (0, 0), mask)
    return out.crop(BOX)


# ----- The animation -----------------------------------------------------------------------------------------------
BAND = 0.036  # the label band's height, a share of the width
GOLD, LINE = (255, 209, 0), (217, 173, 74)
HOLD_B, HOLD_C, SWEEP, STEP = 1600, 2200, 36, 40  # ms on the game's, ms on ours, frames a sweep, ms a frame
GIF_W = 1024


def friz(path):
    if path.endswith(".ttf"):
        return path
    b64 = re.search(r"base64,([A-Za-z0-9+/=]+)", Path(path).read_text(encoding="utf-8")).group(1)
    return io.BytesIO(base64.b64decode(b64))


def labelled(im, label, right, W, font):
    H = round(W * im.height / im.width)
    bh = round(W * BAND)
    can = Image.new("RGB", (W, H + bh), BG)
    can.paste(im.resize((W, H), Image.LANCZOS), (0, bh))
    d = ImageDraw.Draw(can)
    if hasattr(font, "seek"):
        font.seek(0)
    f = ImageFont.truetype(font, round(bh * 0.5))
    x = W - round(bh * 0.4) - d.textlength(label, font=f) if right else round(bh * 0.4)
    y = round(bh * 0.24)
    d.text((x + 1, y + 1), label, font=f, fill=(0, 0, 0))
    d.text((x, y), label, font=f, fill=GOLD)
    return can


def ease(t):
    return 4 * t ** 3 if t < 0.5 else 1 - (-2 * t + 2) ** 3 / 2


def frames():
    """(the game's share of the width, ms) for each frame."""
    out = [(1.0, HOLD_B)] + [(1 - ease(i / SWEEP), STEP) for i in range(1, SWEEP)]
    return out + [(0.0, HOLD_C)] + [(ease(i / SWEEP), STEP) for i in range(1, SWEEP)]


def compose(a, b, p, line):
    W, H = a.size
    x = round(W * p)
    im = b.copy()
    if x > 0:
        im.paste(a.crop((0, 0, x, H)), (0, 0))
    if 0 < x < W:
        d = ImageDraw.Draw(im)
        lw = max(2, round(W / 512))
        d.rectangle((x - lw // 2 - 1, 0, x + (lw + 1) // 2, H), fill=line[0])
        d.rectangle((x - lw // 2, 0, x + (lw + 1) // 2 - 1, H), fill=line[1])
    return im


def nearest(pal, rgb):
    return min(range(len(pal) // 3), key=lambda i: sum((pal[3 * i + k] - rgb[k]) ** 2 for k in range(3)))


def build(W, gif, font):
    OUT.mkdir(parents=True, exist_ok=True)
    seq = frames()
    ms = [m for _, m in seq]
    for pair in PAIRS:
        a = labelled(Image.open(SRC / ("wipe_%s_blz.webp" % pair)).convert("RGB"), "Blizzard", False, W, font)
        b = labelled(Image.open(SRC / ("wipe_%s_cql.webp" % pair)).convert("RGB"), "Clean Quest Log", True, W, font)
        rgb = [compose(a, b, p, ((0, 0, 0), LINE)) for p, _ in seq]
        rgb[0].save(OUT / ("wipe-%s.webp" % pair), save_all=True, append_images=rgb[1:], duration=ms, loop=0,
                    quality=90, method=4, minimize_size=True)  # minimize_size: frame deltas (2.2 MB -> 0.9 MB)
        print("docs/readme/wipe-%s.webp" % pair, a.size, (OUT / ("wipe-%s.webp" % pair)).stat().st_size // 1024, "KB")
        if gif:
            a = labelled(Image.open(SRC / ("wipe_%s_blz.webp" % pair)).convert("RGB"), "Blizzard", False, GIF_W, font)
            b = labelled(Image.open(SRC / ("wipe_%s_cql.webp" % pair)).convert("RGB"), "Clean Quest Log", True, GIF_W,
                         font)
            both = Image.new("RGB", (GIF_W, a.height * 2 + 4))
            both.paste(a, (0, 0))
            both.paste(b, (0, a.height))
            ImageDraw.Draw(both).rectangle((0, a.height * 2, GIF_W, a.height * 2 + 4), fill=LINE)
            P = both.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)  # keeps the rare
            pal = P.getpalette()[:768]                                                             # purples and reds
            aq = a.quantize(palette=P, dither=Image.Dither.FLOYDSTEINBERG)
            bq = b.quantize(palette=P, dither=Image.Dither.FLOYDSTEINBERG)
            q = [compose(aq, bq, p, (nearest(pal, (0, 0, 0)), nearest(pal, LINE))) for p, _ in seq]
            q[0].save(OUT / ("wipe-%s.gif" % pair), save_all=True, append_images=q[1:], duration=ms, loop=0,
                      optimize=False, disposal=1)
            print("docs/readme/wipe-%s.gif" % pair, (OUT / ("wipe-%s.gif" % pair)).stat().st_size // 1024, "KB")


def main(argv):
    if argv[:1] == ["cut"]:
        SRC.mkdir(parents=True, exist_ok=True)
        for pair in PAIRS:
            for side in ("blz", "cql"):
                out = SRC / ("wipe_%s_%s.webp" % (pair, side))
                cut(os.path.join(argv[1], "%s_%s.png" % (side, pair)), side).save(out, quality=95, method=6)
                print(out.relative_to(ROOT).as_posix(), out.stat().st_size // 1024, "KB")
        return
    font = str(FRIZ_JS)
    if "--font" in argv:
        font = argv[argv.index("--font") + 1]
        argv = [a for a in argv if a not in ("--font", font)]
    gif = "--gif" in argv
    nums = [a for a in argv if a.isdigit()]
    build(int(nums[0]) if nums else 1536, gif, friz(font))


if __name__ == "__main__":
    main(sys.argv[1:])
