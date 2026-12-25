"""Makes the README's and the CurseForge page's films (docs/readme/*.webp) from recordings of the real window.
The decision: docs/decisions/readme.md.

One dark card for all of them: a gold headline and one sentence, over the window or beside a close-up of it, and a short bar for each step, which
fills as the step plays: how long until the next one (the user, 25 Dec 2026).
The window never moves in its card: every film cuts its recording at one place. In the two wipes Blizzard's window is laid
on ours by its frame: the top, left, right and bottom borders fall on the same lines (under 1% of stretch), so only
what is inside them changes.

Usage: python tools/films.py wipe-list wipe-page              from the four stills in tools/readme-src
       python tools/films.py <recordings dir> [name ...]     all of them, or: hero list map chain xp themes
The recordings (300 MB; not kept) are walks.mkv, walks2.mkv and all.mkv, 30 a second; FILMS has the place and the moments each
film takes from them. The font is read from the mock's assets/friz.js.
"""
import base64
import io
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "readme"
SRC = ROOT / "tools" / "readme-src"
FRIZ = ROOT.parent / "Clean Quest Log - Mockup" / "assets" / "friz.js"

BG, GOLD, TEXT, EDGE, DIM = (14, 12, 9), (255, 209, 0), (232, 224, 208), (92, 74, 40), (84, 78, 66)
W, PAD, HEAD, RADIUS, GAP = 1536, 36, 132, 18, 44
FPS, FADE = 25, 8  # frames a second; frames the words take to change
WHOLE = (14, 56, 1900, 998)  # the window in a recording: x, y, width, height

# ----- The films ---------------------------------------------------------------------------------------------------
# rec, box: what is cut out of the recording. side: the words' width, when they stand beside it. clip: from, to (seconds).
# steps: the headline and its sentence. at: when each one comes in. still: one picture of that moment, no film.
THEMES = ("Game classic", "Quiet gold", "Midnight", "Slate", "Pine", "Wine", "Dusk", "Ember", "Iron", "Copper")
FILMS = {
    "hero": dict(rec="walks2", box=WHOLE, clip=(3.0, 16.5), steps=[
        ("Your quests, beside the map", "Click one to open it."),
        ("Its page opens in place", "Click the bar at the top to open its chain."),
        ("The whole quest chain", "Done, yours and still to come. Click any step."),
        ("Look ahead", "The step's own page, and who gives it on the map."),
        ("Right-click to go back", "Anywhere on the page: once to your own step, again to the list."),
    ], at=[0, 5.17, 7.43, 9.90, 11.77]),
    "list": dict(rec="walks2", box=(1298, 56, 862, 998), side=560, clip=(17.6, 31.6), steps=[
        ("Your zone comes first", "The zone you are in moves to the top as you travel."),
        ("Ready to hand in", "One click shows only the quests you have finished."),
        ("Sort it your way", "Drag the groups into your order. Easiest or hardest quests first."),
        ("Who is on it with you", "How many of your party share a quest. Point at the number for their names."),
    ], at=[0, 20.70, 23.97, 27.77]),
    "map": dict(rec="walks2", box=WHOLE, clip=(35.5, 44.8), steps=[
        ("A map full of icons?", "Click the quest you are doing."),
        ("Its places stay bright", "Your other quests fade."),
        ("Point at a goal", "Only the places for that goal stay lit."),
        ("Right-click to go back", "Anywhere on the page, straight to your list."),
    ], at=[0, 37.90, 39.70, 42.40]),
    "chain": dict(rec="walks2", box=(872, 56, 1036, 998), side=424, clip=(48.9, 63.3), steps=[
        ("See where a chain leads", "Finished steps are green, yours is yellow, the ones to come are off-white."),
        ("Finished steps fold away", "Click the line to see them again."),
        ("Where is your party?", "See who is on your step, and who is further along."),
        ("Is it worth finishing?", "Every reward still to come, and the total for the whole chain."),
        ("Right-click to go back", "Anywhere on the page. The chain closes with it."),
    ], at=[0, 52.63, 55.87, 58.13, 60.80]),
    "themes": dict(rec="walks", box=WHOLE, clip=(66.8, 78.15), steps=[
        ("Make it yours: " + name, "One of ten themes. Or pick your own colours.") for name in THEMES
    ], at=[0, 68.23, 69.37, 70.47, 71.53, 72.67, 73.77, 74.87, 75.97, 77.07]),
    "xp": dict(rec="all", box=(14, 400, 1900, 654), still=52.5, steps=[
        ("XP waiting to be handed in", "Dark blue is what you have earned. Light blue is waiting in finished quests."),
    ]),
}
WIPES = {
    "wipe-list": ("list", ("Blizzard's quest log", "Forty quests, with their goals listed under each."),
                  ("Clean Quest Log", "The same forty quests, one line each, and a map behind every zone.")),
    "wipe-page": ("page", ("Blizzard's quest log", "One quest, opened from the list."),
                  ("Clean Quest Log", "The same quest, with its whole chain beside it.")),
}
HOLD_B, HOLD_C, SWEEP = 2000, 3000, 40  # ms on Blizzard's, ms on ours, frames a sweep


# ----- The card ----------------------------------------------------------------------------------------------------
def font(px, _b=[]):
    if not _b:
        _b.append(base64.b64decode(re.search(r"base64,([A-Za-z0-9+/=]+)", FRIZ.read_text(encoding="utf-8")).group(1)))
    return ImageFont.truetype(io.BytesIO(_b[0]), px)


def wrap(d, text, f, width):
    lines = [""]
    for word in text.split():
        longer = (lines[-1] + " " + word).strip()
        if d.textlength(longer, font=f) > width and lines[-1]:
            lines.append(word)
        else:
            lines[-1] = longer
    return lines


class Card:
    """The card round a picture of `size`; each step's words are drawn once."""

    def __init__(self, size, steps, side=None):
        self.side, self.steps = side, steps
        self.bar = min(44, 260 // len(steps))
        self.w = W - 2 * PAD - (side + GAP if side else 0)
        self.h = round(size[1] * self.w / size[0])
        self.size = (W, self.h + (2 * PAD if side else HEAD + PAD))
        self.at = (W - PAD - self.w, PAD if side else HEAD)
        m = Image.new("L", (W * 4, self.size[1] * 4), 0)  # the round corners, drawn big and made small: smooth
        ImageDraw.Draw(m).rounded_rectangle((0, 0, W * 4 - 1, self.size[1] * 4 - 1), RADIUS * 4, fill=255)
        self.mask = m.resize(self.size, Image.LANCZOS)
        self.base = Image.new("RGB", self.size, BG)
        ImageDraw.Draw(self.base).rounded_rectangle((0, 0, W - 1, self.size[1] - 1), RADIUS, outline=EDGE, width=2)
        self.words = [self.beside(k) if side else self.over(k) for k in range(len(steps))]

    def bars(self, im, k, part):
        """A bar for each step: full once it has played, the one playing filled so far (part: 0 to 1), the rest dim."""
        n = len(self.steps)
        if n < 2:
            return
        gap, h, s = 8, 7, 4  # drawn big and made small: round ends
        w = n * (self.bar + gap) - gap
        strip = Image.new("RGB", (w * s, h * s), BG)
        d = ImageDraw.Draw(strip)
        for i in range(n):
            x = i * (self.bar + gap) * s
            d.rounded_rectangle((x, 0, x + self.bar * s - 1, h * s - 1), h * s // 2, fill=DIM)
            fill = round(self.bar * s * (1 if i < k else part if i == k else 0))
            if fill:
                lit = Image.new("L", strip.size, 0)
                ImageDraw.Draw(lit).rounded_rectangle((x, 0, x + self.bar * s - 1, h * s - 1), h * s // 2, fill=255)
                lit.paste(0, (x + fill, 0, strip.width, strip.height))
                strip.paste(GOLD, (0, 0), lit)
        at = (PAD, PAD + round(self.h * 0.30) - 40) if self.side else (W - PAD - w, 51)
        im.paste(strip.resize((w, h), Image.LANCZOS), at)

    def over(self, k):
        im = Image.new("RGB", (W - 2 * PAD, HEAD - 10), BG)
        d = ImageDraw.Draw(im)
        title, line = self.steps[k]
        d.text((0, 22), title, font=font(42), fill=GOLD)
        d.text((0, 77), line, font=font(26), fill=TEXT)
        return im

    def beside(self, k):
        im = Image.new("RGB", (self.side, self.h), BG)
        d = ImageDraw.Draw(im)
        title, line = self.steps[k]
        y = round(self.h * 0.30)  # every step's headline starts here: the words change, never where they stand
        for text in wrap(d, title, font(46), self.side):
            d.text((0, y), text, font=font(46), fill=GOLD)
            y += 56
        y += 16
        for text in wrap(d, line, font(29), self.side):
            d.text((0, y), text, font=font(29), fill=TEXT)
            y += 41
        return im

    def draw(self, picture, words, k=0, part=0):
        im = self.base.copy()
        im.paste(words, (PAD, PAD if self.side else 5))
        im.paste(picture, self.at)
        self.bars(im, k, part)
        return im

    def cut(self, im):
        out = im.convert("RGBA")
        out.putalpha(self.mask)
        return out


def ease(t):
    return 4 * t ** 3 if t < 0.5 else 1 - (-2 * t + 2) ** 3 / 2


def save(name, frames, ms, quality):
    path = OUT / (name + ".webp")
    if len(frames) == 1:
        frames[0].save(path, quality=92, method=6)
    else:
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=ms, loop=0, quality=quality, method=4,
                       minimize_size=True)
    return "%s %dx%d, %d frames, %.1f s, %d KB" % (name, *frames[0].size, len(frames), sum(ms) / 1000,
                                                  path.stat().st_size // 1024)


# ----- A film out of a recording -----------------------------------------------------------------------------------
def shots(F, rec, card):
    """The recording's frames, cut and sized for the card: all of its clip, or its one still."""
    x, y, w, h = F["box"]
    t0, t1 = F.get("clip") or (F["still"], F["still"] + 0.5 / FPS)
    cmd = ["ffmpeg", "-v", "error", "-ss", str(t0), "-t", str(t1 - t0), "-i", str(rec / (F["rec"] + ".mkv")), "-vf",
           "crop=%d:%d:%d:%d,fps=%d,scale=%d:%d:flags=lanczos" % (w, h, x, y, FPS, card.w, card.h),
           "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    raw = np.frombuffer(subprocess.run(cmd, stdout=subprocess.PIPE, check=True).stdout, np.uint8)
    return raw.reshape(-1, card.h, card.w, 3)


def film(name, rec, quality=86):
    F = FILMS[name]
    card = Card(F["box"][2:], F["steps"], F.get("side"))
    raw = shots(F, rec, card)
    if "still" in F:
        return save(name, [card.cut(card.draw(Image.fromarray(raw[0]), card.words[0]))], [0], quality)
    n = len(raw)
    starts = [max(0, round((at - F["clip"][0]) * FPS)) for at in F["at"]] + [n]
    frames, ms, shown = [], [], raw[0]
    for i, a in enumerate(raw):
        k = [j for j, at in enumerate(starts[:-1]) if at <= i][-1]
        since = i - starts[k]
        moved = np.abs(a.astype(np.int16) - shown).max() > 10
        wording = k and since <= FADE
        if frames and not (moved or wording or i % 3 == 0 or i >= n - FADE):
            ms[-1] += 1000 // FPS  # only the bar would have moved: it does, eight times a second
            continue
        shown = a if moved else shown
        words = Image.blend(card.words[k - 1], card.words[k], since / FADE) if wording else card.words[k]
        im = card.draw(Image.fromarray(shown), words, k, since / (starts[k + 1] - 1 - starts[k]))
        if i >= n - FADE:  # the end goes into the start: no jump
            im = Image.blend(im, first, (i - n + FADE + 1) / (FADE + 1))
        if not frames:
            first = im
        frames.append(im)
        ms.append(1000 // FPS)
    return save(name, [card.cut(im) for im in frames], ms, quality)


# ----- Before and after --------------------------------------------------------------------------------------------
def borders(im):
    """Where a window's frame is, on its plain dark sheet: left, top, right, bottom (the round book left out)."""
    d = ImageChops.difference(im, Image.new("RGB", im.size, BG)).convert("L").point(lambda v: 255 if v > 24 else 0)
    l, _, r, b = d.getbbox()
    mid = (l + 400, 0, r - 200, im.height)
    top = d.crop(mid).getbbox()[1]
    left = d.crop((0, top + 300, im.width, b - 100)).getbbox()[0]
    return left, top, r, b


def wipe(name, quality=88):
    kind, before, after = WIPES[name]
    ours, blz = [ImageOps.expand(Image.open(SRC / ("%s_%s.webp" % (s, kind))).convert("RGB"), 40, BG)
                 for s in ("ours", "blz")]
    (l, t, r, b), (L, T, R, B) = borders(ours), borders(blz)
    x, y, w, h = l - 18, t - 17, r - l + 28, b - t + 27  # ours, with room for the round book
    sx, sy = (R - L) / (r - l), (B - T) / (b - t)
    card = Card((w, h), [before, after])
    size = (card.w, card.h)
    a = blz.resize(size, Image.LANCZOS, (L - 18 * sx, T - 17 * sy, L + (w - 18) * sx, T + (h - 17) * sy))
    c = ours.resize(size, Image.LANCZOS, (x, y, x + w, y + h))
    still_b, still_c = [1.0] * (HOLD_B // 120), [0.0] * (HOLD_C // 120)  # the holds: only the bar moves
    down = [1 - ease(i / SWEEP) for i in range(1, SWEEP)]
    shares = still_b + down + still_c + down[::-1]
    ms = [120] * len(still_b) + [40] * len(down) + [120] * len(still_c) + [40] * len(down)
    half = 40 * len(down) / 2  # a step runs from the middle of one sweep to the middle of the next
    long_b, long_c = sum(ms[:len(still_b)]) + 2 * half, sum(ms[len(still_b) + len(down):-len(down)]) + 2 * half
    frames, t = [], half
    for p, wait in zip(shares, ms):
        im, at = c.copy(), round(card.w * p)
        im.paste(a.crop((0, 0, at, card.h)), (0, 0))
        if 0 < p < 1:
            d = ImageDraw.Draw(im)
            d.rectangle((at - 2, 0, at + 2, card.h), fill=(0, 0, 0))
            d.rectangle((at - 1, 0, at + 1, card.h), fill=(217, 173, 74))
        k = min(max((1 - p) * 3 - 1, 0), 1)  # the words change as the line crosses the middle
        now = t % (long_b + long_c)
        step, part = (0, now / long_b) if now < long_b else (1, (now - long_b) / long_c)
        frames.append(card.cut(card.draw(im, Image.blend(card.words[0], card.words[1], k), step, part)))
        t += wait
    return save(name, frames, ms, quality) + "; stretch %.2f%% x %.2f%%" % ((1 / sx - 1) * 100, (1 / sy - 1) * 100)


def make(job):
    name, rec = job
    return wipe(name) if name in WIPES else film(name, rec)


if __name__ == "__main__":
    args = sys.argv[1:]
    rec = Path(args.pop(0)) if args and Path(args[0]).is_dir() else None
    names = args or (list(FILMS) + list(WIPES) if rec else [])
    if not names or any(n not in WIPES and not (rec and n in FILMS) for n in names):
        sys.exit(__doc__)
    with ProcessPoolExecutor(8) as pool:
        for line in pool.map(make, [(n, rec) for n in names]):
            print(line, flush=True)
