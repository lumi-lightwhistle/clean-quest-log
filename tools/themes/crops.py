"""crops.py: cut the concept's close crops (ref/boxes.json, boxes in window units) at 3x into ref/crops/, the second
image each Codex prompt attaches. The combined sheets (xp_style.png, extras.png) were put together by hand."""
import json
from PIL import Image
from common import REF

g = json.load(open(REF / "reg.json"))
p, ox, oy = g["ppu"], g["ox"], g["oy"]
im = Image.open(REF / "concept.png").convert("RGB")
(REF / "crops").mkdir(exist_ok=True)
for n, (u0, v0, u1, v1) in json.load(open(REF / "boxes.json")).items():
    cr = im.crop((int(ox + p * u0), int(oy + p * v0), int(ox + p * u1), int(oy + p * v1)))
    cr.resize((cr.width * 3, cr.height * 3), Image.LANCZOS).save(REF / "crops" / ("%s.png" % n))
    print(n)
