#!/usr/bin/env python3
"""Un vaisseau par âge de la course galactique, vus de dessus, le nez vers la droite."""
import math, random, sys
from base import *
from unites import segments as _segments
segments = lambda p, r, m: _segments(p, r, m, vide())
from mathutils import Euler

ho = lambda: mat("#d5dade", .45, .12, 30, .15, .35)
so = lambda: mat("#59626c", .5, .15, 30, .2, .5)
vit = lambda: mat("#8fe3ff", lueur=7)
feu = lambda c="#ffb15a": mat(c, lueur=14)


def tuyere(x, y, z, r, c="#ffb15a"):
    cylindre((x, y, z), (x - r * 1.3, y, z), r * .8, so(), r, 20); cylindre((x - r * 1.32, y, z), (x - r * 1.36, y, z), r * .8, feu(c), r * .8, 20)
def panneau(x, y, l, w): boite(x, y, .1, w, l, .015, mat("#27509b", .25, .1, 60, .1, .3)); [boite(x, y - l / 2 + l * (k + .5) / 6, .11, w, .008, .012, ho()) for k in range(6)]


def anneau(r1, r2, z0, z1, m, x=0, y=0, n=64):
    vs = []; fs = []
    for k in range(n):
        a = math.tau * k / n
        for r, z in ((r1, z0), (r2, z0), (r2, z1), (r1, z1)): vs.append(V(x + r * math.cos(a), y + r * math.sin(a), z))
    for k in range(n):
        i, j = 4 * k, 4 * ((k + 1) % n)
        for q in range(4): fs.append((i + q, j + q, j + (q + 1) % 4, i + (q + 1) % 4))
    objet(vs, fs, m)


def navette():
    """Colonies orbitales : une navette ailée."""
    e = equipe(.62); boule(.0, 0, .12, .17, ho(), 3.0, 1.0, .75, 4); cylindre((-.5, 0, .12), (.1, 0, .12), .165, ho(), .165, 28)
    objet([V(.15, .1, .08), V(-.5, .1, .08), V(-.52, .5, .06), V(-.3, .5, .06)], [(0, 1, 2, 3)], e); objet([V(.15, -.1, .08), V(-.5, -.1, .08), V(-.52, -.5, .06), V(-.3, -.5, .06)], [(0, 1, 2, 3)], e)
    boite(-.42, 0, .27, .22, .03, .2, e); boule(.33, 0, .2, .07, vit(), 1.4, 1.1, .6, 3); boite(-.12, 0, .275, .4, .16, .02, so())
    for s in (-1, 0, 1): tuyere(-.5, s * .1, .12 + (.04 if s == 0 else 0), .06)


def cargo():
    """Terraformation : barge à serres et réservoirs."""
    e = equipe(.62); boite(0, 0, .08, 1.2, .1, .1, so()); boule(.62, 0, .12, .13, ho(), 1.2, 1, .8, 3); boule(.68, 0, .19, .06, vit(), 1.2, 1.2, .5, 3)
    v = mat("#4fae54", .8, .3, 14, .4)
    for x, s in ((.32, -1), (.32, 1), (-.06, -1), (-.06, 1)): boule(x, s * .24, .1, .17, so(), 1, 1, .5, 3); boule(x, s * .24, .14, .145, v, 1, 1, .8, 3); boule(x, s * .24, .16, .15, mat("#c9f3ff", .1, lueur=.3), 1, 1, .02, 3); [boite(x, s * .24, .27, .3, .012, .02, ho(), 0, a) for a in (0, math.pi / 3, 2 * math.pi / 3)]
    for s in (-1, 1): cylindre((-.5, s * .2, .12), (-.24, s * .2, .12), .11, e, .11, 24); boule(-.24, s * .2, .12, .11, e, .7, 1, 1, 3); tuyere(-.5, s * .2, .12, .09, "#9affc0")
    boite(.12, 0, .16, .7, .09, .05, e)


def croiseur():
    """Fusion : longue coque blindée, anneau du réacteur."""
    e = equipe(.62); objet([V(.85, 0, .1), V(.35, .17, .02), V(-.55, .22, .02), V(-.55, -.22, .02), V(.35, -.17, .02), V(.4, .07, .24), V(-.5, .12, .28), V(-.5, -.12, .28), V(.4, -.07, .24)], [(0, 1, 5), (0, 5, 8), (0, 8, 4), (1, 2, 6, 5), (4, 8, 7, 3), (5, 6, 7, 8), (2, 3, 7, 6), (0, 4, 3, 2, 1)], ho(), biseau=.01)
    for s in (-1, 1): objet([V(.2, s * .16, .1), V(-.4, s * .2, .1), V(-.62, s * .48, .08), V(-.4, s * .48, .08)], [(0, 1, 2, 3)], e); cylindre((-.62, s * .47, .08), (-.2, s * .47, .08), .035, so(), .03, 12)
    anneau(.13, .22, .25, .36, so(), -.22); anneau(.155, .195, .36, .375, vit(), -.22); boule(-.22, 0, .31, .085, feu("#9adfff"), 1, 1, .6, 3)
    for x in (.12, .34): boite(x, 0, .27, .11, .1, .05, e); [cylindre((x, s * .025, .31), (x + .2, s * .025, .31), .012, so(), .01, 8) for s in (-1, 1)]
    for s in (-1, 0, 1): tuyere(-.55, s * .13, .14, .065, "#8fd4ff")


def monde():
    """Vaisseau-monde : une cité sous dôme, dans son anneau."""
    random.seed(3); e = equipe(.62)
    anneau(.7, .88, 0, .13, ho()); anneau(.745, .83, .13, .145, e)
    for k in range(24): a = math.tau * k / 24; boule(.87 * math.cos(a), .87 * math.sin(a), .1, .018, vit())
    for k in range(6): a = math.tau * k / 6 + .3; cylindre((.45 * math.cos(a), .45 * math.sin(a), .06), (.76 * math.cos(a), .76 * math.sin(a), .06), .035, so(), .035, 10)
    tour_de([(.5, .0), (.52, .08), (.48, .12), (0, .13)], so(), 0, 0, 0, 48); tour_de([(.44, .125), (.44, .14), (0, .145)], mat("#3f9a4c", .85, .35, 12, .4), 0, 0, 0, 48)
    boule(.12, -.16, .12, .13, mat("#3a86c4", .15), 1.3, .8, .25, 3)
    for _ in range(46):
        a = random.random() * math.tau; r = random.random() ** .7 * .36
        if (r * math.cos(a) - .12) ** 2 + (r * math.sin(a) + .16) ** 2 < .03: continue
        h = .06 + .3 * random.random() * (1 - r / .4); boite(r * math.cos(a), r * math.sin(a), .13, .045, .045, h, random.choice((ho(), ho(), e)), 0, a); boite(r * math.cos(a), r * math.sin(a), .13 + h, .022, .022, .006, vit())
    for s in (-1, 1): boite(-.75, s * .5, .05, .34, .16, .14, e, .02, s * .55); tuyere(-.9, s * .6, .12, .09, "#c9a2ff")
    tuyere(-.88, 0, .08, .11, "#c9a2ff")


def nef():
    """Voyage interstellaire : aiguille et anneaux de distorsion."""
    e = equipe(.62); no = mat("#2b3140", .3, .15, 30, .2, .6)
    boule(.1, 0, .12, .13, no, 6.2, 1.0, .7, 4); segments([(.88, 0, .13), (.3, 0, .21), (-.5, 0, .2)], [.012, .035, .02], vit())
    for s in (-1, 1): objet([V(.35, s * .08, .12), V(-.5, s * .1, .12), V(-.8, s * .42, .1), V(-.35, s * .3, .12)], [(0, 1, 2, 3)], e); segments([(-.32, s * .3, .13), (-.8, s * .42, .11)], [.02, .012], vit())
    for x, r in ((-.3, .36), (.12, .27), (-.62, .28)):
        for a, b, m in ((0, 40, no),):
            ps = [(x + .03 * math.cos(k * math.tau / 40), r * math.cos(k * math.tau / 40), .12 + r * .5 * math.sin(k * math.tau / 40)) for k in range(41)]; segments(ps, [.028] * 41, m); segments([(p[0] + .02, p[1], p[2] + .024) for p in ps], [.012] * 41, mat("#b79bff", lueur=9))
    boule(.42, 0, .2, .05, e, 2.2, 1, .8, 3); tuyere(-.72, 0, .12, .07, "#d7c2ff")


L = [navette, cargo, croiseur, monde, nef]
if __name__ == "__main__":
    for i, f in enumerate(L):
        if len(sys.argv) > 1 and str(i) not in sys.argv[1]: continue
        neuf(); random.seed(1); np.random.seed(1); f(); w = 104; cadrer(w, w, w / 2, w / 2)
        cam = bpy.context.scene.camera; cam.data.ortho_scale = 2.1; cam.location = (0, 0, 40); cam.rotation_euler = Euler((0, 0, 0)); bpy.context.scene.cycles.samples = 48
        im, e = separer(*rendre()); ecrire(f"vaisseau_{i}", im); ecrire(f"vaisseau_{i}_e", e); fiche(f"vaisseau_{i}", [w, w, w // 2, w // 2, 1, 1])
