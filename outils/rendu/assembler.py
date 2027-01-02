#!/usr/bin/env python3
"""Convertit les rendus en WebP et rassemble leurs dimensions dans data/sprites.json."""
import glob, json, os
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
for x in glob.glob(os.path.join(R, "assets", "sprites", "*.png")):
    if not os.path.exists("/tmp/fiches/" + os.path.basename(x)[:-4].removesuffix("_e") + ".json"): continue  # rendu encore en cours
    Image.open(x).save(x[:-4] + ".webp", quality=90, method=4); os.remove(x)
f = os.path.join(R, "data", "sprites.json")
d = json.load(open(f)) if os.path.exists(f) else {}
d = {k: v for k, v in d.items() if len(v) == 6 and os.path.exists(os.path.join(R, "assets", "sprites", k + ".webp"))}
for x in glob.glob("/tmp/fiches/*.json"): d[os.path.basename(x)[:-5]] = json.load(open(x))
json.dump(dict(sorted(d.items())), open(f, "w"), indent=0)
for x in os.listdir(os.path.join(R, "assets", "sprites")):  # anciens dessins
    n = x.replace(".import", "").replace(".webp", "")
    if n.removesuffix("_e") not in d and not n.startswith("t_") and not x.endswith(".png"): os.remove(os.path.join(R, "assets", "sprites", x)); print("retiré", x)
print(len(d), "images")
