#!/usr/bin/env python3
"""Navires et béliers. Trois directions par planche ; les navires n'ont que deux poses : au repos et en tir."""
import math, random, sys
import numpy as np
from base import *
from unites import planche, roues, bronze, acier, cuir, tissu, feu, segments, vide, humain, soldats


def coque(L, W, H, m, r, pointe=.5, arriere=.55, releve=.10, pont=None, angle=.82):
    """Coque ouverte au ras de l'eau ; x vers l'avant."""
    n = 18; bas, haut = [], []
    for i in range(n + 1):
        t = i / n * 2 - 1; x = t * L / 2
        k = (1 - max(0, (t - pointe) / (1 - pointe)) ** 2) if t > pointe else (1 - (1 - arriere) * max(0, (-t - .5) / .5) ** 2)
        w = W / 2 * max(.02, k); z = H + releve * abs(t) ** 3 * (1.3 if t > 0 else 1)
        bas.append((x * .93, w * angle, 0)); haut.append((x, w, z))
    vs = [V(*p) for p in bas] + [V(*p) for p in haut] + [V(p[0], -p[1], p[2]) for p in bas] + [V(p[0], -p[1], p[2]) for p in haut]
    N = n + 1; fs = []
    for i in range(n): fs += [(i, i + 1, N + i + 1, N + i), (2 * N + i, 2 * N + i + 1, 3 * N + i + 1, 3 * N + i)]
    fs += [(0, N, 3 * N, 2 * N), (n, N + n, 3 * N + n, 2 * N + n)]
    objet(vs, fs, m, parent=r)
    vs = [V(p[0], s * p[1] * .96, p[2] - .05) for p in haut for s in (-1, 1)]
    objet(vs, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], pont or mat("#a07848", .85, .28, 9, .2, motif="planche"), parent=r)
    for s in (-1, 1): segments([(p[0], s * p[1], p[2]) for p in haut], [.014] * N, mat("#4a3220") if pont is None else acier("#6a7178"), r)


def voile(x, z, w, h, m, r, bombe=.12, vergue=True):
    """Voile carrée gonflée par le vent."""
    n = 8; vs, fs = [], []
    for i in range(n + 1):
        for k in range(n + 1):
            u, v = k / n * 2 - 1, i / n; vs.append(V(x + bombe * (1 - u * u) * math.sin(math.pi * (.15 + v * .8)), u * w / 2 * (.88 + .12 * (1 - v)), z + h * v))
    for i in range(n):
        for k in range(n): q = i * (n + 1) + k; fs.append((q, q + 1, q + n + 2, q + n + 1))
    objet(vs, fs, m, True, parent=r)
    if vergue: cylindre((x, -w / 2 * 1.05, z + h), (x, w / 2 * 1.05, z + h), .016, cuir("#5b3a22"), n=7, parent=r)


def mat_(x, h, r, z=.1, ra=.022): cylindre((x, 0, z), (x, 0, h), ra, cuir("#6a4627"), ra * .6, 9, r)
def fanion(x, z, r): objet([V(x, 0, z), V(x - .18, .02, z - .03), V(x, 0, z - .08)], [(0, 1, 2)], equipe(.66), parent=r)
def rames(xs, W, r, z=.2):
    for x in xs:
        for s in (-1, 1): cylindre((x, s * W / 2, z), (x - .08, s * (W / 2 + .3), .0), .010, cuir("#8a643c"), .02, 6, r)
def tourelle(x, z, k, r, i, m, n=2, coul="#ffc14a"):
    tour_de([(.13 * k, 0), (.12 * k, .09 * k), (.07 * k, .13 * k)], m, x, 0, z, 16, parent=r)
    for y in ((-.04, .04) if n == 2 else (0,)):
        cylindre((x, y * k, z + .07 * k), (x + .36 * k, y * k, z + .12 * k), .020 * k, acier("#4b5056"), .016 * k, 8, r)
        if i == 6: feu(r, (x + .36 * k, y * k, z + .12 * k), np.array((1, 0, 0)), coul, 1.6 * k)


def peche(a, r, i):
    e = equipe(.64)
    if a == 0:
        for k in range(6): cylindre((-.42 + .03 * (k % 2), -.2 + k * .08, .05), (.42 + .04 * (k % 3), -.2 + k * .08, .05), .043, mat("#8a6540", .9, .3, 14, .4), parent=r)
        for x in (-.25, .25): boite(x, 0, .085, .04, .52, .025, cuir(), .004, 0, r)
        mat_(-.05, .78, r, .08); voile(-.03, .32, .42, .4, e, r, .08)
        boite(.25, .1, .1, .16, .14, .1, mat("#b08a4c", .95, .3, 30, .5), .01, .2, r); boule(.25, .1, .21, .05, mat("#9fb4bd", .4), 1.3, .6, .6, parent=r)
    elif a == 3:
        coque(1.0, .42, .2, mat("#7a5232", .85, .28, 10, .25, motif="planche"), r); mat_(.05, .95, r); voile(.08, .34, .5, .5, e, r)
        boite(-.32, 0, .16, .2, .24, .12, mat("#8a6540", .85), .01, 0, r); boule(-.12, .08, .2, .1, mat("#c9b98a", .95, .5, 40, .8), 1.3, 1, .5, 3, .2, parent=r)
    elif a == 5:
        coque(1.1, .44, .24, mat("#2f4a55", .6, .2, 8, .1, .3), r); boite(-.18, 0, .2, .3, .26, .28, mat("#e8dfcc", .7), .015, 0, r); boite(-.18, 0, .48, .36, .32, .03, e, .008, 0, r); boite(-.025, 0, .34, .012, .2, .08, mat("#1b2a38", .1), 0, 0, r)
        cylindre((-.4, 0, .2), (-.4, 0, .68), .055, mat("#22242a"), parent=r); cylindre((-.4, 0, .5), (-.4, 0, .57), .058, e, parent=r); mat_(.25, .7, r); cylindre((.25, 0, .6), (.52, 0, .42), .012, cuir(), parent=r); boule(.3, .02, .24, .1, mat("#c9b98a", .95, .5, 40, .8), 1.2, 1, .5, 3, .2, parent=r)
    else:
        b = mat("#dfe4e8", .35, .05, 5, .04, .2); coque(1.1, .46, .22, b, r, .35, .8, .06, mat("#59636c", .6)); boite(-.1, 0, .18, .4, .28, .2, b, .05, 0, r); boite(.08, 0, .27, .08, .24, .08, mat("#1b3a4c", .1), .02, 0, r); boite(-.15, 0, .38, .3, .22, .02, e, .006, 0, r)
        for s in (-1, 1): boite(0, s * .225, .1, .9, .012, .025, mat("#46d6ff", lueur=5), 0, 0, r)
        cylindre((-.35, 0, .2), (-.35, 0, .65), .02, b, parent=r); boule(-.35, 0, .68, .04, mat("#46d6ff", lueur=6), parent=r)


def navire(a, r, i):
    e, ef = equipe(.64), equipe(.5); bo = mat("#7a5232", .85, .28, 10, .25, motif="planche"); cr = mat("#efe6d0", .9, .12, 20, .15)
    if a == 1:
        coque(1.6, .44, .24, bo, r, .45, .5, .2); rames(np.linspace(-.5, .42, 7), .44, r); mat_(0, 1.05, r); voile(.03, .42, .72, .52, e, r, .14)
        cylindre((.7, 0, .06), (.98, 0, .05), .035, bronze(), .006, 8, r); segments([(-.74, 0, .36), (-.86, 0, .56), (-.76, 0, .7)], [.03, .025, .015], bo, r)
        for k in range(6):
            for s in (-1, 1): cylindre((-.42 + k * .15, s * .222, .24), (-.42 + k * .15, s * .24, .24), .06, ef if k % 2 else bronze(), n=14, parent=r)
        if i == 6: cylindre((.5, 0, .4), (.75, 0, .5), .008, cuir(), parent=r)
    elif a == 3:
        coque(1.5, .58, .34, bo, r, .4, .7, .14); mat_(0, 1.35, r, .1, .03); voile(.04, .55, .85, .62, e, r, .17); voile(.05, .82, .84, .1, cr, r, .17, False)
        for x, w in ((-.55, .36), (.55, .26)):
            boite(x, 0, .4, w, .42, .16, bo, .01, 0, r)
            for s in (-1, 1): [boite(x - w * .35 + k * w * .35, s * .2, .56, .06, .03, .07, bo, .004, 0, r) for k in range(3)]
        tour_de([(.06, 0), (.09, .08), (.08, .08), (.05, .02)], bo, 0, 0, 1.2, 14, parent=r); fanion(0, 1.45, r)
    elif a in (4, 5):
        coque(1.8, .56, .36, mat("#6a4329" if a == 4 else "#23282d", .7, .25, 10, .2, motif="planche"), r, .4, .75, .16)
        for s in (-1, 1):
            boite(-.05, s * .283, .22, 1.2, .012, .09, mat("#e0c070" if a == 4 else "#efe9da", .6), 0, 0, r)
            for k in range(6):
                cylindre((-.5 + k * .18, s * .26, .26), (-.5 + k * .18, s * .35, .26), .022, acier("#33383c"), n=9, parent=r)
                if i == 6 and k % 2: feu(r, (-.5 + k * .18, s * .35, .26), np.array((0, s, 0)), "#ffc14a", 1.1)
        boite(-.68, 0, .4, .4, .46, .2, bo, .012, 0, r); boite(-.68, 0, .6, .34, .4, .025, e, .005, 0, r); cylindre((.8, 0, .46), (1.12, 0, .62), .018, cuir(), parent=r)
        for x, h in (((-.42, 1.15), (.05, 1.42), (.48, 1.2)) if a == 4 else ((-.45, 1.1), (.5, 1.15))):
            mat_(x, h, r, .1, .024); voile(x + .03, .5, .66, (h - .5) * .55, cr if a == 4 else e, r, .12); voile(x + .03, .5 + (h - .5) * .6, .5, (h - .5) * .32, e if a == 4 else cr, r, .09)
        if a == 5: cylindre((.04, 0, .3), (.04, 0, .95), .08, mat("#1d1d1f"), parent=r); cylindre((.04, 0, .72), (.04, 0, .82), .084, e, parent=r)
        fanion(.05 if a == 4 else -.45, 1.5 if a == 4 else 1.2, r)
    elif a == 6:
        g = mat("#7f8b93", .55, .12, 7, .08, .4); coque(1.95, .46, .3, g, r, .25, .8, .10, mat("#6a5f52", .8, .2, 9, .1, motif="planche")); boite(-.1, 0, .26, .6, .3, .16, g, .015, 0, r); boite(.05, 0, .42, .26, .24, .2, g, .015, 0, r); boite(.185, 0, .52, .012, .2, .05, mat("#1b2a38", .1), 0, 0, r); boite(.05, 0, .62, .2, .2, .02, e, .004, 0, r)
        for x in (-.2, -.36): cylindre((x, 0, .4), (x - .03, 0, .74), .06, g, parent=r); cylindre((x - .02, 0, .62), (x - .027, 0, .69), .063, e, parent=r)
        cylindre((.04, 0, .6), (.04, 0, 1.05), .014, acier(), parent=r); cylindre((.04, -.1, .9), (.04, .1, .9), .008, acier(), parent=r); tourelle(.55, .27, 1, r, i, g); tourelle(.33, .33, .85, r, i, g); tourelle(-.62, .27, .9, r, 0, g)
    elif a == 8:
        n = mat("#47525c", .4, .08, 6, .04, .5); coque(1.9, .52, .26, n, r, .1, .85, .03, n, 1.12); v = [(-.45, .2, .24), (.35, .16, .24), (.2, .07, .62), (-.35, .09, .62)]
        vs = [V(*p) for p in v] + [V(p[0], -p[1], p[2]) for p in v]; objet(vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], n, False, .01, r)
        boite(-.08, 0, .625, .42, .13, .012, e, .002, 0, r); [boite(.05, s * .268, .15, 1.3, .01, .022, mat("#39d0e8", lueur=6), 0, 0, r) for s in (-1, 1)]; tourelle(.58, .24, 1, r, i, n, 1, "#5fe0ff"); boite(-.68, 0, .25, .3, .3, .02, e, .003, 0, r)
    else:
        b = mat("#e4e8ec", .3, .05, 5, .04, .2, motif="panneau"); lu = mat("#4fd2ff", lueur=7)
        for s in (-1, 1): boule(0, s * .24, .1, .12, b, 7, .8, .8, 3, parent=r); boite(0, s * .24, .02, 1.3, .1, .02, lu, 0, 0, r)
        boule(0, 0, .3, .2, b, 3.4, 1.15, .8, 3, parent=r); boule(.32, 0, .4, .12, mat("#1b3a4c", .1), 1.6, .9, .7, 3, parent=r); boite(-.2, 0, .44, .5, .16, .03, e, .01, 0, r); objet([V(-.55, 0, .4), V(-.25, 0, .42), V(-.62, 0, .85), V(-.72, 0, .85)], [(0, 1, 2, 3)], e, parent=r)
        for s in (-1, 1):
            cylindre((.1, s * .24, .22), (.75, s * .24, .24), .03, acier("#4a545e"), .022, 10, r)
            if i == 6: feu(r, (.75, s * .24, .24), np.array((1, 0, 0)), "#5fe0ff", 1.8)


def bombarde(a, r, i):
    e = equipe(.64); bo = mat("#5f4029", .85, .28, 10, .25, motif="planche"); me = acier("#4b5056")
    if a == 3:
        coque(1.7, .72, .34, bo, r, .4, .8, .12); mat_(-.5, 1.15, r); voile(-.47, .5, .66, .5, e, r); boite(.3, 0, .3, .8, .5, .05, bo, .01, 0, r)
        for s in (-1, 1): cylindre((.05, s * .17, .34), (.28, s * .13, .85), .03, bo, parent=r); cylindre((.55, s * .17, .34), (.3, s * .13, .85), .03, bo, parent=r)
        t = vide(.29, 0, .82, r); t.rotation_euler = (0, {6: .75}.get(i, -.75), 0); cylindre((0, 0, -.22), (0, 0, .6), .026, bo, .016, 8, t); boite(0, 0, -.4, .2, .2, .18, e, .02, 0, t); boule(0, 0, .62, .05, mat("#8d8c88", .9, .25, 6, .5), bosse=.4, parent=t)
    elif a == 4:
        coque(1.6, .72, .34, bo, r, .4, .8, .12); mat_(-.35, 1.3, r, .1, .028); voile(-.32, .5, .74, .4, mat("#efe6d0", .9, .12, 20), r); voile(-.32, .95, .56, .25, e, r, .09); boite(-.62, 0, .38, .28, .5, .16, bo, .01, 0, r); fanion(-.35, 1.38, r)
        for x in (.12, .45):
            t = vide(x, 0, .34, r); t.rotation_euler = (0, .75, 0); tour_de([(.13, 0), (.13, .06), (.1, .1), (.115, .32), (.08, .32), (.07, .1)], bronze(), 0, 0, 0, 18, parent=t)
            if i == 6: feu(t, (0, 0, .34), np.array((0, 0, 1)), "#ffc14a", 2.2)
    elif a == 6:
        g = mat("#6c777f", .55, .12, 7, .08, .4); coque(2.2, .62, .34, g, r, .3, .75, .1, mat("#6a5f52", .8, .2, 9, .1, motif="planche")); boite(-.2, 0, .3, .6, .4, .2, g, .015, 0, r); boite(-.05, 0, .5, .3, .3, .3, g, .015, 0, r); boite(.105, 0, .66, .012, .24, .06, mat("#1b2a38", .1), 0, 0, r); boite(-.05, 0, .8, .22, .24, .02, e, .004, 0, r)
        cylindre((-.36, 0, .5), (-.4, 0, .95), .085, g, parent=r); cylindre((-.385, 0, .78), (-.393, 0, .87), .088, e, parent=r); cylindre((-.05, 0, .8), (-.05, 0, 1.25), .016, acier(), parent=r)
        tourelle(.62, .3, 1.5, r, i, g); tourelle(.3, .42, 1.4, r, i, g); tourelle(-.75, .3, 1.4, r, 0, g)
    else:
        n = mat("#4c5862", .4, .08, 6, .04, .5, motif="panneau"); lu = mat("#46d6ff", lueur=7); coque(2.1, .7, .28, n, r, .15, .9, .03, n, 1.1); boite(-.6, 0, .26, .5, .44, .3, n, .04, 0, r); boite(-.35, 0, .4, .02, .36, .08, lu, 0, 0, r); boite(-.6, 0, .56, .36, .34, .02, e, .004, 0, r)
        t = vide(-.1, 0, .36, r); t.rotation_euler = (0, -.16, 0)
        for s in (-1, 1): boite(.45, s * .07, 0, 1.2, .06, .1, n, .008, 0, t); boite(.1, s * .36, .16 - .36, 1.5, .012, .025, lu, 0, 0, r)
        for k in range(7): boite(-.05 + k * .16, 0, -.01, .025, .2, .13, lu, .003, 0, t)
        boite(-.1, 0, -.04, .3, .34, .18, e, .02, 0, t)
        if i == 6: feu(t, (1.05, 0, .05), np.array((1, 0, 0)), "#7fe6ff", 3)


def transport(a, r, i):
    """Chaland à fond plat : large pont, rampe à l'avant."""
    e = equipe(.64); bo = mat("#7a5232", .85, .28, 10, .25, motif="planche"); me = acier("#4b5056")
    if a == 1:
        coque(1.5, .74, .22, bo, r, .55, .85, .08); mat_(-.35, 1.0, r); voile(-.32, .42, .72, .48, e, r, .12); rames(np.linspace(-.1, .45, 4), .74, r)
        boite(.1, 0, .16, .7, .5, .03, mat("#b98a52", .85, .25, 9, .2, motif="planche"), .005, 0, r); boite(.35, .2, .19, .14, .14, .12, mat("#94703f", .85), .01, .2, r)
        for s in (-1, 1): [cylindre((-.2 + k * .16, s * .37, .22), (-.2 + k * .16, s * .39, .22), .065, e if k % 2 else bronze(), n=14, parent=r) for k in range(5)]
    elif a == 4:
        coque(1.75, .8, .34, mat("#6a4329", .8, .25, 10, .2, motif="planche"), r, .5, .85, .1)
        for x, h in ((-.5, 1.25), (.15, 1.4)): mat_(x, h, r, .1, .028); voile(x + .03, .5, .82, .45, mat("#efe6d0", .9, .12, 20, .15), r, .13); voile(x + .03, .98, .6, .28, e, r, .1)
        boite(-.65, 0, .36, .3, .56, .2, bo, .012, 0, r); boite(.5, 0, .3, .4, .5, .05, mat("#3a2a1c", .9), .01, 0, r); fanion(.15, 1.48, r)
    elif a == 6:
        g = mat("#6f7b72", .6, .12, 7, .08, .4)
        for s in (-1, 1): boite(-.05, s * .33, 0, 1.6, .08, .34, g, .02, 0, r); boite(0, s * .375, .18, 1.1, .012, .1, e, 0, 0, r)
        boite(-.05, 0, 0, 1.6, .66, .12, mat("#565f59", .7, .12, 7, .08, .3), .01, 0, r); q = boite(.8, 0, .02, .06, .66, .42, g, .01, 0, r); q.rotation_euler = (0, .35, 0); boite(-.68, 0, .1, .32, .5, .42, g, .02, 0, r); boite(-.51, 0, .38, .012, .4, .08, mat("#1b2a38", .1), 0, 0, r); boite(-.68, 0, .52, .24, .3, .02, e, .003, 0, r); cylindre((-.75, .1, .5), (-.75, .1, .95), .012, me, parent=r)
    else:
        b = mat("#dfe4e8", .35, .05, 5, .04, .2, motif="panneau"); lu = mat("#46d6ff", lueur=5)
        boule(0, 0, .12, .5, mat("#2a2e33", .8, .1, 8, .1), 1.75, .85, .28, 3, parent=r); boite(0, 0, .16, 1.35, .6, .16, b, .05, 0, r); boite(.1, 0, .32, .8, .5, .1, mat("#59636c", .6), .02, 0, r); boite(-.5, 0, .3, .3, .46, .26, b, .05, 0, r); boite(-.34, 0, .42, .02, .36, .08, mat("#1b3a4c", .1), 0, 0, r); boite(-.5, 0, .56, .24, .34, .02, e, .004, 0, r)
        for s in (-1, 1): boite(0, s * .305, .22, 1.2, .012, .03, lu, 0, 0, r); tour_de([(.15, 0), (.16, .03), (.15, .1), (.13, .1), (.13, .0)], me, 0, 0, 0, 20, parent=(q := vide(-.72, s * .18, .45, r))); q.rotation_euler = (0, math.pi / 2, 0)


def belier(a, r, i):
    bo = mat("#7a5636", .85, .25, 12, .25); e = equipe(.62, .6); me = acier("#4b5056"); d = {5: -.16, 6: .2}.get(i, 0)
    if a in (1, 3):
        roues(r, (-.32, .32), .26, .13, bo, i)
        for s in (-1, 1):
            boite(0, s * .2, .12, .95, .05, .06, bo, .01, 0, r)
            for x in (-.4, .4): cylindre((x, s * .2, .16), (x, s * (.2 if a == 3 else .03), .62), .025, bo, parent=r)
        cylindre((-.4, 0, .62), (.4, 0, .62), .025, bo, parent=r)
        for x in (-.25, .25): cylindre((x, 0, .6), (x + d, 0, .33), .008, mat("#d8c69a"), parent=r)
        cylindre((-.5 + d, 0, .3), (.55 + d, 0, .3), .07, mat("#6a4627", .9, .3, 14, .4), parent=r)
        tour_de([(.085, 0), (.095, .1), (.05, .2), (.0, .22)], bronze() if a == 1 else me, 0, 0, 0, 14, parent=(q := vide(.53 + d, 0, .3, r))); q.rotation_euler = (0, math.pi / 2, 0)
        if a == 1:
            for s in (-1, 1): boite(-.05, s * .23, .2, .7, .02, .2, e, .006, 0, r)
        else:
            n = 7
            for s in (-1, 1):
                for k in range(n): boite(-.45 + k * .15, s * .16, .6, .14, .28, .02, cuir("#7d5a38" if k % 2 else "#6a4a2c"), .006, 0, r).rotation_euler = (s * .75, 0, 0)
                boite(0, s * .245, .22, .5, .015, .26, e, .004, 0, r)
            cylindre((-.52, 0, .7), (.52, 0, .7), .03, bo, parent=r); fanion(-.45, .95, r); cylindre((-.45, 0, .68), (-.45, 0, .97), .01, bo, parent=r)
    elif a == 5:
        roues(r, (-.3,), .24, .2, me, i, .05); roues(r, (.28,), .22, .14, me, i, .05); cylindre((-.15, 0, .38), (.35, 0, .38), .15, mat("#2f4a3a", .5, .15, 9, .1, .4), n=20, parent=r); boite(-.35, 0, .22, .34, .36, .42, e, .015, 0, r); boite(-.35, 0, .64, .42, .44, .03, bo, .01, 0, r)
        cylindre((.25, 0, .5), (.25, 0, .85), .045, mat("#1d1d1f"), .06, 12, r)
        for x in (-.05, .12, .3): cylindre((x, 0, .38), (x + .02, 0, .38), .156, bronze(), n=20, parent=r)
        cylindre((.35, 0, .3), (.62 + d, 0, .3), .05, me, parent=r); boite(.64 + d, 0, .14, .06, .34, .3, me, .01, 0, r)
    elif a == 6:
        k = mat("#6b6c4b", .6, .12, 7, .1, .3); no = mat("#1c1c1a", .85, .2, 20, .3)
        for s in (-1, 1): boite(-.05, s * .24, .02, .85, .15, .22, no, .08, 0, r); [cylindre((-.35 + q * .15, s * .318, .12), (-.35 + q * .15, s * .33, .12), .065, k, n=14, parent=r) for q in range(5)]
        boite(-.1, 0, .16, .75, .36, .22, k, .03, 0, r); boite(-.2, 0, .38, .36, .34, .24, k, .02, 0, r); boite(-.015, 0, .47, .012, .26, .07, mat("#1b2a38", .1), 0, 0, r); boite(-.2, 0, .62, .3, .28, .015, e, .004, 0, r); cylindre((-.4, .1, .38), (-.4, .1, .72), .025, no, parent=r)
        for s in (-1, 1): cylindre((.1, s * .2, .15), (.52 + d * .5, s * .2, .15), .03, me, parent=r)
        o = boite(.58 + d * .5, 0, .02, .05, .74, .36, me, .01, 0, r); boite(.61 + d * .5, 0, .3, .02, .7, .06, mat("#e0b030", .6), 0, 0, r)
    else:
        b = mat("#dfe4e8", .35, .06, 5, .05, .25, motif="panneau"); lu = mat("#7fe6ff", lueur=8)
        for s in (-1, 1): boite(-.05, s * .26, .08, .85, .14, .14, b, .05, 0, r); boite(-.05, s * .26, .03, .7, .1, .03, lu, 0, 0, r)
        boite(-.12, 0, .14, .7, .4, .3, b, .07, 0, r); boite(-.2, 0, .44, .4, .28, .03, e, .01, 0, r)
        q = vide(.25 + d * .5, 0, .28, r); q.rotation_euler = (0, math.pi / 2, 0)
        tour_de([(.2, 0), (.19, .1), (.12, .3), (.0, .5)], acier("#7f8a93"), 0, 0, 0, 7, parent=q)
        for z, w in ((.06, .205), (.18, .17), (.3, .125)): tour_de([(w, 0), (w, .025)], lu, 0, 0, z, 18, parent=q)
        if i == 6: feu(r, (.8, 0, .28), np.array((1, 0, 0)), "#7fe6ff", 2)


if __name__ == "__main__":
    P = {"peche": ((0, 3, 5, 8), (150, 130, 74, 92)), "navire": ((1, 3, 4, 5, 6, 8, 9), (230, 196, 114, 146)), "bombarde": ((3, 4, 6, 8), (240, 196, 118, 142)), "transport": ((1, 4, 6, 8), (230, 196, 114, 146)), "belier": ((1, 3, 5, 6, 9), (136, 112, 64, 78))}
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        ages, c = P[g]
        for a in ([int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else ages):
            planche(f"{g}_{a}", lambda r, i, a=a: globals()[g](a, r, i), *c, images=range(7) if g == "belier" else (5, 6))
