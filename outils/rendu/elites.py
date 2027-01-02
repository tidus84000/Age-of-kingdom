#!/usr/bin/env python3
"""Prêtres et unités uniques des six civilisations (0 : jusqu'à la vapeur, 1 : ensuite)."""
import math, random, sys
from base import *
from unites import *


def baton(b, a, n):
    o = mat("#f2c14e", .3, .05, 5, 0, .8, 1.5); tige(a, n, .3, .012, cuir("#7d5a38"), b, .28); q = np.array(a) + n * .34; boule(*q, .035, o, parent=b)
    for k in range(8): t = math.pi * k / 4; cylindre(tuple(q), tuple(q + np.array((0, math.cos(t) * .075, math.sin(t) * .075))), .008, o, .002, 5, b)


def pretre(a, r, i):
    e, bl = equipe(.62), tissu("#efe6d2"); H = lambda **k: k
    humain({2: H(pant=bl, haut=bl, robe=bl, tabard=e, teint=1, poil=mat("#d8d2c4", .9, .3, 30, .3), barbe=1, manche=bl, coiffe=capuche(e), ceinture=mat("#e3b655", .4, metal=.6), arme=geste_lance(baton)),
            5: H(pant=tissu("#2b2724"), haut=tissu("#2b2724"), robe=tissu("#2b2724"), tabard=e, teint=3, poil=mat("#8a8178", .9, .3, 30, .3), manche=tissu("#2b2724"), coiffe=chapeau(tissu("#1d1a18"), .11, .05), cape=e, arme=geste_lance(baton)),
            8: H(pant=bl, haut=mat("#dfe4e8", .4), robe=mat("#e9ecef", .6), tabard=e, teint=2, poil=mat("#1f1712", .9), manche=mat("#dfe4e8", .4), epaules=mat("#ffcf7a", .3, lueur=1.5), cape=e, coiffe=lambda t: tour_de([(.10, .10), (.115, .11), (.10, .12)], mat("#ffcf7a", lueur=6), n=24, parent=t), arme=geste_lance(baton))}[a], i, r)


def paladin(a, r, i):
    e = equipe(.62); d = mat("#e3b655", .3, .08, 9, .05, .9); ac = acier("#c9d0d6")
    if a == 0:
        c = cheval(r, i, "#d9d3c6", e, d); h = vide(-.02, 0, .27, c)
        humain(dict(pant=ac, haut=ac, cuirasse=ac, epaules=d, poil=mat("#7d5a30"), teint=3, manche=ac, bottes=1, chaus=ac, cape=e, coiffe=heaume(ac, mat("#f4f0e6", .9)), arme=geste_lance(lance(d, .62), ecu(e, .18, .3))), i if i > 4 else 0, h, True)
    else:
        blinde(7)(r, i); g = mat("#b9c0c4", .4, .08, 6, .05, .6)
        for s in (-1, 1): boite(.1, s * .36, .12, .7, .05, .24, g, .015, 0, r); boite(.1, s * .39, .16, .3, .012, .16, e, 0, 0, r); boite(.42, s * .39, .16, .05, .012, .16, d, 0, 0, r)
        boite(.52, 0, .1, .05, .5, .2, g, .015, 0, r); boite(.55, 0, .13, .012, .16, .14, d, 0, 0, r)


def trappeur(a, r, i):
    e = equipe(.60)
    if a == 0: humain(dict(pant=cuir("#8a643c"), haut=cuir("#a57a4a"), jupe=cuir("#a57a4a"), tabard=None, poil=mat("#4a2f1c", .9, .3, 30, .3), barbe=1, teint=0, manche=e, bottes=1, sac=e, coiffe=lambda t: (toque(mat("#6b5138", .95, .35, 28, .5))(t), segments([(-.06, 0, .02), (-.1, .02, -.08), (-.09, .03, -.18)], [.03, .028, .012], mat("#8a6a48", .95, .5, 20, .5), t)), arme=geste_fusil(arme_feu("mousquet"))), i, r)
    else: humain(dict(pant=tissu("#6c6a48"), haut=tissu("#5d6440"), cuirasse=tissu("#454c30"), poil=mat("#4a2f1c", .9), teint=2, manche=e, bottes=1, sac=tissu("#454c30"), cape=e, coiffe=chapeau(tissu("#7a6a45"), .125, .06), arme=geste_fusil(arme_feu("sniper"))), i, r)


def droujinnik(a, r, i):
    e = equipe(.60); ac = acier("#9aa2a8")
    if a == 0: humain(dict(pant=ac, haut=ac, tabard=e, cuirasse=acier("#7f868c"), epaules=ac, fourrure=mat("#5f452f", .95, .35, 28, .5), poil=mat("#7d5a30", .9, .3, 30, .3), barbe=1, teint=3, manche=ac, bottes=1, cape=e, coiffe=casque(ac, .12, nasal=True), arme=geste_hache(hache(acier()))), i, r)
    else:
        marcheur(r, i); n = mat("#b9c4cc", .5, .12, 7, .12, .3)
        for s in (-1, 1): boite(.02, s * .3, .78, .3, .2, .12, n, .04, 0, r); boite(.05, s * .42, .6, .2, .03, .2, equipe(.62, .4), .01, 0, r)
        boite(.22, 0, .56, .08, .34, .14, n, .02, 0, r); cylindre((-.22, .1, .8), (-.26, .1, 1.12), .04, mat("#2b2d30"), .05, 10, r)


def repetition(a, r, i):
    e = equipe(.60)
    if a == 0: humain(dict(pant=tissu("#3c3a44"), haut=e, jupe=mat("#7a3a2a", .7, .3, 40, .5), cuirasse=mat("#7a3a2a", .7, .3, 40, .5), epaules=mat("#8a4a34", .7, .3, 40, .5), poil=mat("#1f1712", .9), teint=3, manche=e, bottes=1, coiffe=casque(bronze(), .08, bord=.02, cimier=mat("#c0392b", .9)), arme=geste_fusil(arme_feu("arbalete")), sac=mat("#5d4029", .8)), i, r)
    else:
        def dos(b, i_, ep, m, p, c):
            geste_fusil(arme_feu("roquette"))(b, i_, ep, m, p, c); boite(-.15, 0, .1, .12, .26, .24, e, .015, 0, b)
            for y in (-.08, 0, .08): cylindre((-.15, y, .3), (-.13, y, .44), .025, mat("#c0392b", .5), .004, 8, b)
        humain(dict(pant=tissu("#4b5640"), haut=tissu("#4b5640"), cuirasse=e, epaules=e, poil=mat("#1f1712", .9), teint=0, manche=tissu("#4b5640"), bottes=1, coiffe=casque(mat("#47523a", .7), .06), arme=dos), i, r)


def elephant(a, r, i):
    e = equipe(.62); d = mat("#e3b655", .3, .08, 9, .05, .9)
    if a == 0:
        g = mat("#8b8782", .95, .22, 14, .5); pas = {1: 1, 3: -1}.get(i, 0); lv = {2: 1, 4: -1}.get(i, 0); c = vide(.06 if i == 6 else 0, 0, .015 * abs(lv), r)
        for x in (-.32, .3):
            for s in (-1, 1): q = pas * s * (.1 if x > 0 else -.1); segments([(x, s * .17, .5), (x + q * .5, s * .18, .28), (x + q, s * .18, .05)], [.13, .1, .095], g, c)
        boule(0, 0, .62, .34, g, 1.55, .92, .9, 3, .03, parent=c); t = vide(.55, 0, .78, c); t.rotation_euler = (0, {5: -.25, 6: .2}.get(i, 0), 0); boule(0, 0, 0, .22, g, 1.05, .9, 1.05, 3, .03, parent=t)
        b = {5: [(.18, 0, .0), (.38, 0, .12), (.42, 0, .34)], 6: [(.18, 0, -.05), (.42, 0, -.12), (.6, 0, -.02)]}.get(i, [(.18, 0, -.05), (.28, 0, -.3), (.26, 0, -.56), (.33, 0, -.64)]); segments(b, [.1, .07, .05, .035][:len(b)], g, t)
        for s in (-1, 1): boule(-.05, s * .22, .02, .19, g, .35, .75, 1.1, 3, .04, parent=t); segments([(.15, s * .1, -.1), (.33, s * .13, -.2), (.5, s * .12, -.12)], [.03, .025, .008], mat("#efe6cf", .4), t); boule(.17, s * .12, .06, .02, nu_("#1d1712"), parent=t)
        boite(.12, 0, .1, .2, .24, .05, e, .02, 0, t); boule(.2, 0, .1, .035, d, parent=t); tour_de([(.335, 0), (.34, .3)], e, 0, 0, 0, 4, parent=None) if False else boite(0, 0, .56, .62, .66, .32, e, .06, 0, c); boite(0, 0, .55, .64, .68, .035, d, .01, 0, c)
        boite(-.02, 0, .9, .46, .42, .04, cuir("#6a4627"), .01, 0, c); [boite(-.02 + x * .22, y * .2, .92, .03, .03, .36, d, 0, 0, c) for x in (-1, 1) for y in (-1, 1)]; [boite(-.02, y * .2, .94, .44, .025, .12, e, .005, 0, c) for y in (-1, 1)]; tour_de([(.34, 0), (.2, .12), (.02, .22)], e, -.02, 0, 1.27, 4, parent=c)
        h = vide(-.02, 0, .74, c); humain(dict(pant=tissu("#efe6d2"), haut=e, poil=mat("#1f1712"), teint=2, manche=e, coiffe=toque(tissu("#efe6d2")), arme=geste_lance(lance(acier(), .4))), i if i > 4 else 0, h, True)
    else:
        b = mat("#efe4cc", .4, .08, 6, .08, .2, motif="panneau"); lu = mat("#ffcf7a", lueur=5); c = vide(-.04 if i == 6 else 0, 0, .1, r)
        tour_de([(.3, 0), (.5, .06), (.52, .16), (.42, .24)], b, 0, 0, 0, 8, lisse=False, parent=c); tour_de([(.2, -.05), (.36, .0), (.2, .02)], lu, 0, 0, 0, 26, parent=c); tour_de([(.525, .09), (.525, .15)], e, 0, 0, 0, 8, lisse=False, parent=c)
        sphere = [(.26 * math.cos(t), .32 * math.sin(t)) for t in np.linspace(0, 1.5, 9)]; tour_de(sphere + [(.02, .42)], d, -.05, 0, .24, 22, parent=c)
        for x, y in ((.3, .3), (.3, -.3), (-.33, .3), (-.33, -.3)): cylindre((x, y, .2), (x, y, .42), .05, b, parent=c); boule(x, y, .45, .075, d, 1, 1, 1.2, 3, parent=c)
        for s in (-1, 1): cylindre((.3, s * .1, .27), (.72, s * .1, .29), .035, acier("#4a545e"), .025, 12, c)
        if i == 6: [feu(c, (.72, s * .1, .29), np.array((1, 0, 0)), "#ffcf7a", 1.6) for s in (-1, 1)]


def samourai(a, r, i):
    e = equipe(.60); la = mat("#3a2a30", .5, .3, 45, .5, .3)
    def corne(m):
        def f(t):
            casque(m, .075, bord=.03)(t)
            for s in (-1, 1): segments([(.05, s * .02, .07), (.05, s * .07, .13), (.03, s * .09, .21)], [.014, .011, .003], mat("#e3b655", .3, metal=.9), t)
        return f
    if a == 0:
        def f(b, i_, ep, m, p, c):
            geste_melee(epee(acier("#dfe5ea"), .42))(b, i_, ep, m, p, c); cylindre((-.12, .03, .1), (-.14, .03, .62), .008, cuir(), parent=b); boite(-.14, -.05, .38, .012, .16, .24, e, 0, 0, b)
        humain(dict(pant=tissu("#3c3a44"), haut=e, jupe=la, cuirasse=la, epaules=la, poil=mat("#1f1712", .9), teint=3, manche=e, coiffe=corne(la), arme=f), i, r)
    else:
        x = mat("#4a545e", .35, .08, 6, .05, .7); w = mat("#e4e8ec", .3, .05, 5, .04, .2)
        humain(dict(pant=x, haut=x, jupe=w, cuirasse=e, epaules=w, poil=mat("#1f1712"), teint=0, sans_cheveux=1, manche=x, bottes=1, chaus=w, sac=w, coiffe=lambda t: (corne(w)(t), boite(.066, 0, -.005, .012, .09, .02, mat("#ff5a4a", lueur=7), 0, 0, t)), arme=geste_melee(lambda b, a_, n: (tige(a_, n, .05, .017, x, b, .06), tige(np.array(a_) + n * .05, n, .42, .016, mat("#ff8a6a", lueur=9), b)))), i, r)


def hospitalier(a, r, i):
    e = equipe(.62); no = tissu("#2a2730"); bl = mat("#f1ece0", .85); ac = acier("#b9c1c8")
    def croix(b, x, y, z, k=1.0): boite(x, y, z, .012, .035 * k, .14 * k, bl, 0, 0, b); boite(x, y, z + .05 * k, .012, .11 * k, .035 * k, bl, 0, 0, b)
    def dos(f):
        def g(b, i_, ep, m, p, c): f(b, i_, ep, m, p, c); croix(b, .135, 0, .06); croix(b, -.15, 0, .04, 1.6)
        return g
    if a == 0: humain(dict(pant=ac, haut=ac, robe=no, tabard=no, epaules=e, poil=mat("#7d5a30"), teint=3, manche=ac, bottes=1, chaus=ac, cape=no, coiffe=heaume(ac, e), arme=dos(geste_melee(epee(ac, .34), ecu(e, .17, .28)))), i, r)
    else:
        w = mat("#e4e8ec", .35, .05, 6, .05, .3); lu = mat("#7dffb0", lueur=7)
        humain(dict(pant=mat("#3a424a", .6), haut=w, jupe=w, cuirasse=w, epaules=e, poil=mat("#7d5a30"), teint=3, sans_cheveux=1, manche=w, bottes=1, chaus=w, sac=e, coiffe=lambda t: (casque(w, .08)(t), boite(.07, 0, -.005, .012, .1, .03, lu, 0, 0, t)), arme=dos(geste_melee(lambda b, q, n: (tige(q, n, .06, .017, ac, b, .06), tige(np.array(q) + n * .06, n, .3, .015, lu, b)), ecu(e, .18, .3)))), i, r)


def plaines(a, r, i):
    e = equipe(.62); cu = cuir("#8a643c")
    if a == 0:
        c = cheval(r, i, "#8a5a34", e); h = vide(-.02, 0, .27, c); boite(-.2, 0, .6, .1, .24, .07, cu, .02, 0, c)
        humain(dict(pant=tissu("#3f5168"), haut=cu, poil=mat("#4a2f1c"), teint=1, manche=e, bottes=1, coiffe=chapeau(tissu("#c9b184"), .14, .08), arme=geste_fusil(arme_feu("mousquet"))), i if i > 4 else 0, h, True)
    else:
        no = mat("#1c1c1a", .85, .2, 20, .3); me = acier("#4b5056"); k = mat("#8a7f5a", .6, .12, 7, .1, .3); c = vide(-.03 if i == 6 else 0, 0, .012 * (i % 2), r)
        for x in (-.34, .34):
            for s in (-1, 1): cylindre((x, s * .2, .13), (x, s * .32, .13), .13, no, n=20, parent=c); cylindre((x, s * .315, .13), (x, s * .328, .13), .06, k, n=12, parent=c)
        boite(0, 0, .13, .9, .34, .09, k, .02, 0, c); boite(.32, 0, .21, .3, .3, .1, e, .04, 0, c); boite(-.32, 0, .21, .22, .3, .12, me, .02, 0, c)
        for s in (-1, 1): segments([(.2, s * .17, .22), (.06, s * .16, .52), (-.24, s * .16, .52), (-.34, s * .17, .24)], [.018] * 4, me, c)
        cylindre((.06, -.16, .52), (.06, .16, .52), .018, me, parent=c); cylindre((-.24, -.16, .52), (-.24, .16, .52), .018, me, parent=c)
        humain(dict(pant=tissu("#5d6440"), haut=tissu("#5d6440"), poil=mat("#4a2f1c"), teint=2, manche=e, coiffe=casque(k, .07), arme=lambda *q: None), 0, vide(0, 0, -.12, c), True)
        t = vide(-.1, 0, .56, c); cylindre((0, 0, -.04), (0, 0, .04), .06, me, n=14, parent=t)
        for s in (-1, 1): boite(.02, s * .07, .04, .3, .07, .08, k, .01, 0, t); cylindre((.17, s * .07, .08), (.24, s * .07, .08), .022, no, n=10, parent=t)
        if i == 6: feu(t, (.26, 0, .08), np.array((1, 0, 0)), "#ffb347", 1.8)


def orgue(a, r, i):
    e = equipe(.62, .6); bo = mat("#7a5636", .85, .25, 12, .25); me = acier("#4b5056"); c = vide(-.05 if i == 6 else 0, 0, 0, r)
    if a == 0:
        roues(c, (0,), .3, .21, bo, i, .045)
        for s in (-1, 1): cylindre((.05, s * .12, .22), (-.6, s * .08, .05), .032, bo, parent=c)
        t = vide(0, 0, .3, c); t.rotation_euler = (0, -.2, 0); boite(.08, 0, -.05, .34, .5, .06, bo, .01, 0, t); boite(-.1, 0, 0, .05, .52, .12, e, .01, 0, t)
        for k in range(7):
            for z in (.05, .125): cylindre((-.1, -.2 + k * .067, z), (.42, -.2 + k * .067, z), .027, bronze() if z > .1 else me, n=10, parent=t)
        if i == 6: [feu(t, (.44, y, .09), np.array((1, 0, 0)), "#ffc14a", 1.5) for y in (-.18, 0, .18)]
    else:
        k = mat("#5d6a45", .6, .12, 7, .1, .3); no = mat("#1c1c1a", .85, .2, 20, .3)
        for x in (-.38, -.16, .36):
            for s in (-1, 1): cylindre((x, s * .17, .11), (x, s * .26, .11), .11, no, n=18, parent=c); cylindre((x, s * .255, .11), (x, s * .265, .11), .055, k, n=12, parent=c)
        boite(0, 0, .15, 1.0, .4, .07, k, .015, 0, c); boite(.2, 0, .21, .2, .4, .26, k, .04, 0, c); boite(.42, 0, .21, .22, .32, .13, k, .04, 0, c); boite(.305, 0, .36, .012, .32, .09, mat("#1b2a38", .1, 0, 3, 0, .6), 0, 0, c); boite(.2, 0, .47, .17, .3, .012, e, .003, 0, c); boite(-.25, .205, .16, .4, .012, .06, e, 0, 0, c)
        t = vide(-.32, 0, .3, c); t.rotation_euler = (0, -.6, 0)
        for y in (-.17, -.085, 0, .085, .17):
            boite(.2, y, .0, .8, .018, .035, me, 0, 0, t)
            if i != 6: cylindre((-.1, y, .055), (.4, y, .055), .028, mat("#c9ced4"), n=10, parent=t); cylindre((.4, y, .055), (.5, y, .055), .028, mat("#c0392b", .5), .003, 10, t)
        for x in (-.15, .2, .55): boite(x, 0, -.02, .03, .4, .03, me, 0, 0, t)
        for s in (-1, 1): cylindre((-.18, s * .14, .2), (-.02, s * .14, .5), .016, me, parent=c)
        if i == 6: feu(t, (.6, 0, .06), np.array((1, 0, 0)), "#ffb347", 3)


def terrecuite(a, r, i):
    e = equipe(.60)
    if a == 0:
        g = mat("#b5744a", .95, .25, 14, .3); g2 = mat("#8f5636", .95, .3, 40, .5)
        humain(dict(pant=g, haut=g, jupe=g2, cuirasse=g2, epaules=e, poil=g2, teint=0, sans_cheveux=1, manche=g, bottes=1, chaus=g2, ceinture=e, coiffe=lambda t: (boule(0, 0, .0, .1, g, .95, .88, 1.15, 3, parent=t), boule(-.02, .03, .13, .045, g2, parent=t), boite(0, 0, .07, .2, .18, .025, g2, .01, 0, t)), arme=geste_lance(lance(bronze(), .5, hal=True))), i, r)
    else:
        j = mat("#3fa37c", .25, .2, 9, .1, .2); d = mat("#e3b655", .3, .08, 9, .05, .9); lu = mat("#b6ffd9", lueur=8)
        humain(dict(pant=j, haut=j, jupe=d, cuirasse=e, epaules=d, poil=j, teint=0, sans_cheveux=1, manche=j, bottes=1, chaus=d, sac=d, coiffe=lambda t: (boite(0, 0, -.08, .19, .18, .2, j, .04, 0, t), boite(.098, 0, .0, .012, .12, .03, lu, 0, 0, t), boite(0, 0, .12, .1, .05, .06, d, .01, 0, t)), arme=geste_lance(lambda b, q, n: (tige(q, n, .5, .014, d, b, .3), boule(*(np.array(q) + n * .53), .05, lu, .6, 1, 1.6, parent=b)))), i, r)


def chakram(a, r, i):
    e = equipe(.60); d = mat("#e3b655", .3, .08, 9, .05, .9); lu = mat("#ffcf7a", lueur=8); ac = acier("#dfe5ea")
    def anneau(m, R, ep):
        def f(b, q, n):
            if i == 6: return  # il vient de partir
            c0 = np.array(q) + n * R; u_ = np.cross(n, (0, 1, 0)); u_ = u_ / np.linalg.norm(u_)
            for k in range(20): t0, t1 = 2 * math.pi * k / 20, 2 * math.pi * (k + 1) / 20; cylindre(tuple(c0 + R * (math.cos(t0) * n + math.sin(t0) * u_)), tuple(c0 + R * (math.cos(t1) * n + math.sin(t1) * u_)), ep, m, n=6, parent=b)
        return f
    def avec(g, m):
        def f(b, i_, ep, mm, p, c): g(b, i_, ep, mm, p, c); [cylindre((-.13, .0, .02 + k * .1), (-.15, .0, .02 + k * .1), .09, m, n=20, parent=b) for k in range(3)]
        return f
    if a == 0: humain(dict(pant=tissu("#efe6d2"), haut=e, jupe=tissu("#efe6d2"), ceinture=d, poil=mat("#1f1712", .9), barbe=1, teint=2, manche=e, coiffe=lambda t: (toque(mat("#2d4a86", .9, .3, 24, .4))(t), [cylindre((0, 0, z), (0, 0, z + .012), .115 - q * .012, ac, n=22, parent=t) for q, z in enumerate((.05, .09, .13))]), arme=avec(geste_melee(anneau(ac, .1, .013)), ac)), i, r)
    else:
        w = mat("#efe4cc", .4, .08, 6, .08, .2)
        humain(dict(pant=mat("#3a424a", .6), haut=w, jupe=e, cuirasse=w, epaules=d, poil=mat("#1f1712"), teint=2, manche=mat("#3a424a", .6), bottes=1, chaus=w, coiffe=lambda t: (toque(e)(t), boite(.09, 0, .0, .012, .1, .025, lu, 0, 0, t)), arme=avec(geste_melee(anneau(lu, .115, .014)), d)), i, r)


def ninja(a, r, i):
    e = equipe(.60); no = tissu("#23232c") if a == 0 else mat("#2b323c", .35, .1, 8, .08, .5); lu = mat("#ff5a4a", lueur=9)
    def arme(b, i_, ep, m, p, c):
        geste_melee(epee(acier("#dfe5ea"), .3) if a == 0 else (lambda b_, q, n: (tige(q, n, .05, .015, no, b_, .06), tige(np.array(q) + n * .05, n, .3, .014, lu, b_))))(b, i_, ep, m, p, c)
        tige((-.13, .1, .0), np.array((-.05, -.55, .8)) / np.linalg.norm((-.05, -.55, .8)), .36, .016, cuir("#1d1512") if a == 0 else e, b)
        segments([(-.08, .02, .22), (-.24, .05, .2), (-.38, .1, .1 + .04 * (i % 3))], [.03, .026, .008], e, b)
    def cagoule(t):
        boule(0, 0, .01, .108, no, .98, .9, 1.1, 3, parent=t); boite(.075, 0, -.005, .05, .13, .035, mat("#d9a57e") if a == 0 else lu, .01, 0, t); boite(.0, 0, .035, .21, .2, .028, e, .01, 0, t)
    humain(dict(pant=no, haut=no, ceinture=e, cuirasse=None if a == 0 else no, epaules=None if a == 0 else e, poil=mat("#1f1712"), teint=3, sans_cheveux=1, manche=no, bottes=1, chaus=no, coiffe=cagoule, arme=arme, pench=.12), i, r)


def nu_(c): return mat(c)


P = {"pretre": ((2, 5, 8), (92, 100, 38, 82), 1.0), "paladin": ((0, 1), (124, 112, 56, 84), 1.0), "trappeur": ((0, 1), (92, 84, 38, 66), 1.0), "droujinnik": ((0, 1), (124, 120, 56, 88), 1.12),
     "repetition": ((0, 1), (92, 88, 38, 70), 1.0), "elephant": ((0, 1), (176, 170, 82, 130), .95), "samourai": ((0, 1), (110, 110, 48, 88), 1.0),
     "hospitalier": ((0, 1), (110, 104, 48, 82), 1.05), "plaines": ((0, 1), (124, 112, 56, 84), 1.0), "orgue": ((0, 1), (136, 112, 64, 80), 1.0), "terrecuite": ((0, 1), (110, 110, 48, 88), 1.05),
     "chakram": ((0, 1), (100, 96, 44, 76), 1.0), "ninja": ((0, 1), (104, 96, 48, 74), 1.0)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        ages, c, k = P[g]
        for a in ([int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else ages):
            planche(f"{g}_{a}", lambda r, i, a=a: globals()[g](a, r, i), *c, ech=1.3 if (g, a) == ("samourai", 1) else (.92 if (g, a) == ("droujinnik", 1) else k))
