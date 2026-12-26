#!/usr/bin/env python3
"""Navires et béliers. Trois directions par planche ; les navires n'ont que deux poses : au repos et en tir."""
import math, random, sys
import numpy as np
from base import *
from unites import planche, roues, bronze, acier, cuir, tissu, feu, segments, vide, humain, soldats, bras, chapeau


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


MAILLE = "#d8cba4"
def cercle(cx, cy, z, R, m, r, ep=.008, k=26, onde=0.):
    segments([(cx + R * math.cos(t) * (1 + onde * math.sin(5 * t)), cy + R * math.sin(t) * (1 + onde * math.sin(5 * t + 1)), z) for t in np.linspace(0, 2 * math.pi, k)], [ep] * k, m, r)


def filet(cx, cz, R, H, r, flotteurs=False, penche=0.):
    """Épervier déployé : sommet à cz + H, bord de rayon R à la hauteur cz."""
    m = mat(MAILLE, .9, .2, 30, .1); q = vide(cx, 0, cz, r); q.rotation_euler = (0, penche, 0)
    for k in range(18):
        t = 2 * math.pi * k / 18
        segments([(R * u * math.cos(t + .25 * u), R * u * math.sin(t + .25 * u), H * (1 - u) ** 1.6) for u in (0, .3, .6, .85, 1)], [.0055] * 5, m, q)
        if flotteurs and k % 2 == 0: boule(R * math.cos(t + .25), R * math.sin(t + .25), .012, .026, mat("#d9652b", .6), parent=q)
    for u in (.25, .45, .63, .8): cercle(0, 0, H * (1 - u) ** 1.6, R * u, m, q, .0045, 22)
    cercle(0, 0, 0, R, cuir("#8a744c"), q, .011, 30, .03)


def poche(x, z, R, r, poissons=6):
    """Le filet refermé, gonflé de poissons."""
    m = mat(MAILLE, .9, .2, 30, .1)
    for k in range(12):
        t = 2 * math.pi * k / 12
        segments([(x + R * f * math.cos(t + .3 * j), R * f * math.sin(t + .3 * j), z + h) for j, (f, h) in enumerate(((.12, R * 1.9), (.55, R * 1.2), (1, 0), (.75, -R * .75), (.1, -R)))], [.006] * 5, m, r)
    for f, h in ((.55, R * 1.2), (.85, R * .5), (1, 0), (.75, -R * .75)): cercle(x, 0, z + h, R * f, m, r, .0055, 18)
    random.seed(7)
    for k in range(poissons): prise(x + random.uniform(-.4, .4) * R, random.uniform(-.4, .4) * R, z + random.uniform(-.55, .5) * R, r, k)


def prise(x, y, z, r, k):
    o = vide(x, y, z, r); o.scale = (.46,) * 3; o.rotation_euler = (math.radians(-80), random.uniform(-.5, .5), random.uniform(0, 6.28)); poisson(k % 3, 1.3 * k, o)


def tas(x, y, z, L, W, n, r):
    """La pêche en vrac sur le pont."""
    random.seed(11)
    for k in range(n): prise(x + random.uniform(-.5, .5) * L, y + random.uniform(-.5, .5) * W, z + .02 + .075 * k / n, r, k)


def panier(x, y, z, r, plein, k=1.0):
    o = mat("#a9793e", .95, .35, 30, .7); tour_de([(.06 * k, 0), (.085 * k, .06 * k), (.092 * k, .11 * k), (.078 * k, .11 * k), (.07 * k, .03 * k)], o, x, y, z, 18, parent=r); cercle(x, y, z + .11 * k, .088 * k, cuir("#6d4a24"), r, .011)
    if plein:
        for q in range(3): prise(x + .02 * (q - 1), y + .015 * (1 - q), z + (.1 + .012 * q) * k, r, q)


def pecheur(x, y, z, r, a, geste, cote=0., k=.62):
    """geste : barre, elan, jet, attente, hale."""
    if a == 0: c = {"pant": tissu("#7a5b3a"), "haut": tissu("#a07a4c"), "jupe": tissu("#86643c"), "teint": 2, "poil": mat("#2b1c12", .95), "barbe": True}
    elif a == 3: c = {"pant": tissu("#5a4a38"), "haut": tissu("#d8cdb2"), "tabard": equipe(.6), "bottes": cuir(), "teint": 1, "poil": mat("#5b3a1e", .95), "coiffe": chapeau(mat("#c8a763", .95, .3, 30, .5), .13, .05)}
    else: c = {"pant": mat("#d7a21f", .45), "haut": mat("#e2b02a", .45), "ceinture": equipe(.6), "bottes": mat("#1f2a2c", .5), "teint": 0, "poil": mat("#3a2415", .95), "coiffe": chapeau(mat("#e2b02a", .45), .11, .06)}
    M = {"barre": ((-.02, .13), (-.05, .1)), "elan": ((-.12, .2), (-.1, .24)), "jet": ((.27, .27), (.25, .3)), "attente": ((.2, .1), (.17, .08)), "hale": ((.22, .05), (.1, .13))}[geste]
    def tenir(b, i, ep, m, p, c):
        for e, s, (mx, mz) in zip(ep, (-1, 1), M):
            main = (mx, s * (.07 if geste != "barre" else .13), mz); bras(b, e, ((e[0] + mx) / 2 - .03, s * .15, (e[2] + mz) / 2 - .045), main, m, p)
    c["arme"] = tenir
    o = vide(x, y, z, r); o.scale = (k,) * 3; o.rotation_euler = (0, 0, cote); humain(c, {"elan": 5, "jet": 6, "hale": 5}.get(geste, 0), base=o)


def peche(a, r, i, etat=""):
    """etat : "" en route, "filet" six temps de la pêche, "plein" le retour, cale pleine."""
    from poissons import poisson as p_
    globals()["poisson"] = p_
    e = equipe(.64); plein = etat == "plein"; corde = cuir("#b39a68")
    f = i if etat == "filet" else -1
    if a in (0, 3):
        if a == 0:
            bois = [mat(c, .9, .35, 14, .5, etire=(1, 6, 6)) for c in ("#8a6540", "#7a5636", "#97714a")]
            for k in range(7):
                y = -.24 + k * .08; cylindre((-.46 + .035 * (k * 3 % 4), y, .05), (.44 + .04 * (k * 5 % 3), y, .055), .045, bois[k % 3], .038, 12, r)
            for x in (-.3, .28):
                cylindre((x, -.29, .1), (x, .29, .1), .022, bois[1], parent=r)
                for k in range(7): cercle(x, 0, 0, 0, corde, r) if False else boule(x, -.24 + k * .08, .118, .02, corde, 1.5, .8, .6, parent=r)
            pont, proue, bx = .1, .3, -.3
            if f < 0 or f == 3: mat_(-.08, .86, r, .08); voile(-.06, .36, .46, .42, e, r, .1); segments([(-.08, 0, .84), (-.42, .2, .1)], [.006] * 2, corde, r); segments([(-.08, 0, .84), (-.42, -.2, .1)], [.006] * 2, corde, r)
            else: mat_(-.08, .86, r, .08); cylindre((-.08, -.22, .78), (-.08, .22, .78), .034, e, n=10, parent=r)
            panier(.06, .15, .1, r, plein or f == 5); panier(-.2, -.17, .1, r, plein, .85)
        else:
            coque(1.12, .46, .2, mat("#7a5232", .85, .28, 10, .3, motif="planche"), r, .3, .6, .14)
            for s in (-1, 1): segments([(x, s * .235 * (1 if abs(x) < .2 else .9), .13) for x in (-.36, -.1, .12, .3)], [.013] * 4, e, r)
            for x in (-.3, .02): boite(x, 0, .19, .09, .4, .022, mat("#94683f", .85, .3, 10, .2), .004, 0, r)
            pont, proue, bx = .16, .32, -.36
            mat_(-.12, 1.05, r); segments([(-.12, 0, 1.0), (.54, 0, .34)], [.006] * 2, corde, r); segments([(-.12, 0, 1.0), (-.54, 0, .3)], [.006] * 2, corde, r); fanion(-.12, 1.1, r)
            if f < 0 or f == 3: voile(-.1, .4, .54, .5, e, r, .12)
            else: cylindre((-.1, -.28, .88), (-.1, .28, .88), .04, e, n=10, parent=r)
            for k in range(6): boule(-.2 + k * .07, .245, .15 + .012 * math.sin(k * 2), .022, mat("#c9803a", .8), parent=r)
            for k in range(9): segments([(-.22 + k * .05, .235, .2), (-.24 + k * .055, .25, .07)], [.006] * 2, mat(MAILLE, .9), r)
            tour_de([(.05, 0), (.062, .05), (.05, .1)], mat("#7c5530", .85, .3, 12, .2), -.23, -.1, .16, 14, parent=r); panier(.16, .1, .16, r, plein or f == 5)
        if plein: tas(.12, -.06, pont, .3, .24, 13, r)
        if f == 5: tas(.12, -.06, pont, .2, .2, 6, r)
        pecheur(bx, .02, pont, r, a, "barre"); cylindre((bx + .06, .12, pont + .26), (bx - .28, .16, .0), .012, cuir("#8a643c"), .026, 7, r)
        if f < 0:
            if not plein: boule(.24, -.08, pont + .03, .11, mat(MAILLE, .95, .5, 40, .9), 1.2, 1, .45, 3, .25, parent=r)
        else:
            pecheur(proue - .06, 0, pont, r, a, ("elan", "jet", "attente", "attente", "hale", "hale")[f]); mx, mz = proue + .1, pont + .24
            if f == 0: boule(proue - .14, .05, pont + .24, .075, mat(MAILLE, .95, .5, 40, .9), .8, 1, 1.6, 3, .3, parent=r)
            if f == 1: filet(proue + .5, .34, .3, .16, r, penche=.5); segments([(mx, 0, mz), (proue + .3, 0, .5), (proue + .5, 0, .48)], [.006] * 3, corde, r)
            if f == 2: filet(proue + .56, .012, .36, .05, r, True); segments([(mx, 0, mz), (proue + .35, 0, .12), (proue + .56, 0, .06)], [.006] * 3, corde, r)
            if f == 3:
                for k in range(9): t = 2 * math.pi * k / 9; boule(proue + .56 + .3 * math.cos(t), .3 * math.sin(t), .01, .026, mat("#d9652b", .6), parent=r)
                segments([(mx, 0, mz), (proue + .32, 0, .1), (proue + .5, 0, .0)], [.006] * 3, corde, r)
            if f == 4: poche(proue + .36, .06, .13, r, 7); segments([(mx, 0, mz), (proue + .36, 0, .29)], [.008] * 2, corde, r)
            if f == 5: poche(proue + .2, pont + .14, .12, r, 9)
        return
    if a == 5:
        coque(1.24, .5, .26, mat("#2f4a55", .55, .2, 8, .1, .3), r, .3, .7, .15, mat("#8f6b45", .85, .28, 9, .2, motif="planche"))
        coque(1.2, .5, .07, mat("#7d2f27", .7, .2, 8, .1), r, .3, .7, .0)
        for s in (-1, 1): segments([(x, s * .238, .22) for x in (-.4, 0, .2)], [.016] * 3, e, r)
        bl = mat("#e8dfcc", .65, .1, 9, .05); boite(-.22, 0, .22, .3, .3, .3, bl, .018, 0, r); boite(-.21, 0, .52, .37, .36, .03, e, .008, 0, r)
        for y in (-.075, .075): boite(-.068, y, .37, .012, .1, .1, mat("#1b2a38", .1), 0, 0, r)
        for s in (-1, 1): boite(-.22, s * .152, .37, .17, .012, .1, mat("#1b2a38", .1), 0, 0, r); cercle(-.43, s * .12, .3, .0, bl, r) if False else None
        cylindre((-.44, 0, .22), (-.44, 0, .74), .055, mat("#22242a"), parent=r); cylindre((-.44, 0, .56), (-.44, 0, .64), .058, e, parent=r); cylindre((-.28, .1, .55), (-.28, .1, .8), .01, acier(), parent=r)
        fer = acier("#59626a"); lampe = mat("#ffd88a", lueur=4); pont = .22; boule(-.05, 0, .56, .024, lampe, parent=r)
    else:
        b = mat("#dfe4e8", .35, .05, 5, .04, .2); coque(1.24, .5, .24, b, r, .3, .8, .08, mat("#59636c", .6)); boite(-.2, 0, .2, .42, .3, .2, b, .05, 0, r); boite(-.0, 0, .28, .06, .25, .09, mat("#1b3a4c", .1), .02, 0, r); boite(-.24, 0, .4, .3, .24, .02, e, .006, 0, r)
        for x in (-.32, -.17): boite(x, 0, .42, .12, .2, .012, mat("#183a63", .15, .1, 20, .02, .4), .003, 0, r)
        for s in (-1, 1): boite(-.05, s * .245, .12, .9, .012, .025, mat("#46d6ff", lueur=5), 0, 0, r)
        cylindre((-.44, 0, .2), (-.44, 0, .72), .02, b, parent=r); boule(-.44, 0, .75, .045, mat("#46d6ff", lueur=6), parent=r)
        fer = mat("#e07b2c", .4, .08, 10, .05, .2); pont = .2
    # Le mât de charge, avec le chalut au bout
    leve = {-1: .78, 0: .78, 1: .7, 2: .66, 3: .66, 4: .8, 5: .92}[f]; loin = {-1: .5, 0: .7, 1: .82, 2: .86, 3: .86, 4: .8, 5: .42}[f]
    tour_de([(.06, 0), (.05, .05), (.035, .06)], fer, .14, 0, pont, 14, parent=r); cylindre((.14, 0, pont), (.14, 0, .72 if a == 5 else .5), .026, fer, .02, parent=r)
    if a == 5: cylindre((.14, 0, .34), (loin, 0, leve), .02, fer, .013, parent=r); segments([(.14, 0, .71), (loin, 0, leve)], [.005] * 2, corde, r)
    else: segments([(.14, 0, .5), (.14 + (loin - .14) * .45, 0, leve + .08), (loin, 0, leve)], [.028, .024, .016], fer, r); boule(.14, 0, .5, .038, b, parent=r); boule(.14 + (loin - .14) * .45, 0, leve + .08, .034, b, parent=r)
    boule(loin, 0, leve, .024, acier(), parent=r)
    cable = lambda z: segments([(loin, 0, leve), (loin, 0, z)], [.006] * 2, mat("#2a2a2a", .8), r)
    if f < 0: cable(leve - .1); boule(.36, 0, pont + .04, .12, mat("#3f8f7c", .95, .5, 40, .9), 1.1, 1.2, .5, 3, .25, parent=r) if not plein else tas(.36, 0, pont, .26, .3, 16, r)
    if f == 0: cable(.44); boule(loin, 0, .36, .07, mat(MAILLE, .95, .5, 40, .9), .8, .8, 1.5, 3, .3, parent=r)
    if f == 1: cable(.34); filet(loin, .1, .22, .24, r)
    if f in (2, 3):
        cable(.02)
        for k in range(12): t = 2 * math.pi * k / 12; R = .3 if f == 2 else .25; boule(loin + R * math.cos(t), R * math.sin(t), .01, .028, mat("#d9652b", .6), parent=r)
        if f == 2: filet(loin, .008, .3, .04, r)
    if f == 4: cable(.46); poche(loin, .2, .15, r, 12)
    if f == 5: cable(.66); poche(loin, .4, .15, r, 12)
    if a == 5:
        pecheur(.02, -.13, pont, r, 5, {-1: "attente", 4: "hale", 5: "hale"}.get(f, "attente"), k=.58)
        for y in (-.16, .16): panier(.24, y, pont, r, plein or f == 5, .75)
    else:
        for y in (-.15, .15): boite(.06, y, pont, .12, .1, .08, mat("#2c6e8f", .5), .01, 0, r)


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
    P = {"peche": ((0, 3, 5, 8), (230, 190, 114, 128)), "navire": ((1, 3, 4, 5, 6, 8, 9), (230, 196, 114, 146)), "bombarde": ((3, 4, 6, 8), (240, 196, 118, 142)), "transport": ((1, 4, 6, 8), (230, 196, 114, 146)), "belier": ((1, 3, 5, 6, 9), (136, 112, 64, 78))}
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        ages, c = P[g]
        for a in ([int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else ages):
            planche(f"{g}_{a}", lambda r, i, a=a: globals()[g](a, r, i), *c, images=range(7) if g == "belier" else (5, 6))
            if g == "peche":
                planche(f"peche_{a}_filet", lambda r, i, a=a: peche(a, r, i, "filet"), *c, images=range(6)); planche(f"peche_{a}_plein", lambda r, i, a=a: peche(a, r, i, "plein"), *c, images=(5, 6))


def icone():
    """Icône de l'interface : une barque et sa prise."""
    neuf(); r = vide(); r.scale = (.78,) * 3; r.rotation_euler = (0, 0, math.pi / 4 + .25)
    globals()["poisson"] = __import__("poissons").poisson
    coque(.62, .3, .15, mat("#8a5a34", .85, .28, 10, .3, motif="planche"), r, .3, .6, .1); mat_(-.03, .62, r); voile(-.02, .2, .34, .36, mat("#e9dfc8", .9, .1, 12, .1), r, .1)
    o = vide(.05, .2, .2, r); o.scale = (1.0,) * 3; o.rotation_euler = (math.radians(-70), 0, 0); poisson(1, 1.6, o)
    cadrer(48, 48, 24, 37); ecrire("i_peche", rendre()[0]); fiche("i_peche", [48, 48, 24, 37, 1, 1])
