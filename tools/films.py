"""Makes the README's and the CurseForge page's films (docs/readme/*.webp) from recordings of the real window.
The decision: docs/decisions/readme.md.

One dark card for all of them: a gold headline and one sentence, over the window or beside a close-up of it, and a short bar for each step, which
fills as the step plays: how long until the next one (the user, 25 Dec 2026).
The window never moves in its card: every film cuts its recording at one place.

Usage: python tools/films.py <recordings dir> [name ...]     all of them, or: list map chain xp themes
The recordings (300 MB; not kept) are walks.mkv, walks3.mkv and all.mkv, 30 a second; FILMS has the place and the moments each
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
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "readme"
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
    "list": dict(rec="walks3", box=(1298, 56, 862, 998), side=560, clip=(2.0, 19.8), steps=[
        ("Sort it your way", "Zones, dungeons, raids, battlegrounds: drag the ones you want first to the top."),
        ("Pin your own zone", "Click the pin, and the zone you are in moves to the top as you travel."),
        ("Ready to hand in", "One click shows only the quests you have finished."),
        ("Who is on it with you", "How many of your party share a quest. Point at the number for their names."),
    ], at=[0, 10.27, 12.97, 16.17]),
    "map": dict(rec="walks3", box=WHOLE, clip=(22.6, 32.4), steps=[
        ("A map full of icons?", "Click the quest you are doing."),
        ("Its places stay bright", "Your other quests fade."),
        ("Point at a goal", "Only the places for that goal stay lit."),
        ("Right-click to go back", "Anywhere on the page, straight to your list."),
    ], at=[0, 25.30, 27.10, 29.83]),
    "chain": dict(rec="walks3", box=(872, 56, 1036, 998), side=424, clip=(36.1, 51.0), steps=[
        ("See where a chain leads", "Finished steps are green, yours is yellow, the ones to come are off-white."),
        ("Finished steps fold away", "Click the line to see them again."),
        ("Where is your party?", "See who is on your step, and who is further along."),
        ("Is it worth finishing?", "Every reward still to come, and the total for the whole chain."),
        ("Right-click to go back", "Anywhere on the page. The chain closes with it."),
    ], at=[0, 40.03, 43.37, 45.67, 48.33]),
    "themes": dict(rec="walks", box=WHOLE, clip=(66.8, 78.15), steps=[
        ("Make it yours: " + name, "One of ten themes. Or pick your own colours.") for name in THEMES
    ], at=[0, 68.23, 69.37, 70.47, 71.53, 72.67, 73.77, 74.87, 75.97, 77.07]),
    "xp": dict(rec="all", box=(14, 400, 1900, 654), still=52.5, steps=[
        ("XP waiting to be handed in", "Dark blue is what you have earned. Light blue is waiting in finished quests."),
    ]),
}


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


if __name__ == "__main__":
    args = sys.argv[1:]
    names = args[1:] or list(FILMS)
    if not args or not Path(args[0]).is_dir() or any(n not in FILMS for n in names):
        sys.exit(__doc__)
    with ProcessPoolExecutor(8) as pool:
        for line in pool.map(film, names, [Path(args[0])] * len(names)):
            print(line, flush=True)
