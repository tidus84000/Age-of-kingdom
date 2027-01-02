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


def canard(r, i, male=True):
    """À flot, au ras de l'eau. 0-3 : il nage ; 4 : la tête sous l'eau, la queue en l'air ; 5-6 : il s'ébroue."""
    random.seed(5); np.random.seed(5)
    c = vide(0, 0, .006 * math.sin(i * math.pi / 2) if i < 4 else 0, r)
    flanc = mat("#b9b6ae" if male else "#8d6f4b", .8, .18 if male else .45, 34, .3); dos = mat("#6f655a" if male else "#6b5236", .85, .35, 30, .4); poitr = mat("#5b3322" if male else "#94724a", .8, .25, 30, .3); noir = mat("#1c1b1c", .6, .2, 20, .2)
    tete = mat("#0f5a3c", .28, .25, 14, .1, .25) if male else mat("#7d6240", .8, .4, 30, .3); bec = mat("#d9b32e" if male else "#b5722c", .4); blanc = mat("#f1eee6", .8, .1, 20, .1); bleu = mat("#2b4fa8", .35, .15, 20, .1, .2)
    k = vide(0, 0, .03, c)
    if i == 4: k.rotation_euler = (0, .95, 0); k.location = V(-.02, 0, .02)
    boule(0, 0, .035, .085, flanc, 1.75, .98, .78, 3, .03, parent=k); boule(-.02, 0, .062, .07, dos, 1.75, .9, .62, 3, .04, parent=k); boule(.095, 0, .04, .066, poitr, 1.05, 1.02, .95, 3, .03, parent=k)
    segments([(-.12, 0, .06), (-.17, 0, .078), (-.21, 0, .088)], [.045, .026, .005], noir if male else dos, k); boule(-.14, 0, .045, .038, blanc if male else flanc, 1.2, .95, .7, 2, parent=k)
    if male: segments([(-.165, 0, .09), (-.18, 0, .115), (-.16, 0, .12)], [.008, .007, .003], noir, k)
    ouvert = i in (5, 6)
    for s in (-1, 1):
        if ouvert:
            h = .1 if i == 5 else .02
            for p in range(8): q = p / 7; objet([V(.05 - q * .03, s * (.05 + q * .17), .08 + q * h), V(.03 - q * .03, s * (.085 + q * .17), .082 + q * h), V(-.09 - .02 * (1 - q), s * (.1 + q * .2), .077 + q * h), V(-.07, s * (.055 + q * .19), .078 + q * h)], [(0, 1, 2, 3)], dos if p % 3 else flanc, parent=k)
        else:
            boule(-.03, s * .062, .066, .05, dos, 1.75, .38, .72, 3, .05, parent=k); segments([(-.09, s * .06, .072), (-.17, s * .02, .083)], [.024, .004], dos, k); boite(-.055, s * .083, .06, .045, .006, .018, bleu, .002, 0, k); boite(-.028, s * .083, .06, .008, .006, .02, blanc, 0, 0, k)
    if i != 4:
        a = (0, .012, .02, .008)[i] if i < 4 else -.005; h = vide(a, 0, .03 if ouvert else 0, k)
        segments([(.105, 0, .06), (.135, 0, .11), (.14, 0, .15)], [.042, .031, .028], tete, h)
        if male: segments([(.121 + .031 * math.cos(t), .034 * math.sin(t), .098 - .008 * math.cos(t)) for t in np.linspace(0, 6.28, 14)], [.0065] * 14, blanc, h)
        boule(.147, 0, .165, .038, tete, 1.18, .88, .95, 3, parent=h); segments([(.18, 0, .16), (.205, 0, .153), (.23, 0, .149)], [.018, .015, .01], bec, h); boule(.226, 0, .149, .012, bec, 1.1, 1.5, .6, 2, parent=h)
        for s in (-1, 1): boule(.163, s * .031, .174, .0065, mat("#0a0908", .1), parent=h)


def cane(r, i): canard(r, i, False)


def veilleur(r, i):
    """Gardien de cristal : un colosse de pierre sombre où brûle un éclat de matière noire."""
    random.seed(9); np.random.seed(9)
    p = mat("#4a4458", .85, .35, 9, .5); q = mat("#312c3f", .9, .3, 9, .5); v_ = mat("#7a4be0", .2, .25, 6, .05, .1, .4); l = mat("#9a4dff", lueur=1.8)
    ph = {1: 1, 2: .35, 3: -1, 4: -.35}.get(i, 0); c = vide(0, 0, .015 * abs(ph), r)
    for s in (-1, 1):
        a = ph * s * .13; lev = max(0, -ph * s) * .06
        segments([(0, s * .12, .42), (a * .5 + .02, s * .13, .24 + lev), (a, s * .13, .06 + lev)], [.075, .07, .085], q, c); boite(a + .03, s * .13, lev, .2, .14, .07, p, .02, 0, c)
    T = vide(0, 0, .42, c); T.rotation_euler = (0, .28 if i == 5 else (-.16 if i == 6 else .04), 0)
    boule(0, 0, .06, .13, q, 1, 1.15, .9, 2, .3, 1, parent=T); boule(.01, 0, .27, .2, p, .9, 1.3, .95, 2, .3, 2, parent=T); boule(.155, 0, .27, .06, l, .6, 1, 1.2, 2, parent=T)
    for s in (-1, 1):
        boule(-.01, s * .27, .38, .105, p, 1, 1, .9, 2, .35, 5 + s, parent=T)
        for k in range(3): u = np.array((-.05 - .03 * k, s * (.23 + .05 * k), .42)); f = u + np.array((-.1, s * .06, .22 - .05 * k)); cylindre(tuple(u), tuple(f), .035, v_, .004, 6, parent=T, lisse=False)
        b = -ph * s * .13
        main = (.3, s * .2, .0) if i == 5 else ((.12, s * .3, .66) if i == 6 else (b + .06, s * .33, -.06)); coude = tuple((np.array((-.01, s * .29, .36)) + np.array(main)) / 2 + np.array((-.02, s * .06, 0)))
        segments([(-.01, s * .29, .36), coude, main], [.06, .055, .075], q, T); boule(*main, .095, p, 1, 1, 1, 2, .3, 8 + s, parent=T)
    boule(.05, 0, .52, .1, q, 1, .9, 1, 2, .25, 4, parent=T); boite(.13, 0, .515, .03, .11, .02, l, .004, 0, T)
    for k in range(3): u = np.array((-.02, (k - 1) * .05, .58)); cylindre(tuple(u), tuple(u + np.array((-.07, (k - 1) * .04, .13 + .05 * (k == 1)))), .028, v_, .003, 6, parent=T, lisse=False)


P = {"veilleur": ((140, 150, 66, 118), 1.15), "biche": ((108, 104, 48, 84), 1.05), "cerf": ((124, 136, 54, 112), 1.05), "sanglier": ((104, 84, 48, 62), 1.1), "bison": ((140, 116, 64, 88), 1.1), "lapin": ((64, 60, 30, 44), 1.05), "castor": ((84, 60, 46, 42), 1.1), "oie": ((84, 76, 40, 56), 1.05), "canard": ((64, 56, 32, 38), 1.0), "cane": ((64, 56, 32, 38), 1.0)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        c, k = P[g]; planche(g, globals()[g], *c, ech=k)
