#!/usr/bin/env python3
"""Personnages, cavaliers, véhicules et animaux.  python3 unites.py [nom,nom]

Chaque planche a 3 lignes (vers le bas-droite, vers la droite, vers le haut-droite ;
le jeu les retourne pour l'autre côté) et 7 colonnes : repos, 4 de marche, élan, frappe.
"""
import sys
from base import *
import numpy as np

# Orientation de la marche dans le repère du jeu (x : bas-droite, y : bas-gauche)
DIRS = [0.0, -math.pi / 4, -math.pi / 2]
PEAUX = ["#c58c63", "#a56c45", "#7d4c30", "#d9a47c", "#8f5b3a"]


def cuir(c="#5d4029"): return mat(c, .8, .25, 20, .2)
def tissu(c): return mat(c, .92, .18, 22, .15)
def acier(c="#a9b0b6"): return mat(c, .32, .12, 12, .08, .85)
def bronze(): return mat("#b5803c", .35, .15, 12, .08, .8)
def peau(i): return mat(PEAUX[i % 5], .6, .08, 12, .05)


def segments(pts, rs, m, parent):
    for (a, b), (r, q) in zip(zip(pts, pts[1:]), zip(rs, rs[1:])): cylindre(a, b, r, m, q, 10, parent)
    for p, r in list(zip(pts, rs)): boule(*p, r, m, n=2, parent=parent)


def humain(c, i, base=None, assis=False):
    """c : tenue. i : image 0-6. Regarde vers +x. Hauteur : 0,78 case."""
    pas = {1: 1, 3: -1}.get(i, 0); leve = {2: 1, 4: -1}.get(i, 0)
    r = base or vide()
    k = 1.0
    corps = vide(0, 0, .015 if leve else 0, r)
    pant, haut, chaus = c["pant"], c["haut"], c.get("chaus") or cuir("#3f2c1e")
    bas = c.get("accroupi"); H = .2 if bas else .37
    # jambes
    for s in (-1, 1):
        if bas:  # un genou à terre
            pts = [(0, s * .05, H), (.15, s * .08, .2), (.12, s * .08, .04)] if s < 0 else [(0, s * .05, H), (.05, s * .07, .045), (-.14, s * .07, .035)]
            segments(pts, [.054, .043, .032], pant, corps); boule(pts[2][0] + (.03 if s < 0 else -.03), s * .075, .03, .034, chaus, 1.5 if s < 0 else .9, 1, .75 if s < 0 else 1.1, parent=corps); continue
        if assis:
            segments([(0, s * .05, H), (.13, s * .13, H - .02), (.10, s * .15, H - .19)], [.052, .045, .034], pant, corps)
            boule(.13, s * .15, H - .205, .036, chaus, 1.5, .9, .7, parent=corps); continue
        a = pas * s * .13; g = .05 if leve * s > 0 else 0
        if i in (5, 6): a = s * .085
        segments([(0, s * .042, H), (a * .55 + .02 + g * .5, s * .045, .19 + g * .4), (a - (.05 if a < 0 else 0), s * .045, .04 + g + (.02 if a < 0 and not i > 4 else 0))], [.054, .043, .032], pant, corps)
        boule(a + .02 - (.05 if a < 0 else 0), s * .045, .028 + g, .034, chaus, 1.6, 1, .75, parent=corps)
        if c.get("bottes"): cylindre((a * .75 + .01, s * .045, .12), (a - (.05 if a < 0 else 0), s * .045, .04 + g), .043, chaus, .04, 10, corps)
    # buste
    pench = {5: -.12, 6: .22}.get(i, .04 if pas or leve else 0) + c.get("pench", 0)
    b = vide(0, 0, H, corps); b.rotation_euler = (0, pench, 0)
    tour_de([(.062, -.02), (.075, .02), (.082, .13), (.094, .21), (.075, .26), (.03, .285)], haut, n=18, parent=b, k=1.25)
    if c.get("jupe"): tour_de([(.105, -.13 * (.8 if bas else 1)), (.098, -.08), (.078, .0), (.074, .04)], c["jupe"], n=18, parent=b, k=1.15)
    if c.get("robe"): tour_de([(.155, -.335) if not bas else (.17, -.16), (.135, -.2 if not bas else -.09), (.098, -.04), (.08, .04)], c["robe"], n=20, parent=b, k=1.1)
    if c.get("tabard"): tour_de([(.099, -.14), (.09, -.02), (.09, .12), (.1, .2), (.08, .255)], c["tabard"], n=18, parent=b, k=1.22)
    if c.get("cuirasse"): tour_de([(.088, .03), (.1, .12), (.108, .2), (.08, .262), (.045, .27)], c["cuirasse"], n=20, parent=b, k=1.2)
    tour_de([(.085, .0), (.085, .03)], c.get("ceinture") or cuir(), n=18, parent=b, k=1.2)
    if c.get("fourrure"):
        tour_de([(.1, .17), (.12, .21), (.09, .27), (.05, .28)], c["fourrure"], n=18, parent=b, k=1.2)
        brins([((.1 * math.cos(t), .125 * math.sin(t), .24), (.125 * math.cos(t), .15 * math.sin(t), .15), .02) for t in np.linspace(0, 6.28, 40)], c["fourrure"], b)
    if c.get("sac"): boite(-.12, 0, .06, .09, .15, .19, c["sac"], .02, 0, b)
    if c.get("cape"):
        vs, fs = [], []
        for u in range(5):
            for v in range(4): vs.append(V(-.085 - v * .022 - .015 * math.sin(u * 2 + i), (u - 2) * (.045 + v * .011), .25 - v * .13))
        for u in range(4):
            for v in range(3): fs.append((u * 4 + v, u * 4 + v + 1, u * 4 + v + 5, u * 4 + v + 4))
        objet(vs, fs, c["cape"], True, 0, b)
    # tête
    t = vide(.01, 0, .345, b); t.rotation_euler = (0, -pench * .7, 0)
    p = peau(c["teint"])
    cylindre((0, 0, -.09), (0, 0, -.02), .032, p, n=10, parent=t)
    boule(0, 0, .012, .062, p, .95, .86, 1.12, 3, parent=t); boule(.06, 0, .0, .013, p, parent=t)
    if c.get("poil") and not c.get("sans_cheveux"): boule(-.012, 0, .03, .067, c["poil"], .98, .95, 1.0, 3, .12, parent=t)
    if c.get("barbe"): boule(.035, 0, -.035, .042, c["poil"], .8, .95, 1.1, 2, .25, parent=t)
    if c.get("coiffe"): c["coiffe"](t)
    # bras
    m = c.get("manche") or haut; ep = [(0, s * .115, .225) for s in (-1, 1)]
    if c.get("epaules"):
        for e in ep: boule(*e, .055, c["epaules"], 1, 1, .85, parent=b)
    c["arme"](b, i, ep, m, p, c)
    return r


def bras(b, e, coude, main, m, p):
    segments([e, coude], [.04, .034], m, b); segments([coude, main], [.031, .024], p if True else m, b); boule(*main, .028, p, parent=b)


# ------------------------------------------------------------------ armes : gestes

def geste_melee(dessin, bouclier=None):
    def f(b, i, ep, m, p, c):
        bal = {1: .09, 3: -.09}.get(i, 0)
        if i == 5: main, d = (-.03, .16, .40), (-.55, .1, .8)
        elif i == 6: main, d = (.23, .06, .12), (.85, -.1, -.35)
        else: main, d = (.10 + bal, .16, .10), (.45, .12, .85)
        bras(b, ep[1], ((ep[1][0] + main[0]) / 2 - .04, .175, (ep[1][2] + main[2]) / 2 - (.03 if i != 5 else -.03)), main, m, p)
        n = np.array(d) / np.linalg.norm(d); dessin(b, main, n)
        g = (.13, -.13, .13) if bouclier else (.04 - bal, -.16, .03)
        bras(b, ep[0], (g[0] * .4 - .02, -.17, .12), g, m, p)
        if bouclier: bouclier(b, g)
    return f


def geste_lance(dessin, bouclier=None):
    def f(b, i, ep, m, p, c):
        if i == 5: main, d, inc = (-.08, .15, .16), (1, 0, .05), 0
        elif i == 6: main, d = (.2, .13, .15), (1, 0, -.02)
        else: main, d = (.12, .17, .11), (.12, 0, 1)
        bras(b, ep[1], (main[0] * .4 - .05, .19, .13), main, m, p)
        n = np.array(d) / np.linalg.norm(d); dessin(b, main, n)
        g = (.13, -.13, .13) if bouclier else ((main[0] + .14, .02, main[2]) if i in (5, 6) else (.03, -.16, .03))
        bras(b, ep[0], (g[0] * .4 - .02, -.16, .12), g, m, p)
        if bouclier: bouclier(b, g)
    return f


def geste_arc(b, i, ep, m, p, c):
    vise = i in (5, 6)
    g = (.24, -.02, .22) if vise else (.1, -.16, .07)
    r = (.02, .1, .225) if i == 5 else (.13, .08, .22) if i == 6 else (.02, .17, .03)
    bras(b, ep[0], (g[0] * .5, -.12, (g[2] + .2) / 2 - .02), g, m, p); bras(b, ep[1], (r[0] * .5 - .07, .19, (r[2] + .2) / 2), r, m, p)
    bo = mat("#6b4526", .6, .2, 14, .15); n = 9; ps = []
    for k in range(n):
        t = -1 + 2 * k / (n - 1); ps.append((g[0] + .03 - .085 * t * t, g[1], g[2] + t * .23))
    for u, v in zip(ps, ps[1:]): cylindre(u, v, .011, bo, n=6, parent=b)
    co = mat("#e8e0cc"); mi = r if i == 5 else (ps[0][0], g[1], g[2])
    cylindre(ps[0], mi, .004, co, n=4, parent=b); cylindre(mi, ps[-1], .004, co, n=4, parent=b)
    if i == 5: cylindre(r, (g[0] + .1, g[1], g[2]), .006, co, n=5, parent=b)
    cylindre((-.1, .04, .05), (-.11, -.04, .29), .035, cuir(), n=10, parent=b)
    for k in range(4): cylindre((-.11, -.04 + k * .008, .28), (-.115, -.05 + k * .012, .34), .006, co, n=4, parent=b)


def geste_fusil(dessin, epaule=False):
    def f(b, i, ep, m, p, c):
        if i in (5, 6): o, d = (.06, .07, .235), (1, -.12, .0 if i == 5 else .1)
        else: o, d = (.07, .12, .10), (.75, -.55, .38)
        n = np.array(d) / np.linalg.norm(d); a = np.array(o)
        r, g = tuple(a), tuple(a + n * .16)
        bras(b, ep[1], (-.02, .19, .12), r, m, p); bras(b, ep[0], (.09, -.12, .10 if i < 5 else .16), g, m, p)
        dessin(b, a, n, i)
    return f


def geste_fronde(b, i, ep, m, p, c):
    main = {5: (-.06, .15, .42), 6: (.22, .06, .2)}.get(i, (.05, .17, .03)); fin = {5: (-.22, .12, .45), 6: (.4, .04, .22)}.get(i, (.06, .18, -.13))
    bras(b, ep[1], (-.02, .2, (main[2] + .22) / 2), main, m, p); bras(b, ep[0], (.03, -.17, .12), (.1, -.13, .1) if i == 5 else (.03, -.16, .03), m, p)
    cylindre(main, fin, .007, cuir(), n=5, parent=b); boule(*fin, .026, mat("#8d8c88"), parent=b)


def geste_hache(dessin):
    """Coup de hache en travers, à deux mains."""
    def f(b, i, ep, m, p, c):
        main, d = ((-.02, .2, .3), (-.75, .35, .55)) if i == 5 else ((.24, .03, .12), (.95, -.1, -.12))
        n = np.array(d) / np.linalg.norm(d); a = np.array(main)
        bras(b, ep[1], ((ep[1][0] + main[0]) / 2 - .03, .19, (.225 + main[2]) / 2), main, m, p); g = tuple(a - n * .07); bras(b, ep[0], (.08, -.1, .14), g, m, p); dessin(b, g, n)
    return f


def geste_fourche(b, i, ep, m, p, c):
    """Fourche plantée puis relevée avec sa botte."""
    if i == 5: bas, d = (.1, .02, .12), (.8, -.05, .45)
    else: bas, d = (.12, .04, .10), (.72, -.05, -.62)
    n = np.array(d) / np.linalg.norm(d); a = np.array(bas); bo = cuir("#8a6844"); fe = acier("#80868c")
    bras(b, ep[1], (-.04, .18, .12), tuple(a - n * .08), m, p); bras(b, ep[0], (.08, -.13, .13), tuple(a + n * .1), m, p)
    tige(a, n, .3, .012, bo, b, .24); q = a + n * .3; l = np.array((0, 1.0, 0))
    cylindre(tuple(q - l * .05), tuple(q + l * .05), .008, fe, n=6, parent=b)
    for s in (-.05, -.017, .017, .05): cylindre(tuple(q + l * s), tuple(q + l * s + n * .13), .006, fe, .002, 5, b)
    if i == 5: brins([(tuple(q + n * random.uniform(.02, .1) + np.array((random.gauss(0, .03), random.gauss(0, .045), 0))), tuple(q + n * .07 + np.array((random.gauss(0, .08), random.gauss(0, .08), random.uniform(.02, .11)))), .014) for _ in range(70)], mat("#d0a640", .9, .35, 14, 0), b)


def geste_panier(b, i, ep, m, p, c):
    """Cueillette : une main vers le buisson, l'autre tient le panier."""
    d = (.24, .1, .1) if i == 6 else (.12, .02, .1)
    bras(b, ep[1], (.06, .17, .13), d, m, p); g = (.12, -.1, .05); bras(b, ep[0], (.03, -.17, .11), g, m, p)
    tour_de([(.045, 0), (.075, .07), (.08, .08), (.065, .08), (.04, .03)], mat("#a57a45", .9, .3, 40, .5), .16, -.08, -.06, 14, parent=b)
    for k in range(7): boule(.16 + random.gauss(0, .025), -.08 + random.gauss(0, .025), .025, .018, mat("#b3122e", .35), n=1, parent=b)


def geste_couteau(fe):
    """Dépeçage : une main tend la peau, l'autre tire la lame vers soi."""
    def f(b, i, ep, m, p, c):
        d = (.13, .1, .02) if i == 5 else (.27, .04, .04)
        bras(b, ep[1], (.04, .19, .1), d, m, p); g = (.26, -.1, .06 if i == 5 else .03); bras(b, ep[0], (.08, -.18, .1), g, m, p)
        n = np.array((.75, -.2, -.55)); n = n / np.linalg.norm(n); a = np.array(d)
        tige(a, n, .035, .013, cuir("#6a4627"), b, .035); tige(a + n * .035, n, .11, .015, fe, b, 0, .002)
    return f


def tige(a, n, l, r, m, parent, avant=0, r2=None): cylindre(tuple(np.array(a) - n * avant), tuple(np.array(a) + n * l), r, m, r2, 8, parent)


def massue(b, a, n): tige(a, n, .13, .018, cuir("#6a4627"), b, .04); tige(np.array(a) + n * .12, n, .13, .035, cuir("#7a5230"), b, 0, .048)
def hache(m):
    def f(b, a, n):
        tige(a, n, .24, .013, cuir("#6a4627"), b, .06); q = np.array(a) + n * .2; l = np.cross(n, (0, 1, 0)); l = l / np.linalg.norm(l)
        pts = [q + n * .02, q + n * .06 - l * .09, q - n * .05 - l * .09, q - n * .02]
        objet([V(*(v + np.array((0, s, 0)))) for s in (-.01, .01) for v in pts], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, parent=b)
    return f
def epee(m, l=.28):
    def f(b, a, n):
        tige(a, n, .03, .013, cuir(), b, .04); q = np.array(a) + n * .03; k = np.cross(n, (0, 1, 0)); k = k / np.linalg.norm(k)
        cylindre(tuple(q - k * .045), tuple(q + k * .045), .01, m, n=6, parent=b)
        pts = [q - k * .02, q + k * .02, q + n * (l * .85) + k * .016, q + n * l, q + n * (l * .85) - k * .016]
        objet([V(*(v + np.array((0, s, 0)))) for s in (-.005, .005) for v in pts], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9)], m, parent=b)
    return f
def lance(m, l=.48, hal=False):
    def f(b, a, n):
        tige(a, n, l, .011, cuir("#7d5a38"), b, .3); q = np.array(a) + n * l
        cylindre(tuple(q), tuple(q + n * .1), .024, m, .002, 6, b)
        if hal: hache(m)(b, tuple(q - n * .17), n)
    return f
def rond(m, r=.12, umbo=True):
    def f(b, g):
        g = np.array(g) + (.035, 0, 0); cylindre(tuple(g), tuple(g + (.018, 0, 0)), r, m, n=22, parent=b); cylindre(tuple(g - (.002, 0, 0)), tuple(g + (.012, 0, 0)), r * 1.06, acier("#8d8f8f"), n=22, parent=b)
        if umbo: boule(g[0] + .018, g[1], g[2], .03, acier(), .6, parent=b)
    return f
def ecu(m, w=.17, h=.3):
    def f(b, g):
        x = g[0] + .04; pts = [(g[1] - w / 2, g[2] + h * .45), (g[1] + w / 2, g[2] + h * .45), (g[1] + w / 2, g[2] - h * .1), (g[1], g[2] - h * .55), (g[1] - w / 2, g[2] - h * .1)]
        objet([V(x + s, *v) for s in (0, .02) for v in pts], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9)], m, parent=b)
    return f


def feu(b, q, n, coul="#ffc14a", k=1.0):
    q = np.array(q); boule(*(q + n * .05 * k), .045 * k, mat(coul, lueur=14), 1.3, 1, 1, 2, .5, 3, b); cylindre(tuple(q), tuple(q + n * .17 * k), .03 * k, mat(coul, lueur=10), .002, 7, b)


def arme_feu(genre):
    def f(b, a, n, i):
        bo, me = cuir("#5b3a22"), acier("#4b5056")
        P = lambda k, z=0: tuple(a + n * k + np.array((0, 0, z)))
        if genre == "arbalete":
            tige(a, n, .22, .016, bo, b, .1); q = a + n * .2
            for s in (-1, 1): cylindre(tuple(q), tuple(q + np.array((-.05, s * .13, 0))), .011, me, .007, 6, b); cylindre(tuple(q + np.array((-.05, s * .13, 0))), P(.06), .004, mat("#e8e0cc"), n=4, parent=b)
            return
        if genre == "mousquet": cylindre(P(-.12, -.02), P(.06), .024, bo, .015, 8, b); cylindre(P(.02), P(.42), .012, me, n=8, parent=b); bout, c, k = .42, "#ffc14a", 1.2
        elif genre == "fusil": cylindre(P(-.12, -.02), P(.12), .022, bo, .014, 8, b); cylindre(P(.02), P(.36), .010, me, n=8, parent=b); cylindre(P(.34), P(.44), .005, acier(), .001, 5, b); bout, c, k = .36, "#ffc14a", 1
        elif genre == "pm": cylindre(P(-.09), P(.08), .024, me, n=8, parent=b); cylindre(P(.05), P(.24), .010, me, n=8, parent=b); cylindre(P(.05), P(.04, -.11), .014, me, n=6, parent=b); bout, c, k = .24, "#ffc14a", .9
        elif genre == "mg": cylindre(P(-.12), P(.12), .032, me, n=8, parent=b); cylindre(P(.1), P(.38), .016, me, n=8, parent=b); boule(*P(.04, -.05), .045, cuir("#5c5f45"), parent=b); bout, c, k = .38, "#ffc14a", 1.2
        elif genre == "sniper": cylindre(P(-.13, -.01), P(.12), .022, mat("#4a4f3c"), .015, 8, b); cylindre(P(.1), P(.46), .010, me, n=8, parent=b); cylindre(P(-.02, .04), P(.09, .04), .014, me, n=8, parent=b); bout, c, k = .46, "#ffc14a", 1
        elif genre == "roquette":
            q = np.array((0, 0, .06)) if i >= 5 else np.array((0, 0, .02)); cylindre(tuple(a - n * .22 + q), tuple(a + n * .3 + q), .036, mat("#56603f", .6), n=12, parent=b); cylindre(tuple(a + n * .3 + q), tuple(a + n * .4 + q), .045, mat("#7a3a28"), .006, 10, b)
            if i == 6: feu(b, tuple(a - n * .24 + q), -n, "#ffb347", 1.5)
            return
        else:  # plasma
            blanc = mat("#dfe4e8", .35, .05, 5, 0, .2); cylindre(P(-.1), P(.14), .036, blanc, n=8, parent=b); cylindre(P(.1), P(.3), .022, me, n=8, parent=b); cylindre(P(.0, .03), P(.22, .03), .010, mat("#46d6ff", lueur=9), n=6, parent=b); bout, c, k = .3, "#5fe0ff", 1.3
        if i == 6: feu(b, P(bout), n, c, k)
    return f


# ------------------------------------------------------------------ coiffes

def casque(m, h=.075, nasal=False, cimier=None, bord=0, visiere=None):
    def f(t):
        tour_de([(.072 + bord, .012), (.074, .02), (.07, .05), (.045, .02 + h), (.004, .03 + h)], m, n=20, parent=t)
        if nasal: boite(.068, 0, -.015, .01, .016, .05, m, .002, 0, t)
        if cimier: brins([((x, random.uniform(-.008, .008), .05 + h * .7), (x - .015, random.uniform(-.02, .02), .115 + h * .7), .02) for x in np.linspace(-.075, .06, 45)], cimier, t)
        if visiere: boule(.022, 0, .005, .056, visiere, .95, .95, .75, parent=t)
    return f
def heaume(m, panache=None):
    def f(t):
        tour_de([(.068, -.06), (.075, -.02), (.074, .05), (.04, .09), (.003, .1)], m, n=20, parent=t); boite(.071, 0, .008, .012, .085, .011, mat("#0e0e10"), 0, 0, t); boite(.073, 0, -.05, .008, .012, .06, m, .002, 0, t)
        if panache: brins([((-.03, 0, .09), (-.09 + random.gauss(0, .02), random.gauss(0, .025), .15 + random.gauss(0, .015)), .02) for _ in range(35)], panache, t)
    return f
def chapeau(m, r=.12, h=.07, plume=None, tricorne=False):
    def f(t):
        tour_de([(r, .035), (r, .043), (.062, .048), (.058, .045 + h), (.01, .05 + h)], m, n=22, parent=t)
        if tricorne:
            for a in (0, 2.1, 4.2): boite(.09 * math.cos(a), .09 * math.sin(a), .035, .03, .13, .05, m, .01, a, t)
        if plume: brins([((-.03, .05, .06), (-.14 + random.gauss(0, .015), .07 + random.gauss(0, .02), .12 + random.gauss(0, .02)), .022) for _ in range(25)], plume, t)
    return f
def cornes(t):
    boule(-.005, 0, .035, .072, mat("#6b4c33", .95, .3, 25, .5), 1, 1, 1, 3, .1, parent=t)
    for s in (-1, 1):
        ps = [(0, s * .06, .06), (.0, s * .11, .075), (.01, s * .125, .13)]
        cylindre(ps[0], ps[1], .02, mat("#e6dcc4", .5), .014, 8, t); cylindre(ps[1], ps[2], .014, mat("#e6dcc4", .5), .002, 8, t)
def toque(m):
    return lambda t: boule(-.008, 0, .04, .075, m, 1, 1, .8, 3, .12, parent=t)
def capuche(m):
    def f(t): tour_de([(.085, -.08), (.082, -.01), (.078, .05), (.04, .085), (.003, .1)], m, -.02, 0, 0, 18, parent=t)
    return f
def shako(m, pl):
    def f(t): tour_de([(.066, .03), (.07, .14), (.0, .142)], m, n=18, parent=t); boite(.07, 0, .03, .05, .09, .008, cuir("#1d1a18"), .003, 0, t); boite(.07, 0, .07, .008, .035, .035, bronze(), 0, 0, t); cylindre((.05, 0, .14), (.05, 0, .2), .015, pl, .008, 8, t)
    return f


def soldats():
    e, ef = equipe(.60), equipe(.42)
    noir, brun, chat = mat("#1f1712", .9, .3, 30, .3), mat("#4a2f1c", .9, .3, 30, .3), mat("#7d5a30", .9, .3, 30, .3)
    lin, kaki, gris = tissu("#b9a988"), tissu("#6c6a48"), tissu("#6f7478")
    pe = lambda i: peau(i)
    four, fourc = mat("#5f452f", .95, .35, 28, .5), mat("#a58c66", .95, .3, 28, .5)
    blanc = mat("#dfe4e8", .35, .05, 5, .03, .2); neon = mat("#46d6ff", lueur=6)
    D = {}
    # villageois, par époque
    tr = lambda b, a, n: (tige(a, n, .19, .013, cuir("#7d5a38"), b, .07), cylindre(tuple(np.array(a) + n * .19 + np.array((-.08, 0, .03))), tuple(np.array(a) + n * .19 + np.array((.09, 0, -.02))), .016, acier(), .006, 7, b))
    pi = lambda b, a, n: (tige(a, n, .17, .014, cuir("#7d5a38"), b, .05), boule(*(np.array(a) + n * .17), .038, mat("#8d8c88", .9, .2, 9, .4), 1.6, .7, .8, 2, .3, 2, b))
    H = lambda **k: k
    D["villageois_h_0"] = H(pant=pe(0), haut=e, jupe=ef, fourrure=four, poil=brun, barbe=1, teint=0, arme=geste_melee(pi), manche=pe(0), chaus=four)
    D["villageois_f_0"] = H(pant=pe(1), haut=e, jupe=e, fourrure=fourc, poil=noir, teint=1, arme=geste_melee(pi), manche=pe(1), chaus=fourc, coiffe=lambda t: boule(-.06, 0, -.03, .05, noir, .7, .9, 1.7, 2, .2, parent=t))
    D["villageois_h_1"] = H(pant=lin, haut=e, jupe=ef, poil=brun, barbe=1, teint=3, arme=geste_melee(tr), manche=lin, coiffe=toque(lin))
    D["villageois_f_1"] = H(pant=lin, haut=e, jupe=lin, poil=chat, teint=0, arme=geste_melee(tr), manche=lin, coiffe=capuche(lin))
    D["villageois_h_2"] = H(pant=tissu("#4b5260"), haut=e, poil=noir, teint=2, arme=geste_melee(tr), manche=lin, bottes=1, coiffe=chapeau(tissu("#5b4a3a"), .1, .05))
    D["villageois_f_2"] = H(pant=tissu("#4b5260"), haut=e, poil=chat, teint=3, arme=geste_melee(tr), manche=lin, bottes=1, coiffe=chapeau(mat("#c9ab66", .95, .2, 40, .3), .13, .05))
    D["villageois_h_3"] = H(pant=tissu("#3c4a5e"), haut=e, tabard=mat("#e08a2a", .7), poil=noir, teint=1, arme=geste_melee(tr), manche=e, bottes=1, coiffe=casque(mat("#f0c02e", .4), .06, bord=.015))
    D["villageois_f_3"] = H(pant=tissu("#3c4a5e"), haut=e, tabard=mat("#e08a2a", .7), poil=brun, teint=4, arme=geste_melee(tr), manche=e, bottes=1, coiffe=casque(mat("#e9ecef", .4), .06, bord=.015))
    vs = casque(blanc, .07, visiere=mat("#f0a93a", .1, 0, 3, 0, .6))
    D["villageois_h_4"] = H(pant=blanc, haut=blanc, tabard=e, poil=noir, teint=0, arme=geste_melee(lambda b, a, n: (tige(a, n, .2, .02, blanc, b, .05), tige(np.array(a) + n * .2, n, .05, .024, neon, b))), manche=blanc, bottes=1, chaus=gris, sac=blanc, coiffe=vs, sans_cheveux=1)
    D["villageois_f_4"] = {**D["villageois_h_4"], "teint": 2}
    # infanterie
    b, a, ao = bronze(), acier(), acier("#7f868c")
    D["melee_0"] = H(pant=pe(3), haut=e, jupe=four, fourrure=four, poil=brun, barbe=1, teint=3, arme=geste_melee(massue, rond(cuir("#8a643c"), .1, False)), manche=pe(3), coiffe=cornes, chaus=four)
    D["melee_1"] = H(pant=pe(1), haut=e, jupe=ef, cuirasse=cuir("#7a5230"), poil=noir, barbe=1, teint=1, arme=geste_melee(hache(b), rond(e, .12)), manche=pe(1), coiffe=casque(b, .07))
    D["melee_2"] = H(pant=pe(0), haut=e, jupe=ef, cuirasse=a, epaules=a, poil=brun, teint=0, arme=geste_melee(epee(a, .24), ecu(e, .2, .34)), manche=e, coiffe=casque(a, .06, cimier=ef), chaus=cuir("#6a4627"))
    D["melee_3"] = H(pant=ao, haut=ao, tabard=e, epaules=a, poil=brun, teint=3, arme=geste_melee(epee(a, .32), ecu(e, .18, .3)), manche=ao, coiffe=casque(a, .09, nasal=True), bottes=1, chaus=ao)
    D["melee_4"] = H(pant=ef, haut=e, cuirasse=a, epaules=e, poil=noir, barbe=1, teint=1, arme=geste_melee(epee(a, .36), rond(a, .11)), manche=e, coiffe=casque(a, .09, bord=.035, cimier=None), bottes=1)
    D["melee_5"] = H(pant=tissu("#d9d4c6"), haut=e, poil=brun, teint=0, arme=geste_fusil(arme_feu("fusil")), manche=e, bottes=1, chaus=cuir("#1d1a18"), sac=cuir(), coiffe=lambda t: (tour_de([(.066, .03), (.078, .1), (.07, .17), (.01, .18)], mat("#2a211a", .95, .3, 30, .5), n=18, parent=t)), ceinture=lin)
    D["melee_6"] = H(pant=kaki, haut=kaki, poil=brun, teint=3, arme=geste_fusil(arme_feu("pm")), manche=kaki, bottes=1, sac=e, coiffe=casque(mat("#59603f", .6), .06, bord=.014), epaules=e)
    D["melee_7"] = H(pant=tissu("#4d5a3c"), haut=tissu("#4d5a3c"), cuirasse=tissu("#3c4430"), poil=noir, teint=2, arme=geste_fusil(arme_feu("pm")), manche=e, bottes=1, sac=tissu("#3c4430"), coiffe=casque(mat("#47523a", .7), .06), epaules=e)
    ex = mat("#4a545e", .4, .1, 6, .05, .6)
    D["melee_8"] = H(pant=ex, haut=ex, cuirasse=ex, epaules=e, poil=noir, teint=1, arme=geste_fusil(arme_feu("pm")), manche=ex, bottes=1, chaus=ex, sac=e, coiffe=casque(ex, .06, visiere=mat("#39d0e8", lueur=2.5)), sans_cheveux=1)
    D["melee_9"] = H(pant=blanc, haut=blanc, cuirasse=e, epaules=blanc, poil=noir, teint=3, arme=geste_melee(lambda b_, a_, n: (tige(a_, n, .04, .016, ex, b_, .05), tige(np.array(a_) + n * .04, n, .34, .015, mat("#7fe6ff", lueur=9), b_))), manche=blanc, bottes=1, chaus=ex, sac=blanc, coiffe=casque(blanc, .07, visiere=mat("#223344", .1, 0, 3, 0, .7)), sans_cheveux=1, cape=e)
    # lanciers et antichars
    si = mat("#8d9196", .8)
    D["lance_0"] = H(pant=pe(2), haut=e, jupe=fourc, poil=noir, teint=2, arme=geste_lance(lance(si)), manche=pe(2), coiffe=toque(fourc), chaus=fourc, fourrure=fourc)
    D["lance_1"] = H(pant=pe(4), haut=e, jupe=ef, poil=noir, teint=4, arme=geste_lance(lance(b), ecu(e, .2, .32)), manche=pe(4), coiffe=casque(b, .08), cuirasse=cuir())
    D["lance_2"] = H(pant=pe(3), haut=e, jupe=ef, cuirasse=b, poil=brun, teint=3, arme=geste_lance(lance(a, .52), rond(e, .15)), manche=pe(3), coiffe=casque(b, .07, nasal=True, cimier=e), chaus=b)
    D["lance_3"] = H(pant=lin, haut=e, tabard=e, epaules=ao, poil=brun, teint=0, arme=geste_lance(lance(a, .5, True)), manche=ao, coiffe=casque(ao, .06, bord=.03), bottes=1)
    D["lance_4"] = H(pant=ef, haut=e, cuirasse=a, poil=noir, barbe=1, teint=1, arme=geste_lance(lance(a, .66)), manche=e, coiffe=casque(a, .1, bord=.03), bottes=1)
    D["lance_5"] = H(pant=tissu("#d9d4c6"), haut=e, poil=chat, teint=3, arme=geste_lance(lance(a, .56)), manche=e, coiffe=shako(tissu("#22242a"), e), bottes=1, chaus=cuir("#1d1a18"), ceinture=lin)
    D["lance_6"] = H(pant=kaki, haut=kaki, poil=brun, teint=0, arme=geste_fusil(arme_feu("roquette")), manche=kaki, bottes=1, coiffe=casque(mat("#59603f", .6), .06, bord=.014), epaules=e, sac=e)
    D["lance_7"] = H(pant=tissu("#4d5a3c"), haut=tissu("#4d5a3c"), poil=noir, teint=4, arme=geste_fusil(arme_feu("roquette")), manche=e, bottes=1, coiffe=casque(mat("#47523a", .7), .06), sac=e, epaules=e)
    D["lance_8"] = {**D["melee_8"], "arme": geste_fusil(arme_feu("roquette")), "teint": 0}
    D["lance_9"] = {**D["melee_9"], "arme": geste_lance(lambda b_, a_, n: (tige(a_, n, .4, .013, ex, b_, .3), cylindre(tuple(np.array(a_) + n * .4), tuple(np.array(a_) + n * .56), .03, mat("#7fe6ff", lueur=9), .002, 7, b_))), "cape": None}
    # après la fusée : armures sombres, énergie violette
    nuit = mat("#3a3f55", .3, .08, 7, .08, .5); vio = mat("#8a45ff", lueur=3); or_ = mat("#d9b45a", .3, .1, 8, .05, .8); D12 = dict(pant=nuit, haut=nuit, cuirasse=e, epaules=or_, manche=nuit, sac=or_, coiffe=casque(nuit, .07, visiere=mat("#9a5cff", lueur=2.5)), cape=None)
    D["melee_12"] = {**D["melee_9"], **D12, "arme": geste_melee(lambda b_, a_, n: (tige(a_, n, .04, .018, or_, b_, .05), tige(np.array(a_) + n * .04, n, .36, .016, vio, b_)), rond(vio, .15, False))}
    D["lance_12"] = {**D["melee_9"], **D12, "arme": geste_lance(lambda b_, a_, n: (tige(a_, n, .42, .014, or_, b_, .32), cylindre(tuple(np.array(a_) + n * .42), tuple(np.array(a_) + n * .62), .036, vio, .002, 7, b_)))}
    # tireurs
    D["tir_0"] = H(pant=pe(0), haut=e, jupe=fourc, poil=chat, teint=0, arme=geste_fronde, manche=pe(0), coiffe=capuche(fourc), chaus=fourc)
    D["tir_1"] = H(pant=pe(1), haut=e, jupe=ef, poil=noir, teint=1, arme=geste_arc, manche=pe(1))
    D["tir_2"] = H(pant=lin, haut=e, jupe=ef, poil=noir, teint=4, arme=geste_arc, manche=lin, coiffe=toque(cuir("#6a4627")), cuirasse=cuir())
    D["tir_3"] = H(pant=lin, haut=e, tabard=e, poil=brun, teint=3, arme=geste_fusil(arme_feu("arbalete")), manche=lin, coiffe=capuche(ef), bottes=1)
    D["tir_4"] = H(pant=ef, haut=e, tabard=e, poil=brun, barbe=1, teint=0, arme=geste_fusil(arme_feu("mousquet")), manche=lin, coiffe=chapeau(tissu("#2b2420"), .125, .06, tissu("#efe9da")), bottes=1)
    D["tir_5"] = H(pant=tissu("#d9d4c6"), haut=e, poil=noir, teint=2, arme=geste_fusil(arme_feu("fusil")), manche=e, coiffe=shako(tissu("#22242a"), e), bottes=1, chaus=cuir("#1d1a18"), sac=cuir(), ceinture=lin)
    D["tir_6"] = H(pant=kaki, haut=kaki, poil=brun, teint=1, arme=geste_fusil(arme_feu("mg")), manche=kaki, bottes=1, coiffe=toque(e), sac=cuir("#5c5f45"), epaules=e)
    D["tir_7"] = H(pant=tissu("#4d5a3c"), haut=tissu("#4d5a3c"), tabard=mat("#5b6a3c", .95, .5, 30, .6), poil=brun, teint=3, arme=geste_fusil(arme_feu("sniper")), manche=tissu("#4d5a3c"), bottes=1, coiffe=chapeau(mat("#5b6a3c", .95, .4, 30, .5), .1, .045), sac=e, epaules=e)
    D["tir_8"] = {**D["melee_8"], "arme": geste_fusil(arme_feu("sniper")), "teint": 4, "epaules": ex, "cuirasse": e}
    D["tir_9"] = {**D["melee_9"], "arme": geste_fusil(arme_feu("plasma")), "cuirasse": blanc, "epaules": e, "cape": None}
    D["tir_12"] = {**D["tir_9"], **D12, "arme": geste_fusil(arme_feu("plasma")), "cuirasse": nuit, "epaules": e}
    D["heros_0"] = H(pant=tissu("#4a3a2c"), haut=e, tabard=None, cape=e, cuirasse=cuir("#6a4627"), epaules=b, poil=mat("#a8482a", .9, .3, 30, .3), teint=3, arme=geste_melee(epee(a, .3)), manche=lin, bottes=1, chaus=cuir("#3a261a"), coiffe=lambda t: (boule(-.06, 0, -.04, .05, mat("#a8482a", .9, .3, 30, .3), .7, .9, 1.9, 2, .2, parent=t), tour_de([(.068, .035), (.07, .05), (.066, .06)], b, n=18, parent=t)))
    # soigneurs : bâton lumineux, puis sacoche et croix verte
    vert = mat("#4fbf5a", .5); lu = mat("#8dff9a", lueur=7)
    def baton(b_, a_, n): tige(a_, n, .3, .012, cuir("#7d5a38"), b_, .24); boule(*(np.array(a_) + n * .33), .035, lu, parent=b_)
    def croix(b_, x=-.165, z=.15): boite(x, 0, z, .01, .035, .1, vert, 0, 0, b_); boite(x, 0, z + .032, .01, .1, .035, vert, 0, 0, b_)
    def trousse(b_, a_, n): boite(a_[0] + .02, a_[1], a_[2] - .1, .13, .06, .09, mat("#efe9da", .7), .01, 0, b_); boite(a_[0] + .02, a_[1] + .032, a_[2] - .08, .05, .006, .018, vert, 0, 0, b_); boite(a_[0] + .02, a_[1] + .032, a_[2] - .096, .018, .006, .05, vert, 0, 0, b_)
    blan = tissu("#e6e0d0")
    D["soin_3"] = H(pant=blan, haut=blan, jupe=blan, tabard=e, poil=mat("#b9b3a6", .9), barbe=1, teint=3, arme=geste_melee(baton), manche=blan, coiffe=capuche(e))
    D["soin_5"] = H(pant=tissu("#6d6f68"), haut=blan, tabard=blan, poil=brun, teint=1, arme=geste_melee(trousse), manche=e, bottes=1, sac=e, coiffe=casque(blan, .055, bord=.012))
    D["soin_8"] = H(pant=blanc, haut=blanc, cuirasse=blanc, epaules=e, poil=noir, teint=4, arme=geste_melee(lambda b_, a_, n: (tige(a_, n, .12, .022, ex, b_, .04), boule(*(np.array(a_) + n * .15), .035, lu, parent=b_))), manche=blanc, bottes=1, chaus=ex, sac=vert, coiffe=casque(blanc, .07, visiere=mat("#6fe08a", .1, 0, 3, 0, .5, 1)), sans_cheveux=1)
    return D


# ------------------------------------------------------------------ montés

def cheval(r, i, robe, couv=None, armure=None):
    ph = {1: 1, 2: .35, 3: -1, 4: -.35}.get(i, 0); m = mat(robe, .7, .15, 9, .1); cr = mat("#1f1611", .9, .3, 30, .3)
    c = vide(0, 0, .02 if i in (2, 4) else 0, r); c.rotation_euler = (0, -.13 if i == 5 else .03 if i == 6 else 0, 0)
    boule(-.02, 0, .46, .15, m, 1.75, .92, .95, 3, parent=c); boule(.17, 0, .49, .135, m, 1, .9, 1.05, 3, parent=c); boule(-.2, 0, .48, .145, m, 1, .95, 1, 3, parent=c)
    for x, s, k in ((.19, -1, 1), (.19, 1, -1), (-.22, -1, -1), (-.22, 1, 1)):
        a = ph * k * .13; lev = max(0, -a) * .6
        segments([(x, s * .075, .42), (x + a * .6 + (.02 if x > 0 else -.03), s * .078, .23), (x + a, s * .078, .04 + lev)], [.062, .034, .024], m, c); boule(x + a + .01, s * .078, .025 + lev, .032, cr, 1.2, 1, .8, parent=c)
    segments([(.24, 0, .55), (.35, 0, .74), (.38, 0, .80)], [.1, .066, .055], m, c); segments([(.38, 0, .80), (.47, 0, .72), (.52, 0, .66)], [.058, .045, .034], m, c)
    for s in (-1, 1): cylindre((.36, s * .03, .83), (.355, s * .04, .9), .016, m, .003, 6, c)
    brins([((.26 + t * .11 - .03, random.gauss(0, .012), .64 + t * .2), (.2 + t * .1, random.gauss(0, .03), .57 + t * .2), .022) for t in np.random.rand(70)], cr, c)
    brins([((-.33, 0, .54), (-.42 + random.gauss(0, .02), random.gauss(0, .025), .22 + random.gauss(0, .04)), .02) for _ in range(45)], cr, c)
    if couv: tour_de([(.2, 0), (.175, .1), (.165, .2), (.12, .27), (.02, .3)], couv, -.02, 0, .33, 22, parent=c, k=.82) if not armure else boule(-.02, 0, .44, .168, couv, 1.95, 1.0, 1.12, 3, parent=c)
    if armure: segments([(.25, 0, .57), (.355, 0, .75)], [.112, .076], armure, c); segments([(.385, 0, .81), (.47, 0, .735)], [.066, .052], armure, c)
    boite(-.01, 0, .59, .16, .16, .035, cuir("#4a2f1c"), .012, 0, c)
    return c


def cavalier(a, D):
    e = equipe(.60)
    if a == 1:   # char à cheval
        def f(r, i):
            av = vide(.36, 0, 0, r)
            for s in (-1, 1): cheval(vide(.0, s * .15, 0, av), i, ["#6b4527", "#4a2f1e"][s > 0], None).scale = (.86,) * 3
            c = vide(-.42, 0, 0, r); bo = mat("#7d5a38", .85, .25, 12, .2, motif="planche")
            boite(0, 0, .2, .36, .4, .035, bo, .006, 0, c)
            for s in (-1, 1): boite(.02, s * .2, .22, .32, .025, .2, e, .01, 0, c)
            boite(.17, 0, .22, .025, .4, .27, e, .01, 0, c); cylindre((.15, 0, .22), (.75, 0, .42), .018, bo, parent=c)
            for s in (-1, 1):
                w = vide(-.03, s * .25, .19, c); w.rotation_euler = (0, i * .5, 0); n = 18
                for q in range(n): t0, t1 = 2 * math.pi * q / n, 2 * math.pi * (q + 1) / n; cylindre((.18 * math.cos(t0), 0, .18 * math.sin(t0)), (.18 * math.cos(t1), 0, .18 * math.sin(t1)), .02, bronze(), n=6, parent=w)
                for q in range(3): t = math.pi * q / 3; cylindre((-.17 * math.cos(t), 0, -.17 * math.sin(t)), (.17 * math.cos(t), 0, .17 * math.sin(t)), .012, bo, n=5, parent=w)
            h = vide(-.05, 0, .22, c); humain({**D["lance_1"], "arme": geste_lance(lance(bronze()))}, i if i > 4 else 0, h)
        return f
    robes = {2: "#6b4527", 3: "#3a2a22", 4: "#8a5a34", 5: "#241b17"}
    ten = {2: {**D["melee_2"], "arme": geste_lance(lance(acier(), .5)), "cape": e}, 3: {**D["melee_3"], "coiffe": heaume(acier(), e), "arme": geste_lance(lance(acier(), .62), ecu(e, .16, .26)), "cuirasse": acier()},
           4: {**D["melee_4"], "arme": geste_melee(epee(acier(), .36)), "coiffe": heaume(acier("#8d9399"), e)}, 5: {**D["melee_5"], "arme": geste_melee(epee(acier(), .36)), "coiffe": casque(bronze(), .08, cimier=mat("#1d1512")), "cuirasse": acier("#c9a24a"), "cape": None}}[a]
    def f(r, i):
        c = cheval(r, i, robes[a], e if a in (2, 3) else equipe(.5) , acier() if a == 3 else None)
        h = vide(-.02, 0, .27, c); humain({**ten, "jupe": None, "tabard": None}, i if i > 4 else 0, h, True)
    return f


def blinde(a):
    e = equipe(.62, .55); kaki = {6: "#6b6c4b", 7: "#59663f", 8: "#4c5560"}[a]
    m = mat(kaki, .65, .15, 7, .12, .25); no = mat("#1c1c1a", .85, .2, 20, .3); me = acier("#4b5056")
    def f(r, i):
        d = -.05 if i == 6 else 0; c = vide(d, 0, .008 * (i % 2), r)
        L, W = .95, .56
        for s in (-1, 1):
            boite(0, s * W * .43, .02, L, .15, .19, no, .07, 0, c)
            for k in range(6): cylindre((-.37 + k * .148, s * (W * .43 + .078), .1), (-.37 + k * .148, s * (W * .43 + .09), .1), .062, m, n=14, parent=c)
            for k in range(16): boite(-.44 + k * .058 + (i % 4) * .0145, s * W * .43, .205, .03, .15, .012, no, .002, 0, c)
            if a >= 7: boite(0, s * W * .53, .13, L * .95, .02, .12, m, .008, 0, c)
        vs = [V(-.46, -.2, .14), V(.40, -.2, .14), V(.50, -.2, .2), V(.26, -.2, .32), V(-.46, -.2, .32)]; vs += [V(v.x, v.y, v.z) for v in vs]
        o = objet(vs, [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], m, False, .015, c)
        boite(-.36, 0, .32, .16, .3, .03, me, .008, 0, c)
        t = vide(-.03, 0, .32, c)
        if a == 6: tour_de([(.2, 0), (.19, .13), (.1, .17), (.0, .175)], m, n=22, parent=t); tour_de([(.202, .04), (.2, .075)], e, n=22, parent=t)
        else:
            vs = [V(-.24, -.18, 0), V(.1, -.2, 0), V(.27, -.06, .02), V(.16, -.09, .15), V(-.22, -.14, .15)]; vs += [V(v.x, v.y, v.z) for v in vs]
            objet(vs, [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], m, False, .012, t); boite(-.08, 0, .151, .22, .2, .012, e, .003, 0, t)
        cylindre((.12, 0, .08), (.62 if a > 6 else .5, 0, .09), .026, me, .021, 12, t); cylindre((.56 if a > 6 else .45, 0, .09), (.62 if a > 6 else .5, 0, .09), .033, me, n=12, parent=t)
        cylindre((-.1, .07, .15), (-.1, .07, .19), .055, m, n=14, parent=t); cylindre((-.2, -.1, .15), (-.24, -.12, .5), .005, me, n=4, parent=t)
        if a == 8: boite(.0, .205, .22, .75, .012, .02, mat("#39d0e8", lueur=6), 0, 0, c); boite(-.05, -.0, .165, .1, .07, .06, no, .01, 0, t); boule(.02, 0, .2, .018, mat("#39d0e8", lueur=8), parent=t)
        if i == 6: feu(t, (.62 if a > 6 else .5, 0, .09), np.array((1, 0, 0)), "#ffc14a", 2)
    return f


def marcheur(r, i):
    b = mat("#dfe4e8", .35, .06, 5, .05, .25, motif="panneau"); g = mat("#4a545e", .4, .1, 6, .05, .7); e = equipe(.72, .4); ph = {1: 1, 3: -1}.get(i, 0); lv = {2: 1, 4: -1}.get(i, 0)
    c = vide(-.04 if i == 6 else 0, 0, .02 * abs(lv), r)
    for s in (-1, 1):
        a = ph * s * .2; z = .1 if lv * s > 0 else 0
        segments([(0, s * .16, .55), (-.12 + a * .4, s * .2, .33 + z), (.03 + a, s * .2, .1 + z)], [.07, .055, .045], g, c); boite(.06 + a, s * .2, z, .26, .15, .08, b, .02, 0, c); boite(-.06 + a * .4, s * .22, .28 + z, .13, .1, .22, e, .02, 0, c)
    boite(0, 0, .52, .2, .26, .09, g, .02, 0, c); boite(.0, 0, .59, .42, .4, .26, b, .07, 0, c); boite(-.2, 0, .62, .12, .32, .22, g, .03, 0, c); boite(.2, 0, .68, .05, .26, .08, mat("#46d6ff", lueur=5), .02, 0, c); boite(0, 0, .85, .26, .24, .05, e, .02, 0, c)
    for s in (-1, 1):
        boite(.02, s * .29, .62, .26, .13, .17, e, .04, 0, c); cylindre((.1, s * .29, .68), (.42, s * .29, .68), .038, g, .03, 12, c); cylindre((.4, s * .29, .68), (.45, s * .29, .68), .042, b, n=12, parent=c)
        if i == 6: feu(c, (.45, s * .29, .68), np.array((1, 0, 0)), "#5fe0ff", 1.5)


# ------------------------------------------------------------------ siège

def roues(c, xs, w, r, m, i, g=.03):
    for x in xs:
        for s in (-1, 1):
            q = vide(x, s * w, r, c); q.rotation_euler = (0, i * .45, 0)
            n = 16
            for k in range(n): t0, t1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; cylindre((r * .9 * math.cos(t0), 0, r * .9 * math.sin(t0)), (r * .9 * math.cos(t1), 0, r * .9 * math.sin(t1)), g * .7, m, n=6, parent=q)
            for k in range(4): t = math.pi * k / 4; cylindre((-r * .85 * math.cos(t), 0, -r * .85 * math.sin(t)), (r * .85 * math.cos(t), 0, r * .85 * math.sin(t)), g * .4, m, n=5, parent=q)
            cylindre((0, -g, 0), (0, g, 0), r * .2, m, n=10, parent=q)


def engin(a):
    bo = mat("#7a5636", .85, .25, 12, .25); e = equipe(.62, .6); me = acier("#4b5056"); kaki = mat({6: "#6b6c4b", 7: "#59663f", 8: "#4c5560", 9: "#dfe4e8"}.get(a, "#6b6c4b"), .6, .12, 7, .1, .3)
    def f(r, i):
        c = vide(-.06 if i == 6 and a > 3 else 0, 0, 0, r)
        if a in (2, 3):
            k = 1 if a == 2 else 1.25
            for s in (-1, 1): boite(0, s * .2, .14, .95, .06, .07, bo, .01, 0, c); cylindre((.05, s * .2, .2), (.05, s * .16, .2 + .42 * k), .03, bo, parent=c); cylindre((-.3, s * .2, .2), (.03, s * .17, .16 + .42 * k), .022, bo, parent=c); cylindre((.38, s * .2, .2), (.07, s * .17, .16 + .42 * k), .022, bo, parent=c)
            for x in (-.42, .42): boite(x, 0, .14, .06, .42, .06, bo, .01, 0, c)
            cylindre((.05, -.2, .2 + .4 * k), (.05, .2, .2 + .4 * k), .03, bo, parent=c); roues(c, (-.32, .32), .28, .15, bo, i)
            t = vide(.05, 0, .2 + .4 * k, c); t.rotation_euler = (0, {5: -1.0, 6: .75}.get(i, -.75), 0)
            cylindre((0, 0, -.22 if a == 3 else -.1), (0, 0, .55 * k), .026, bo, .018, 8, t)
            if a == 3: boite(0, 0, -.42, .22, .24, .2, e, .02, 0, t)
            else: boite(.1, 0, .2, .05, .36, .1, e, .01, 0, c)
            tour_de([(.02, 0), (.07, .03), (.085, .08), (.07, .08), (.05, .04)], bo, 0, 0, .52 * k, 14, parent=t)
            if i == 5: boule(0, 0, .6 * k, .06, mat("#8d8c88", .9, .25, 6, .5), bosse=.4, parent=t)
        elif a in (4, 5, 6):
            l = {4: .55, 5: .5, 6: .85}[a]; roues(c, (0,), .22, .21 if a < 6 else .18, bo if a < 6 else kaki, i, .045)
            for s in (-1, 1): cylindre((.05, s * .1, .22), (-.6, s * (.07 if a < 6 else .22), .05), .032, bo if a < 6 else kaki, parent=c)
            t = vide(0, 0, .27, c); t.rotation_euler = (0, -.22 if a < 6 else -.45, 0); m = bronze() if a == 4 else me
            tour_de([(.06, -.2), (.085, -.16), (.08, 0), (.062, l * .6), (.055, l * .9), (.07, l * .93), (.07, l), (.03, l), (.03, l - .05)], m, n=18, parent=t).rotation_euler = (0, math.pi / 2, 0)
            if a == 6: boite(.06, 0, -.08, .025, .5, .3, e, .008, 0, c).location = (0, 0, .22)
            else: boite(-.02, 0, .13, .2, .3, .035, e, .01, 0, c)
            if a < 6: [boule(-.35 + k * .07, .3, .035, .035, me, parent=c) for k in range(3)]
            if i == 6: feu(t, (l, 0, 0), np.array((1, 0, 0)), "#ffc14a", 2.4)
        else:
            no = mat("#1c1c1a", .85, .2, 20, .3)
            for x in (-.36, -.12, .16, .38):
                for s in (-1, 1): cylindre((x, s * .17, .1), (x, s * .26, .1), .1, no, n=18, parent=c); cylindre((x, s * .255, .1), (x, s * .265, .1), .05, kaki, n=12, parent=c)
            boite(0, 0, .14, 1.0, .42, .09, kaki, .015, 0, c); boite(.4, 0, .22, .24, .42, .22, kaki, .04, 0, c); boite(.525, 0, .33, .012, .34, .09, mat("#1b2a38", .1, 0, 3, 0, .6), 0, 0, c); boite(.4, 0, .44, .2, .3, .012, e, .003, 0, c)
            t = vide(-.3, 0, .25, c); t.rotation_euler = (0, -.55 if a == 7 else -.3, 0)
            if a == 7:
                boite(.14, 0, 0, .56, .4, .24, kaki, .015, 0, t)
                for y in (-.12, 0, .12):
                    for z in (.07, .17): cylindre((.42, y, z), (.43 if i != 6 else .421, y, z), .045, no, n=12, parent=t); (cylindre((.4, y, z), (.5, y, z), .03, mat("#c9ced4"), .003, 10, t) if i != 6 else None)
                boite(.14, .203, .06, .5, .012, .12, e, 0, 0, t)
                if i == 6: feu(t, (.45, 0, .12), np.array((1, 0, 0)), "#ffb347", 3)
            else:
                lu = mat("#39d0e8" if a == 8 else "#7fe6ff", lueur=8)
                boite(0, 0, 0, .36, .3, .18, e, .03, 0, t)
                for s in (-1, 1): boite(.42, s * .055, .06, .75, .045, .075, kaki if a == 9 else me, .008, 0, t)
                for k in range(5): boite(.2 + k * .13, 0, .05, .02, .16, .1, lu, .003, 0, t)
                if i == 6: feu(t, (.82, 0, .1), np.array((1, 0, 0)), "#7fe6ff", 3)
    return f


def mammouth(r, i):
    random.seed(5); np.random.seed(5)
    po = mat("#5d3b26", .95, .3, 16, .5); pf = mat("#6f4a30", .95, .4, 20, .2); iv = mat("#efe6d0", .45, .08, 9, .05)
    ph = {1: 1, 3: -1}.get(i, 0)
    c = vide(0, 0, 0, r); K = 1.0
    for x, s, k in ((.34, -1, 1), (.34, 1, -1), (-.38, -1, -1), (-.38, 1, 1)):
        a = ph * k * .13; segments([(x, s * .2, .62), (x + a * .5, s * .21, .32), (x + a, s * .21, .09)], [.17, .125, .11], po, c); cylindre((x + a, s * .21, .0), (x + a, s * .21, .1), .125, po, .115, 14, c)
    corps = [(-.32, 0, .82, .36, 1.05, .95, .95), (.05, 0, .88, .4, 1.15, .95, 1.0), (.36, 0, .98, .34, 1, .92, 1.05)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, po, sx, sy, sz, 3, .06, parent=c)
    l = []
    for x, y, z, q, sx, sy, sz in corps:
        for _ in range(1100):
            v = np.random.normal(size=3); v /= np.linalg.norm(v); p = np.array((x, y, z)) + v * q * (sx, sy, sz); l.append((tuple(p), tuple(p + np.array((-.05, 0, -.12)) + v * .035 + np.random.normal(size=3) * .015), .03))
    for _ in range(420):
        x = random.uniform(-.65, .55); s = random.choice((-1, 1)); l.append(((x, s * random.uniform(.2, .36), .66), (x - .02, s * random.uniform(.24, .38), random.uniform(.28, .45)), .035))
    t = vide(.68, 0, 1.12, c); t.rotation_euler = (0, {5: -.35, 6: .35}.get(i, 0), 0)
    boule(0, 0, 0, .27, po, 1, .9, 1.1, 3, .05, parent=t); boule(-.04, 0, .22, .17, po, 1, 1, 1, 3, .08, parent=t)
    h = []
    for _ in range(900): v = np.random.normal(size=3); v /= np.linalg.norm(v); p = v * .27 * (1, .9, 1.1); h.append((tuple(p), tuple(p + np.array((-.03, 0, -.09)) + v * .03), .026))
    for _ in range(260): v = np.random.normal(size=3); v /= np.linalg.norm(v); v[2] = abs(v[2]); p = np.array((-.04, 0, .22)) + v * .17; h.append((tuple(p), tuple(p + v * .07 + (0, 0, -.03)), .024))
    segments([(.22, 0, -.05), (.34, 0, -.3), (.34, 0, -.58), (.42, 0, -.78), (.5, 0, -.8)], [.12, .095, .07, .052, .04], po, t)
    for s in (-1, 1):
        ps = [(.18, s * .13, -.18), (.32, s * .22, -.46), (.55, s * .25, -.6), (.76, s * .17, -.5), (.84, s * .05, -.32)]; rs = [.055, .05, .042, .03, .008]; segments(ps, rs, iv, t)
        boule(-.06, s * .26, .0, .13, po, .5, .22, 1, 2, .1, parent=t); boule(.2, s * .15, .05, .02, mat("#0d0a08", .2), parent=t)
    brins(l, pf, c); brins(h, pf, t); brins([((-.72, 0, .86), (-.82, random.gauss(0, .03), .5), .02) for _ in range(30)], pf, c)


def carcasse():
    random.seed(2)
    po = mat("#5d3b26", .95, .3, 16, .5); vi = mat("#8e2f28", .6, .25, 14, .3); iv = mat("#efe6d0", .5)
    boule(-.05, 0, .16, .34, po, 1.35, .85, .6, 3, .15); boule(.05, .12, .2, .26, vi, 1.2, .7, .6, 3, .15)
    for k in range(6):
        x = -.18 + k * .09
        ps = [(x, .32, .08), (x + .01, .26, .32), (x + .02, .08, .43)]; segments(ps, [.016, .017, .012], iv, None)
    segments([(.45, .1, .05), (.62, .28, .12), (.7, .4, .3)], [.04, .03, .006], iv, None); boule(.42, -.02, .13, .15, po, 1, .9, .85, 3, .1)


def planche(nom, faire, w, h, ax, ay, ech=1.0, images=range(7), ombre=True):
    im0 = np.zeros((h * S * 3, w * S * len(images), 4), np.float32); im1 = im0.copy()
    for col, pose in enumerate(images):
        neuf(); bpy.context.scene.cycles.samples = 20
        if ombre: ombre_sol(6)
        random.seed(1); np.random.seed(1)
        r = vide(); r.scale = (ech,) * 3; faire(r, pose); cadrer(w, h, ax, ay)
        for li, a in enumerate(DIRS):
            r.rotation_euler = (0, 0, -a)
            im, e = separer(*rendre())
            im0[li * h * S:(li + 1) * h * S, col * w * S:(col + 1) * w * S] = im
            if e is not None: im1[li * h * S:(li + 1) * h * S, col * w * S:(col + 1) * w * S] = e
    ecrire(nom, im0)
    if im1[..., 3].max() > 0: ecrire(nom + "_e", im1)
    fiche(nom, [w, h, ax, ay, len(images), 3])


def outil(nom, tenue):
    """Le même villageois, avec l'outil de son travail."""
    epoque = int(tenue.rsplit("_", 1)[1]); fe = mat("#8d8c88", .9, .2, 9, .4) if epoque == 0 else acier()
    def marteau(b, a, n):
        tige(a, n, .2, .013, cuir("#7d5a38"), b, .06); q = np.array(a) + n * .2; l = np.cross(n, (0, 1, 0)); l = l / np.linalg.norm(l); cylindre(tuple(q - l * .06), tuple(q + l * .06), .036, fe, n=10, parent=b)
    g = {"hache": geste_hache(hache(fe)), "marteau": geste_melee(marteau), "fourche": geste_fourche, "panier": geste_panier, "couteau": geste_couteau(fe)}[nom]
    return {**soldats()[tenue], "arme": g, "pench": .5 if nom == "couteau" else .12 if nom in ("panier", "fourche") else 0, "accroupi": nom == "couteau"}


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "outils":
        for ep in (sys.argv[2].split(",") if len(sys.argv) > 2 else "01234"):
            for g in "hf":
                for o in (sys.argv[3].split(",") if len(sys.argv) > 3 else ("hache", "marteau", "fourche", "panier", "couteau")):
                    n = f"villageois_{g}_{ep}"; planche(f"{n}_{o}", lambda r, i: humain(outil(o, n), i, r), 92, 84, 38, 66, images=(5, 6))
        sys.exit()
    neuf(); noms = list(soldats())
    tout = noms + [f"monte_{a}" for a in range(1, 10)] + [f"siege_{a}" for a in range(2, 10)] + ["mammouth", "gibier"]
    for n in (sys.argv[1].split(",") if len(sys.argv) > 1 else tout):
        if n == "gibier":
            neuf(); ombre_sol(); carcasse(); cadrer(130, 84, 62, 52); im, e = separer(*rendre()); ecrire(n, im); fiche(n, [130, 84, 62, 52, 1, 1]); continue
        if n == "mammouth": planche(n, mammouth, 176, 150, 78, 112); continue
        g, a = n.rsplit("_", 1); a = int(a)
        # Les matières appartiennent à une scène : on refait la tenue à chaque image
        if g == "monte": planche(n, (lambda r, i, a=a: cavalier(a, soldats())(r, i)) if a <= 5 else marcheur if a == 9 else (lambda r, i, a=a: blinde(a)(r, i)), *((132, 104, 60, 80) if a == 1 else (112, 104, 50, 82) if a <= 5 else (124, 92, 58, 64)), ech=.95 if a <= 5 else 1.0)
        elif g == "siege": planche(n, lambda r, i, a=a: engin(a)(r, i), *((132, 136, 62, 106) if a == 3 else (132, 112, 62, 82)))
        else: planche(n, lambda r, i, n=n: humain(soldats()[n], i, r), 92, 84, 38, 66)
