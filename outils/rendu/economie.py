#!/usr/bin/env python3
"""Mines, derricks, plateformes, fonderies, charrettes, navires marchands, épaves et trésors."""
import math, random, sys
import numpy as np
from base import *
import batiments as B
from batiments import masse, terre, tuiles, murs_pignon, bois, fer, mur, tonneau, caisse, cheminee, etendard, drapeau, decor, fenetre, palmier_antenne, parabole
from unites import planche, roues, acier, cuir, bronze, tissu, vide, segments, cheval, humain, chapeau
from marine import coque, voile, mat_, fanion


def _tas(x, y, c, n=9, r=.07, e=.13, m=.0):
    k = mat(c, .55 if m else .95, .25, 6, .4, m)
    for i in range(n): boule(x + random.uniform(-e, e), y + random.uniform(-e, e), r * .5 + random.uniform(0, r * .8), r * random.uniform(.7, 1.1), k, 1.1, 1, .8, 2, .5, i)


def _wagonnet(x, y, a, c="#f0b62e", axe="y"):
    m = bois(3) if a < 5 else mat("#6b7076", .5, .2, 9, .15, .6); l, w = (.2, .3) if axe == "y" else (.3, .2)
    boite(x, y, .1, l, w, .16, m, .012); _tas(x, y, c, 8, .05, .07, .6); [boule(x + random.uniform(-.06, .06), y + random.uniform(-.1, .1), .27, .05, mat(c, .4, .2, 8, .3, .6), n=1) for _ in range(7)]
    for s in (-1, 1):
        for t in (-1, 1):
            p = (x + s * .1, y + t * .1); cylindre((p[0], p[1], .07), (p[0] + s * .03, p[1], .07), .055, fer(), n=12)


def _rails(x0, y0, y1):
    for s in (-.075, .075): boite(x0 + s, (y0 + y1) / 2, .015, .018, abs(y1 - y0), .02, fer(), 0)
    for k in range(int(abs(y1 - y0) / .11)): boite(x0, min(y0, y1) + .05 + k * .11, .005, .24, .04, .014, bois(2), 0)


def mine(a):
    terre(2); random.seed(41); np.random.seed(41)
    r = mat("#7f7a70", .95, .28, 5, .7)
    if a < 8:  # le coteau où s'ouvre la galerie
        for k, (x, y, q, h) in enumerate([(-.5, -.55, .52, 1.1), (.15, -.6, .44, .95), (-.72, -.02, .36, .85), (.62, -.55, .3, .75), (-.7, .42, .22, .6)]): boule(x, y, q * h * .42, q, r, 1.05, .95, h, 3, .5, 60 + k, None, False, 1.9)
    if a < 5:
        b = bois(a); boite(-.05, -.12, 0, .56, .2, .56, mat("#0a0705", 1, 0), 0)
        for s in (-.36, .26): cylindre((s, .02, 0), (s * .96, .0, .62), .05, b); 
        cylindre((-.44, .02, .62), (.34, .02, .62), .055, b)
        for k in range(6): boite(-.05 + (k - 2.5) * .145, -.16, .68 - abs(k - 2.5) * .0, .135, .5, .03, b, .004)
        _rails(-.05, -.05, .92); _wagonnet(-.05, .55, a, "#c98f4a" if a < 3 else "#d7a93a")
        if a >= 3:  # treuil sous son toit
            for x, y in ((.45, .1), (.85, .1), (.45, .5), (.85, .5)): cylindre((x, y, 0), (x, y, .5), .03, b)
            tuiles(.65, .3, .5, .52, .52, .2, a, axe=0); cylindre((.43, .3, .32), (.87, .3, .32), .05, b); cylindre((.65, .3, .3), (.65, .3, .08), .008, cuir()); tonneau(.65, .3, 0, .07)
        else:
            _tas(.6, .35, "#8d8c88", 12, .08, .16); cylindre((.5, .62, 0), (.72, .5, .3), .014, b); boite(.72, .5, .29, .2, .03, .03, fer(), 0)
        etendard(-.05, .07, .3, "y", .0001, .0001) if False else drapeau(-.62, .62, .9, .3)
        _tas(.55, .8, "#c98f4a" if a < 3 else "#e0ae35", 7, .055, .09, .5)
    elif a < 8:  # chevalement et ses molettes
        f = fer(); masse(a, .5, -.05, .62, .8, .5, "tuiles", portes="y", axe=1, hr=.22); cheminee(.68, -.3, .5, .5, a)
        H = 1.3
        for x, y in ((-.42, -.15), (-.08, -.15), (-.42, .2), (-.08, .2)): cylindre((x * 1.25 + .05, y * 1.3, 0), (x * .8 - .05, y * .7, H), .03, f)
        cylindre((-.25, .02, H), (.42, .02, .25), .028, f); 
        for z in (.4, .8): boite(-.25, .02, z, .48 - z * .1, .46 - z * .1, .025, f, 0)
        for q in (-.07, .07): B.roue(-.25, .02 + q, H + .12, .19, f, "y")
        boite(-.25, .02, H - .02, .46, .36, .035, f, 0); cylindre((-.25, .02, H), (-.25, .02, .1), .01, f)
        boite(-.25, .02, 0, .42, .42, .1, mat("#6d6c6a", .9), .01); _rails(-.25, .25, .95); _wagonnet(-.25, .62, a, "#3a3b3f" if a == 5 else "#d7a93a")
        etendard(.5, .36, .12, "y", .26, .3); _tas(.35, .75, "#8f8a80", 9, .07, .13)
    else:  # foreuse et tapis roulant
        c = mat("#dfe3e8", .35, .06, 5, .05, .3, motif="panneau"); lu = mat("#46d6ff", lueur=8); o = mat("#e0922e", .45, .1, 5, .1, .3)
        for k, (x, y, q, h) in enumerate([(-.62, -.62, .42, .9), (.1, -.72, .3, .7)]): boule(x, y, q * h * .42, q, r, 1.05, .95, h, 3, .5, 60 + k, None, False, 1.9)
        tour_de([(.44, 0), (.44, .12), (.36, .2), (.3, .55), (.2, .62)], c, -.25, -.1, 0, 8, lisse=False); tour_de([(.31, 0), (.31, .05)], lu, -.25, -.1, .4, 30); tour_de([(.25, 0), (.24, .1)], equipe(.7, .4), -.25, -.1, .56, 24)
        cylindre((-.25, -.1, .6), (-.25, -.1, 1.35), .06, o); [tour_de([(.1, 0), (.1, .06)], fer(), -.25, -.1, z, 16) for z in (.75, .95, 1.15)]
        boite(-.25, -.1, 1.33, .32, .2, .16, c, .03); boite(-.25, .01, 1.38, .2, .02, .05, lu, 0)
        for k in range(8): boite(.1 + k * .085, .1 + k * .07, .3 + k * .035, .1, .2, .035, fer(), .005, .69)
        for k in range(4): boule(.18 + k * .15, .17 + k * .12, .4 + k * .06, .055, mat("#e8b93c", .35, .2, 8, .3, .8), n=1)
        boite(.72, .55, 0, .4, .4, .4, o, .03); boite(.72, .55, .4, .32, .32, .03, mat("#2a2622", .9), 0); _tas(.72, .55, "#e8b93c", 4, .03, .08, .8); [boule(.72 + random.uniform(-.12, .12), .55 + random.uniform(-.12, .12), .45, .06, mat("#e8b93c", .35, .2, 8, .3, .8), n=1) for _ in range(9)]
        parabole(-.7, .5, .3, .14); boite(-.7, .5, 0, .2, .2, .3, c, .02)


def foreuse(a, x, y):
    """Foreuse automatique plantée devant la mine : mât, vis et moteur."""
    f = fer() if a < 8 else mat("#dfe3e8", .35, .06, 5, .05, .3, motif="panneau"); o = mat("#b5402a", .5, .15, 8, .1, .4) if a < 8 else mat("#e0922e", .45, .1, 5, .1, .3); lu = mat("#ffb347" if a < 8 else "#46d6ff", lueur=7)
    boite(x, y, 0, .44, .44, .07, f, .015)
    for s in (-1, 1): boite(x + s * .13, y, .07, .05, .07, 1.0, o, .008)
    boite(x, y, 1.05, .36, .12, .07, o, .01); boite(x, y, .74, .2, .2, .2, f, .02); boite(x, y + .105, .8, .1, .012, .05, lu, 0)
    cylindre((x, y, .05), (x, y, .76), .028, f)
    for k in range(7): tour_de([(.02, 0), (.085, .015), (.02, .03)], f, x, y, .1 + k * .09, 18)
    boite(x + .3, y + .02, 0, .18, .26, .22, o, .02); cylindre((x + .3, y - .04, .2), (x + .3, y - .04, .42), .025, f); _tas(x - .05, y + .24, "#8f8a80", 9, .045, .1)


def derrick(a):
    terre(2); random.seed(3)
    if a == 5:
        b = mat("#6d4f33", .85, .28, 12, .3); H = 1.95; q0, q1 = .5, .12; X, Y = -.2, -.2
        C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; p = lambda c, z: (X + c[0] * (q0 + (q1 - q0) * z / H), Y + c[1] * (q0 + (q1 - q0) * z / H), z)
        for c in C: cylindre(p(c, 0), p(c, H), .035, b, .025)
        n = 6
        for k in range(n):
            z0, z1 = H * (1 - (1 - k / n) ** 1.0), H * (k + 1) / n
            for i in range(4): c, d = C[i], C[(i + 1) % 4]; cylindre(p(c, z1), p(d, z1), .018, b, n=6); cylindre(p(c, z0), p(d, z1), .013, b, n=6); cylindre(p(d, z0), p(c, z1), .013, b, n=6)
        boite(X, Y, H, .36, .36, .04, b, .005); B.roue(X, Y, H + .13, .1, fer(), "y"); cylindre((X, Y, H), (X, Y, .02), .018, fer()); drapeau(X, Y, .5, .3, H)
        boite(X, Y, 0, .8, .8, .05, bois(3), .01)
    else:
        c = mat("#dfe3e8", .35, .06, 5, .05, .3, motif="panneau"); lu = mat("#46d6ff", lueur=8); X, Y = -.2, -.2
        tour_de([(.5, 0), (.5, .1), (.4, .16), (.2, 1.35), (.24, 1.4), (.16, 1.6)], c, X, Y, 0, 8, lisse=False); [tour_de([(.02 + .4 - z * .17, 0), (.02 + .39 - z * .17, .04)], lu, X, Y, z, 30) for z in (.4, .8, 1.2)]; tour_de([(.25, 0), (.25, .08)], equipe(.7, .4), X, Y, 1.4, 20)
        boule(X, Y, 1.68, .08, lu, n=3)
    # balancier et citernes
    f = mat("#7a2f22", .5, .15, 8, .1, .4) if a == 5 else mat("#e0922e", .45, .1, 5, .1, .3); m = fer()
    for s in (-1, 1): cylindre((.55 + s * .13, .35 - s * .0, .0), (.55, .35, .5), .025, m)
    cylindre((.55, .05, .42), (.55, .72, .62), .04, f); boite(.55, .74, .44, .09, .1, .26, f, .03); cylindre((.55, .76, .46), (.55, .76, .03), .01, m); boite(.55, .02, .05, .2, .22, .3, f, .02)
    tour_de([(.2, 0), (.2, .38), (.1, .44), (0, .45)], mat("#8b8f92" if a == 5 else "#dfe3e8", .4, .15, 6, .1, .6, motif="tole"), -.62, .62, 0, 26); tour_de([(.205, 0), (.205, .07)], equipe(.7), -.62, .62, .2, 26)
    cylindre((-.42, .62, .08), (.1, .4, .08), .028, m); 
    for x, y in ((-.15, .75), (0, .82), (.12, .7)): tonneau(x, y, 0, .07)
    boule(.72, .82, .003, .15, mat("#08070a", .08, .1, 4, 0, .2), 1.3, .8, .03)


def plateforme(a):
    """Quatre piles dans l'eau : rien au sol."""
    j = mat("#d98a26" if a == 6 else "#e4e8ec", .55, .15, 7, .12, .3); f = fer(); H = .55; lu = mat("#46d6ff", lueur=8)
    for x in (-.72, .72):
        for y in (-.72, .72): cylindre((x, y, -.05), (x, y, H), .11, j, n=18); cylindre((x, y, 0), (x, y, .06), .14, mat("#e8f2f4", .9), n=18)
    for s in (-.72, .72): cylindre((-.72, s, .1), (.72, s, .45), .03, f); cylindre((-.72, s, .45), (.72, s, .1), .03, f); cylindre((s, -.72, .1), (s, .72, .45), .03, f); cylindre((s, -.72, .45), (s, .72, .1), .03, f)
    boite(0, 0, H, 1.8, 1.8, .13, mat("#7b8288" if a == 6 else "#cfd6dc", .6, .15, 6, .15, .4, motif="panneau"), .02); z = H + .13
    for s in (-1, 1):
        for d in range(7): p = -.85 + d * .283; cylindre((p, s * .86, z), (p, s * .86, z + .13), .01, j, n=5); cylindre((s * .86, p, z), (s * .86, p, z + .13), .01, j, n=5)
        boite(0, s * .86, z + .12, 1.74, .015, .015, j, 0); boite(s * .86, 0, z + .12, .015, 1.74, .015, j, 0)
    boite(-.5, -.45, z, .6, .65, .42, mat("#e9e6dc", .7, .1, 6, .1, .1, motif="tole"), .02); boite(-.5, -.45, z + .42, .52, .57, .04, equipe(.7), .01)
    for k in range(3): boite(-.68 + k * .18, -.12, z + .2, .1, .02, .1, mat("#1b2a38", .12) if a == 6 else lu, 0)
    Z = 1.2; X, Y = .32, -.35; C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; p = lambda c, u: (X + c[0] * (.27 - .2 * u / Z), Y + c[1] * (.27 - .2 * u / Z), z + u)
    m = mat("#c43d2a", .5, .1, 6, .1, .4) if a == 6 else mat("#dfe3e8", .35, .06, 5, .05, .4)
    for c in C: cylindre(p(c, 0), p(c, Z), .026, m)
    for k in range(5):
        for i in range(4): c, d = C[i], C[(i + 1) % 4]; cylindre(p(c, Z * (k + 1) / 5), p(d, Z * (k + 1) / 5), .013, m, n=6); cylindre(p(c, Z * k / 5), p(d, Z * (k + 1) / 5), .011, m, n=6)
    cylindre((X, Y, z), (X, Y, z + Z + .15), .025, f); boule(X, Y, z + Z + .2, .05, mat("#ff5a3c", lueur=8))
    cylindre((-.55, .5, z), (-.55, .5, z + .5), .05, j); cylindre((-.55, .5, z + .48), (.15, 1.0, z + .85), .028, j); cylindre((.14, .99, z + .84), (.14, .99, z + .3), .008, f)  # grue
    tour_de([(.3, 0), (.3, .03)], mat("#3d5a48", .8), .45, .5, z, 30); tour_de([(.24, 0), (.24, .004), (.2, .004), (.2, 0)], mat("#f2efe2", .7), .45, .5, z + .032, 30); [boite(.45 + s * .07, .5, z + .036, .03, .2, .004, mat("#f2efe2", .7), 0) for s in (-1, 1)]; boite(.45, .5, z + .036, .14, .03, .004, mat("#f2efe2", .7), 0)
    if a == 6: cylindre((-.8, -.8, z), (-1.05, -1.05, z + .75), .025, f); boule(-1.06, -1.06, z + .85, .1, mat("#ff9a2e", lueur=12), 1, 1, 1.7); boule(-1.06, -1.06, z + .82, .06, mat("#ffe9a0", lueur=16), 1, 1, 1.6)
    else: [boite(x, .87, H + .03, .3, .02, .05, lu, 0) for x in (-.5, 0, .5)]; parabole(-.5, -.45, z + .46, .16)
    cylindre((0, 0, 0), (0, 0, H), .07, f)


def fonderie(a):
    terre(2); random.seed(8); br = mat("#ff8a2a", lueur=11); vif = mat("#ffd070", lueur=15)
    if a < 5:  # bas-fourneau d'argile, soufflet et enclume
        ar = mat("#a4603c", .95, .3, 9, .5) if a < 3 else mur(3)
        tour_de([(.46, 0), (.44, .3), (.32, .75), (.24, 1.05), (.27, 1.1), (.2, 1.1), (.16, .8)], ar, -.35, -.35, 0, 30); [tour_de([(q, 0), (q, .05)], mat("#6d625a", .95, .3, 9, .5), -.35, -.35, z, 30) for z, q in ((.0, .5), (.48, .41))]
        boule(-.35, -.35, 1.04, .17, br, 1, 1, .4); boite(-.33, .1, 0, .24, .06, .24, br, .02); boite(-.33, .13, .03, .14, .03, .14, vif, .01)
        for x, y in ((.2, -.7), (.85, -.7), (.2, .05), (.85, .05)): cylindre((x, y, 0), (x, y, .62), .035, bois(a))
        tuiles(.52, -.33, .6, .85, .95, .28, a, axe=1) if a >= 2 else None; etendard(.52, .1, .28, "y", .26, .3)
        boite(.45, -.2, 0, .16, .3, .16, bois(2), .02); boite(.45, -.2, .16, .2, .34, .1, acier("#5b6066"), .02)
        cylindre((.1, .62, 0), (.1, .62, .18), .11, bois(2)); boite(.1, .62, .18, .3, .12, .09, acier("#4d5257"), .02); boite(.02, .62, .275, .16, .03, .02, br, 0)
        B.rondins(.6, .55, 4, .5); _tas(-.72, .5, "#2b2826", 10, .06, .12)
        for k in range(4): boite(.62 + (k % 2) * .13, .84, .0 + (k // 2) * .05, .11, .2, .05, acier("#aab0b5"), .01)
    elif a < 8:
        masse(a, .4, -.25, .95, 1.1, .6, "tuiles", portes="y", axe=1, hr=.28)
        br_ = mat("#7d4a38", .9, .2, 9, .4, motif="brique") if False else mat("#80503e", .9, .2, 9, .4); f = fer()
        tour_de([(.36, 0), (.36, .25), (.42, .5), (.34, 1.0), (.26, 1.3), (.3, 1.33), (.2, 1.36)], br_, -.45, -.4, 0, 30); [tour_de([(q, 0), (q, .05)], f, -.45, -.4, z, 30) for z, q in ((.25, .39), (.52, .43), (.95, .36), (1.3, .31))]
        boule(-.45, -.4, 1.36, .18, br, 1, 1, .35); cylindre((-.45, -.4, 1.1), (.2, -.55, .8), .05, f); cheminee(.65, -.55, .6, .85, a); cheminee(.2, -.6, .6, .7, a)
        boite(-.45, .0, 0, .22, .06, .2, br, .02); boite(-.45, .3, .01, .1, .62, .03, vif, .005); boite(-.45, .65, 0, .3, .24, .1, f, .01); boite(-.45, .65, .1, .22, .17, .012, vif, 0)
        etendard(.62, .32, .15, "y", .22, .34); [boite(.35 + (k % 3) * .14, .72, (k // 3) * .06, .11, .34, .06, acier("#aab0b5"), .01) for k in range(6)]; _tas(-.8, .55, "#1f1d1d", 9, .07, .1)
    else:
        c = mat("#dfe3e8", .35, .06, 5, .05, .3, motif="panneau"); lu = mat("#46d6ff", lueur=8)
        boite(.35, -.25, 0, 1.0, 1.1, .62, c, .04); boite(.35, -.25, .62, .85, .95, .05, equipe(.7, .4), .02); [boite(.0 + k * .24, .31, .34, .15, .02, .08, lu, 0) for k in range(4)]
        tour_de([(.4, 0), (.4, .5), (.3, .62), (.3, .75)], mat("#7c868f", .4, .1, 6, .1, .5, motif="panneau"), -.5, -.3, 0, 28); boule(-.5, -.3, .74, .27, br, 1, 1, .3)
        for k in range(3): t = 2.1 * k; cylindre((-.5 + .13 * math.cos(t), -.3 + .13 * math.sin(t), .7), (-.5 + .13 * math.cos(t), -.3 + .13 * math.sin(t), 1.35), .035, mat("#3b3f44", .6)); 
        boite(-.5, -.3, 1.35, .42, .42, .07, c, .02); boite(-.5, .3, .03, .14, .7, .05, vif, .01); boite(-.5, .3, 0, .22, .74, .04, fer(), .01)
        [boite(.2 + (k % 3) * .16, .7, (k // 3) * .07, .13, .36, .07, acier("#c9ced3"), .01) for k in range(6)]


# ---------------------------------------------------------------- commerce

def _ballots(c, xs, z, a):
    for k, x in enumerate(xs):
        for s in (-1, 1):
            q = ["#b98a4e", "#a02638", "#c9a24a", "#5a7d8a"][(k * 2 + (s > 0)) % 4]
            boite(x, s * .09, z, .15, .15, .13, mat(q, .9, .25, 18, .3), .035, .1 * s, c)


def charrette(a, r, i):
    c = vide(0, 0, 0, r); i0 = i - 5
    if a == 2:
        bo = mat("#7a5636", .85, .25, 12, .25)
        ch = vide(.42, 0, 0, c); ch.scale = (.82,) * 3; cheval(ch, 1 + i0 * 2, "#7d5a3a")
        q = vide(-.33, 0, 0, c); roues(q, (0,), .24, .17, bo, i)
        boite(0, 0, .2, .62, .4, .04, bo, .008, 0, q); [boite(0, s * .2, .24, .62, .025, .12, bo, .005, 0, q) for s in (-1, 1)]
        for s in (-1, 1): cylindre((.28, s * .13, .24), (.85, s * .13, .33), .014, bo, parent=q)
        _ballots(q, (-.2, .0, .2), .25, a); n = 9; t = tissu("#e6dcc2")
        vs = [V(x, .22 * math.cos(math.pi * k / n), .36 + .24 * math.sin(math.pi * k / n)) for x in (-.33, .1) for k in range(n + 1)]
        objet(vs, [(k, k + 1, n + 2 + k, n + 1 + k) for k in range(n)], t, True, parent=q); boite(-.12, 0, .602, .1, .12, .012, equipe(.7), .003, 0, q)
        for x in (-.28, .05): segments([(x, .225 * math.cos(math.pi * k / n), .36 + .245 * math.sin(math.pi * k / n)) for k in range(n + 1)], [.012] * (n + 1), equipe(.7), q)
    else:
        no = mat("#1c1c1a", .85, .2, 20, .3); k = mat("#7d2f28" if a == 5 else "#dfe4e8", .45, .1, 6, .08, .3); vi = mat("#1b2a38", .1, 0, 3, 0, .6)
        if a == 5:
            for x in (-.34, -.12, .36):
                for s in (-1, 1): cylindre((x, s * .15, .1), (x, s * .23, .1), .1, no, n=18, parent=c); cylindre((x, s * .225, .1), (x, s * .238, .1), .045, acier("#8b8f92"), n=12, parent=c)
            boite(0, 0, .12, .98, .3, .06, no, .01, 0, c); boite(.22, 0, .18, .2, .38, .32, k, .03, 0, c); boite(.42, 0, .18, .24, .28, .17, k, .05, 0, c); boite(.325, 0, .33, .014, .3, .12, vi, 0, 0, c); [boite(.22, s * .19, .34, .12, .012, .11, vi, 0, 0, c) for s in (-1, 1)]
            boite(.548, 0, .2, .012, .2, .12, acier("#c9ced3"), 0, 0, c); [boule(.545, s * .11, .27, .03, mat("#fff0c0", lueur=3), parent=c) for s in (-1, 1)]
            bo = mat("#8a6a44", .85, .25, 12, .25); boite(-.2, 0, .18, .6, .42, .04, bo, .006, 0, c); [boite(-.2, s * .2, .22, .6, .02, .14, bo, .004, 0, c) for s in (-1, 1)]; _ballots(c, (-.4, -.22, -.04), .22, a); boite(-.22, 0, .35, .46, .36, .1, equipe(.7), .05, 0, c)
        else:
            lu = mat("#46d6ff", lueur=8)
            for x in (-.4, -.14, .12, .38):
                for s in (-1, 1): cylindre((x, s * .15, .09), (x, s * .235, .09), .09, no, n=18, parent=c); cylindre((x, s * .234, .09), (x, s * .24, .09), .055, lu, n=16, parent=c)
            boite(0, 0, .11, 1.0, .34, .08, k, .03, 0, c); boite(.4, 0, .19, .2, .34, .24, k, .06, 0, c); boite(.505, 0, .3, .014, .26, .06, lu, 0, 0, c)
            boite(-.1, 0, .19, .7, .38, .32, equipe(.6, .45), .02, 0, c); [boite(-.1 + q * .2, 0, .19, .02, .39, .325, k, .002, 0, c) for q in (-1.4, 0, 1.4)]


def rover(a, r, i):
    """Rover d'exploration : six roues grillagées, mât à caméras, panneau solaire, benne et foreuse à l'avant."""
    fore = i >= 5; c = vide(0, 0, .008 * (i % 2), r); al = mat("#d7dade", .4, .1, 8, .1, .5); go = mat("#d9a63a", .3, .35, 22, .5, .9); no = mat("#22252a", .6, .15, 14, .2, .4); lu = mat("#ffb347", lueur=8); bl = mat("#8fd8ff", .08, 0, 3, 0, .2, .6)
    for s in (-1, 1):
        segments([(.42, s * .25, .13), (.2, s * .24, .27), (-.02, s * .25, .13)], [.022] * 3, al, c); segments([(.2, s * .24, .27), (-.22, s * .24, .25), (-.42, s * .25, .13)], [.022] * 3, al, c)
        for x in (.42, -.0, -.42):
            cylindre((x, s * .25, .13), (x, s * .37, .13), .125, no, n=22, parent=c); cylindre((x, s * .366, .13), (x, s * .378, .13), .085, al, n=18, parent=c); cylindre((x, s * .37, .13), (x, s * .386, .13), .03, equipe(.7), n=10, parent=c)
            for k in range(9): t = k * 2 * math.pi / 9 + (i % 4) * .175; boite(x + .125 * math.cos(t), s * .31, .13 + .125 * math.sin(t) - .009, .018, .12, .018, al, 0, 0, c)
    boite(0, 0, .22, .78, .36, .15, go, .02, 0, c); boite(0, 0, .37, .82, .40, .03, al, .008, 0, c); boite(.0, .186, .25, .6, .014, .08, equipe(.7), 0, 0, c); boite(.0, -.186, .25, .6, .014, .08, equipe(.7), 0, 0, c)
    boite(-.26, 0, .40, .30, .36, .13, equipe(.65, .45), .02, 0, c); random.seed(3)
    for k in range(9): boule(-.26 + random.uniform(-.1, .1), random.uniform(-.12, .12), .53, .05, mat("#8a7a68" if k % 3 else "#c9a552", .8, .3, 8, .5), n=2, parent=c)
    p = vide(-.05, 0, .44, c); p.rotation_euler = (.38, 0, 0); cylindre((-.05, 0, .38), (-.05, 0, .47), .018, al, parent=c)
    m = vide(.27, -.1, 0, c); cylindre((0, 0, .39), (0, 0, .82), .02, al, parent=m); boite(.02, 0, .80, .09, .22, .1, al, .02, 0, m)
    for s in (-1, 1): cylindre((.06, s * .055, .85), (.085, s * .055, .85), .034, bl, n=14, parent=m)
    d = vide(-.02, .04, 0, c); cylindre((0, 0, .39), (0, 0, .62), .014, al, parent=d); tour_de([(.01, 0), (.09, .03), (.15, .08), (.155, .085)], al, .0, 0, .62, 24, parent=d); cylindre((0, 0, .63), (0, 0, .76), .008, al, parent=d); boule(0, 0, .77, .018, lu, n=2, parent=d)
    for s in (-1, 1): boule(.40, s * .13, .31, .034, mat("#fff2cc", lueur=6), n=2, parent=c)
    b = [(.36, .1, .38), (.52, .1, .52), (.66, .08, .34 if not fore else .22)] if fore else [(.36, .1, .38), (.50, .1, .54), (.58, .1, .42)]
    segments(b, [.026, .022, .02], al, c); boule(*b[1], .032, no, n=2, parent=c); q = b[2]; cylindre(q, (q[0] + .01, q[1], q[2] - .06), .045, no, n=14, parent=c); cylindre((q[0] + .01, q[1], q[2] - .06), (q[0] + .015, q[1], q[2] - .2), .036, acier("#c9ced3"), .004, 12, c)
    if fore:
        random.seed(i)
        for k in range(10): boule(.68 + random.uniform(-.14, .14), .08 + random.uniform(-.14, .14), random.uniform(.02, .16), random.uniform(.015, .035), mat("#a39a8c", .95, .3, 9, .4), n=1, parent=c)
        boule(q[0] + .01, q[1], .03, .035, lu, n=2, parent=c)


def marchand(a, r, i):
    c = vide(0, 0, .01 * (i - 5), r)
    if a == 3:
        coque(1.35, .5, .3, mat("#80502c", .85, .28, 10, .3, motif="planche"), c, .35, .6, .14); boite(-.46, 0, .28, .3, .4, .15, mat("#8f6238", .85, .28, 9, .25, motif="planche"), .02, 0, c)
        mat_(.02, 1.15, c); voile(.03, .5, .72, .5, mat("#e9dfc8", .9, .1, 12, .1), c, .15); fanion(.02, 1.2, c); boite(.17, 0, .68, .012, .24, .22, equipe(.65), 0, 0, c)
        _ballots(c, (-.18, .22, .38), .26, a); [cylindre((-.05, s * .13, .27), (-.05, s * .13, .4), .06, mat("#8a5f35", .8, .25, 12, .2), n=14, parent=c) for s in (-1, 1)]
    elif a == 5:
        coque(1.6, .46, .3, mat("#23282d", .5, .15, 8, .1, .3), c, .5, .7, .08, pont=mat("#a07848", .85, .28, 9, .2, motif="planche"), angle=.9); boite(0, 0, .02, 1.42, .4, .05, mat("#8a2d22", .6), .02, 0, c)
        boite(-.32, 0, .27, .4, .3, .17, mat("#efe9da", .6, .08, 6, .1), .02, 0, c); boite(-.24, 0, .44, .16, .26, .13, mat("#efe9da", .6, .08, 6, .1), .02, 0, c); boite(-.155, 0, .48, .012, .2, .06, mat("#1b2a38", .1), 0, 0, c)
        cylindre((-.4, 0, .42), (-.42, 0, .85), .075, mat("#23282d", .6), n=18, parent=c); cylindre((-.415, 0, .68), (-.418, 0, .77), .08, equipe(.7), n=18, parent=c)
        for k in range(4): boule(-.46 - k * .07, 0, .93 + k * .07, .07 + k * .02, mat("#c9c9c9", 1, .05, 4, .1), n=2, parent=c)
        _ballots(c, (.05, .22, .39), .24, a); mat_(.55, .8, c, .2, .015); cylindre((.55, 0, .7), (.2, 0, .55), .012, fer(), parent=c)
    else:
        coque(1.75, .5, .28, mat("#1f4a66", .5, .1, 8, .1, .3), c, .6, .85, .06, pont=mat("#6c757c", .7), angle=.92); boite(0, 0, .02, 1.6, .46, .04, mat("#8a2d22", .6), .02, 0, c); random.seed(4)
        cs = [equipe(.65, .5), mat("#c9ced4", .5, .1, 4, .1, .3, motif="tole"), mat("#d98b2f", .5, .1, 4, .1, .3, motif="tole"), mat("#3d8f6a", .5, .1, 4, .1, .3, motif="tole"), equipe(.55, .5)]
        for q in range(5):
            for s in (-1, 0, 1):
                for h in range(3 if q in (1, 2) else 2): boite(-.22 + q * .2, s * .145, .25 + h * .125, .185, .135, .12, cs[(q * 3 + s + h * 2) % 5], .004, 0, c)
        boite(-.6, 0, .25, .2, .42, .5, mat("#eef1f4", .4, .06, 5, .05, .2), .02, 0, c); boite(-.495, 0, .64, .012, .38, .06, mat("#46d6ff", lueur=5), 0, 0, c); cylindre((-.68, 0, .7), (-.68, 0, .95), .04, equipe(.7), n=12, parent=c)


# ---------------------------------------------------------------- gisements

def _brule(): return mat("#3a3633", .9, .35, 9, .5, .35)
def epave_0():
    """Carcasse de véhicule calcinée."""
    random.seed(2); m = _brule(); r_ = mat("#6e4128", .95, .35, 9, .5, .2); r = vide(); r.rotation_euler = (.12, -.1, .5)
    boite(0, 0, .02, .8, .42, .2, m, .03, 0, r); boite(-.05, .02, .2, .4, .34, .15, r_, .04, .3, r); cylindre((.1, .05, .3), (.55, .28, .22), .028, m, parent=r)
    for x in (-.3, 0): cylindre((x, .22, .1), (x, .3, .1), .1, mat("#191817", .95, .2, 12, .3), n=16, parent=r)
    cylindre((.42, .5, .02), (.42, .5, .08), .1, mat("#191817", .95, .2, 12, .3), n=16); boite(.45, -.35, 0, .22, .16, .03, r_, .01, .7); boite(-.5, .35, 0, .18, .12, .04, m, .01, .2)
    for k in range(5): boule(-.1 + k * .03, 0, .45 + k * .11, .08 + .025 * k, mat("#57534f", 1, .1, 4, .1), n=2, bosse=.25, graine=k)
    [boule(random.uniform(-.2, .2), random.uniform(-.1, .15), .33, .03, mat("#ff7a2a", lueur=9), n=1) for _ in range(5)]
def epave_1():
    """Avion écrasé."""
    random.seed(5); m = mat("#7f868b", .5, .3, 9, .3, .6); b = _brule(); r = vide(0, 0, 0); r.rotation_euler = (.1, .16, .45)
    cylindre((-.5, 0, .2), (.32, 0, .12), .07, m, .13, 18, r); cylindre((.32, 0, .12), (.44, 0, .1), .13, b, .06, 18, r)
    boite(.1, .34, .1, .24, .62, .03, m, .008, .15, r); boite(-.5, 0, .22, .14, .025, .24, m, .008, 0, r); boite(-.48, .0, .22, .12, .34, .02, m, .005, 0, r); boite(.3, -.5, 0, .3, .24, .03, b, .008, .9); boite(.55, .1, 0, .06, .42, .03, b, .01, .4)
    for k in range(5): boule(.25 - k * .02, 0, .35 + k * .11, .07 + .025 * k, mat("#57534f", 1, .1, 4, .1), n=2, bosse=.25, graine=k)


def _planches(n, e, graine, z=0.0):
    random.seed(graine); cs = [mat(c, .88, .3, 11, .35, motif="planche") for c in ("#8a6238", "#6f4c2b", "#a57a4a")]
    for k in range(n): q = vide(random.uniform(-e, e), random.uniform(-e, e), z + .02 + .02 * (k % 4)); q.rotation_euler = (random.uniform(-.12, .12), random.uniform(-.2, .2), random.uniform(0, 3.1)); boite(0, 0, 0, random.uniform(.3, .55), .07, .03, cs[k % 3], .004, 0, q)


def debris_0():
    """Charpente brisée et roue tombée."""
    b = mat("#7a5636", .88, .3, 12, .35); _planches(11, .28, 3)
    for x0, y0, z0, x1, y1, z1 in ((-.45, -.2, .04, .2, -.05, .24), (-.1, .35, .04, .3, -.25, .16), (.45, .2, .05, -.15, .1, .2)): cylindre((x0, y0, z0), (x1, y1, z1), .038, b)
    n = 14
    segments([(.36 + .19 * math.cos(2 * math.pi * k / n), .32 + .12 * math.sin(2 * math.pi * k / n), .12 + .13 * math.sin(2 * math.pi * k / n)) for k in range(n + 1)], [.024] * (n + 1), b, vide())
    for k in range(3): t = math.pi * k / 3; cylindre((.36 + .18 * math.cos(t), .32 + .11 * math.sin(t), .12 + .12 * math.sin(t)), (.36 - .18 * math.cos(t), .32 - .11 * math.sin(t), .12 - .12 * math.sin(t)), .013, b)
    cylindre((-.36, .22, .05), (-.2, .4, .07), .02, cuir())


def debris_1():
    """Tas de poutres, toile déchirée."""
    b = mat("#6d4c2e", .88, .3, 12, .35); _planches(9, .3, 8)
    for k in range(4): a = .5 + k * .35; cylindre((-.35 * math.cos(a), -.35 * math.sin(a), .04 + .03 * k), (.38 * math.cos(a), .38 * math.sin(a), .1 + .06 * k), .04, b)
    boule(-.1, .18, .1, .2, tissu("#d9cfb4"), 1.3, .8, .3, 3, .5, 5); boite(.34, -.24, 0, .17, .17, .14, bois(2), .01, .5)


def flottant_0():
    _planches(8, .3, 12, -.02); b = mat("#7a5636", .8, .3, 12, .3)
    cylindre((-.45, .1, .02), (.4, -.15, .06), .045, b); tour_de([(.08, -.12), (.105, 0), (.08, .12)], mat("#8a5f35", .7, .25, 12, .2), .28, .28, .05, 16)
    boule(-.12, -.12, .03, .2, tissu("#e2d9c2"), 1.4, .7, .22, 3, .5, 7)


def flottant_1():
    _planches(7, .3, 21, -.02); b = mat("#6d4c2e", .8, .3, 12, .3)
    for k in range(4): cylindre((-.28 + k * .16, -.2, .0), (-.24 + k * .16, -.12 + .03 * k, .26 - .04 * k), .026, b)  # membrures de la coque
    cylindre((-.38, -.2, .03), (.36, -.2, .05), .04, b); boite(.22, .28, -.03, .16, .16, .14, bois(2), .01, .4)


def coffre():
    b = mat("#7a4a26", .75, .28, 10, .3, motif="planche"); o = mat("#d8a83a", .3, .12, 9, .1, .9); g = mat("#ffd452", .25, .1, 8, .05, .9); r = vide(); r.rotation_euler = (0, 0, .15); random.seed(3)
    boite(0, 0, 0, .56, .36, .26, b, .01, 0, r); [boite(x, 0, 0, .04, .375, .265, o, .004, 0, r) for x in (-.2, .2)]; boite(0, .185, .13, .09, .02, .1, o, .004, 0, r)
    for k in range(60): cylindre(*(lambda x, y, z: ((x, y, z), (x + .004, y + .003, z + .012)))(random.uniform(-.23, .23), random.uniform(-.13, .13), .25 + random.uniform(0, .06)), .03, g, n=10, parent=r)
    q = vide(0, -.18, .27, r); q.rotation_euler = (1.15, 0, 0)
    n = 8; vs = [V(x, .18 - .18 * math.cos(math.pi * k / n), .15 * math.sin(math.pi * k / n)) for x in (-.28, .28) for k in range(n + 1)]
    objet(vs, [(k, k + 1, n + 2 + k, n + 1 + k) for k in range(n)] + [tuple(range(n + 1)), tuple(range(n + 1, 2 * n + 2))], b, parent=q); [segments([(x, .18 - .185 * math.cos(math.pi * k / n), .155 * math.sin(math.pi * k / n)) for k in range(n + 1)], [.018] * (n + 1), o, q) for x in (-.2, .2)]
    for k in range(9): t = random.uniform(.2, 1.6); cylindre((.38 * math.cos(t), .33 * math.sin(t), 0), (.38 * math.cos(t) + .003, .33 * math.sin(t), .014), .03, g, n=10)
    [boule(x, .02, .32, .035, mat(c, .1, .05, 5, 0, .2), n=1) for x, c in ((-.1, "#d02a48"), (.08, "#2a7ad0"))]


def ruines():
    p = mat("#cfc3a6", .95, .25, 7, .5); v = mat("#6f8a45", .95, .4, 12, .4); random.seed(6)
    for x, y, h in ((-.3, -.3, .85), (.25, -.35, .5), (-.35, .2, .32)):
        boite(x, y, 0, .24, .24, .07, p, .02); tour_de([(.085, 0), (.075, h)], p, x, y, .07, 12, lisse=False); boule(x, y, h + .07, .07, v, 1.2, 1.2, .4, 2, .4)
    boite(-.3, -.3, .92, .24, .24, .07, p, .02); q = vide(.15, .25, .09); q.rotation_euler = (0, math.pi / 2, .5); tour_de([(.08, -.25), (.075, .25)], p, 0, 0, 0, 12, parent=q, lisse=False)
    for k in range(9): boite(random.uniform(-.4, .45), random.uniform(-.1, .45), 0, .13, .1, .08, p, .02, random.uniform(0, 3))
    for k in range(6): boule(random.uniform(-.45, .45), random.uniform(-.45, .45), .02, .06, v, 1.4, 1.2, .5, 2, .5, k)


def nappe():
    """Le pétrole suinte : taches irisées, bulles et une bouée."""
    random.seed(9)
    for x, y, q in ((0, 0, .5), (.33, .2, .26), (-.36, .18, .24), (.1, -.38, .25)): boule(x, y, 0, q, mat("#0d0b12", .06, .15, 3, 0, .5), 1.15, .9, .012, 3, .2, int(q * 50))
    for x, y, q, c in ((.05, .05, .33, "#3a2a63"), (-.15, .12, .2, "#2a5a5f"), (.24, .16, .15, "#6a4a22")): boule(x, y, .006, q, mat(c, .08, .1, 3, 0, .6), 1.2, .7, .012, 3, .2, 4)
    for k in range(9): boule(random.uniform(-.3, .3), random.uniform(-.25, .3), .015, random.uniform(.025, .06), mat("#15121c", .05, 0, 3, 0, .3), 1, 1, .75, 2)
    j = mat("#e0a021", .5, .1, 6, .1, .2); tour_de([(.02, 0), (.12, .03), (.12, .09), (.04, .13), (.03, .32)], j, -.42, -.36, 0, 18); boule(-.42, -.36, .37, .04, mat("#ff5a3c", lueur=8), n=2)


def decor_etoile():
    """L'étoile tombée : cratère fumant, terre soulevée et pierre qui brille."""
    random.seed(12); t = mat("#4a3a2a", .98, .35, 8, .6); n = mat("#1d1815", .98, .3, 8, .5)
    tour_de([(0, .02), (.62, .03), (.78, .13), (.95, .1), (1.15, .0)], t, n=40); tour_de([(0, .035), (.5, .04), (.66, .07)], n, n=40)
    for k in range(34): a = random.uniform(0, 6.3); q = random.uniform(.72, 1.15); boule(q * math.cos(a), q * math.sin(a), .1, random.uniform(.05, .13), t, 1, 1, .8, 2, .5, k)
    e = mat("#8fe6ff", lueur=5); f = mat("#5a6672", .5, .3, 9, .4, .7); boule(0, 0, .14, .24, f, 1.1, .9, .85, 3, .6, 3)
    for k in range(9): a = k * .7; boule(.17 * math.cos(a), .15 * math.sin(a), .16 + .07 * math.sin(k * 2.1), .07, e, 1, 1, 1, 2, .5, k)


def decor_menhirs():
    """Un cercle de pierres levées et deux linteaux."""
    random.seed(4); p = mat("#9a968a", .95, .3, 7, .6); v = mat("#6f8a45", .95, .4, 12, .4)
    for k in range(9):
        a = k * math.pi * 2 / 9 + .2; x, y = 1.05 * math.cos(a), 1.05 * math.sin(a); h = random.uniform(.55, .95); boite(x, y, 0, .26, .17, h, p, .05, a + math.pi / 2)
        boule(x * 1.08, y * 1.08, .02, .1, v, 1.4, 1.2, .5, 2, .5, k)
    boite(0, 0, 0, .5, .32, .16, p, .05, .5)


def decor_capsule():
    """Capsule de retour, roussie, avec son parachute étalé."""
    random.seed(6); c = mat("#c9c4b8", .6, .25, 7, .4, .3); n = mat("#2b2622", .9, .3, 9, .5); tour_de([(.02, 0), (.42, .02), (.46, .1), (.2, .62), (.14, .68), (0, .7)], c, -.1, -.1, .06, 32); tour_de([(.43, 0), (.475, .03), (.45, .13), (.4, .16)], n, -.1, -.1, .05, 32)
    boite(.13, .14, .3, .13, .05, .16, mat("#8fd6ff", .1, .05, 5, 0, .3), .02, .785); boule(-.1, -.1, .02, .75, mat("#4a3a2a", .98, .35, 8, .6), 1.1, 1, .05, 3, .4, 2)
    for k in range(7): boule(.75 + .1 * math.cos(k * 1.3), .35 + .3 * math.sin(k * .9) , .03, .34, tissu("#d8602f" if k % 2 else "#f1ece0"), 1.2, .8, .22, 3, .5, k)
    for k in range(4): segments([(-.05, 0, .72), (.3 + .1 * k, .15, .35), (.6 + .06 * k, .3 + .08 * k, .12)], [.008] * 3, mat("#e8e2d0"), None)


def decor_antenne():
    """Station d'écoute : cabane blindée, mât et grande parabole."""
    c = mat("#59646b", .5, .15, 7, .15, .4, motif="panneau"); f = fer(); lu = mat("#ffb347", lueur=8)
    boite(0, 0, 0, 1.5, 1.3, .05, mat("#8d8a82", .95, .25, 7, .4), .02); boite(-.35, -.2, .05, .6, .6, .5, c, .03); boite(-.35, .11, .22, .3, .02, .14, lu, 0)
    for s, t in ((-1, -1), (1, -1), (0, 1)): cylindre((.35 + s * .2, .1 + t * .2, .05), (.35, .1, .95), .028, f)
    parabole(.35, .1, .8, .48); cylindre((-.5, -.35, .55), (-.5, -.35, 1.25), .016, f); boule(-.5, -.35, 1.27, .035, mat("#ff5a3c", lueur=8), n=2); [boite(.1 + k * .18, .5, .05, .14, .2, .16, c, .02) for k in range(3)]


BATS = {"mine": ((1, 3, 5, 8), (250, 250, 109, 192)), "derrick": ((5, 8), (250, 320, 109, 262)), "plateforme": ((6, 8), (270, 330, 124, 262)), "fonderie": ((2, 5, 8), (250, 260, 109, 202))}
UNITES = {"charrette": ((2, 5, 8), (180, 130, 90, 88)), "marchand": ((3, 5, 8), (240, 196, 118, 142)), "rover": ((0,), (170, 140, 82, 100))}
SOL = {"epave_0": (110, 120, 52, 84), "epave_1": (120, 116, 56, 80), "debris_0": (110, 96, 52, 64), "debris_1": (110, 96, 52, 64), "flottant_0": (110, 86, 52, 54), "flottant_1": (110, 86, 52, 54), "coffre": (90, 90, 43, 60), "ruines": (110, 116, 50, 80), "nappe": (130, 90, 62, 50), "decor_etoile": (250, 170, 121, 96), "decor_menhirs": (260, 200, 126, 122), "decor_capsule": (240, 170, 104, 102), "decor_antenne": (220, 210, 100, 146)}

if __name__ == "__main__":
    qui = sys.argv[1].split(",") if len(sys.argv) > 1 else [*BATS, *UNITES, *SOL]
    seuls = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else None
    for t in qui:
        if t in BATS:
            for a in seuls or BATS[t][0]:
                random.seed(a * 7 + len(t)); neuf(); bpy.context.scene.cycles.samples = 26; B.AGE = a
                if t != "plateforme": ombre_sol()
                globals()[t](a)
                w = BATS[t][1]; cadrer(*w); im, e = separer(*rendre()); ecrire(f"{t}_{a}", im)
                if e is not None: ecrire(f"{t}_{a}_e", e)
                fiche(f"{t}_{a}", [*w, 1, 1])
                if t == "mine" and a >= 5:  # la même, avec sa foreuse
                    foreuse(a, *((.62, .62) if a < 8 else (.0, .62))); cadrer(*w); im, e = separer(*rendre()); ecrire(f"{t}_{a}_f", im)
                    if e is not None: ecrire(f"{t}_{a}_f_e", e)
                    fiche(f"{t}_{a}_f", [*w, 1, 1])
        elif t in UNITES:
            for a in seuls or UNITES[t][0]: planche(f"{t}_{a}", lambda r, i, a=a: globals()[t](a, r, i), *UNITES[t][1], images=range(7) if t == "rover" else (5, 6), ombre=t != "marchand")
        else:
            neuf(); bpy.context.scene.cycles.samples = 26
            if t != "nappe" and t[:5] != "flott": ombre_sol()
            globals()[t](); cadrer(*SOL[t]); ecrire(t, rendre()[0]); fiche(t, [*SOL[t], 1, 1])
