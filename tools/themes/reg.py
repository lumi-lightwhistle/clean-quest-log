"""reg.py: register the concept (ref/concept.png) to the base shot by matching patches of the window's content;
writes ref/reg.json (concept px = s * base px + t; ppu, ox, oy map window units to concept px). The start guess
(s0 and the search centre) suits Default's concept; adjust them for another concept if the matches score low."""
import json, sys
import numpy as np
from PIL import Image
from common import BASE, REF
base = np.asarray(Image.open(BASE).convert("L")).astype(np.float32)
def X(u): return 100.2 + 1.8 * u
def Y(u): return 55.6 + 1.8 * u
PATCHES = [(40, 70, 200, 120), (40, 400, 200, 450), (420, 80, 600, 130), (420, 380, 640, 440),
           (700, 200, 820, 260), (840, 80, 1000, 140), (840, 200, 1040, 280), (100, 532, 260, 551),
           (700, 532, 820, 551), (60, 300, 330, 340)]
def ncc_search(img, tpl, cx, cy, r):
    th, tw = tpl.shape
    t = (tpl - tpl.mean()) / (tpl.std() + 1e-6)
    best = (-2, 0, 0)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            y0, x0 = cy + dy, cx + dx
            w = img[y0:y0 + th, x0:x0 + tw]
            if w.shape != t.shape: continue
            v = ((w - w.mean()) / (w.std() + 1e-6) * t).mean()
            if v > best[0]: best = (v, x0, y0)
    return best
ref = np.asarray(Image.open(REF / "concept.png").convert("L")).astype(np.float32)
s0 = 1725/2087
pts=[]
for (u0,v0,u1,v1) in PATCHES:
    bx0,by0,bx1,by1=X(u0),Y(v0),X(u1),Y(v1)
    tpl=Image.fromarray(base[int(by0):int(by1),int(bx0):int(bx1)]).resize((int((bx1-bx0)*s0),int((by1-by0)*s0)),Image.LANCZOS)
    v,x,y=ncc_search(ref,np.asarray(tpl).astype(np.float32),int(bx0*s0-39),int(by0*s0-3),30)
    pts.append((bx0,by0,x,y,v))
P=np.array(pts); good=P[P[:,4]>0.5]
A=np.zeros((2*len(good),3)); b=np.zeros(2*len(good))
for i,(bx,by,x,y,v) in enumerate(good):
    A[2*i]=[bx,1,0]; b[2*i]=x; A[2*i+1]=[by,0,1]; b[2*i+1]=y
(s,tx,ty),*_=np.linalg.lstsq(A,b,rcond=None)
print("s=%.5f tx=%.2f ty=%.2f"%(s,tx,ty),[(round(x-(s*bx+tx),1),round(y-(s*by+ty),1),round(v,2)) for bx,by,x,y,v in P])
# unit -> concept px
print("concept px per unit", 1.8*s, "origin", 100.2*s+tx, 55.6*s+ty)
json.dump({"s":s,"tx":tx,"ty":ty,"ppu":1.8*s,"ox":100.2*s+tx,"oy":55.6*s+ty},open(REF / "reg.json","w"))
