"""Export a theme's set (from assemble.py's geometry): masters (PNG at Codex's resolution, cut and cropped as the
game draws them) to tools/art-src/themes/<theme>/, runtime TGAs to Media/Themes/<theme>/ (32-bit,
straight alpha, bottom-up, power-of-two canvas filled edge to edge at about 2x the on-screen size of Full), and
manifest.json beside the masters: every texture's source, sizes and its place in window units (Full)."""
import json, os, struct
import numpy as np
from PIL import Image
from common import load, rs, P, ART, MEDIA, work
import assemble as A

SRC = str(ART)  # the masters sit at the top of the theme's art folder
MEDIA = str(MEDIA)
G = json.load(open(work("out", "geom-full.json")))
C = json.load(open(ART / "choice.json"))


def section(piece, rows=None, cols=None):
    a = A.piece(piece)
    if rows: a = a[rows[0]:rows[1]]
    if cols: a = a[:, cols[0]:cols[1]]
    ys, xs = np.nonzero(a[..., 3] > 8)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def boss():
    rb = A.piece("rail_bottom")
    al = rb[..., 3]
    cnt = (al > 128).sum(axis=0)
    cols = np.nonzero(cnt > np.median(cnt) + 3)[0]
    a = rb[:, cols.min() - 20:cols.max() + 20].copy()
    f = 30
    ramp = np.ones(a.shape[1]); ramp[:f] = np.linspace(0, 1, f); ramp[-f:] = np.linspace(1, 0, f)
    a[..., 3] *= ramp[None, :]
    return a


def xp_cap():
    a = A.piece("xp")
    al = a[..., 3]
    e = np.nonzero(np.diff((al[:, 900] > 128).astype(int)))[0]
    row = al[(e[1] + e[2]) // 2 + 1] > 128
    cx = np.nonzero(np.diff(row.astype(int)))[0][1] + 1
    return a[:, :cx + 300]


def crop(a):
    ys, xs = np.nonzero(a[..., 3] > 0)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1], xs.min(), ys.min()


def corner(n, cuts=None, key=None):
    """The corner cut at its rails' cut points and cropped, with its scale (units per sprite px)."""
    c, _, _ = crop(A.cut_corner(A.sprite(n), cuts or A.CUTS[n]))
    g = G[key or "corner_" + n]
    return c, g[2] / c.shape[1], g[3] / c.shape[0]


def edge(n, side, cuts=None, key=None):
    """The plain stretch of a corner's rail just before its cut, cropped across the rail (lines with at least 3
    pixels over alpha 8, so stray specks don't stretch it), its size in units and where its near edge sits across
    the rail (units; x for the sides, y for top and bottom)."""
    cuts = cuts or A.CUTS[n]
    key = key or "corner_" + n
    c, sx, sy = corner(n, cuts, key)
    axis, d, cut, L = cuts[side]
    seg = A.stretch(A.sprite(n), axis, d, cut, L)
    on = seg[..., 3] > 8
    g = G[key]
    cx, cy = G["crop_" + key]
    if axis == "x":
        rows = np.nonzero(on.sum(axis=1) >= 3)[0]
        seg = seg[rows.min():rows.max() + 1]
        across = g[1] - cy * sy + rows.min() * sy
    else:
        cols = np.nonzero(on.sum(axis=0) >= 3)[0]
        seg = seg[:, cols.min():cols.max() + 1]
        across = g[0] - cx * sx + cols.min() * sx
    return seg, [seg.shape[1] * sx, seg.shape[0] * sy], round(float(across), 2)


MIR = "; the right-hand side uses this texture mirrored (TexCoord 1, 0), so both sides are the same art"
EDGES = {  # texture: (corner, side, cuts, geometry key, use)
    "edge_top": ("tl", "top", None, None, "top rail from the TL corner's cut rightwards to u 418 (under the plaque): the plain tile (assemble.PLAIN)" + MIR),
    "edge_side_t": ("tl", "left", None, None, "left rail from the TL corner's cut down to rail_left.meet" + MIR),
    "edge_side_b": ("bl", "left", None, None, "left rail from the BL corner's cut up to rail_left.meet" + MIR),
    "edge_bottom": ("bl", "bottom", None, None, "bottom rail from the BL corner's cut rightwards to u 418 (under the boss)" + MIR
                    + "; the chain's top and foot rails at 0.75, mirrored"),
    "chain_edge_side_t": ("tr", "right", A.DCUTS["tr"], "chain_corner_tr", "the chain's right rail from chain_corner_tr's cut down to chain_rail_right.meet"),
    "chain_edge_side_b": ("br", "right", A.DCUTS["br"], "chain_corner_br", "the chain's right rail from chain_corner_br's cut up to chain_rail_right.meet"),
}


# name: (master image, units (w, h) on screen in Full, where it goes / how it is used)
def textures():
    g = G
    return {
        "corner_tl": (corner("tl")[0], g["corner_tl"][2:], "main top-left, cut where its rails continue; ring centred on the book"),
        "corner_tr": (corner("tr")[0], g["corner_tr"][2:], "main top-right: the top-left mirrored, its ring painted out into an elbow (mirror_tr.py)"),
        "corner_bl": (corner("bl")[0], g["corner_bl"][2:], "main bottom-left; main bottom-right = this mirrored (geom corner_br)"),
        "chain_corner_tr": (corner("tr", A.DCUTS["tr"], "chain_corner_tr")[0], g["chain_corner_tr"][2:],
                            "the chain's top-right: corner_tr at 0.75, cut higher (geom chain_corner_tr)"),
        "chain_corner_br": (corner("br", A.DCUTS["br"], "chain_corner_br")[0], g["chain_corner_br"][2:],
                            "the chain's bottom-right: corner_bl mirrored at 0.75, cut lower (geom chain_corner_br)"),
        **{k: (e[0], e[1], use + "; near edge across the rail at %.2f; " % e[2] + (
                  "repeated straight (not mirrored), the first copy starting at the cut" if k == "edge_top" else
                  "tiled with every other copy mirrored, the first copy mirrored at the cut"))
           for k, (n, side, cuts, key, use) in EDGES.items() for e in [edge(n, side, cuts, key)]},
        "bottom_boss": (boss(), g["rail_bottom_boss"][2:], "centre ornament under the bottom rail, x centred 418"),
        "title_plaque": (A.piece("plaque"), g["plaque"][2:], "behind the title, centred 418"),
        "title_crest": (A.piece("crest"), g["crest"][2:], "above the plaque; chain crest at 70 wide"),
        "chain_side_tab": (A.piece("tab"), g["chain_tab"][2:], "the drawer's side tab (Layout.tab)"),
        "xp_cap": (xp_cap(), g["xp_cap_left"][2:], "XP frame left cap; right cap = this flipped"),
        "xp_tube": (A.piece("xp")[:, 600:1200], g["seg_xp_tube"], "XP frame tube, tiled between the caps"),
        "xp_goal_tick": (A.piece("tick"), g["xp_goal_tick"][2:], "goal marker on the right cap; ready = recoloured green in code"),
    }


def pot(n):
    """The power of two nearest n (in log scale), 16..1024."""
    e = int(round(np.log2(max(n, 1))))
    return int(min(1024, max(16, 2 ** e)))


def bleed(a):
    """Give transparent pixels their visible neighbours' colour so bilinear filtering pulls in no black."""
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


def tga(a, path):
    h, w = a.shape[:2]
    px = np.clip(np.round(a), 0, 255).astype(np.uint8)
    with open(path, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(px[::-1, :, [2, 1, 0, 3]].tobytes())


def main():
    os.makedirs(SRC, exist_ok=True)
    os.makedirs(MEDIA, exist_ok=True)
    man = {}
    for name, (m, (wu, hu), use) in textures().items():
        m = m.copy()
        m[..., 3] = np.where(m[..., 3] >= 240, 255, m[..., 3])
        Image.fromarray(np.clip(m, 0, 255).astype(np.uint8)).save(os.path.join(SRC, name + ".png"))
        tw, th = pot(wu * 2 * P), pot(hu * 2 * P)
        r = rs(m, tw, th)
        r[..., 3] = np.where(r[..., 3] >= 240, 255, r[..., 3])
        r[r[..., 3] < 1] = 0
        tga(bleed(r), os.path.join(MEDIA, name + ".tga"))
        man[name] = {"master": "%s.png" % name, "master_px": [m.shape[1], m.shape[0]], "tga_px": [tw, th],
                     "units_full": [round(wu, 2), round(hu, 2)], "use": use}
    # replaced: the right-hand pieces are now the left-hand ones mirrored, and the extras are cut (11 Dec)
    for old in ("corner_br", "edge_top_l", "edge_top_r", "edge_left_t", "edge_left_b", "edge_right_t", "edge_right_b",
                "edge_bottom_l", "edge_bottom_r", "extra_candles", "extra_quill", "extra_coins", "extra_lantern"):
        for p in (os.path.join(MEDIA, old + ".tga"), os.path.join(SRC, old + ".png")):
            if os.path.exists(p): os.remove(p)
    for old in os.listdir(SRC):  # the other variants now live in src/ with the chosen ones
        if old.startswith("alt_") and old.endswith(".png"):
            os.remove(os.path.join(SRC, old))
    man["_note"] = ("Chosen variants: %s (choice.json). src/ holds every painted variant as Codex made it. Places in window units "
                    "for Full are in geom-full.json (rail_*: each half's cut, direction and meeting point); Trimmed = the same art at 0.85 about each band's inner edge, "
                    "(geom-trimmed.json); extras, if a theme has any, Full only." % ", ".join("%s=%s" % kv for kv in sorted(C.items())))
    json.dump(man, open(os.path.join(SRC, "manifest.json"), "w"), indent=1)
    for n in ("geom-full.json", "geom-trimmed.json"):
        open(os.path.join(SRC, n), "w").write(open(work("out", n)).read())
    for k, v in man.items():
        if not k.startswith("_"):
            print("%-18s master %4dx%-4d  tga %4dx%-4d  units %s" % (k, *v["master_px"], *v["tga_px"], v["units_full"]))


if __name__ == "__main__":
    main()
