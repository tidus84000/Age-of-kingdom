#!/usr/bin/env python3
"""Pièges et obstacles d'une case.  python3 pieges.py [nom]"""
import sys
from base import *
import batiments as B


def pieu(a, b, r, m): return cylindre(a, b, r, m, r * .12, 7)


def fosse():
    terre = mat("#6b4a2c", .97, .35, 14, .5)
    for i in range(26):
        a = i / 26 * math.tau; d = .36 + random.uniform(-.03, .05); boule(d * math.cos(a), d * math.sin(a), .0, random.uniform(.035, .07), terre, sz=.6, n=1, bosse=.3, graine=i)
    boite(0, 0, -.01, .60, .60, .014, mat("#17100a", 1, .1), .1)
    p = mat("#b08a58", .9, .3, 20, .3)
    for x, y in [(-.15, -.12), (.02, -.17), (.17, -.08), (-.08, .05), (.10, .08), (-.18, .14), (.02, .19), (.19, .17)]: pieu((x, y, -.02), (x + random.uniform(-.03, .03), y, .17), .022, p)
    f = mat("#5c7a34", .95, .35, 20, .3)
    for i in range(9):
        y = random.uniform(.02, .34); x = random.uniform(-.3, .3); a = random.uniform(-.5, .5); cylindre((x - .24, y - .2 * a, .07), (x + .24, y + .2 * a, .09), .012, B.bois(0), n=5)
    for i in range(34):
        x, y = random.uniform(-.34, .34), random.uniform(.04, .38); boule(x, y, .10, random.uniform(.03, .055), f, sz=.25, n=1, bosse=.4, graine=i)


def frise():
    b = B.bois(1); p = mat("#a07a4a", .9, .3, 20, .3)
    for y0 in (-.2, .2):
        cylindre((-.42, y0, .20), (.42, y0, .20), .042, b, n=9)
        for i in range(6):
            x = -.36 + i * .145
            for s in (-1, 1): pieu((x, y0 - s * .20, -.02), (x, y0 + s * .19, .43), .026, p)


def barbele():
    b = B.bois(0); m = mat("#8b8780", .45, .3, 30, .2, .7)
    for x in (-.38, 0, .38):
        for s in (-1, 1): cylindre((x, s * .14, -.02), (x, -s * .10, .34), .022, b, n=7)
    for y0, r, z in ((-.13, .125, .13), (.13, .125, .13), (0, .115, .30)):
        pts = []; n = 150
        for i in range(n + 1): u = i / n; a = u * math.tau * 9; pts.append((-.48 + .96 * u, y0 + r * math.cos(a), z + r * math.sin(a)))
        for i in range(n):
            cylindre(pts[i], pts[i + 1], .0065, m, n=4)
            if i % 5 == 0: x, y, z_ = pts[i]; cylindre((x - .018, y - .012, z_ - .015), (x + .018, y + .012, z_ + .015), .005, m, n=3)


def mine():
    terre = mat("#6f5236", .97, .35, 14, .5)
    for i in range(22):
        a = i / 22 * math.tau; d = .27 + random.uniform(-.03, .06); boule(d * math.cos(a), d * math.sin(a), 0, random.uniform(.03, .06), terre, sz=.5, n=1, bosse=.3, graine=i)
    v = mat("#59603c", .6, .2, 10, .15, .4); n = mat("#33362a", .6, .2, 10, .1, .5)
    tour_de([(.23, 0), (.235, .05), (.20, .085), (.0, .09)], v, n=30); tour_de([(.10, 0), (.10, .035), (.0, .04)], n, 0, 0, .085, 20)
    for i in range(3): a = i / 3 * math.tau + .4; cylindre((.05 * math.cos(a), .05 * math.sin(a), .11), (.09 * math.cos(a), .09 * math.sin(a), .19), .008, B.fer(), n=5)
    boule(0, 0, .135, .018, mat("#ff4a30", lueur=7), n=2); tour_de([(.150, 0), (.150, .008), (.125, .010)], equipe(.8), 0, 0, .080, 24)


def herisson():
    a = mat("#6a4034", .7, .3, 14, .3, .6); g = mat("#5a5f63", .55, .25, 12, .2, .7)
    for k, (x, y) in enumerate([(-.22, -.16), (.22, .16)]):
        c = V(x, y, .20); m = (a, g)[k]
        for d in [V(1, .25, .85), V(-.75, .8, .7), V(-.15, -1, .75)]:
            d = d.normalized() * .33
            for s in (-1, 1):
                o = V(-d.y, d.x, 0).normalized() * .022 * s
                cylindre(tuple(c - d + o), tuple(c + d + o), .020, m, n=4, lisse=False)
            cylindre(tuple(c - d), tuple(c + d), .016, m, n=4, lisse=False)


if __name__ == "__main__":
    for nom in sys.argv[1:] or ["fosse", "frise", "frise_y", "barbele", "barbele_y", "mine", "herisson"]:
        random.seed(len(nom) * 7); neuf(); bpy.context.scene.cycles.samples = 40
        avant = set(bpy.context.scene.objects); globals()[nom.split("_")[0]]()
        if nom.endswith("_y"):  # la même ligne, dans l'autre sens
            for o in set(bpy.context.scene.objects) - avant: o.matrix_world = Matrix.Rotation(math.pi / 2, 4, "Z") @ o.matrix_world
        ombre_sol()
        w = (110, 110, 55, 70); cadrer(*w); im, e = separer(*rendre()); ecrire("piege_" + nom, im)
        if e is not None: ecrire("piege_" + nom + "_e", e)
        fiche("piege_" + nom, [*w, 1, 1])
