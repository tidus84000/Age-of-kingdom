#!/usr/bin/env python3
"""Animaux sauvages. Poses : 0 à l'arrêt, 1 à 4 la marche, 5 tête basse (broute ou menace), 6 l'élan."""
import sys
from base import *
from unites import *
from champions import pelage


def quatre(c, i, m, g, xs, y, h, ep, amp=.12, saut=0):
    """Pattes fines ; saut : les deux avant puis les deux arrière, comme un lapin."""
    for x, s, k in ((xs[0], -1, 1), (xs[0], 1, -1), (xs[1], -1, -1), (xs[1], 1, 1)):
        ph = {1: 1, 2: .35, 3: -1, 4: -.35}.get(i, 0) * (k if not saut else (1 if x > 0 else -1)); a = ph * amp; lev = max(0, -ph) * h * .22
        segments([(x, s * y, h), (x + a * .45 + (.03 if x < 0 else -.01), s * y, h * .5 + lev * .5), (x + a, s * y, .035 + lev)], [ep, ep * .6, ep * .45], m, c)
        cylindre((x + a, s * y, lev), (x + a + .01, s * y, .045 + lev), ep * .55, g, ep * .45, 8, c)


def tete(c, p, i, incl=None):
    t = vide(*p, c); t.rotation_euler = (0, incl if incl is not None else 0, 0); return t


def yeux(t, x, y, z, r=.016):
    for s in (-1, 1): boule(x, s * y, z, r, mat("#0d0a08", .15), parent=t)


def cervide(r, i, bois_=False):
    random.seed(4); np.random.seed(4)
    m = mat("#a5703f" if not bois_ else "#8a5a34", .9, .2, 18, .3); p = mat("#b98350" if not bois_ else "#9a683e", .95, .2, 22, .2); b = mat("#efe3cd", .95); g = mat("#241c16", .5); K = 1.0 if not bois_ else 1.13
    c = vide(0, 0, 0, r); c.scale = (K,) * 3; quatre(c, i, m, g, (.2, -.22), .075, .46, .05, .15)
    corps = [(-.17, 0, .53, .15, 1.15, .8, .95), (.02, 0, .53, .14, 1.35, .8, .9), (.18, 0, .56, .14, 1.0, .8, 1.05)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, m, sx, sy, sz, 3, .02, parent=c)
    pelage(c, corps, p, 260, .03, .014, -.02); boule(.0, 0, .455, .1, b, 1.7, .6, .5, 3, parent=c); boule(-.33, 0, .56, .055, b, .7, 1, 1.4, 2, parent=c)
    if not bois_:
        for _ in range(26): x = random.uniform(-.28, .2); s = random.choice((-1, 1)); a = random.uniform(.3, 1.2); boule(x, s * math.sin(a) * .118, .54 + math.cos(a) * .128, .012, b, n=1, parent=c)
    bas = i in (5, 6); cou = [(.24, 0, .6), (.36, 0, .52), (.42, 0, .3)] if i == 5 else [(.24, 0, .62), (.33, 0, .76), (.38, 0, .9 if i != 6 else .84)]
    segments(cou, [.095, .07, .055], m, c); t = tete(c, cou[-1], i, .75 if i == 5 else .12)
    boule(.02, 0, .0, .068, m, 1.15, .9, .95, 3, parent=t); segments([(.05, 0, -.005), (.18, 0, -.035)], [.052, .03], m, t); boule(.195, 0, -.035, .021, g, parent=t); yeux(t, .055, .052, .022)
    for s in (-1, 1): segments([(-.03, s * .045, .05), (-.06, s * .13, .11), (-.07, s * .17, .13)], [.026, .034, .006], m, t)
    if bois_:
        co = mat("#d9c6a0", .7, .1, 20, .3)
        for s in (-1, 1):
            q = [(0, s * .03, .06), (-.05, s * .11, .18), (-.06, s * .2, .32), (.02, s * .23, .45)]; segments(q, [.018, .016, .013, .005], co, t)
            for a, d in ((q[1], (.12, s * .02, .08)), (q[2], (.12, s * .05, .07)), (q[2], (-.08, s * .06, .1))): segments([a, tuple(np.array(a) + d)], [.012, .004], co, t)
        brins([((.28 + random.gauss(0, .04), random.gauss(0, .06), .66 + random.gauss(0, .05)), (.3 + random.gauss(0, .04), random.gauss(0, .07), .53), .02) for _ in range(60)] if i != 5 else [], mat("#6b4527", .95), c)

biche = lambda r, i: cervide(r, i)
cerf = lambda r, i: cervide(r, i, True)


def sanglier(r, i):
    random.seed(5); np.random.seed(5)
    m = mat("#3f3128", .95, .3, 18, .5); p = mat("#5c493a", .95, .4, 24, .2); g = mat("#1a1512", .5); iv = mat("#f2ead6", .4)
    c = vide(.05 if i == 6 else 0, 0, 0, r); quatre(c, i, m, g, (.17, -.19), .085, .28, .055, .1)
    corps = [(-.16, 0, .36, .15, 1.1, .85, .95), (.02, 0, .39, .17, 1.2, .85, 1.0), (.17, 0, .4, .16, 1.0, .88, 1.08)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, m, sx, sy, sz, 3, .04, parent=c)
    pelage(c, corps, p, 420, .05, .017, -.03); brins([((random.uniform(-.2, .26), random.gauss(0, .015), .52), (random.uniform(-.26, .2), random.gauss(0, .03), .64), .022) for _ in range(90)], p, c)
    t = tete(c, (.3, 0, .39 if i not in (5, 6) else .33), i, {5: .5, 6: -.1}.get(i, .22)); boule(0, 0, 0, .125, m, 1.1, .85, 1, 3, .04, parent=t); segments([(.06, 0, -.01), (.25, 0, -.045)], [.09, .05], m, t); cylindre((.24, 0, -.045), (.275, 0, -.05), .047, mat("#7c5a50", .6), .05, 14, t); yeux(t, .09, .075, .045, .014)
    for s in (-1, 1): segments([(.18, s * .045, -.06), (.22, s * .085, -.04), (.215, s * .095, .03)], [.016, .013, .003], iv, t); segments([(-.03, s * .07, .08), (-.06, s * .11, .17)], [.04, .006], m, t)
    segments([(-.32, 0, .4), (-.38, 0, .34), (-.37, .02, .26)], [.014, .01, .008], m, c)


def bison(r, i):
    random.seed(6); np.random.seed(6)
    m = mat("#5a3a24", .95, .3, 16, .5); n = mat("#33210f", .95, .4, 20, .3); p = mat("#6e4a2f", .95, .4, 22, .2); g = mat("#17120e", .5); co = mat("#cdbd9c", .5)
    c = vide(.06 if i == 6 else 0, 0, 0, r); quatre(c, i, n, g, (.27, -.32), .13, .4, .08, .13)
    corps = [(-.27, 0, .53, .21, 1.15, .85, .95), (.0, 0, .59, .25, 1.15, .85, 1.0), (.23, 0, .68, .27, 1.0, .82, 1.12)]
    for (x, y, z, q, sx, sy, sz), k in zip(corps, (m, m, n)): boule(x, y, z, q, k, sx, sy, sz, 3, .05, parent=c)
    pelage(c, corps[:2], p, 360, .05, .02, -.04); pelage(c, corps[2:], n, 700, .06, .026, -.07)
    t = tete(c, (.47, 0, .58 if i not in (5, 6) else .44), i, {5: .55, 6: .75}.get(i, .35)); boule(0, 0, 0, .165, n, 1.05, .9, 1.1, 3, .05, parent=t); segments([(.06, 0, -.06), (.2, 0, -.15)], [.12, .08], n, t); boule(.245, 0, -.165, .055, g, 1, 1.1, .8, parent=t); yeux(t, .11, .115, .0, .017)
    brins([((random.gauss(.03, .05), random.gauss(0, .06), -.1), (random.gauss(.03, .05), random.gauss(0, .05), -.32), .026) for _ in range(90)], n, t); brins([((random.gauss(.03, .05), random.gauss(0, .07), .13), (random.gauss(.1, .05), random.gauss(0, .08), .1), .03) for _ in range(120)], n, t)
    for s in (-1, 1): segments([(.02, s * .12, .08), (.03, s * .23, .1), (.04, s * .25, .22)], [.034, .026, .004], co, t)
    segments([(-.5, 0, .6), (-.56, 0, .45), (-.55, .02, .3)], [.018, .013, .012], m, c); brins([((-.55, .02, .3), (-.56 + random.gauss(0, .02), .02 + random.gauss(0, .02), .19), .016) for _ in range(20)], n, c)


def lapin(r, i):
    random.seed(7); np.random.seed(7)
    m = mat("#a08467", .95, .2, 20, .3); p = mat("#b89c7d", .95, .2, 26, .2); b = mat("#f5efe4", .95); g = mat("#6b5540", .8)
    c = vide(0, 0, {1: .07, 2: .12, 3: .05}.get(i, 0), r); c.scale = (1.35,) * 3; c.rotation_euler = (0, {1: -.2, 3: .2}.get(i, 0), 0)
    corps = [(-.05, 0, .12, .085, 1.15, .9, 1.05), (.05, 0, .115, .065, 1.1, .9, 1.0)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, m, sx, sy, sz, 3, .02, parent=c)
    pelage(c, corps, p, 300, .018, .01, -.008); boule(-.155, 0, .14, .035, b, parent=c)
    for s in (-1, 1): segments([(-.07, s * .06, .08), (-.02 - (.08 if i in (1, 2) else 0), s * .07, .02)], [.045, .02], m, c); segments([(.08, s * .035, .09), (.1 + (.06 if i in (1, 2) else 0), s * .035, .015)], [.022, .014], m, c)
    t = tete(c, (.125, 0, .19 if i != 5 else .11), i, .5 if i == 5 else .05); boule(0, 0, 0, .052, m, 1.15, .9, 1, 3, parent=t); boule(.05, 0, -.012, .026, b, parent=t); boule(.073, 0, -.004, .008, mat("#d98c86"), parent=t); yeux(t, .025, .043, .012, .011)
    for s in (-1, 1): segments([(-.02, s * .018, .04), (-.045, s * .03, .12), (-.06, s * .035, .17)], [.014, .02, .006], m, t)


def castor(r, i):
    random.seed(8); np.random.seed(8)
    m = mat("#5b3a22", .85, .3, 18, .4); p = mat("#74502f", .9, .3, 24, .2); g = mat("#2b2420", .5, .3, 60, .5); c = vide(0, 0, 0, r); c.scale = (1.2,) * 3
    quatre(c, i, m, g, (.11, -.1), .075, .1, .032, .05); corps = [(-.07, 0, .15, .115, 1.2, .95, .95), (.08, 0, .145, .09, 1.1, .92, .95)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, m, sx, sy, sz, 3, .03, parent=c)
    pelage(c, corps, p, 380, .025, .012, -.015); q = .02 * {1: 1, 3: -1}.get(i, 0); boule(-.31, q * 2, .05, .1, g, 1.35, .72, .16, 3, parent=c)
    t = tete(c, (.19, 0, .17 if i != 5 else .11), i, .4 if i == 5 else .1); boule(0, 0, 0, .07, m, 1.1, .95, .95, 3, parent=t); boule(.06, 0, -.015, .04, p, parent=t); boule(.095, 0, .0, .014, g, parent=t); boite(.085, 0, -.05, .01, .024, .03, mat("#e8b25a", .4), 0, 0, t); yeux(t, .045, .05, .022, .011); [boule(-.03, s * .06, .05, .017, m, parent=t) for s in (-1, 1)]


def oie(r, i):
    random.seed(9); np.random.seed(9)
    m = mat("#8f8576", .85, .3, 26, .4); b = mat("#f2eee6", .9, .1, 20, .2); s_ = mat("#4f473d", .85, .2, 20, .3); o = mat("#ef8a2b", .5); c = vide(0, 0, .02 if i in (2, 4) else 0, r); c.scale = (1.25,) * 3; ph = {1: 1, 3: -1}.get(i, 0)
    for s in (-1, 1): segments([(0, s * .035, .1), (ph * s * .04, s * .035, .012)], [.012, .009], o, c); boite(ph * s * .04 + .015, s * .035, 0, .05, .035, .008, o, 0, 0, c)
    boule(0, 0, .155, .085, m, 1.55, .95, .9, 3, parent=c); boule(-.07, 0, .135, .06, b, 1.4, .95, .9, 3, parent=c); segments([(-.12, 0, .17), (-.2, 0, .2)], [.045, .01], b, c)
    if i == 6:
        for s in (-1, 1):
            for k in range(9): a = .35 + k * .17; q = (.05 - k * .012, s * (.07 + k * .035), .2 + k * .012); objet([V(*q), V(q[0] - .035, q[1] + s * .01, q[2]), V(q[0] - .2 * math.cos(a * .5), q[1] + s * .17 * math.sin(a), q[2] + .06), V(q[0] - .16 * math.cos(a * .5), q[1] + s * .2 * math.sin(a), q[2] + .06)], [(0, 1, 2, 3)], s_ if k > 4 else m, parent=c)
    else:
        for s in (-1, 1): boule(-.02, s * .07, .17, .07, m, 1.65, .32, .75, 3, parent=c); segments([(-.08, s * .07, .17), (-.19, s * .03, .19)], [.035, .006], s_, c)
    cou = [(.1, 0, .18), (.17, 0, .14), (.21, 0, .05)] if i == 5 else [(.1, 0, .18), (.145, 0, .26), (.14, 0, .35)] if i != 6 else [(.1, 0, .18), (.19, 0, .24), (.27, 0, .27)]
    segments(cou, [.045, .028, .026], s_, c); h = cou[-1]; boule(h[0] + .015, 0, h[2] + .012, .036, s_, 1.25, .9, .95, 3, parent=c); segments([(h[0] + .045, 0, h[2] + .008), (h[0] + .1, 0, h[2] - .008)], [.02, .007], o, c); boule(h[0] + .02, 0, h[2] - .01, .024, b, parent=c); [boule(h[0] + .03, s * .028, h[2] + .02, .007, mat("#0d0a08", .1), parent=c) for s in (-1, 1)]


P = {"biche": ((108, 104, 48, 84), 1.05), "cerf": ((124, 136, 54, 112), 1.05), "sanglier": ((104, 84, 48, 62), 1.1), "bison": ((140, 116, 64, 88), 1.1), "lapin": ((64, 60, 30, 44), 1.05), "castor": ((84, 60, 46, 42), 1.1), "oie": ((84, 76, 40, 56), 1.05)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        c, k = P[g]; planche(g, globals()[g], *c, ech=k)
