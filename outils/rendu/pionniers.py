#!/usr/bin/env python3
"""Les unités propres aux âges d'après la fusée. Poses : 0 à l'arrêt, 1 à 4 la marche, 5 et 6 l'action."""
import math, random, sys
import numpy as np
from base import *
from unites import *
from espace import _anneau

nuit = lambda: mat("#3a3f55", .3, .08, 7, .08, .5)
or_ = lambda: mat("#d9b45a", .3, .1, 8, .05, .8)
blanc = lambda: mat("#dfe4e8", .35, .06, 5, .05, .25, motif="panneau")
gris = lambda: mat("#4a545e", .4, .1, 6, .05, .7)


def _bras(g, d):
    """Les deux mains où l'on veut."""
    def f(b, i, ep, m, p, c):
        for e, q in zip(ep, (g, d)):
            coude = tuple((np.array(e) + np.array(q)) / 2 + np.array((-.02, .03 if q[1] > 0 else -.03, -.04))); bras(b, e, coude, q, m, m)
    return f


def foreur(r, i):
    """Une taupe d'acier : grosse vis à l'avant, chenilles, cabine et deux trappes."""
    n, g, o, e = nuit(), gris(), or_(), equipe(.72, .4); c = vide(0, 0, .01 * (i % 2), r); vis = acier("#c9ced3"); l = mat("#ffb23c", lueur=5)
    if i == 5: c.rotation_euler = (0, .25, 0)
    if i == 6: c.rotation_euler = (0, .55, 0); c.location = V(.05, 0, .05)
    for s in (-1, 1):
        boite(-.08, s * .27, .02, .82, .14, .2, g, .07, 0, c)
        for k in range(6): boite(-.42 + k * .14 + (i % 4) * .035, s * .27, .215, .05, .15, .02, n, 0, 0, c)
        for k in range(5): cylindre((-.38 + k * .15, s * .345, .11), (-.38 + k * .15, s * .36, .11), .05, o, n=12, parent=c)
    boite(-.12, 0, .13, .72, .42, .27, n, .07, 0, c); boite(-.22, 0, .39, .42, .34, .12, e, .05, 0, c); boite(.13, 0, .37, .12, .28, .11, mat("#8fd8ff", .1, 0, 3, 0, .2, .8), .03, 0, c)
    for s in (-1, 1): cylindre((-.3, s * .09, .5), (-.3, s * .09, .53), .07, o, n=16, parent=c); cylindre((-.48, s * .14, .3), (-.52, s * .14, .56), .03, g, n=8, parent=c); boule(.2, s * .15, .35, .03, l, n=2, parent=c)
    cylindre((.24, 0, .26), (.32, 0, .26), .22, o, n=24, parent=c); cylindre((.32, 0, .26), (.82, 0, .26), .2, vis, .012, 20, c)
    ps = [(.33 + .46 * t, .205 * (1 - t) * math.cos(t * 20 + i * .9), .26 + .205 * (1 - t) * math.sin(t * 20 + i * .9)) for t in np.linspace(0, .96, 60)]; segments(ps, np.linspace(.028, .008, 60), g, c)


def bouclier(r, i):
    """Fantassin lourd, un générateur au dos et un mur de lumière au bras."""
    b, n, o, e = blanc(), nuit(), or_(), equipe(.65); c = soldats()["melee_9"]; k = i in (5, 6); lu = mat("#4fc3ff", .1, 0, 3, 0, .8, .45)
    def arme(b_, i_, ep, m, p, c_):
        _bras((.1, -.16, .06), (.2, .12, .13))(b_, i_, ep, m, p, c_)
        q = vide(.25, .1, .12, b_); boite(0, 0, -.27, .015, .34, .58, lu, .02, 0, q)
        for y, z, w, h in ((0, -.285, .36, .025), (0, .3, .36, .025), (-.175, 0, .02, .6), (.175, 0, .02, .6)): boite(.0, y, z - (h / 2 if h > .1 else 0), .035, w, h, o, .005, 0, q)
        boule(.02, 0, .02, .05, mat("#bfeaff", lueur=5), .5, 1, 1, parent=q)
    c.update(arme=arme, cape=None, sac=None, epaules=o, cuirasse=e, pench=.05 if not k else .15); humain(c, i, r)
    boite(-.17, 0, .42, .14, .24, .28, n, .03, 0, r); cylindre((-.17, 0, .7), (-.17, 0, .86), .02, o, n=8, parent=r); _anneau(-.17, 0, .88, .075, .014, mat("#4fc3ff", lueur=5), "z", 24, r); boule(-.17, 0, .88, .035, mat("#bfeaff", lueur=6), parent=r)


def glacier(r, i):
    """Marcheur à quatre pattes : là où il pose le pied, l'eau gèle."""
    b, g, e = blanc(), gris(), equipe(.72, .4); gl = mat("#a9e6ff", .06, .1, 5, .05, .1, .55); l = mat("#5fd0ff", lueur=4); c = vide(0, 0, .015 * (i % 2), r)
    for x, s, k in ((.26, -1, 1), (.26, 1, -1), (-.28, -1, -1), (-.28, 1, 1)):
        ph = {1: 1, 2: .35, 3: -1, 4: -.35}.get(i, 0) * k; a = ph * .1; lev = max(0, -ph) * .09
        segments([(x, s * .2, .5), (x + a * .5 + (.05 if x > 0 else -.05), s * .36, .42 + lev), (x + a, s * .38, .06 + lev)], [.075, .06, .05], g, c); tour_de([(.12, 0), (.13, .03), (.07, .08)], b, x + a, s * .38, lev, 16, parent=c)
        for t in range(3): u = np.array((x + a + .07 * math.cos(t * 2.1), s * .38 + .07 * math.sin(t * 2.1), lev)); cylindre(tuple(u), tuple(u + np.array((.05 * math.cos(t * 2.1), .05 * math.sin(t * 2.1), .09))), .025, gl, .003, 6, c, lisse=False)
    boite(0, 0, .42, .72, .4, .22, b, .08, 0, c); boite(-.05, 0, .63, .5, .3, .08, e, .04, 0, c); boite(.34, 0, .44, .1, .3, .14, g, .03, 0, c); boite(.4, 0, .5, .02, .22, .04, l, 0, 0, c)
    for k in range(7):
        x = -.28 + k * .085; h = .2 + .13 * math.sin(k * 1.9) ** 2; cylindre((x, .05 * (-1) ** k, .7), (x - .07, .09 * (-1) ** k, .7 + h), .042, gl, .004, 6, c, lisse=False)
    q = (.62, 0, .4) if i != 6 else (.72, 0, .34); cylindre((.38, 0, .47), q, .05, g, .07, 14, c); cylindre(q, (q[0] + .03, 0, q[2] - .01), .075, gl, n=14, parent=c)
    if i in (5, 6):
        for k in range(6): t = k * 1.05; cylindre((q[0] + .03, 0, q[2]), (q[0] + .22, .1 * math.cos(t), .12 + .1 * math.sin(t)), .015, l, .003, 5, c)


def araignee(r, i):
    """Huit pattes, un gros électroaimant à la place du ventre."""
    n, o, e = nuit(), or_(), equipe(.7, .4); ro = mat("#c4382e", .35, .1, 6, .05, .5); l = mat("#ff5a3c", lueur=4); c = vide(0, 0, .02 * (i % 2) + (.05 if i == 6 else 0), r)
    for k in range(4):
        for s in (-1, 1):
            a = -.95 + k * .62; w = {1: .12, 2: .04, 3: -.12, 4: -.04}.get(i, 0) * (1 if (k + (s > 0)) % 2 else -1); lev = .08 if i in (1, 3) and w * (1 if i == 1 else -1) > 0 else 0
            if i in (5, 6) and k == 3: a, lev = .35, .3 if i == 6 else .16
            u = np.array((math.sin(a + w), s * math.cos(a + w), 0)); segments([tuple(u * .1 + np.array((.05, 0, .28))), tuple(u * .3 + np.array((.05, 0, .47 + lev * .5))), tuple(u * .52 + np.array((.05, 0, .02 + lev)))], [.034, .03, .012], n, c); boule(*(u * .3 + np.array((.05, 0, .47 + lev * .5))), .038, o, n=2, parent=c)
    boule(.14, 0, .3, .15, n, 1.1, 1, .8, 3, parent=c); boule(-.16, 0, .36, .2, e, 1.2, 1, .85, 3, parent=c)
    for z in range(4): _anneau(-.26 + z * .06, 0, .36, .185 - abs(z - 1.5) * .012, .016, mat("#b5672c", .35, .1, 10, .1, .85), "x", 26, c)
    for y, z in ((-.05, .36), (.05, .36), (-.09, .32), (.09, .32)): boule(.27, y, z, .02, l, n=2, parent=c)
    for s in (-1, 1): segments([(.26, s * .08, .25), (.38, s * .1, .22), (.42, s * .05, .16)], [.032, .03, .024], ro, c); boule(.42, s * .05, .16, .026, blanc(), n=2, parent=c)
    if i in (5, 6): segments([(.42, -.05, .16), (.46, -.02, .2), (.44, .02, .13), (.42, .05, .17)], [.009] * 4, l, c)


def sauteur(r, i):
    """Fantassin léger à réacteurs dorsaux ; l'image 6 est celle du vol."""
    n, o, e = nuit(), or_(), equipe(.65); c = soldats()["tir_12"]; c.update(sac=None, epaules=o, cuirasse=e, haut=e, manche=n, pench=.1 if i != 6 else .3); h = vide(0, 0, 0, r); humain(c, i, h)
    if i == 6: h.location = V(-.05, 0, .08)
    for s in (-1, 1):
        q = vide(-.16, s * .085, .5, h); q.rotation_euler = (0, .18 if i != 6 else .5, 0); cylindre((0, 0, -.14), (0, 0, .16), .06, blanc(), .05, 16, q); boule(0, 0, .16, .05, o, 1, 1, .8, parent=q); cylindre((0, 0, -.14), (0, 0, -.19), .035, n, .055, 14, q)
        boite(-.03, s * .09, -.02, .1, .1, .02, e, .005, 0, q)
        if i in (5, 6): cylindre((0, 0, -.19), (-.02, 0, -.42 if i == 6 else -.29), .045, mat("#ffb13c", lueur=9), .004, 12, q); cylindre((0, 0, -.19), (-.01, 0, -.3 if i == 6 else -.24), .028, mat("#fff3c4", lueur=14), .003, 10, q)


def mirage(r, i):
    """Une silhouette encapuchonnée, un prisme en main ; son manteau renvoie la lumière."""
    n = mat("#2c3350", .3, .1, 9, .1, .3); m = mat("#5fd6c8", .15, .5, 5, .05, .7, .25); l = mat("#8affea", lueur=5); e = equipe(.6); f = i in (5, 6)
    def arme(b_, i_, ep, m_, p, c_):
        d = (.2, .1, .3) if f else (.17, .1, .13); _bras((.12, -.13, .06) if not f else (.18, -.1, .3), d)(b_, i_, ep, m_, p, c_); q = np.array((.24, 0, .4)) if f else np.array(d) + np.array((.03, 0, .09))
        cylindre(tuple(q - (0, 0, .07)), tuple(q), .002, l, .05, 6, b_, lisse=False); cylindre(tuple(q), tuple(q + (0, 0, .09)), .05, l, .002, 6, b_, lisse=False)
        if f:
            for k in range(6): t = k * 1.047 + i * .5; boite(q[0] + .02, .17 * math.cos(t), q[2] + .17 * math.sin(t) - .02, .012, .05, .05, m, 0, t, b_)
    humain(dict(pant=n, haut=n, robe=n, tabard=e, cape=m, teint=2, poil=mat("#1f1712"), sans_cheveux=1, manche=m, bottes=1, chaus=n, epaules=m, ceinture=or_(), coiffe=lambda t: (capuche(m)(t), boite(.056, 0, -.005, .03, .09, .025, l, .005, 0, t)), arme=arme), i, r)


def tisseur(r, i):
    """Mystique de la gravité : robe sombre, une étoile éteinte entre les mains et des éclats en orbite."""
    n = mat("#241f3a", .7, .2, 14, .2); v = mat("#6a35c8", .5, .2, 14, .2); l = mat("#8a3cff", lueur=2.2); noir = mat("#07050d", .1, .1, 6, .03, .2, .5); e = equipe(.6); f = i in (5, 6)
    def arme(b_, i_, ep, m_, p, c_):
        z = .34 if f else .16; _bras((.17, -.12, z), (.17, .12, z))(b_, i_, ep, m_, p, c_); q = (.22, 0, z + .07); R = .085 if f else .065; boule(*q, R, noir, n=3, parent=b_); _anneau(*q, R * 1.55, .012, l, "z", 28, b_)
        for k in range(5 if not f else 9): t = k * 1.3 + i * .6; w = .2 if not f else .3; cylindre((q[0] + w * math.cos(t), w * math.sin(t), q[2] + .06 * math.sin(k * 2.)), (q[0] + w * math.cos(t) + .01, w * math.sin(t), q[2] + .06 + .06 * math.sin(k * 2.)), .02, l, .002, 5, b_, lisse=False)
    humain(dict(pant=n, haut=n, robe=n, tabard=e, cape=v, teint=4, poil=mat("#1f1712"), sans_cheveux=1, manche=v, chaus=n, epaules=or_(), ceinture=or_(), coiffe=lambda t: (capuche(v)(t), _anneau(0, 0, .15, .085, .011, l, "z", 28, t)), arme=arme), i, r)


def passeur(r, i):
    """Il porte dans le dos l'arc d'une porte, et l'ouvre du bâton."""
    b, n, o, e = blanc(), nuit(), or_(), equipe(.62); l = mat("#ffb23c", lueur=5); f = i in (5, 6); c = soldats()["melee_12"]
    def baton_(b_, a_, n_): tige(a_, n_, .34, .014, o, b_, .3); q = np.array(a_) + n_ * .4; _anneau(*q, .06, .014, o, "x", 24, b_); boule(*q, .03, l, parent=b_)
    c.update(pant=b, haut=b, robe=b, tabard=e, cuirasse=o, epaules=o, manche=b, sac=None, cape=None, coiffe=casque(o, .07, visiere=mat("#ffcf7a", lueur=2)), arme=geste_lance(baton_)); humain(c, i, r)
    _anneau(-.15, 0, .62, .25, .028, n, "x", 40, r); _anneau(-.13, 0, .62, .25, .012, l if f else mat("#ffb23c", lueur=2), "x", 40, r)
    for k in range(8): t = k * math.pi / 4 + .39; boite(-.15, .25 * math.cos(t), .62 + .25 * math.sin(t) - .02, .06, .045, .045, o, .008, 0, r)
    if f: cylindre((-.145, 0, .62), (-.15, 0, .62), .235, mat("#7a3cff", .1, 0, 3, 0, 2.2, .5), n=36, parent=r)


P = {"foreur": ((150, 116, 66, 84), 1.05), "bouclier": ((112, 112, 48, 88), 1.05), "glacier": ((150, 136, 70, 100), 1.05), "araignee": ((130, 104, 62, 76), 1.05), "sauteur": ((104, 108, 48, 82), 1.0),
     "mirage": ((104, 104, 46, 82), 1.0), "tisseur": ((112, 104, 48, 82), 1.0), "passeur": ((112, 116, 50, 90), 1.02)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P): c, k = P[g]; planche(f"{g}_0", globals()[g], *c, ech=k)
