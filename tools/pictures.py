"""How a picture of the add-on is stored: as small as it can be and still look the same (docs/rework.md, stage 5). tools/make_art.py ends here.
The add-on names a picture without its ending, so any of these does. Needs numpy (and Pillow for `near`).

- exact: every pixel as it was made. A BLP of a table of up to 256 colours, a number a pixel and, with anything see-through, a byte
  of that a pixel: 2 bytes a pixel, or 1. A TGA takes 4: only for more colours, or where it is the smaller file.
- near: the same table for a picture of more colours, no pixel more than NEAR of 255 off.
- packed: a BLP the graphics card reads as it is (DXT5, or DXT1 with nothing see-through): 1 byte a pixel, or half of one. Not exact:
  only for a picture that was compared with its maker's at full size; `differs` says how far off it is.

None has smaller copies (mipmaps), as the TGAs had none. The packed kind's writer is Clean Quest Tracker's (its tools/pictures.py).

    python tools/pictures.py FILE.blp|FILE.tga OUT.png      to look at one
"""
import struct
import sys

import numpy as np

NEAR = 1
TABLE = 8  # a table's `form`, see-through or not. With 0 (DXT1) the game draws it bright green (seen in game, 25 Dec 2026)


def file(pixels, how="exact"):
    """pixels: rows from the top, 8 bits each of red, green, blue, alpha. Returns the ending and the bytes."""
    if how == "packed":
        return "blp", packed(pixels)
    if how == "near":
        pixels = fewer(pixels)
    small, whole = table(pixels), tga(pixels)
    return ("blp", small) if small and len(small) < len(whole) else ("tga", whole)


def read(data):
    """The pixels of a file this made."""
    if data[:4] != b"BLP2":
        assert data[2] == 2 and data[16] == 32 and data[17] == 8, "not one of ours"
        width, height = struct.unpack("<HH", data[12:16])
        assert len(data) == 18 + width * height * 4
        return np.frombuffer(data[18:], np.uint8).reshape(height, width, 4)[::-1][..., [2, 1, 0, 3]]
    if data[8] == 2:
        return read_packed(data)
    assert data[10] == TABLE, "the game would draw it bright green"
    width, height = struct.unpack("<II", data[12:20])
    n, colors = width * height, np.frombuffer(data[148:1172], np.uint8).reshape(256, 4)
    out = np.full((n, 4), 255, np.uint8)
    out[:, :3] = colors[np.frombuffer(data[1172:1172 + n], np.uint8)][:, [2, 1, 0]]
    if data[9]:
        out[:, 3] = np.frombuffer(data[1172 + n:], np.uint8)
    return out.reshape(height, width, 4)


# ---------------------------------------------------------------------------------------------------------------------
# Exact
# ---------------------------------------------------------------------------------------------------------------------
def tga(pixels):
    height, width = pixels.shape[:2]
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8)
    return head + pixels[::-1, :, [2, 1, 0, 3]].tobytes()


def table(pixels):
    """None: more than 256 colours."""
    colors, index = np.unique(pixels[..., :3].reshape(-1, 3), axis=0, return_inverse=True)
    if len(colors) > 256:
        return None
    clear = pixels[..., 3].min() < 255
    bgra = np.zeros((256, 4), np.uint8)
    bgra[:len(colors), :3] = colors[:, ::-1]
    data = index.reshape(-1).astype(np.uint8).tobytes() + (pixels[..., 3].tobytes() if clear else b"")
    return blp_head(pixels, 1, 8 if clear else 0, TABLE, len(data)) + bgra.tobytes() + data


def fewer(pixels):
    from PIL import Image
    colors = Image.fromarray(pixels[..., :3]).quantize(256, Image.Quantize.MAXCOVERAGE, kmeans=20, dither=Image.Dither.NONE)
    out = np.dstack([np.asarray(colors.convert("RGB")), pixels[..., 3]])
    off = np.abs(out.astype(int) - pixels).max()
    assert off <= NEAR, "%d of 255 off: not near enough" % off
    return out


def blp_head(pixels, kind, alpha, form, size):
    """Up to the table: what it is, where its one size starts and how long it is."""
    height, width = pixels.shape[:2]
    return (b"BLP2" + struct.pack("<IBBBBII", 1, kind, alpha, form, 0, width, height)
            + struct.pack("<16I", 1172, *[0] * 15) + struct.pack("<16I", size, *[0] * 15))


# ---------------------------------------------------------------------------------------------------------------------
# Packed: blocks of 4 x 4 pixels
# ---------------------------------------------------------------------------------------------------------------------
def packed(pixels):
    height, width = pixels.shape[:2]
    assert not width % 4 and not height % 4
    alpha = pixels[..., 3].min() < 255
    blocks = pixels.reshape(height // 4, 4, width // 4, 4, 4).swapaxes(1, 2).reshape(-1, 16, 4)
    # Colour counts as much as it shows. An unseen pixel beside a seen one counts a little: the game mixes neighbours.
    seen = pixels[..., 3] / 255
    pad = np.pad(seen, 1, mode="edge")
    near = np.max([pad[1 + y:height + 1 + y, 1 + x:width + 1 + x] for y in (-1, 0, 1) for x in (-1, 0, 1)], 0)
    weight = (seen ** 1.5 + near * .05).reshape(height // 4, 4, width // 4, 4).swapaxes(1, 2).reshape(-1, 16)
    # Each different block is worked out once: most of a film is empty.
    _, first, back = np.unique(np.concatenate([blocks.reshape(len(blocks), -1), (weight * 200).astype(np.uint8)], 1),
                               axis=0, return_index=True, return_inverse=True)
    blocks, weight = blocks[first].astype(np.int64), weight[first]
    parts = [encode_alpha(blocks[..., 3])] if alpha else []
    data = np.concatenate(parts + [encode_color(blocks[..., :3], weight)], 1)[back.reshape(-1)].tobytes()
    return blp_head(pixels, 2, 8 if alpha else 0, 7 if alpha else 0, len(data)) + bytes(1024) + data


def read_packed(data):
    kind, _, alpha, form, _, width, height = struct.unpack("<IBBBBII", data[4:20])
    start, size = struct.unpack("<I", data[20:24])[0], struct.unpack("<I", data[84:88])[0]
    assert kind == 1 and form == (7 if alpha else 0), "not one of ours"
    blocks = np.frombuffer(data[start:start + size], np.uint8).reshape(-1, 16 if alpha else 8)
    color = blocks[:, -8:].astype(np.int64)
    ends = [color[:, k] | color[:, k + 1] << 8 for k in (0, 2)]
    palette = color_palette(*[np.stack([v >> 11, v >> 5 & 63, v & 31], -1) for v in ends])
    bits = sum(color[:, 4 + k] << 8 * k for k in range(4))
    out = np.full((len(blocks), 16, 4), 255)
    out[..., :3] = np.take_along_axis(palette, np.stack([bits >> 2 * k & 3 for k in range(16)], 1)[..., None], 1)
    if alpha:
        a = blocks[:, :8].astype(np.int64)
        bits = sum(a[:, 2 + k] << 8 * k for k in range(6))
        out[..., 3] = np.take_along_axis(alpha_palette(a[:, 0], a[:, 1]),
                                         np.stack([bits >> 3 * k & 7 for k in range(16)], 1), 1)
    return out.reshape(height // 4, width // 4, 4, 4, 4).swapaxes(1, 2).reshape(height, width, 4).astype(np.uint8)


def differs(one, other):
    """As they show, over black and over white: the usual and the worst difference (but for a pixel in a thousand)."""
    worst = (0, 0)
    for ground in (0, 255):
        shown = [p[..., :3] * (p[..., 3:] / 255) + ground * (1 - p[..., 3:] / 255) for p in (one, other)]
        gap = np.abs(shown[0] - shown[1])[np.maximum(one[..., 3], other[..., 3]) > 0]
        worst = max(worst, (np.sqrt((gap ** 2).mean()), np.percentile(gap, 99.9)))
    return worst


# ---------------------------------------------------------------------------------------------------------------------
# Alpha: two ends of 8 bits, and for each pixel which of the 8 steps between them it is
# ---------------------------------------------------------------------------------------------------------------------
def alpha_palette(a, b):
    out = np.zeros(a.shape + (8,), np.int64)
    out[..., 0], out[..., 1] = a, b
    eight = a > b  # the other way round: 6 steps, then 0 and 255 exactly
    for i in range(1, 7):
        out[..., i + 1] = np.where(eight, ((7 - i) * a + i * b) // 7, ((5 - i) * a + i * b) // 5 if i < 5 else 0)
    out[..., 7] = np.where(eight, out[..., 7], 255)
    return out


def encode_alpha(alpha):
    def misses(a, b):
        gaps = np.abs(alpha[..., None] - alpha_palette(a, b)[:, None, :])
        index = gaps.argmin(-1)
        return (np.take_along_axis(gaps, index[..., None], -1)[..., 0] ** 2).sum(1), index

    best = Best(misses, alpha.max(1), alpha.min(1))
    between = (alpha > 0) & (alpha < 255)
    some = between.any(1)
    best.take(np.where(some, np.where(between, alpha, 999).min(1), 0), np.where(some, np.where(between, alpha, -1).max(1), 255))
    for step in (8, 4, 2, 1, 1, 1):
        for da in (-step, 0, step):
            for db in (-step, 0, step):
                best.take(np.clip(best.a + da, 0, 255), np.clip(best.b + db, 0, 255))
    bits = sum(best.index[:, k].astype(np.uint64) << np.uint64(3 * k) for k in range(16))
    return np.stack([best.a, best.b] + [(bits >> np.uint64(8 * k)) & np.uint64(255) for k in range(6)], 1).astype(np.uint8)


# ---------------------------------------------------------------------------------------------------------------------
# Colour: two ends of 5, 6 and 5 bits, and for each pixel which of the 4 steps between them it is
# ---------------------------------------------------------------------------------------------------------------------
TOP = np.array([31, 63, 31])


def color_palette(a, b):
    a, b = (np.stack([c[..., 0] << 3 | c[..., 0] >> 2, c[..., 1] << 2 | c[..., 1] >> 4, c[..., 2] << 3 | c[..., 2] >> 2], -1)
            for c in (a, b))
    return np.stack([a, b, (2 * a + b) // 3, (a + 2 * b) // 3], 1)


def flat_table(bits):
    """For each level, the two ends whose first step between them comes closest to it: a block of one colour."""
    ends = np.arange(1 << bits)
    full = ends << 8 - bits | ends >> 2 * bits - 8
    step = (2 * full[:, None] + full[None]) // 3
    gaps = np.abs(step[..., None] - np.arange(256)) * 100 + np.abs(full[:, None] - full[None])[..., None]
    return np.stack(np.divmod(gaps.reshape(-1, 256).argmin(0), 1 << bits), -1)


def encode_color(color, weight):
    def misses(a, b):
        gaps = ((color[:, :, None] - color_palette(a, b)[:, None]) ** 2 * np.array([.9, 1.2, .9])).sum(-1)
        index = gaps.argmin(-1)
        return (np.take_along_axis(gaps, index[..., None], -1)[..., 0] * weight).sum(1), index

    def snap(value):
        return np.clip(np.rint(value / 255 * TOP), 0, TOP).astype(np.int64)

    # Along the line the block's colours lie on.
    share = weight + 1e-9
    share = share / share.sum(1, keepdims=True)
    mean = (color * share[..., None]).sum(1)
    off = color - mean[:, None]
    axis = np.linalg.eigh(np.einsum("nki,nkj,nk->nij", off, off, share))[1][..., 2]
    along = np.einsum("nki,ni->nk", off, axis)
    seen = weight > 0
    some = seen.any(1)
    low, high = np.where(some, np.where(seen, along, 1e9).min(1), 0), np.where(some, np.where(seen, along, -1e9).max(1), 0)
    best = Best(misses, snap(mean + axis * high[:, None]), snap(mean + axis * low[:, None]))
    level = np.clip(np.rint(mean), 0, 255).astype(int)
    flat = [flat_table(bits)[level[:, k]] for k, bits in enumerate((5, 6, 5))]
    best.take(np.stack([f[:, 0] for f in flat], -1), np.stack([f[:, 1] for f in flat], -1))
    for _ in range(4):  # the ends that suit the pixels as they are shared out now
        u = np.array([1, 0, 2 / 3, 1 / 3])[best.index]
        v = 1 - u
        a, b, c = (weight * u * u).sum(1), (weight * u * v).sum(1), (weight * v * v).sum(1)
        x, y = (color * (weight * u)[..., None]).sum(1), (color * (weight * v)[..., None]).sum(1)
        det = a * c - b * b
        good = np.abs(det) > 1e-6
        det = np.where(good, det, 1)[:, None]
        best.take(np.where(good[:, None], snap((c[:, None] * x - b[:, None] * y) / det), best.a),
                  np.where(good[:, None], snap((a[:, None] * y - b[:, None] * x) / det), best.b))
    for _ in range(2):
        for step in np.eye(3, dtype=np.int64):
            for da in (-1, 0, 1):
                for db in (-1, 0, 1):
                    best.take(np.clip(best.a + step * da, 0, TOP), np.clip(best.b + step * db, 0, TOP))
    a, b = (c[:, 0] << 11 | c[:, 1] << 5 | c[:, 2] for c in (best.a, best.b))
    index = np.where(a == b, 0, np.where(a < b, best.index.T ^ 1, best.index.T)).T  # the larger first, or it means another kind
    a, b = np.maximum(a, b), np.minimum(a, b)
    bits = sum(index[:, k] << 2 * k for k in range(16))
    return np.stack([a & 255, a >> 8, b & 255, b >> 8] + [bits >> 8 * k & 255 for k in range(4)], 1).astype(np.uint8)


class Best:
    """For each block, the best pair of ends so far, how far it is off and what each pixel takes of it."""

    def __init__(self, misses, a, b):
        self.misses, self.a, self.b = misses, a, b
        self.off, self.index = misses(a, b)

    def take(self, a, b):
        off, index = self.misses(a, b)
        won = off < self.off - 1e-9
        self.off, self.index[won] = np.where(won, off, self.off), index[won]
        self.a, self.b = (np.where(won if old.ndim == 1 else won[:, None], new, old) for new, old in ((a, self.a), (b, self.b)))


if __name__ == "__main__":
    from PIL import Image
    Image.fromarray(read(open(sys.argv[1], "rb").read()).copy()).save(sys.argv[2])
