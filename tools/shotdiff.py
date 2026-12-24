"""The in-game pixel check (docs/history/RESTRUCTURE-PLAN.md 5.4; the procedure and its /run probes: docs/probes.md). It compares the game's own screenshots of one region before and after a change, against the noise floor
of two shots of the old build, and checks the XP bar's shimmer moves over a burst of frames. Settings and
measurements live in tools/shotdiff.json; nothing here touches the game or its folder.

Usage: python tools/shotdiff.py rects REGION LINE ...          record a region's rects from the P2 / P6 probe lines
                                                               ("name true|hidden left top right bottom", in screen
                                                               pixels from the top-left); replaces the region's rects
                                                               and drops its noise floor
       python tools/shotdiff.py noise REGION A B [--at X,Y] [--save]
                                                               two shots of the old build in the same state: the
                                                               region's noise floor (--save writes it to the json)
       python tools/shotdiff.py diff REGION BEFORE AFTER [--at X,Y]
                                                               changed pixels inside the region and in its outer ring,
                                                               the largest changed boxes, and the verdict
       python tools/shotdiff.py burst (--whole | [--rect REGION.NAME] [--at X,Y]) FRAME ...
                                                               the shimmer: the streak shows in two frames at two
                                                               places (--whole: the frames are already the strip)
       python tools/shotdiff.py show                           what tools/shotdiff.json holds
       python tools/shotdiff.py --self-test                    every rule above on synthetic images
REGION is a name in the json; rects makes it (which scene uses which: docs/probes.md, "The scenes"). A shot whose size
isn't the full screen in the json is a crop and needs --at X,Y, its top-left in screen pixels; a crop that doesn't
contain the region's rects is refused, and so are two shots of different sizes.
Exit 0: within the noise floor, the streak moves, or done; 1: changed, or no movement seen; 2: refused (bad input);
77: numpy or Pillow missing (pip install numpy pillow).
"""
import argparse
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "tools" / "shotdiff.json"
NO_DEPS = 77
CELL = 16  # px; changed pixels are grouped into boxes on this grid
MAX_BOXES = 8


class Refused(Exception):
    pass


# ---------------------------------------------------------------------------------------------------- settings
def load_config(path=CONFIG):
    return json.loads(path.read_text(encoding="utf-8"))


def save_config(cfg, path=CONFIG):
    text = json.dumps(cfg, indent=2)
    # Number lists on one line each.
    text = re.sub(r"\[\s+([-\d.,\s]*?)\s+\]", lambda m: "[" + re.sub(r",\s+", ", ", m.group(1)) + "]", text)
    path.write_bytes((text + "\n").encode("utf-8"))


def region(cfg, name):
    if name not in cfg["regions"]:
        raise Refused("unknown region %r (one of %s)" % (name, ", ".join(cfg["regions"])))
    reg = cfg["regions"][name]
    if not reg.get("rects"):
        raise Refused("region %s has no rects yet: run P1 and P2 (or P6) in game, then shotdiff.py rects %s ..."
                      % (name, name))
    return reg


def parse_line(line):
    """'window true 120.2 55.6 1625.0 1060.0' -> (name, shown, [l, t, r, b]); the shown word may be left out."""
    parts = line.split()
    if len(parts) == 5:
        parts.insert(1, "true")
    if len(parts) != 6:
        raise Refused("not a probe line (name true|hidden left top right bottom): %r" % line)
    try:
        rect = [float(v) for v in parts[2:]]
    except ValueError:
        raise Refused("not a probe line (the edges aren't numbers): %r" % line)
    if not (rect[0] < rect[2] and rect[1] < rect[3]):
        raise Refused("left must be under right and top under bottom: %r" % line)
    return parts[0], parts[1] != "hidden", rect


def set_rects(cfg, name, lines):
    rects, hidden = {}, []
    for line in lines:
        obj, shown, rect = parse_line(line)
        if shown:
            rects[obj] = rect
        else:
            hidden.append(obj)
    if not rects:
        raise Refused("no shown object among the lines")
    cfg["regions"][name] = {"rects": rects, "hidden": hidden, "noise": None}
    return cfg["regions"][name]


def union_box(rects):
    """The rects' union, rounded outward to whole pixels: (l, t, r, b)."""
    return (math.floor(min(r[0] for r in rects.values())), math.floor(min(r[1] for r in rects.values())),
            math.ceil(max(r[2] for r in rects.values())), math.ceil(max(r[3] for r in rects.values())))


# ---------------------------------------------------------------------------------------------------- images
def load(path):
    import numpy as np
    from PIL import Image
    with Image.open(path) as im:
        return np.asarray(im.convert("RGB"), dtype=np.int16)


def parse_at(text):
    if text is None:
        return None
    m = re.fullmatch(r"\s*(-?\d+)\s*,\s*(-?\d+)\s*", text)
    if not m:
        raise Refused("--at takes X,Y in whole screen pixels, not %r" % text)
    return int(m.group(1)), int(m.group(2))


def origin(img, cfg, at, label):
    """Where the image sits on the screen: (0, 0) for a full shot, --at for a crop."""
    h, w = img.shape[:2]
    if at is None:
        if [w, h] != list(cfg["screen"]):
            raise Refused("%s is %dx%d, not the %dx%d screen in tools/shotdiff.json; a crop needs --at X,Y"
                          % (label, w, h, cfg["screen"][0], cfg["screen"][1]))
        return 0, 0
    sw, sh = cfg["screen"]
    if at[0] < 0 or at[1] < 0 or at[0] + w > sw or at[1] + h > sh:
        raise Refused("%s: a %dx%d crop at %d,%d runs past the %dx%d screen in tools/shotdiff.json"
                      % (label, w, h, at[0], at[1], sw, sh))
    return at


def cut(img, at, rects, label):
    """The region's box out of one image; refused when the image (a full shot or a crop) doesn't contain a rect."""
    ox, oy = at
    h, w = img.shape[:2]
    for obj, (l, t, r, b) in sorted(rects.items()):
        if math.floor(l) < ox or math.floor(t) < oy or math.ceil(r) > ox + w or math.ceil(b) > oy + h:
            raise Refused("%s: the shot [%d, %d, %d, %d] doesn't contain %s [%s]"
                          % (label, ox, oy, ox + w, oy + h, obj, ", ".join("%g" % v for v in (l, t, r, b))))
    l, t, r, b = union_box(rects)
    return img[t - oy:b - oy, l - ox:r - ox]


def pair(a, b, cfg, rects, at, labels):
    if a.shape != b.shape:
        raise Refused("%s is %dx%d and %s is %dx%d: shots of one comparison must match"
                      % (labels[0], a.shape[1], a.shape[0], labels[1], b.shape[1], b.shape[0]))
    o = origin(a, cfg, at, labels[0])
    return cut(a, o, rects, labels[0]), cut(b, o, rects, labels[1])


# ---------------------------------------------------------------------------------------------------- comparing
def union_mask(rects, box):
    import numpy as np
    l, t, r, b = box
    m = np.zeros((b - t, r - l), dtype=bool)
    for x0, y0, x1, y1 in rects.values():
        m[math.floor(y0) - t:math.ceil(y1) - t, math.floor(x0) - l:math.ceil(x1) - l] = True
    return m


def erode(mask, r):
    """The mask without its outer r-pixel band (a pixel stays when every pixel within r of it is in the mask)."""
    import numpy as np
    if r <= 0:
        return mask.copy()
    pad = np.pad(~mask, r, constant_values=True).astype(np.int32)
    s = np.pad(pad.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    k, (h, w) = 2 * r + 1, mask.shape
    win = s[k:k + h, k:k + w] - s[0:h, k:k + w] - s[k:k + h, 0:w] + s[0:h, 0:w]
    return (win == 0) & mask


def boxes(changed, at, cell=CELL, limit=MAX_BOXES):
    """[(pixels, [l, t, r, b])] of the changed pixels, grouped by touching grid cells, largest first."""
    import numpy as np
    h, w = changed.shape
    gh, gw = -(-h // cell), -(-w // cell)
    grid = np.zeros((gh * cell, gw * cell), dtype=bool)
    grid[:h, :w] = changed
    counts = grid.reshape(gh, cell, gw, cell).sum(axis=(1, 3))
    seen, out = np.zeros(counts.shape, dtype=bool), []
    for gy, gx in zip(*np.nonzero(counts)):
        if seen[gy, gx]:
            continue
        seen[gy, gx], stack, cells = True, [(gy, gx)], []
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for ny in (y - 1, y, y + 1):
                for nx in (x - 1, x, x + 1):
                    if 0 <= ny < gh and 0 <= nx < gw and counts[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        ys, xs = [c[0] for c in cells], [c[1] for c in cells]
        y0, x0 = int(min(ys)) * cell, int(min(xs)) * cell
        sub = changed[y0:(max(ys) + 1) * cell, x0:(max(xs) + 1) * cell]
        py, px = np.nonzero(sub)
        out.append((int(sum(counts[c] for c in cells)),
                    [at[0] + x0 + int(px.min()), at[1] + y0 + int(py.min()),
                     at[0] + x0 + int(px.max()) + 1, at[1] + y0 + int(py.max()) + 1]))
    out.sort(key=lambda e: -e[0])
    return out[:limit]


def cell_map(changed, cell=CELL):
    """Which grid cells hold a changed pixel, grown by one cell all round (JPEG blocks and motion spill over)."""
    import numpy as np
    h, w = changed.shape
    gh, gw = -(-h // cell), -(-w // cell)
    grid = np.zeros((gh * cell, gw * cell), dtype=bool)
    grid[:h, :w] = changed
    c = grid.reshape(gh, cell, gw, cell).any(axis=(1, 3))
    v = c.copy()
    v[1:] |= c[:-1]
    v[:-1] |= c[1:]
    out = v.copy()
    out[:, 1:] |= v[:, :-1]
    out[:, :-1] |= v[:, 1:]
    return out


def encode_cells(cells):
    return ["".join("#" if c else "." for c in row) for row in cells]


def decode_cells(rows, shape, cell=CELL):
    """The pixel mask of the noisy cells, or None when the rows don't fit the region's box; no rows: no noisy cell."""
    import numpy as np
    if not rows:
        return np.zeros(shape, dtype=bool)
    cells = np.array([[ch == "#" for ch in row] for row in rows], dtype=bool)
    if cells.shape != (-(-shape[0] // cell), -(-shape[1] // cell)):
        return None
    return np.repeat(np.repeat(cells, cell, axis=0), cell, axis=1)[:shape[0], :shape[1]]


def compare(a, b, rects, cfg, noisy=None):
    """Changed pixels inside the region, in its outer ring and in its box outside the rects; with the floor's noisy
    cells, also the inside changes where the floor's two shots agreed ("quiet")."""
    import numpy as np
    box = union_box(rects)
    mask = union_mask(rects, box)
    inner = erode(mask, cfg["ring"])
    ring, outside = mask & ~inner, ~mask
    d = np.abs(a - b).max(axis=2)
    changed = d > cfg["threshold"]
    res = {"inner": int((changed & inner).sum()), "ring": int((changed & ring).sum()),
           "outside": int((changed & outside).sum()), "max": int(d[inner].max()) if inner.any() else 0,
           "pixels": int(inner.sum()), "box": list(box), "boxes": boxes(changed & inner, box[:2]),
           "cells": cell_map(changed & inner)}
    if noisy is not None:
        res["quiet"] = int((changed & inner & ~noisy).sum())
        res["boxes"] = boxes(changed & inner & ~noisy, box[:2]) + [(n, r, "noisy") for n, r in
                                                                   boxes(changed & inner & noisy, box[:2])]
    return res


def verdict(res, noise, cfg):
    """(True / False / None, text)."""
    if not noise:
        return None, "no noise floor on file for this region (shotdiff.py noise REGION A B --save)"
    allowed = noise["inner"] * cfg["factor"] + cfg["slack"]
    quiet = res.get("quiet", res["inner"])
    ok = res["inner"] <= allowed and quiet <= cfg["slack"]
    text = ("%s (inside %d px changed, at most %d allowed; %d of them where the floor's two shots agreed, at most %d)"
            % ("within the noise floor" if ok else "CHANGED", res["inner"], allowed, quiet, cfg["slack"]))
    if noise.get("threshold") not in (None, cfg["threshold"]):
        text += "; the floor was taken at threshold %d, now %d: take it again" % (noise["threshold"],
                                                                                 cfg["threshold"])
    return ok, text


def report(name, res):
    l, t, r, b = res["box"]
    lines = ["region %s: box [%d, %d, %d, %d], %d px inside its outer ring" % (name, l, t, r, b, res["pixels"])]
    lines.append("changed (a channel off by more than the threshold): inside %d px (max delta %d), ring %d px, "
                 "outside the rects %d px" % (res["inner"], res["max"], res["ring"], res["outside"]))
    for entry in res["boxes"]:
        n, (bl, bt, br, bb) = entry[0], entry[1]
        lines.append("  changed box [%d, %d, %d, %d]: %d px%s" % (bl, bt, br, bb, n,
                                                                  ", where the floor's shots differed too"
                                                                  if len(entry) > 2 else ""))
    return lines


# ---------------------------------------------------------------------------------------------------- burst
def streaks(frames, threshold, minpx):
    """[(frame index, x of the streak in px from the strip's left, pixels)] for the frames that show it; the
    median of the frames is the bar without it."""
    import numpy as np
    stack = np.stack(frames).astype(np.int16)
    bg = np.median(stack, axis=0)
    found = []
    for i, f in enumerate(stack):
        m = np.abs(f - bg).max(axis=2) > threshold
        n = int(m.sum())
        if n >= minpx:
            cols = m.sum(axis=0)
            found.append((i, float((cols * np.arange(len(cols))).sum()) / n, n))
    return found


def burst_verdict(found, count, moves):
    """(True / False, text)."""
    where = ", ".join("frame %d x %.0f (%d px)" % (i + 1, x, n) for i, x, n in found)
    if not found:
        return False, "no streak in %d frames: the shimmer isn't running, or the burst missed it" % count
    if len(found) == 1:
        return False, "the streak shows in one frame of %d (%s): take another burst" % (count, where)
    xs = [x for _, x, _ in found]
    if max(xs) - min(xs) < moves:
        return False, "the streak shows in %d frames but stays put: %s" % (len(found), where)
    order = ""
    if all(found[k + 1][0] == found[k][0] + 1 and found[k + 1][1] > found[k][1] for k in range(len(found) - 1)):
        order = ", left to right"
    return True, "the streak moves%s: %s" % (order, where)


# ---------------------------------------------------------------------------------------------------- commands
def cmd_rects(cfg, a):
    reg = set_rects(cfg, a.region, a.lines)
    save_config(cfg, a.config)
    l, t, r, b = union_box(reg["rects"])
    print("region %s: %s; union [%d, %d, %d, %d]%s" % (
        a.region, ", ".join(sorted(reg["rects"])), l, t, r, b,
        "; hidden, left out: " + ", ".join(reg["hidden"]) if reg["hidden"] else ""))
    return 0


def cmd_compare(cfg, a, noise_mode):
    reg = region(cfg, a.region)
    labels = (a.a, a.b)
    x, y = pair(load(a.a), load(a.b), cfg, reg["rects"], parse_at(a.at), labels)
    noisy = None
    if not noise_mode and reg.get("noise"):
        noisy = decode_cells(reg["noise"].get("cells", []), x.shape[:2])
        if noisy is None:
            raise Refused("region %s's noise floor was taken on other rects: take it again" % a.region)
    res = compare(x, y, reg["rects"], cfg, noisy)
    for line in report(a.region, res):
        print(line)
    if noise_mode:
        floor = {k: res[k] for k in ("inner", "ring", "outside", "max")}
        floor["threshold"] = cfg["threshold"]
        floor["cells"] = encode_cells(res["cells"]) if res["inner"] > cfg["slack"] else []  # the slack covers fewer
        print("noise floor: inside %d px, ring %d px, max delta %d" % (res["inner"], res["ring"], res["max"]))
        if a.save:
            reg["noise"] = floor
            save_config(cfg, a.config)
            print("saved to tools/shotdiff.json")
        return 0
    ok, text = verdict(res, reg.get("noise"), cfg)
    print("verdict: " + text)
    return 2 if ok is None else (0 if ok else 1)


def cmd_burst(cfg, a):
    frames = [load(f) for f in a.frames]
    if len(frames) < 3:
        raise Refused("a burst needs at least 3 frames (16 over the 5.4 s cycle)")
    for f, img in zip(a.frames[1:], frames[1:]):
        if img.shape != frames[0].shape:
            raise Refused("%s is %dx%d, %s is %dx%d: a burst's frames must match"
                          % (a.frames[0], frames[0].shape[1], frames[0].shape[0], f, img.shape[1], img.shape[0]))
    if not a.whole:
        reg_name, _, obj = a.rect.partition(".")
        rects = region(cfg, reg_name)["rects"]
        if obj not in rects:
            raise Refused("region %s has no rect %r" % (reg_name, obj))
        one = {obj: rects[obj]}
        o = origin(frames[0], cfg, parse_at(a.at), a.frames[0])
        frames = [cut(img, o, one, f) for f, img in zip(a.frames, frames)]
    b = cfg["burst"]
    ok, text = burst_verdict(streaks(frames, b["threshold"], b["minpx"]), len(frames), b["moves"])
    print(text)
    return 0 if ok else 1


def cmd_show(cfg, a):
    print("screen %dx%d; threshold %d, ring %d px, floor x%g + %d; burst threshold %d, at least %d px, moves %d px"
          % (cfg["screen"][0], cfg["screen"][1], cfg["threshold"], cfg["ring"], cfg["factor"], cfg["slack"],
             cfg["burst"]["threshold"], cfg["burst"]["minpx"], cfg["burst"]["moves"]))
    for name, reg in cfg["regions"].items():
        if not reg.get("rects"):
            print("%s: not measured" % name)
            continue
        l, t, r, b = union_box(reg["rects"])
        print("%s: union [%d, %d, %d, %d]; %s" % (name, l, t, r, b, "; ".join(
            "%s [%s]" % (k, ", ".join("%g" % v for v in rect)) for k, rect in sorted(reg["rects"].items()))))
        if reg.get("hidden"):
            print("  hidden, left out: " + ", ".join(reg["hidden"]))
        n = reg.get("noise")
        print("  noise floor: " + ("inside %d px, ring %d px, max delta %d" % (n["inner"], n["ring"], n["max"])
                                   if n else "none"))
    return 0


# ---------------------------------------------------------------------------------------------------- self-test
def self_test():
    import io
    import numpy as np
    from PIL import Image
    rng = np.random.default_rng(20261209)
    fails, n = [], [0]

    def check(cond, what):
        n[0] += 1
        if not cond:
            fails.append(what)

    def jpeg(a, quality=90):
        buf = io.BytesIO()
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(buf, "JPEG", quality=quality)
        return np.asarray(Image.open(io.BytesIO(buf.getvalue())).convert("RGB"), dtype=np.int16)

    def refused(fn, what, needle):
        try:
            fn()
        except Refused as e:
            check(needle in str(e), "%s: refused, but the message lacks %r: %s" % (what, needle, e))
            return
        check(False, what + ": not refused")

    cfg = {"screen": [400, 300], "ring": 8, "threshold": 16, "factor": 2, "slack": 50,
           "burst": {"threshold": 24, "minpx": 40, "moves": 3},
           "regions": {"open": {"rects": {}, "hidden": [], "noise": None}}}
    # Rects from probe lines: the hidden object is kept apart; bad lines are refused.
    reg = set_rects(cfg, "open", ["window true 100.4 60.2 300.6 240.9", "shadow true 70 30 312 269.5",
                                  "tab true 300.6 80 320 140", "drawer hidden 300 70 380 200"])
    rects = reg["rects"]
    check(sorted(rects) == ["shadow", "tab", "window"] and reg["hidden"] == ["drawer"],
          "rects: the hidden object is left out")
    check(union_box(rects) == (70, 30, 320, 270), "rects: the union rounds outward")
    refused(lambda: parse_line("window true 10 20 5 30"), "a rect with left past right", "left must be under")
    refused(lambda: parse_line("window 10 20"), "a short line", "not a probe line")
    refused(lambda: region({"regions": {"open": {"rects": {}}}}, "open"), "an unmeasured region", "no rects yet")
    refused(lambda: region({"regions": {}}, "open"), "a region nobody measured", "unknown region")

    # Erosion: a 20x20 square loses a 3-pixel band.
    sq = np.zeros((30, 30), dtype=bool)
    sq[5:25, 5:25] = True
    e = erode(sq, 3)
    check(int(e.sum()) == 14 * 14 and e[8, 8] and not e[7, 8], "erode: a 3-pixel band off a 20-pixel square")

    # A screen: a textured window and its tab; the world behind moves between shots and shows through the shadow
    # (the band between the shadow's edge and the window's).
    def screen(world_seed, block=None, edge=False):
        img = np.random.default_rng(world_seed).integers(0, 255, (300, 400, 3))
        yy, xx = np.mgrid[0:300, 0:400]
        tex = np.stack([(xx * 3 + yy) % 200, (yy * 2) % 180, (xx + 2 * yy) % 160], axis=2)
        img[60:241, 100:301] = tex[60:241, 100:301]
        img[80:140, 300:320] = (180, 140, 60)
        if block:
            x, y = block
            img[y:y + 30, x:x + 30] = 255 - img[y:y + 30, x:x + 30]
        if edge:
            img[31, 120:280] = 255 - img[31, 120:280]
        return jpeg(img)

    def against(a, c, at=None):
        x, y = pair(a, c, cfg, rects, at, ("A", "C"))
        return compare(x, y, rects, cfg, decode_cells(reg["noise"]["cells"], x.shape[:2]))

    a, b = screen(1), screen(2)
    noise = compare(*pair(a, b, cfg, rects, None, ("A", "B")), rects, cfg)
    check(noise["inner"] > 1000, "noise pair: the world moving behind the shadow counts inside (%d)" % noise["inner"])
    check(noise["outside"] > 0, "noise pair: changes outside the rects are counted apart")
    reg["noise"] = {"inner": noise["inner"], "ring": noise["ring"], "outside": noise["outside"],
                    "max": noise["max"], "threshold": 16, "cells": encode_cells(noise["cells"])}
    same = against(a, screen(3))
    ok, text = verdict(same, reg["noise"], cfg)
    check(ok is True and "within the noise floor" in text, "the same window over another world: " + text)
    moved = against(a, screen(3, block=(180, 120)))
    ok, text = verdict(moved, reg["noise"], cfg)
    check(ok is False and "CHANGED" in text and moved["quiet"] > 500,
          "a 30-pixel block inside the window, where the floor's shots agreed: " + text)
    top = moved["boxes"][0] if moved["boxes"] else None
    check(top is not None and len(top) == 2 and top[1][0] <= 182 and top[1][1] <= 122 and 208 <= top[1][2] <= 230
          and 148 <= top[1][3] <= 170, "the first box is the block: %s" % (top,))
    check(any(len(e) > 2 for e in moved["boxes"]), "the world's changes are boxed apart, as noisy")
    edge = against(a, screen(1, edge=True))
    ok, text = verdict(edge, reg["noise"], cfg)
    check(edge["ring"] > 100 and edge["inner"] == 0 and ok is True,
          "a change on the region's outer edge counts in the ring, apart: ring %d, %s" % (edge["ring"], text))
    check(verdict(same, None, cfg)[0] is None, "no floor on file: no verdict")
    check(decode_cells(reg["noise"]["cells"], (10, 10)) is None, "a floor taken on other rects doesn't fit")
    check(not decode_cells([], (10, 20)).any() and decode_cells([], (10, 20)).shape == (10, 20),
          "a floor under the slack keeps no cells: none is noisy")

    # Crops: one holding every rect gives the same numbers; one that misses the tab, or a mismatch, is refused.
    c = screen(3, block=(180, 120))
    crop = against(a[20:280, 60:330], c[20:280, 60:330], (60, 20))
    check((crop["inner"], crop["quiet"], crop["boxes"]) == (moved["inner"], moved["quiet"], moved["boxes"]),
          "a crop with --at: the same numbers")
    refused(lambda: pair(a[20:280, 60:315], c[20:280, 60:315], cfg, rects, (60, 20), ("A", "C")),
            "a crop that misses the tab", "doesn't contain tab")
    refused(lambda: pair(a[20:280, 60:330], c[20:280, 60:330], cfg, rects, None, ("A", "C")),
            "a crop without --at", "a crop needs --at")
    refused(lambda: pair(a, c[20:280, 60:330], cfg, rects, None, ("A", "C")), "shots of two sizes", "must match")
    refused(lambda: parse_at("90;50"), "--at without a comma", "--at takes")
    refused(lambda: pair(a, c, cfg, rects, (5, 5), ("A", "C")), "a full shot given --at", "runs past")

    # Burst: 16 frames of a blue bar; the streak in two successive frames moves left to right.
    def strip(x=None):
        img = np.zeros((20, 300, 3), dtype=np.int16)
        img[:, :, 2] = 120 + np.arange(300) // 6
        img[:, :, 1] = 40
        if x is not None:
            img[3:17, x:x + 16] = (230, 240, 255)
        return jpeg(img)

    frames = [strip(60 if i == 6 else 130 if i == 7 else None) for i in range(16)]
    ok, text = burst_verdict(streaks(frames, 24, 40), 16, 3)
    check(ok and "left to right" in text and "frame 7" in text and "frame 8" in text, "burst, moving: " + text)
    ok, text = burst_verdict(streaks([strip() for _ in range(16)], 24, 40), 16, 3)
    check(not ok and "no streak" in text, "burst, none: " + text)
    ok, text = burst_verdict(streaks([strip(90 if i == 3 else None) for i in range(16)], 24, 40), 16, 3)
    check(not ok and "one frame" in text, "burst, caught once: " + text)
    ok, text = burst_verdict(streaks([strip(90 if i in (3, 9) else None) for i in range(16)], 24, 40), 16, 3)
    check(not ok and "stays put" in text, "burst, stuck: " + text)

    for f in fails:
        print("FAIL shotdiff self-test: " + f)
    print("shotdiff self-test: %d checks, %d failed" % (n[0], len(fails)))
    return 1 if fails else 0


# ---------------------------------------------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description="The in-game pixel check (docs/probes.md).")
    ap.add_argument("--self-test", action="store_true", help="check every rule on synthetic images")
    ap.add_argument("--config", type=Path, default=CONFIG, help=argparse.SUPPRESS)
    sub = ap.add_subparsers(dest="cmd")
    p = sub.add_parser("rects", help="record a region's rects from the probe lines")
    p.add_argument("region")
    p.add_argument("lines", nargs="+")
    for name, first, second in (("noise", "a", "b"), ("diff", "a", "b")):
        p = sub.add_parser(name, help="the noise floor of two old shots" if name == "noise" else
                           "compare a before and an after shot")
        p.add_argument("region")
        p.add_argument(first, metavar="A" if name == "noise" else "BEFORE")
        p.add_argument(second, metavar="B" if name == "noise" else "AFTER")
        p.add_argument("--at", help="X,Y: the crop's top-left in screen pixels")
        if name == "noise":
            p.add_argument("--save", action="store_true", help="write the floor to tools/shotdiff.json")
    p = sub.add_parser("burst", help="the shimmer's streak moves over a burst of frames")
    p.add_argument("frames", nargs="+")
    p.add_argument("--whole", action="store_true", help="the frames are already the XP strip")
    p.add_argument("--rect", default="open.xp", help="REGION.NAME of the strip (default open.xp)")
    p.add_argument("--at", help="X,Y: the frames' top-left in screen pixels, when they are crops")
    sub.add_parser("show", help="what tools/shotdiff.json holds")
    a = ap.parse_args()
    try:
        import numpy  # noqa: F401
        import PIL  # noqa: F401
    except ImportError:
        print("shotdiff: needs numpy and Pillow (pip install numpy pillow)")
        return NO_DEPS
    if a.self_test:
        return self_test()
    if not a.cmd:
        ap.print_help()
        return 2
    cfg = load_config(a.config)
    try:
        if a.cmd == "rects":
            return cmd_rects(cfg, a)
        if a.cmd in ("noise", "diff"):
            return cmd_compare(cfg, a, a.cmd == "noise")
        if a.cmd == "burst":
            return cmd_burst(cfg, a)
        return cmd_show(cfg, a)
    except Refused as e:
        print("shotdiff: refused: %s" % e)
        return 2


if __name__ == "__main__":
    sys.exit(main())
