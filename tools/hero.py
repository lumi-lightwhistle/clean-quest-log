"""Makes the README's hero (docs/readme/hero.webp): one looping animation of the real window. The list, a click on
Linken's Memory, its page (Clean Quest Log pings the hand-in on the map), a click on its chain line, the chain over
the map, a right-click on the page, the list again. The decision: docs/decisions/readme.md.

The game was recorded (17 Dec 2026, gdigrab of the window, 30 fps, no mouse) while the real mouse clicked and moved
straight off the window, so nothing hovers and no tooltip shows. The pointer is drawn in here: the game's own
(tools/readme-src/hero_cursor.png, read from Windows with GetIconInfo while over the game, 64 px at 4K, hotspot at
the top-left), gliding eased between the real click spots and pressing a little on each click. The end matches the
start (0 px differ), so it loops.

Usage: python tools/hero.py cut <rec.mkv> [ffmpeg]   the recording -> tools/readme-src/hero_frames.webp (only the
                                                    frames the timeline uses, the window cut out)
       python tools/hero.py [--gif]                 -> docs/readme/hero.webp (1536 wide, 30 fps; --gif adds a
                                                    1024-wide 25 fps GIF: one palette and ordered dithering, so
                                                    a change stays where it is and frames stay small)
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tools" / "readme-src"
FRAMES, CURSOR = SRC / "hero_frames.webp", SRC / "hero_cursor.png"
OUT = ROOT / "docs" / "readme"

# ----- The recording: 1940 x 1060 screen pixels from (80, 100) of the 3840 x 2160 screen ----------------------------
RW, RH, OFF = 1940, 1060, (80, 100)
CROP = (10, 28, 1930, 1042)          # 1920 x 1014; x 0.8 = 1536 x 811
BG = (14, 12, 9)
LIST_SRC = 60                        # the list (the same pixels as 212 onward)
B0, B1 = 67, 131                     # click 1 at 67: the page fades in, the ping runs (every frame kept)
C_SRC = 137                          # the chain, open in one frame (132-136: its tooltip fading in, skipped)
D0, D1 = 207, 212                    # the right-click at 207: the list fades back, done at 212 (= LIST_SRC)
USED = [LIST_SRC] + list(range(B0, B1 + 1)) + [C_SRC] + list(range(D0, D1))


def window_mask():
    """The window's cut-out (screen pixels, as tools/wipe.py's "cql"), in the crop."""
    (L, T, R, B), (ix, iy, ir), (sx, sy) = (110, 148, 1987, 1122), (152, 191, 53), OFF
    m = Image.new("L", (RW, RH), 0)
    d = ImageDraw.Draw(m)
    c, t = 9, 40
    d.polygon([(L + t - sx, T - sy), (R - c - sx, T - sy), (R - sx, T + c - sy), (R - sx, B - c - sy),
               (R - c - sx, B - sy), (L + c - sx, B - sy), (L - sx, B - c - sy), (L - sx, T + t - sy)], fill=255)
    d.ellipse((ix - ir - sx, iy - ir - sy, ix + ir - sx, iy + ir - sy), fill=255)
    return m.filter(ImageFilter.GaussianBlur(0.6)).crop(CROP)


def cut(rec, ffmpeg):
    m = window_mask()
    bg = Image.new("RGB", m.size, BG)
    p = subprocess.Popen([ffmpeg, "-v", "error", "-i", rec, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         stdout=subprocess.PIPE)
    got, i = {}, 0
    while len(got) < len(USED):
        b = p.stdout.read(RW * RH * 3)
        if len(b) < RW * RH * 3:
            sys.exit("the recording ends at frame %d" % i)
        if i in USED:
            got[i] = Image.composite(Image.frombuffer("RGB", (RW, RH), b).crop(CROP), bg, m)
        i += 1
    p.kill()
    # The cut-out's soft edge lets the game world behind show through, and it moves: take the edge (and outside)
    # from the first frame, so only the window's inside changes from frame to frame.
    inside = m.point(lambda v: 255 if v == 255 else 0)
    seq = [got[USED[0]]] + [Image.composite(got[k], got[USED[0]], inside) for k in USED[1:]]
    seq[0].save(FRAMES, save_all=True, append_images=seq[1:], duration=100, loop=0, quality=92, method=4,
                minimize_size=True)  # 100 ms a frame: identical neighbours are merged, and read back by duration
    print(FRAMES.relative_to(ROOT).as_posix(), FRAMES.stat().st_size // 1024, "KB")


# ----- The timeline (seconds) ---------------------------------------------------------------------------------------
GLIDE, SETTLE, PRESS = 0.6, 0.12, 0.10
T_A = 1.30                           # click 1
T_B = T_A + (B1 - B0 + 1) / 30       # click 2
T_C = T_B + 2.0                      # the right-click
T_END = T_C + 0.95


def spot(fx, fy):
    """A click spot as given to the game (a 1456 x 819 frame of the 3840 x 2160 screen) -> crop pixels."""
    k = 3840 / 1456
    return (fx * k - OFF[0] - CROP[0], fy * k - OFF[1] - CROP[1])


P1, P2, P3 = spot(607, 161), spot(599, 183), spot(640, 300)   # the row, the chain line, the page


def ease(t):
    t = min(max(t, 0.0), 1.0)
    return 4 * t ** 3 if t < 0.5 else 1 - (-2 * t + 2) ** 3 / 2


def glide(a, b, t):
    """Eased, along a slight arc."""
    e, dx, dy = ease(t), b[0] - a[0], b[1] - a[1]
    cx, cy = (a[0] + b[0]) / 2 - dy * 0.08, (a[1] + b[1]) / 2 + dx * 0.08
    return ((1 - e) ** 2 * a[0] + 2 * (1 - e) * e * cx + e ** 2 * b[0],
            (1 - e) ** 2 * a[1] + 2 * (1 - e) * e * cy + e ** 2 * b[1])


def cursor_at(t):
    """(x, y, press 0..1): rests, glides to arrive SETTLE + PRESS before each click, presses, lets go."""
    pos, press = P3, 0.0
    for tc, a, b in ((T_A, P3, P1), (T_B, P1, P2), (T_C, P2, P3)):
        g0 = tc - PRESS - SETTLE - GLIDE
        if t < g0:
            break
        pos = glide(a, b, (t - g0) / GLIDE) if t < g0 + GLIDE else b
        press = ((t - tc + PRESS) / PRESS if tc - PRESS <= t < tc else
                 1 - (t - tc) / 0.12 if tc <= t < tc + 0.12 else 0.0)
    return pos[0], pos[1], press


def source_at(t):
    if t < T_A:
        return LIST_SRC
    if t < T_B:
        return min(B1, B0 + int(round((t - T_A) * 30)))
    if t < T_C:
        return C_SRC
    k = D0 + int(round((t - T_C) * 30))
    return LIST_SRC if k >= D1 else k  # the same frame as the start, so the loop joins exactly


# ----- Building -----------------------------------------------------------------------------------------------------
def sources(width):
    src, frames = Image.open(FRAMES), []
    for n in range(src.n_frames):
        src.seek(n)
        im = src.convert("RGB").resize((width, round(src.height * width / src.width)), Image.LANCZOS)
        frames += [im] * round(src.info["duration"] / 100)
    assert len(frames) == len(USED), "hero_frames.webp holds %d frames, not %d" % (len(frames), len(USED))
    return dict(zip(USED, frames))


def pointer(scale):
    cur = Image.open(CURSOR).convert("RGBA")
    return cur.resize((round(cur.width * scale), round(cur.height * scale)), Image.LANCZOS)


def with_pointer(im, cur, t, scale):
    x, y, pr = cursor_at(t)
    s = 1 - 0.12 * pr  # the press: a little smaller, about the fingertip (the hotspot)
    c = cur if s == 1 else cur.resize((round(cur.width * s), round(cur.height * s)), Image.LANCZOS)
    im = im.convert("RGBA")
    im.alpha_composite(c, (round(x * scale), round(y * scale)))
    return im.convert("RGB"), (round(x * scale), round(y * scale), c.width, c.height)


def build_webp(width=1536, fps=30):
    src, scale = sources(width), width / (CROP[2] - CROP[0])
    cur = pointer(scale)
    n = int(round(T_END * fps))
    seq = [with_pointer(src[source_at(k / fps)], cur, k / fps, scale)[0] for k in range(n)]
    out = OUT / "hero.webp"
    seq[0].save(out, save_all=True, append_images=seq[1:], duration=1000 / fps, loop=0, quality=88, method=4,
                minimize_size=True)
    print("docs/readme/hero.webp", seq[0].size, n, "frames,", out.stat().st_size // 1024, "KB")


def build_gif(width=1024, fps=25):
    src, scale = sources(width), width / (CROP[2] - CROP[0])
    cur = pointer(scale)
    sample = [src[k] for k in (LIST_SRC, B0 + 3, B1, C_SRC, D0 + 2)]
    sheet = Image.new("RGB", (width, sum(s.height for s in sample)))
    for i, s in enumerate(sample):
        sheet.paste(s, (0, i * s.height))
    pal = sheet.quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    # Ordered (Bayer) dithering: a fixed 8 x 8 pattern added before the nearest colour, so the same pixels always
    # come out the same (error diffusion would carry each small change across the frame and every frame would differ).
    b = np.array([[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26], [12, 44, 4, 36, 14, 46, 6, 38],
                  [60, 28, 52, 20, 62, 30, 54, 22], [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
                  [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]]) / 64 - 0.5
    h0 = sample[0].height
    noise = (np.tile(b, (h0 // 8 + 1, width // 8 + 1))[:h0, :width] * 14)[:, :, None]
    n = int(round(T_END * fps))
    seq = []
    for k in range(n):
        t = k / fps
        rgb = with_pointer(src[source_at(t)], cur, t, scale)[0]
        a = np.clip(np.asarray(rgb, dtype=np.float32) + noise, 0, 255).astype(np.uint8)
        seq.append(Image.fromarray(a).quantize(palette=pal, dither=Image.Dither.NONE))
    out = OUT / "hero.gif"
    seq[0].save(out, save_all=True, append_images=seq[1:], duration=1000 // fps, loop=0, optimize=False, disposal=1)
    print("docs/readme/hero.gif", seq[0].size, n, "frames,", out.stat().st_size // 1024, "KB")


def main(argv):
    if argv[:1] == ["cut"]:
        cut(argv[1], argv[2] if len(argv) > 2 else "ffmpeg")
        return
    OUT.mkdir(parents=True, exist_ok=True)
    build_webp()
    if "--gif" in argv:
        build_gif()


if __name__ == "__main__":
    main(sys.argv[1:])
