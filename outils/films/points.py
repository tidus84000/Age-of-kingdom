"""Position à l'écran de la source de lumière, image par image (sans rendu)."""
import json
from premier_feu import *
for p in sys.argv[1]:
    s = {"A": A_, "B": B_, "C": C_, "D": D_}[p](); e = ecran_de(s.sc); d = {}
    for i in range(int(DUREE[p] * IPS[p]) + 1): s.pose(i / IPS[p]); d[i] = [float(v) for v in e({"A": lambda: s.torche.location, "B": lambda: s.l.location, "C": lambda: Vector((0, 0, .5)), "D": lambda: Vector((0, 0, 0))}[p]())]
    json.dump(d, open(f"/tmp/film/{p}_points.json", "w")); print(p, d[0])
