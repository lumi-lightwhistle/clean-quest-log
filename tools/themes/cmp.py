"""cmp.py name u0 v0 u1 v1 [img]: the region from out/<img>.png beside the concept at the same place, game size."""
import sys
import json
from PIL import Image
from common import X, Y, REF, BASE, work


def concept_on_base():
    """The concept scaled and placed onto the base shot's canvas (ref/reg.json: concept px = s * base px + t)."""
    g = json.load(open(REF / "reg.json"))
    c = Image.open(REF / "concept.png").convert("RGB")
    c = c.resize((round(c.width / g["s"]), round(c.height / g["s"])), Image.LANCZOS)
    o = Image.new("RGB", Image.open(BASE).size, (255, 255, 255))
    o.paste(c, (round(-g["tx"] / g["s"]), round(-g["ty"] / g["s"])))
    return o


name, u0, v0, u1, v1 = sys.argv[1], *map(float, sys.argv[2:6])
img = sys.argv[6] if len(sys.argv) > 6 else "full"
box = tuple(int(round(t)) for t in (X(u0), Y(v0), X(u1), Y(v1)))
a = Image.open(work("out", "%s.png" % img)).convert("RGB").crop(box)
b = concept_on_base().crop(box)
w, h = a.size
o = Image.new("RGB", (w * 2 + 8, h), (255, 0, 255))
o.paste(b, (0, 0)); o.paste(a, (w + 8, 0))
o.save(work("logs", "cmp_%s.png" % name))
