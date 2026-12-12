"""Bake a theme's rails for the game (THEMES-PLAN.md 8.1) and write the Lua geometry table, Core/ThemeGeom.lua.

The window is a fixed size, so each rail is one texture rather than tiles and fades in Lua (tiles at fractional
pixels show seams). For Full and Trimmed, assemble.py's own rail code (rail_pair, with the meeting points T0 chose,
from geom-*.json) renders the rails and the corners, no boss, at 3.6 px per unit (2x on screen, like the other
TGAs). Each rail's box runs from 2 units under one corner to 2 units under the other: the corner, drawn over it in
game, has the same pixels there, so the join can't open. Across, the box is the rail's own pixels. The left rail is
baked; the right one is it mirrored (as T0 built it). Then each cut is resampled (premultiplied Lanczos) to the
nearest power of two in log scale, at most 2048, and written as Media/Themes/<theme>/rail_<side>_<detail>.tga.

    python tools/themes/bake.py            bake, write the TGAs, <art>/bake.json and Core/ThemeGeom.lua
    python tools/themes/bake.py --check    bake in memory and compare with the files on disk, byte for byte
    python tools/themes/bake.py --compare  compose the runtime textures as the game draws them (1.8 px per unit)
                                           and diff them against T0's assembled frame; join crops in work/out/
                                           (and the wide frame against assemble.py's own wide frame: wide-<detail>.png)

The wide frame (build 2, 12 Dec 2026): while the chain pane is open the window is DX units wider, its right side moved
out. The right corners and rail move by DX; the plaque, crest and boss by DX / 2 (they stay centred); the top and
bottom rails are baked again across the wider span (the right band moved out, the halves meeting at 418 + DX / 2,
under the moved plaque and boss) as rail_<side>_wide_<detail>.tga. Core/ThemeGeom.lua gets each detail's `wide`
table: the pieces that change.
"""
import json, os, sys
import numpy as np

MODE = sys.argv[1] if len(sys.argv) > 1 else ""
BAKE_P = 3.6
import common
if MODE != "--compare":
    common.P = BAKE_P  # before assemble copies it
import assemble as A
from common import ART, MEDIA, ROOT, work, rs, load, to_img, Canvas, flip_h

OVER = 2.0  # units each rail reaches under its corners
CENTRE = 421.0  # the frame's mirror axis (u): right = 842 - left
DETAILS = (("full", 1.0), ("trimmed", 0.85))
RAILS = (  # key, first corner and side, second corner and side, texture (the right rail = the left mirrored)
    ("rail_top", ("tl", "top"), ("tr", "top"), "rail_top"),
    ("rail_bottom", ("bl", "bottom"), ("br", "bottom"), "rail_bottom"),
    ("rail_left", ("tl", "left"), ("bl", "left"), "rail_side"),
)
# Pieces drawn as they are, their boxes from geom-*.json: key, geometry key, texture, mirrored
PIECES = (
    ("corner_tl", "corner_tl", "corner_tl", False),
    ("corner_tr", "corner_tr", "corner_tr", False),
    ("corner_bl", "corner_bl", "corner_bl", False),
    ("corner_br", "corner_br", "corner_bl", True),
    ("bottom_boss", "rail_bottom_boss", "bottom_boss", False),
    ("title_plaque", "plaque", "title_plaque", False),
    ("title_crest", "crest", "title_crest", False),
)
ORDER = ("rail_top", "rail_bottom", "rail_left", "rail_right", "bottom_boss", "corner_tl", "corner_tr", "corner_bl",
         "corner_br", "title_plaque", "title_crest")  # draw order, as the mock: rails, boss, corners, plaque, crest
DX = 258.0  # the wide window (Layout win.wide - win.w): the right side moves out this far
WIDE_RAILS = RAILS[:2]  # re-baked across the wider span; the left rail doesn't change, the right one moves
MOVE = {"rail_right": DX, "corner_tr": DX, "corner_br": DX, "bottom_boss": DX / 2, "title_plaque": DX / 2,
        "title_crest": DX / 2}  # the wide table's other pieces: the shut box moved along u


def geom(detail):
    return json.load(open(ART / ("geom-%s.json" % detail)))


def pot(n):
    e = int(round(np.log2(max(n, 1))))
    return int(min(2048, max(16, 2 ** e)))


def fits(k):
    """Each corner's (sprite, sx, sy, u0, v0), exactly as assemble.frame() places them."""
    def b(lo, hi, inner_hi):
        return (hi - (hi - lo) * k, hi) if inner_hi else (lo, lo + (hi - lo) * k)
    bands = b(*A.TOP, True), b(*A.LEFT, True), b(*A.RIGHT, False), b(*A.BOT, False)
    out = {}
    for n in ("tl", "tr", "bl", "br"):
        a, sx, sy, ax, ay, u, v = A.corner_fit(n, bands)
        out[n] = (a, sx, sy, u - ax * sx, v - ay * sy)
    return out


def bake(detail, k, dx=0.0):
    """{rail key: (cut RGBA float, unit box [u, v, w, h])} for one detail level; dx > 0: the wide frame's top and
    bottom rails (the right band moved out by dx)."""
    P = common.P
    g = geom(detail)
    right = A.RIGHT
    A.RIGHT = (right[0] + dx, right[1] + dx)
    try:
        fit = fits(k)
    finally:
        A.RIGHT = right
    W, H = int(common.X(880 + dx)) + 8, int(common.Y(600)) + 8
    cv = Canvas(W, H)
    spans = {}
    rails = WIDE_RAILS if dx else RAILS
    fresh = {}
    for key, (n1, s1), (n2, s2), _ in rails:
        rc = Canvas(W, H)
        A.rail_pair(rc, fresh, key, fit[n1] + (A.CUTS[n1][s1],), fit[n2] + (A.CUTS[n2][s2],), g[key]["meet"] + dx / 2)
        on = rc.a[..., 3] > 8  # lines with at least 3 such pixels, so stray specks don't widen the box (export.edge)
        ys = np.nonzero(on.sum(axis=1) >= 3)[0]
        xs = np.nonzero(on.sum(axis=0) >= 3)[0]
        cuts = sorted(h["cut"] for h in (fresh if dx else g)[key]["halves"])
        spans[key] = (cuts, int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1)
        cv.put(rc.a, 0, 0)
        del rc
    check = {}
    for n, (a, sx, sy, u0, v0) in fit.items():
        A.put_cut(cv, a, A.CUTS[n], sx, sy, u0, v0, check, "corner_" + n)
        got, want = check["corner_" + n], list(g["corner_" + n])
        if n in ("tr", "br"):
            want[0] += dx
        assert max(abs(p - q) for p, q in zip(got, want)) < 0.02, ("corner %s moved" % n, got, want)
    out = {}
    if not dx:
        # the frame's right edge beside the closed drawer's tab (v 82-206: Layout drawer.y + tab.y, + tab.h): T1's
        # tab moved out to it (THEMES-PLAN.md 8.3); kept in the table, unused since build 2 took the tab away
        rows = cv.a[int(common.Y(82)):int(np.ceil(common.Y(206))), :, 3] > 128
        cols = np.nonzero(rows.sum(axis=0) > 0)[0]
        out["_tabEdge"] = round(float((cols.max() + 1 - 100.2) / P), 2)
    for key, _, _, _ in rails:
        (c0, c1), x0, x1, y0, y1 = spans[key]
        if key == "rail_left":  # along v
            y0, y1 = int(np.floor(common.Y(c0 - OVER))), int(np.ceil(common.Y(c1 + OVER)))
        else:
            x0, x1 = int(np.floor(common.X(c0 - OVER))), int(np.ceil(common.X(c1 + OVER)))
        cut = cv.a[y0:y1, x0:x1].copy()
        box = [(x0 - 100.2) / P, (y0 - 55.6) / P, (x1 - x0) / P, (y1 - y0) / P]
        out[key] = (cut, [round(float(v), 3) for v in box])
    return out


def tga_bytes(a):
    import struct
    h, w = a.shape[:2]
    px = np.clip(np.round(a), 0, 255).astype(np.uint8)
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    return head + px[::-1, :, [2, 1, 0, 3]].tobytes()


def bleed(a):
    from export import bleed as b
    return b(a)


def runtime(cut):
    """The cut as the game gets it: resampled to a power of two, alpha snapped as export.py does."""
    h, w = cut.shape[:2]
    tw, th = pot(w), pot(h)
    r = rs(cut, tw, th)
    r[..., 3] = np.where(r[..., 3] >= 240, 255, r[..., 3])
    r[r[..., 3] < 1] = 0
    return bleed(r), (tw, th)


def lua_box(b):
    return "{ %s }" % ", ".join(("%.3f" % v).rstrip("0").rstrip(".") for v in b)


def write_lua(themes):
    """Core/ThemeGeom.lua from every theme folder that has a bake.json."""
    lines = [
        "-- Clean Quest Log: each painted theme's pieces and their boxes in window units (THEMES-PLAN.md 8.1), per detail",
        "-- level. GENERATED by tools/themes/bake.py from tools/art-src/themes/<theme>/geom-*.json and bake.json: do not",
        "-- edit by hand; rerun the script. Each piece: tex (a file in Media/Themes/<theme>/, no extension), box",
        "-- { u, v, w, h } (window units, v downwards, as Layout), mirror (drawn flipped left to right). `order` is the",
        "-- draw order (rails, boss, corners, plaque, crest).",
        "local _, ns = ...",
        "",
        "-" * 120,
        "-- The table: theme -> order, and per detail level its tabEdge and pieces",
        "-" * 120,
        "ns.THEME_GEOM = {",
    ]
    for theme, data in sorted(themes.items()):
        lines.append("\t%s = {" % theme)
        lines.append("\t\torder = { %s }," % ", ".join('"%s"' % k for k in ORDER))
        for detail, _ in DETAILS:
            lines.append("\t\t%s = {" % detail)
            lines.append("\t\t\ttabEdge = %s, -- the frame's right edge beside T1's closed drawer tab (u; unused since build 2)" % data[detail]["_tabEdge"])
            for key in ORDER:
                p = data[detail][key]
                lines.append('\t\t\t%s = { tex = "%s", box = %s%s },' % (key, p["tex"], lua_box(p["box"]),
                                                                       ", mirror = true" if p["mirror"] else ""))
            wide = data[detail].get("wide")
            if wide:
                lines.append("\t\t\twide = { -- the window %g units wider (the chain pane open): the pieces that change" % DX)
                for key in ORDER:
                    if key in wide:
                        p = wide[key]
                        lines.append('\t\t\t\t%s = { tex = "%s", box = %s%s },' % (key, p["tex"], lua_box(p["box"]),
                                                                                 ", mirror = true" if p["mirror"] else ""))
                lines.append("\t\t\t},")
            lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def table(baked_boxes):
    """{detail: {key: {tex, box, mirror}}} for this theme."""
    out = {}
    for detail, _ in DETAILS:
        g = geom(detail)
        t = {}
        for key, gk, tex, mir in PIECES:
            t[key] = {"tex": tex, "box": [round(v, 3) for v in g[gk][:4]], "mirror": mir}
        for key, _, _, tex in RAILS:
            t[key] = {"tex": "%s_%s" % (tex, detail), "box": baked_boxes[detail][key], "mirror": False}
        u, v, w, h = baked_boxes[detail]["rail_left"]
        t["rail_right"] = {"tex": "rail_side_%s" % detail, "box": [round(2 * CENTRE - u - w, 3), v, w, h], "mirror": True}
        t["_tabEdge"] = baked_boxes[detail]["_tabEdge"]
        wide = {}
        for key, _, _, tex in WIDE_RAILS:
            wide[key] = {"tex": "%s_wide_%s" % (tex, detail), "box": baked_boxes[detail]["wide"][key], "mirror": False}
        for key, d in MOVE.items():
            p = t[key]
            wide[key] = {"tex": p["tex"], "box": [round(p["box"][0] + d, 3)] + p["box"][1:], "mirror": p["mirror"]}
        t["wide"] = wide
        out[detail] = t
    return out


def all_themes(this_theme, this_table):
    themes = {}
    root = ART.parent
    for d in sorted(os.listdir(root)):
        bj = root / d / "bake.json"
        if d == this_theme:
            themes[d] = this_table
        elif bj.exists():
            themes[d] = json.load(open(bj))["table"]
    return themes


def main_bake(check):
    files, boxes, sizes = {}, {}, {}
    for detail, k in DETAILS:
        baked = bake(detail, k)
        boxes[detail] = {"_tabEdge": baked.pop("_tabEdge")}
        for key, (cut, box) in baked.items():
            tex = dict((r[0], r[3]) for r in RAILS)[key]
            arr, size = runtime(cut)
            files["%s_%s.tga" % (tex, detail)] = tga_bytes(arr)
            boxes[detail][key] = box
            sizes["%s_%s" % (tex, detail)] = {"tga_px": list(size), "cut_px": [cut.shape[1], cut.shape[0]], "box": box}
            print("%-22s cut %4dx%-4d -> tga %4dx%-4d  box %s" % ("%s_%s" % (tex, detail), cut.shape[1], cut.shape[0],
                                                               size[0], size[1], box))
        boxes[detail]["wide"] = {}
        for key, (cut, box) in bake(detail, k, DX).items():
            tex = "%s_wide_%s" % (dict((r[0], r[3]) for r in RAILS)[key], detail)
            arr, size = runtime(cut)
            files[tex + ".tga"] = tga_bytes(arr)
            boxes[detail]["wide"][key] = box
            sizes[tex] = {"tga_px": list(size), "cut_px": [cut.shape[1], cut.shape[0]], "box": box}
            print("%-22s cut %4dx%-4d -> tga %4dx%-4d  box %s" % (tex, cut.shape[1], cut.shape[0], size[0], size[1], box))
    tab = table(boxes)
    lua = write_lua(all_themes(common.THEME, tab))
    bj = json.dumps({"note": "bake.py: each baked rail's crop (cut_px at 3.6 px per unit), its TGA and its box in "
                     "window units; table = what Core/ThemeGeom.lua holds for this theme", "rails": sizes,
                     "table": tab}, indent=1)
    targets = {str(MEDIA / n): b for n, b in files.items()}
    targets[str(ART / "bake.json")] = bj.encode("utf-8")
    targets[str(ROOT / "Core" / "ThemeGeom.lua")] = lua.encode("utf-8")
    bad = 0
    for path, data in targets.items():
        if check:
            same = os.path.exists(path) and open(path, "rb").read() == data
            bad += not same
            print("%-6s %s" % ("same" if same else "DIFFER", os.path.relpath(path, ROOT)))
        else:
            open(path, "wb").write(data)
    if check:
        print("bake --check: %s" % ("all same" if not bad else "%d differ" % bad))
        sys.exit(1 if bad else 0)


# ------------------------------------------------------------------------------------------------ --compare
def place_exact(cv, a, u, v, w, h):
    """Draw texture a into box (u, v, w, h) as the GPU does: each canvas pixel centre sampled bilinearly from the
    texture at its exact (sub-pixel) place, premultiplied, then composited (no whole-pixel snapping)."""
    from PIL import Image
    P = common.P
    x0, y0 = int(np.floor(common.X(u))), int(np.floor(common.Y(v)))
    x1, y1 = int(np.ceil(common.X(u + w))), int(np.ceil(common.Y(v + h)))
    th, tw = a.shape[:2]
    sx, sy = tw / (w * P), th / (h * P)  # texture px per canvas px
    ox, oy = (x0 - common.X(u)) * sx, (y0 - common.Y(v)) * sy
    al = a[..., 3:4] / 255.0
    pm = np.concatenate([a[..., :3] * al, a[..., 3:4]], axis=2)
    pad = np.zeros((th + 2, tw + 2, 4), np.float32)  # a transparent border: CLAMP to edge of nothing
    pad[1:-1, 1:-1] = pm
    chans = []
    for c in range(4):
        im = Image.fromarray(pad[..., c].astype(np.float32), mode="F")
        # output pixel (i, j) centre -> source (ox + (i + .5) sx - .5 + 1, ...) in the padded image (PIL's affine maps
        # output coords to input coords, pixel centres at +0.5 on both)
        im = im.transform((x1 - x0, y1 - y0), Image.AFFINE, (sx, 0, ox + 1, 0, sy, oy + 1), resample=Image.BILINEAR)
        chans.append(np.asarray(im))
    r = np.dstack(chans)
    alpha = np.clip(r[..., 3:4], 0, 255)
    rgb = np.where(alpha > 1e-3, r[..., :3] / np.maximum(alpha / 255.0, 1e-3), 0)
    cv.put(np.concatenate([np.clip(rgb, 0, 255), alpha], axis=2), x0, y0)


def ref_wide(k):
    """The wide frame assembled independently, by assemble.py's own frame, plaque and crest: the right band moved out
    by DX, the top and bottom halves meeting DX / 2 further right, the plaque, crest and boss DX / 2 right."""
    ref = Canvas(int(common.X(880 + DX)) + 8, A.H)
    g = {}
    right, rail_pair, put_xy = A.RIGHT, A.rail_pair, A.put_xy

    def pair(cv, geom, key, a, b, meet=None):
        if key in ("rail_top", "rail_bottom") and meet is not None:
            meet = meet + DX / 2
        return rail_pair(cv, geom, key, a, b, meet)

    def put(cv, a, sx, sy, ax, ay, u, v, geom, key, k=1.0, pivot=None):
        if key in ("plaque", "crest", "rail_bottom_boss"):
            u = u + DX / 2
        return put_xy(cv, a, sx, sy, ax, ay, u, v, geom, key, k, pivot)

    A.RIGHT, A.rail_pair, A.put_xy = (right[0] + DX, right[1] + DX), pair, put
    try:
        A.frame(ref, g, k)
        A.plaque(ref, g, None, k)
        A.crest(ref, g, k)
    finally:
        A.RIGHT, A.rail_pair, A.put_xy = right, rail_pair, put_xy
    return ref


def main_compare():
    """Runtime composite (the TGAs placed as the game places them) against T0's assembled frame, both at 1.8 px/u."""
    from PIL import Image
    P = common.P
    tab = json.load(open(ART / "bake.json"))["table"]
    report = []
    for detail, k in DETAILS:
        ref = Canvas(A.W, A.H)
        g = {}
        A.frame(ref, g, k)
        A.plaque(ref, g, None, k)
        A.crest(ref, g, k)
        run = Canvas(A.W, A.H)
        t = tab[detail]
        for key in ORDER:
            p = t[key]
            a = load(MEDIA / (p["tex"] + ".tga"))
            if p["mirror"]:
                a = flip_h(a)
            place_exact(run, a, *p["box"])
        # the wide frame (build 2), composed only (no reference): checked by eye, joins zoomed from the PNG
        wide = Canvas(int(common.X(880 + DX)) + 8, A.H)
        for key in ORDER:
            p = t["wide"].get(key, t[key])
            a = load(MEDIA / (p["tex"] + ".tga"))
            if p["mirror"]:
                a = flip_h(a)
            place_exact(wide, a, *p["box"])
        to_img(wide.a).save(work("out", "wide-%s.png" % detail))
        wref = ref_wide(k)
        pmw = lambda z: np.concatenate([z[..., :3] * z[..., 3:4] / 255.0, z[..., 3:4]], axis=-1)
        dw = np.abs(pmw(wref.a) - pmw(wide.a)).max(axis=2)
        report.append("%s wide: max %.0f, mean %.3f, px over 24: %d, over 64: %d" % (
            detail, dw.max(), dw.mean(), (dw > 24).sum(), (dw > 64).sum()))
        to_img(np.dstack([np.clip(dw * 4, 0, 255)] * 3 + [np.full(dw.shape, 255.0)])).save(
            work("out", "diff-wide-%s.png" % detail))
        pm = lambda z: np.concatenate([z[..., :3] * z[..., 3:4] / 255.0, z[..., 3:4]], axis=-1)
        d = np.abs(pm(ref.a) - pm(run.a)).max(axis=2)
        report.append("%s: max %.0f, mean %.3f, px over 24: %d, over 64: %d" % (
            detail, d.max(), d.mean(), (d > 24).sum(), (d > 64).sum()))
        # joins: each corner's cut on each rail, both sides, and the side meets
        gj = geom(detail)
        spots = []
        for key in ("rail_top", "rail_bottom", "rail_left", "rail_right"):
            for half in gj[key]["halves"]:
                c, across = half["cut"], half["across"]
                if key in ("rail_left", "rail_right"):
                    x = gj[key]["halves"][0]["across"] if key == "rail_left" else 842 - gj["rail_left"]["halves"][0]["across"] - 30
                    spots.append((key, x - 4, c - 18, x + 34, c + 18))
                else:
                    y = gj["corner_tl"][1] if key == "rail_top" else gj["corner_bl"][1] + gj["corner_bl"][3] - 50
                    spots.append((key, c - 20, y + (20 if key == "rail_top" else 0), c + 20, y + (60 if key == "rail_top" else 50)))
        tiles = []
        for name, u0, v0, u1, v1 in spots:
            box = (int(common.X(u0)), int(common.Y(v0)), int(common.X(u1)), int(common.Y(v1)))
            pair = [to_img(z.a).crop(box) for z in (ref, run)]
            wpx, hpx = pair[0].size
            im = Image.new("RGBA", (wpx * 2 + 4, hpx), (255, 255, 255, 255))
            for i, p in enumerate(pair):
                bg = Image.new("RGBA", p.size, (40, 40, 40, 255))
                bg.alpha_composite(p)
                im.paste(bg, (i * (wpx + 4), 0))
            tiles.append(im.resize((im.size[0] * 4, im.size[1] * 4), Image.NEAREST))
        sheet_w = max(t_.size[0] for t_ in tiles)
        sheet = Image.new("RGBA", (sheet_w, sum(t_.size[1] + 8 for t_ in tiles)), (255, 255, 255, 255))
        y = 0
        for t_ in tiles:
            sheet.paste(t_, (0, y))
            y += t_.size[1] + 8
        sheet.save(work("out", "joins-%s.png" % detail))
        dimg = to_img(np.dstack([np.clip(d * 4, 0, 255)] * 3 + [np.full(d.shape, 255.0)]))
        dimg.save(work("out", "diff-%s.png" % detail))
    print("\n".join(report))
    print("join sheets and diff maps:", work("out", ""))


if __name__ == "__main__":
    if MODE == "--compare":
        main_compare()
    else:
        main_bake(MODE == "--check")
