"""zoom.py name u0 v0 u1 v1 [img] [scale]: region of out/<img>.png enlarged (no concept), for seam checks."""
import sys
from PIL import Image
from common import X, Y, work
name, u0, v0, u1, v1 = sys.argv[1], *map(float, sys.argv[2:6])
img = sys.argv[6] if len(sys.argv) > 6 else "full"
k = float(sys.argv[7]) if len(sys.argv) > 7 else 2
a = Image.open(work("out", "%s.png" % img)).convert("RGB").crop(tuple(int(round(t)) for t in (X(u0), Y(v0), X(u1), Y(v1))))
a.resize((int(a.width * k), int(a.height * k)), Image.LANCZOS).save(work("logs", "z_%s.png" % name))
