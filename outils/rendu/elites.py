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


def nu_(c): return mat(c)


P = {"pretre": ((2, 5, 8), (92, 100, 38, 82), 1.0), "paladin": ((0, 1), (124, 112, 56, 84), 1.0), "trappeur": ((0, 1), (92, 84, 38, 66), 1.0), "droujinnik": ((0, 1), (124, 120, 56, 88), 1.12),
     "repetition": ((0, 1), (92, 88, 38, 70), 1.0), "elephant": ((0, 1), (176, 170, 82, 130), .95), "samourai": ((0, 1), (110, 110, 48, 88), 1.0)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        ages, c, k = P[g]
        for a in ([int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else ages):
            planche(f"{g}_{a}", lambda r, i, a=a: globals()[g](a, r, i), *c, ech=1.3 if (g, a) == ("samourai", 1) else (.92 if (g, a) == ("droujinnik", 1) else k))
