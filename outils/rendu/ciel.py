#!/usr/bin/env python3
"""Engins volants. Trois directions, deux poses (repos, tir) ; l'ombre est dessinée par le jeu."""
import math, sys
from base import *
from unites import planche, acier, bronze, cuir, vide, feu


def aile(r, x, env, corde, z, m, fl=0, ep=.03, fin=.55, y0=0):
    """Paire d'ailes en flèche."""
    for s in (-1, 1):
        p = [(x + corde / 2, y0), (x - corde / 2, y0), (x - fl - corde * fin / 2, env), (x - fl + corde * fin / 2, env)]
        vs = [V(a, s * b, z + ep / 2 + b * .05) for a, b in p] + [V(a, s * b, z - ep / 2 + b * .05) for a, b in p]
        objet(vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, parent=r)


def fuselage(r, L, R, z, m, nez=.8):
    o = tour_de([(R * .25, -L / 2), (R * .7, -L * .25), (R, 0), (R * .95, L * .22), (R * nez * .7, L * .42), (.004, L / 2)], m, 0, 0, 0, 20, parent=(q := vide(0, 0, z, r))); q.rotation_euler = (0, math.pi / 2, 0); return q


def derive(r, x, z, h, c, m, y=0):
    vs = [V(x + c / 2, y + s, z) for s in (-.012, .012)] + [V(x - c / 2, y + s, z) for s in (-.012, .012)] + [V(x - c * .7, y + s, z + h) for s in (-.012, .012)] + [V(x - c * .2, y + s, z + h) for s in (-.012, .012)]
    objet(vs, [(0, 2, 4, 6), (1, 3, 5, 7), (0, 1, 7, 6), (2, 3, 5, 4), (6, 7, 5, 4)], m, parent=r)


def helice(r, x, y, z, R=.16):
    cylindre((x, y, z), (x + .01, y, z), R, mat("#c9d2d8", .3, 0, 3, 0, 0, .1), n=24, parent=r); boite(x + .012, y, z - R, .012, .03, R * 2, cuir("#2b2320"), .004, 0, r); boule(x + .02, y, z, .03, acier(), parent=r)


def ballon(a, r, i):
    e = equipe(.68, .6); c = mat("#f3e6c6", .8, .1, 9, .1)
    if a == 4:
        n = 14
        for k in range(n):
            vs, fs = [], []
            for h in range(11):
                t = h / 10; q = .42 * math.sin(math.pi * (.08 + .89 * t)) ** .75; z = .42 + .85 * t
                for w in (k, k + 1): vs.append(V(q * math.cos(2 * math.pi * w / n), q * math.sin(2 * math.pi * w / n), z))
            for h in range(10): fs.append((2 * h, 2 * h + 1, 2 * h + 3, 2 * h + 2))
            objet(vs, fs, e if k % 2 else c, True, parent=r)
        tour_de([(.07, 0), (.1, .13), (.085, .13), (.06, .02)], mat("#8a5f34", .9, .3, 40, .5), 0, 0, .02, 14, parent=r); boule(0, 0, .2, .045, mat("#a5623c", .7), parent=r); boule(0, 0, .3, .03, mat("#ffb347", lueur=10), parent=r)
        for k in range(6): t = math.pi * k / 3; cylindre((.09 * math.cos(t), .09 * math.sin(t), .15), (.17 * math.cos(t), .17 * math.sin(t), .47), .005, cuir(), parent=r)
    elif a == 6:
        k = mat("#7c8560", .6, .12, 7, .08, .2); fuselage(r, .9, .085, .25, k); aile(r, .08, .62, .2, .36, k, 0, .025, .8); aile(r, -.38, .24, .13, .27, k); derive(r, -.36, .28, .2, .16, e); helice(r, .46, 0, .25)
        boite(.06, 0, .3, .2, .12, .07, mat("#1b2a38", .1, 0, 3, 0, .4), .03, 0, r); [boite(.06, s * .42, .383, .19, .16, .006, e, 0, 0, r) for s in (-1, 1)]
    else:
        b = mat("#3d464e", .4, .06, 5, .04, .4); lu = mat("#46d6ff", lueur=7); boule(0, 0, .25, .13, b, 1.5, 1.1, .55, 3, parent=r); boite(-.02, 0, .315, .2, .14, .015, e, .004, 0, r); boule(.17, 0, .22, .045, lu, parent=r)
        for x in (-1, 1):
            for y in (-1, 1): cylindre((0, 0, .26), (x * .3, y * .3, .28), .018, b, parent=r); tour_de([(.15, 0), (.16, .02), (.15, .04), (.14, .02)], b, x * .3, y * .3, .27, 22, parent=r); cylindre((x * .3, y * .3, .285), (x * .3, y * .3, .29), .135, mat("#c9d2d8", .3, 0, 3, 0, 0, .15), n=22, parent=r)


def chasseur(a, r, i):
    e = equipe(.66, .5)
    if a == 6:
        m = mat("#77805c", .5, .12, 7, .08, .3); fuselage(r, 1.0, .1, .25, m, 1.0); aile(r, .1, .62, .28, .22, m, .06, .035, .5); aile(r, -.42, .26, .15, .27, m); derive(r, -.4, .28, .22, .18, e); helice(r, .5, 0, .25, .2)
        boule(-.02, 0, .33, .075, mat("#26384a", .1, 0, 3, 0, .5), 1.7, .8, .8, 3, parent=r); boite(.36, 0, .15, .12, .205, .2, e, .05, 0, r); [boite(.06, s * .46, .268, .16, .12, .006, e, 0, 0, r) for s in (-1, 1)]; gs = [(.3, s * .25, .235) for s in (-1, 1)]
    elif a == 7:
        m = mat("#8b949b", .4, .08, 7, .05, .5); fuselage(r, 1.25, .1, .25, m, .75); aile(r, -.12, .52, .5, .24, m, .3, .025, .35); aile(r, -.5, .24, .18, .26, m, .1, .02); derive(r, -.46, .3, .26, .24, e)
        boule(.24, 0, .33, .065, mat("#26384a", .1, 0, 3, 0, .5), 2.2, .8, .8, 3, parent=r); [boite(.02, s * .12, .18, .4, .08, .1, m, .02, 0, r) for s in (-1, 1)]; [boite(-.28, s * .38, .275, .18, .1, .006, e, 0, 0, r) for s in (-1, 1)]; feu(r, (-.6, 0, .25), np.array((-1, 0, 0)), "#ffb060", 1.1); gs = [(.45, s * .08, .2) for s in (-1, 1)]
    else:
        m = mat("#e4e8ec", .3, .05, 5, .04, .2, motif="panneau"); lu = mat("#4fd2ff", lueur=7); fuselage(r, 1.1, .11, .25, m, .7); aile(r, -.15, .5, .5, .2, m, -.18, .03, .3); aile(r, -.2, .42, .4, .3, m, .3, .03, .3); boule(.2, 0, .32, .07, mat("#1b3a4c", .1, 0, 3, 0, .6), 2, .85, .8, 3, parent=r)
        for s in (-1, 1): cylindre((-.45, s * .16, .25), (-.1, s * .16, .25), .055, m, .05, 14, r); cylindre((-.47, s * .16, .25), (-.44, s * .16, .25), .05, lu, n=14, parent=r); boite(-.2, s * .3, .318, .26, .08, .008, e, 0, 0, r)
        boite(-.1, 0, .35, .3, .08, .02, e, .004, 0, r); gs = [(.2, s * .5, .22) for s in (-1, 1)]
    if i == 6: [feu(r, g, np.array((1, 0, 0)), "#7fe6ff" if a == 9 else "#ffc14a", 1.3) for g in gs]


def bombardier(a, r, i):
    e = equipe(.66, .55); bombe = lambda x, z: (boule(x, 0, z, .05, mat("#2b2d30", .5), 1.9, 1, 1, 2, parent=r), boite(x - .1, 0, z - .03, .05, .08, .06, mat("#2b2d30"), 0, 0, r))
    if a == 5:
        c = mat("#d9cda9", .7, .12, 7, .1); boule(0, 0, .55, .3, c, 2.5, 1, 1, 3, parent=r)
        for x, w in ((.3, .285), (-.3, .285), (0, .302)): cylindre((x - .04, 0, .55), (x + .04, 0, .55), w, e if x == 0 else mat("#b8ab86", .7), n=30, parent=r)
        for t in range(4): q = vide(-.62, 0, .55, r); q.rotation_euler = (t * math.pi / 2, 0, 0); derive(q, 0, .1, .22, .2, e)
        boite(.08, 0, .1, .5, .16, .15, mat("#6a4329", .8, .25, 10, .2, motif="planche"), .02, 0, r); [cylindre((x, 0, .24), (x, 0, .3), .012, acier(), parent=r) for x in (-.1, .26)]; helice(r, -.2, 0, .18, .11)
        if i == 6: bombe(.05, .02)
    elif a == 6:
        m = mat("#5f6a52", .55, .12, 7, .08, .3); fuselage(r, 1.35, .13, .28, m, 1.0); aile(r, .1, .95, .34, .27, m, .05, .04, .5); aile(r, -.58, .36, .2, .3, m); derive(r, -.55, .33, .3, .24, e)
        for y in (.32, .6):
            for s in (-1, 1): cylindre((.05, s * y, .28 + y * .05), (.34, s * y, .28 + y * .05), .055, m, .05, 12, r); helice(r, .35, s * y, .28 + y * .05, .12)
        boule(.6, 0, .28, .1, mat("#9fc4d9", .1, 0, 3, 0, .4), n=3, parent=r); [boite(.08, s * .78, .328, .22, .16, .006, e, 0, 0, r) for s in (-1, 1)]; boite(.3, 0, .38, .2, .12, .06, mat("#26384a", .1), .02, 0, r)
        if i == 6: bombe(.05, .05)
    elif a == 8:
        m = mat("#333b43", .45, .06, 6, .04, .4); aile(r, .1, .95, .75, .25, m, .5, .07, .22); boule(.12, 0, .29, .14, m, 2.2, 1.0, .55, 3, parent=r); boite(.33, 0, .33, .1, .16, .04, mat("#46d6ff", lueur=2), .015, 0, r); [boite(-.2, s * .45, .318, .22, .1, .008, e, 0, 0, r) for s in (-1, 1)]; boite(-.05, 0, .37, .25, .14, .01, e, 0, 0, r)
        if i == 6: bombe(.05, .1)
    else:
        m = mat("#e4e8ec", .3, .05, 5, .04, .2, motif="panneau"); lu = mat("#4fd2ff", lueur=6); tour_de([(.02, .1), (.42, .16), (.68, .25), (.6, .31), (.3, .37), (.02, .39)], m, n=40, parent=r); tour_de([(.66, .24), (.7, .25), (.66, .262)], lu, n=40, parent=r); tour_de([(.5, .325), (.42, .345), (.42, .35), (.5, .33)], e, n=40, parent=r); boule(0, 0, .38, .2, mat("#1b3a4c", .1, 0, 3, 0, .5), 1, 1, .6, 3, parent=r); tour_de([(.2, .06), (.26, .1), (.2, .12)], lu, n=30, parent=r)
        if i == 6: feu(r, (0, 0, .1), np.array((0, 0, -1)), "#7fe6ff", 2.5)


if __name__ == "__main__":
    P = {"ballon": ((4, 6, 8), (150, 150, 74, 112)), "chasseur": ((6, 7, 9), (160, 126, 80, 82)), "bombardier": ((5, 6, 8, 9), (230, 170, 114, 116))}
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        ages, c = P[g]
        for a in ([int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else ages):
            planche(f"{g}_{a}", lambda r, i, a=a: globals()[g](a, r, i), *c, images=(5, 6), ombre=False)
