#!/usr/bin/env python3
"""Champions : une créature ou machine de légende par civilisation. Un seul modèle pour tous les âges."""
import math, random, sys
from base import *
from unites import *
from ciel import aile, derive

DORE = lambda: mat("#e3b655", .3, .08, 9, .05, .9)
nu = lambda c, l=0: mat(c, .3, lueur=l) if l else mat(c)


def pattes(c, i, m, g, xs, y, h, ep, pied=1.0, amp=.13):
    """Quatre pattes qui trottent."""
    ph = {1: 1, 2: .35, 3: -1, 4: -.35}.get(i, 0)
    for x, s, k in ((xs[0], -1, 1), (xs[0], 1, -1), (xs[1], -1, -1), (xs[1], 1, 1)):
        a = ph * k * amp; lev = max(0, -a) * .5
        if i == 6 and x > 0: a += .12; lev += .12
        segments([(x, s * y, h), (x + a * .5 - (.04 if x < 0 else 0), s * y * 1.05, h * .5), (x + a, s * y * 1.05, .05 + lev)], [ep, ep * .72, ep * .6], m, c)
        boule(x + a + .03, s * y * 1.05, .04 + lev, ep * .8 * pied, m, 1.3, 1, .7, 2, parent=c)
        for q in (-1, 0, 1): cylindre((x + a + .06, s * y * 1.05 + q * ep * .4, .04 + lev), (x + a + .06 + ep * .9, s * y * 1.05 + q * ep * .45, .015 + lev), ep * .16, g, .003, 6, c)


def pelage(c, corps, m, n, l=.05, ep=.02, bas=-.05):
    """Poils couchés vers l'arrière sur une liste d'ellipsoïdes."""
    p = []
    for x, y, z, r, sx, sy, sz in corps:
        for _ in range(n):
            v = np.random.normal(size=3); v /= np.linalg.norm(v); a = np.array((x, y, z)) + v * r * (sx, sy, sz)
            p.append((tuple(a), tuple(a + np.array((-l, 0, bas)) + v * l * .6), ep))
    brins(p, m, c)


def tortue(r, i):
    """La tortue de Léonard : dôme de bois et d'acier, canons tout autour."""
    e = equipe(.62); b = mat("#7d5a38", .85, .25, 12, .2, motif="planche"); ac = acier("#8d959c"); d = DORE()
    c = vide(-.03 if i == 6 else 0, 0, .015 * (i % 2), r)
    tour_de([(.62, .1), (.78, .17), (.8, .24), (.76, .26)], b, n=16, lisse=False, parent=c)
    tour_de([(.8, .24), (.62, .46), (.38, .64), (.22, .70)], ac, n=16, lisse=False, parent=c)
    for k in range(16):
        t = 2 * math.pi * k / 16; u = (math.cos(t), math.sin(t))
        cylindre((.8 * u[0], .8 * u[1], .25), (.23 * u[0], .23 * u[1], .71), .018, e if k % 2 else d, n=6, parent=c)
        t += math.pi / 16; u = (math.cos(t), math.sin(t))
        rec = .06 if i == 6 and k % 2 == 0 else 0
        cylindre((.55 * u[0], .55 * u[1], .21), ((.93 - rec) * u[0], (.93 - rec) * u[1], .2), .045, mat("#4a4038", .4, .1, 9, .1, .8), .034, 12, c)
        if i == 6 and k % 2 == 0: feu(c, (.93 * u[0], .93 * u[1], .2), np.array((u[0], u[1], 0)), "#ffc14a", 1.7)
    tour_de([(.22, .66), (.24, .8), (.26, .82), (.02, 1.02)], e, n=12, lisse=False, parent=c); boule(0, 0, 1.04, .04, d, parent=c)
    for k in range(6): t = math.pi * k / 3 + .2; boite(.225 * math.cos(t), .225 * math.sin(t), .72, .03, .06, .05, mat("#ffca6a", lueur=5), 0, t, c)
    cylindre((0, 0, 1.0), (0, 0, 1.36), .012, d, parent=c); boite(-.12, 0, 1.2, .24, .012, .14, e, 0, 0, c)
    for x in (-.4, 0, .4):
        for s in (-1, 1):
            w = vide(x, s * .55, .13, c); w.rotation_euler = (0, i * .6, 0); cylindre((0, -.04, 0), (0, .04, 0), .13, b, n=16, parent=w); [boite(0, 0, -.12, .02, .1, .24, d, 0, q * math.pi / 2, w) for q in (0,)]


def aigle(r, i):
    """L'aigle-tonnerre : grand oiseau mécanique, ailes battantes."""
    e = equipe(.62); br = mat("#4a3b30", .6, .25, 14, .3, .2); bl = mat("#efe9dc", .6, .15, 14, .3); d = DORE(); lu = mat("#7fe0ff", lueur=8)
    bat = {0: .12, 1: .5, 2: .15, 3: -.35, 4: .05, 5: .55, 6: -.3}[i]
    c = vide(0, 0, .3, r); c.rotation_euler = (0, .12 if i in (5, 6) else .04, 0)
    boule(0, 0, 0, .17, br, 2.0, .95, .85, 3, parent=c); boule(.2, 0, .02, .15, e, 1.1, .95, .9, 3, parent=c)
    segments([(.28, 0, .05), (.42, 0, .13), (.5, 0, .17)], [.12, .09, .085], bl, c); boule(.53, 0, .18, .095, bl, 1.15, .95, .95, 3, parent=c); segments([(.6, 0, .18), (.7, 0, .16), (.72, 0, .1)], [.045, .032, .006], d, c)
    for s in (-1, 1): boule(.585, s * .065, .205, .017, lu, parent=c)
    for s in (-1, 1):
        n = 11
        for rang, (lon, col, dz) in enumerate(((.62, br, 0), (.40, e, .02), (.24, bl, .035))):
            for k in range(n):
                t = k / (n - 1); y = .1 + t * .95; z = bat * y * (.55 + .45 * y) + dz; x = .14 - .1 * t ** 2 + (.12 * math.sin(math.pi * t))
                l = lon * (.62 + .5 * math.sin(math.pi * (.25 + .6 * t))); a = .25 + t * .75
                p = (x, s * y, z); q = (x - l * math.cos(a * .8), s * (y + l * math.sin(a) * .62), z - .02 + bat * l * .2)
                w = .055; objet([V(p[0], p[1] - w * s, p[2]), V(p[0], p[1] + w * s, p[2] + .004), V(q[0] + .05, q[1] + w * s, q[2]), V(q[0], q[1], q[2]), V(q[0] + .05, q[1] - w * s, q[2])], [(0, 1, 2, 3, 4)], col, parent=c)
        ps = [(.18, s * .08, .02), (.26, s * .5, bat * .5 * .78 + .03), (.06, s * 1.05, bat * 1.05 * 1.02 + .02)]; segments(ps, [.05, .038, .018], d, c)
        for k in range(3): boule(.24 - k * .05, s * (.35 + k * .25), bat * (.35 + k * .25) * .8 + .07, .025, lu, parent=c)
    for k in range(7): a = (k - 3) * .16; objet([V(-.28, -.03, 0), V(-.28, .03, 0), V(-.78, math.sin(a) * .55 + .04, -.03), V(-.8, math.sin(a) * .55 - .04, -.03)], [(0, 1, 2, 3)], bl if k % 2 else e, parent=c)
    for s in (-1, 1): segments([(.02, s * .07, -.12), (.08 + (.15 if i == 6 else 0), s * .08, -.26)], [.035, .02], d, c); [cylindre((.08 + (.15 if i == 6 else 0), s * .08, -.26), (.15 + (.15 if i == 6 else 0), s * .08 + q * .035, -.33), .011, acier("#3a3f45"), .002, 6, c) for q in (-1, 0, 1)]
    if i == 6:
        for s in (-1, 1): segments([(.5, s * .1, -.05), (.62, s * .16, -.13), (.58, s * .1, -.19), (.74, s * .15, -.3)], [.016, .014, .012, .004], mat("#bff4ff", lueur=16), c)


def ours(r, i):
    """L'ours cuirassé, fourrure sombre et plaques d'acier."""
    random.seed(3); np.random.seed(3)
    e = equipe(.62); m = mat("#4a3222", .95, .3, 18, .5); p = mat("#5f422e", .95, .4, 24, .2); ac = acier("#b3bcc4"); d = DORE(); g = mat("#1d1814", .4)
    c = vide(.08 if i == 6 else 0, 0, 0, r); K = {5: -.5, 6: -.18}.get(i, 0); b = vide(-.35, 0, .3, c); b.rotation_euler = (0, K, 0); b = vide(.35, 0, -.3, b)
    if i in (5, 6):
        for s in (-1, 1): segments([(-.35, s * .19, .5), (-.38, s * .2, .25), (-.33, s * .2, .06)], [.17, .13, .11], m, c); boule(-.28, s * .2, .06, .11, m, 1.3, 1, .7, parent=c)
        for s in (-1, 1): segments([(.33, s * .2, .62), (.55, s * .22, .55 if i == 5 else .4), (.72, s * .18, .62 if i == 5 else .22)], [.15, .12, .1], m, b); [cylindre((.75, s * .18 + q * .05, .62 if i == 5 else .2), (.88, s * .18 + q * .055, .58 if i == 5 else .1), .018, g, .003, 6, b) for q in (-1, 0, 1)]
    else: pattes(c, i, m, g, (.34, -.36), .2, .45, .145)
    corps = [(-.3, 0, .56, .3, 1.15, .95, 1.0), (.02, 0, .6, .31, 1.2, .95, 1.0), (.3, 0, .66, .29, 1.05, .95, 1.1)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, m, sx, sy, sz, 3, .05, parent=b)
    pelage(b, corps, p, 520, .06, .028, -.06)
    t = vide(.62, 0, .78, b); t.rotation_euler = (0, {5: -.1, 6: .3}.get(i, .08), 0)
    boule(0, 0, 0, .2, m, 1.05, 1, .95, 3, .04, parent=t); segments([(.1, 0, -.03), (.27, 0, -.07)], [.115, .075], m, t); boule(.34, 0, -.05, .035, g, parent=t); pelage(t, [(0, 0, 0, .2, 1.05, 1, .95)], p, 240, .045, .024)
    if i in (5, 6): segments([(.12, 0, -.13), (.27, 0, -.2)], [.07, .045], m, t); [cylindre((.27, s * .035, -.1), (.275, s * .035, -.155), .012, mat("#f4ecd8", .4), .002, 6, t) for s in (-1, 1)]
    for s in (-1, 1): boule(-.05, s * .15, .15, .065, m, .6, 1, 1, 2, parent=t); boule(.14, s * .085, .05, .02, mat("#ff9a3a", lueur=6), parent=t)
    boule(-.0, 0, .035, .205, ac, 1.0, .9, .95, 3, parent=t) if False else boite(.07, 0, .09, .2, .2, .05, ac, .025, 0, t); segments([(.05, 0, .14), (.18, 0, .1), (.28, 0, .02)], [.03, .025, .015], d, t)
    # Barde : selle aux couleurs du camp, plaques d'épaule et pointes
    boule(-.02, 0, .63, .32, e, 1.05, 1.02, .98, 3, parent=b)
    for s in (-1, 1):
        boule(.33, s * .24, .72, .16, ac, 1.1, .55, 1.0, 3, parent=b); boule(.33, s * .325, .74, .035, d, parent=b)
        for q in range(3): cylindre((.25 + q * .08, s * .26, .84), (.24 + q * .08, s * .34, .99), .025, d, .002, 6, b)
    for q in range(4): boite(-.42 + q * .17, 0, .9 + (.02 if q else -.04), .13, .2, .04, ac, .015, 0, b)


def dragon(r, i):
    """Dragon au long corps ondulant, crinière et moustaches."""
    e = equipe(.62); ec = mat("#c23b2a", .45, .3, 40, .5, .2); v = mat("#f0c25a", .4, .15, 20, .3, .4); d = DORE(); cr = mat("#f5e3b8", .8, .3, 25, .3)
    f = {0: 0, 1: 1.0, 2: 2.1, 3: 3.14, 4: 4.2, 5: .4, 6: .2}[i]; c = vide(0, 0, 0, r); n = 34; ps = []; rs = []
    for k in range(n):
        t = k / (n - 1); x = .52 - t * 1.45; y = math.sin(t * 9.5 + f) * .27 * (.35 + t * .9 if t < .7 else 1.0 * (1.35 - t * .5)); z = .34 + .13 * math.sin(t * 7 + f * .7 + 1) + (.42 * (1 - t / .16) ** 1.2 if t < .16 else 0)
        ps.append((x, y * min(1, t * 5), z)); rs.append(.135 * (1 - .82 * max(0, t - .35) / .65) * (.8 + .2 * min(1, t * 6)))
    segments(ps, rs, ec, c); segments([(a, b, z - q * .45) for (a, b, z), q in zip(ps, rs)], [q * .72 for q in rs], v, c)
    for k in range(2, n - 1):
        x, y, z = ps[k]; q = rs[k]; cylindre((x, y, z + q * .7), (x - .05, y, z + q * 1.75), q * .42, e, .002, 5, c)
    h = np.array(ps[0]); t = vide(*h, c); t.rotation_euler = (0, {5: -.35, 6: .12}.get(i, .05), 0)
    boule(.02, 0, .03, .17, ec, 1.15, .95, .85, 3, parent=t); segments([(.12, 0, .02), (.36, 0, .0)], [.12, .085], ec, t); ouv = .13 if i in (5, 6) else .03; segments([(.08, 0, -.08), (.34, 0, -.08 - ouv)], [.075, .05], v, t)
    for s in (-1, 1):
        segments([(-.04, s * .08, .13), (-.18, s * .13, .27), (-.33, s * .12, .33)], [.032, .022, .004], d, t); segments([(-.12, s * .11, .24), (-.12, s * .19, .33)], [.017, .004], d, t)
        boule(.13, s * .095, .09, .034, mat("#fff2a0", lueur=9), parent=t); boule(.4, s * .05, .05, .03, ec, parent=t); segments([(.38, s * .07, -.01), (.5, s * .2, -.06), (.44, s * .32, -.2), (.5, s * .36, -.3)], [.014, .011, .008, .002], d, t)
        for q in range(3): cylindre((.2 + q * .06, s * .06, -.03), (.2 + q * .06, s * .062, -.085), .013, mat("#ffffff"), .002, 5, t)
    brins([((-.05 + random.gauss(0, .05), random.gauss(0, .11), random.uniform(-.1, .14)), (-.3 + random.gauss(0, .06), random.gauss(0, .2), random.uniform(-.12, .2)), .03) for _ in range(120)], cr, t); brins([((.2 + random.random() * .1, random.gauss(0, .03), -.13 - ouv), (.16, random.gauss(0, .06), -.3 - ouv), .018) for _ in range(30)], cr, t)
    for k, s in ((7, -1), (7, 1), (20, -1), (20, 1)):
        x, y, z = ps[k]; a = math.sin(f + (0 if s > 0 else math.pi) + k) * .08; segments([(x, y + s * .08, z), (x + .05 + a, y + s * .2, z * .5), (x + .1 + a, y + s * .2, .05)], [.065, .045, .035], ec, c); [cylindre((x + .1 + a, y + s * .2, .05), (x + .2 + a, y + s * .2 + q * .05, .015), .014, d, .002, 5, c) for q in (-1, 0, 1)]
    if i == 6:
        for k in range(9): q = k / 8; boule(.45 + q * .5, random.gauss(0, .03 + q * .05), -.06 - q * .2, .04 + q * .07, mat(["#fff0a0", "#ffb347", "#ff7a2a"][k * 3 // 9], lueur=9 - q * 5), n=2, parent=t)
    x, y, z = ps[-1]; brins([((x, y, z), (x - .22 + random.gauss(0, .04), y + random.gauss(0, .08), z + random.uniform(-.02, .16)), .03) for _ in range(40)], cr, c)


def felin(r, i, robe, poil, taille=1.0):
    c = vide(.1 if i == 6 else -.05 if i == 5 else 0, 0, {5: -.05, 6: .1}.get(i, 0), r); c.rotation_euler = (0, {5: .06, 6: -.16}.get(i, 0), 0)
    g = mat("#2a2420", .4); pattes(c, i, robe, g, (.3, -.33), .13, .42, .085, amp=.17)
    corps = [(-.27, 0, .5, .2, 1.15, .85, 1.0), (.0, 0, .5, .185, 1.4, .85, .95), (.27, 0, .53, .205, 1.05, .9, 1.1)]
    for x, y, z, q, sx, sy, sz in corps: boule(x, y, z, q, robe, sx, sy, sz, 3, .02, parent=c)
    pelage(c, corps, poil, 260, .04, .018, -.02)
    return c, corps


def tigre(r, i):
    """Le tigre de foudre : pelage blanc, rayures qui crépitent."""
    random.seed(6); np.random.seed(6)
    e = equipe(.62); w = mat("#ece6da", .85, .15, 14, .3); p = mat("#f6f2ea", .9, .2, 20, .2); n = mat("#1c1a20", .7); d = DORE(); lu = mat("#8fd8ff", lueur=9)
    c, corps = felin(r, i, w, p)
    for k in range(9):
        x = -.42 + k * .1; q = np.interp(x, [-.45, -.27, 0, .27, .45], [.13, .2, .182, .22, .15]); zc = np.interp(x, [-.27, 0, .27], [.5, .5, .53])
        for s in (-1, 1): segments([(x + .02 * math.sin(k + j), s * math.sin(a) * q * .9, zc + math.cos(a) * q * 1.03) for j, a in enumerate(np.linspace(.12, 2.0, 7))], [.012, .017, .02, .018, .015, .01, .003], lu if k % 3 == 1 else n, c)
    t = vide(.5, 0, .68, c); t.rotation_euler = (0, {6: .15}.get(i, .05), 0); boule(0, 0, 0, .155, w, 1.05, 1, .95, 3, parent=t); boule(.13, 0, -.04, .085, w, 1.1, 1.1, .8, 3, parent=t); boule(.215, 0, -.015, .025, mat("#c98078"), parent=t); pelage(t, [(-.02, 0, 0, .155, 1.0, 1.05, 1)], p, 130, .04, .02)
    if i in (5, 6): boite(.14, 0, -.14, .11, .09, .05, mat("#7a2a2a"), .02, 0, t); [cylindre((.19, s * .035, -.07), (.195, s * .035, -.135), .012, mat("#ffffff"), .002, 5, t) for s in (-1, 1)]
    for s in (-1, 1): boule(-.03, s * .11, .13, .05, w, .5, 1, 1, 2, parent=t); boule(.11, s * .065, .045, .02, lu, parent=t); [segments([(.05 - q * .05, s * .06, .14 - q * .01), (.03 - q * .05, s * .14, .06)], [.01, .004], n, t) for q in range(3)]
    boule(0, 0, .53, .2, e, .95, .92, 1.0, 3, parent=c); [tour_de([(.2, 0), (.205, .02), (.2, .04)], d, 0, 0, 0, 20, parent=None) for _ in ()]; segments([(.36, 0, .72), (.4, .13, .62), (.4, 0, .47), (.4, -.13, .62), (.36, 0, .72)], [.025] * 5, d, c); boule(.44, 0, .47, .035, lu, parent=c)
    s_ = {1: .1, 3: -.1}.get(i, .03); q = [(-.45, 0, .52), (-.62, s_, .5), (-.75, s_ * 2, .62), (-.74, s_, .82)]; segments(q, [.05, .042, .04, .035], w, c); boule(*q[-1], .05, n, 1, 1, 1.4, parent=c)
    if i == 6 or i % 3 == 1:
        for k in range(6 if i == 6 else 3):
            a = random.random() * 6.28; b = np.array((random.uniform(-.3, .4), math.sin(a) * .22, .55 + math.cos(a) * .2)); l = [tuple(b)]
            for _ in range(3): b = b + np.array((random.uniform(-.02, .13), math.sin(a) * .07, math.cos(a) * .07)) + np.random.normal(size=3) * .035; l.append(tuple(b))
            segments(l, [.012, .01, .008, .002], mat("#c8f0ff", lueur=16), c)


def renard(r, i):
    """Le renard aux neuf queues."""
    random.seed(8); np.random.seed(8)
    e = equipe(.62); w = mat("#f1ebe2", .85, .12, 14, .3); p = mat("#fbf8f2", .9, .15, 20, .2); o = mat("#e0592a", .8, .2, 20, .3); d = DORE(); lu = mat("#ff9ad6", lueur=7)
    c, corps = felin(r, i, w, p)
    ph = {1: .25, 2: .12, 3: -.25, 4: -.12}.get(i, 0)
    for k in range(9):
        a = (k - 4) * .30; q = [(-.42, 0, .55)]; rs = [.03]
        for j in range(1, 8): t = j / 7; q.append((-.42 - .62 * t * math.cos(a) * (1 - .25 * t), math.sin(a) * .85 * t + ph * t * t * .5, .55 + .75 * t * math.cos(a * .6) - .12 * math.sin(t * 3))); rs.append(.03 + .062 * math.sin(math.pi * min(1, t * .95)) ** .8)
        segments(q[:6], rs[:6], w if k % 2 else e, c); segments(q[5:], [rs[5], rs[6], .012], o, c)
        brins([(tuple(np.array(q[j]) + np.random.normal(size=3) * rs[j] * .7), tuple(np.array(q[min(7, j + 1)]) + np.random.normal(size=3) * rs[j] * .55), .028) for j in range(2, 7) for _ in range(12)], p if k % 2 else e, c); boule(*q[7], .022, lu, parent=c)
    t = vide(.47, 0, .7, c); t.rotation_euler = (0, {6: .2}.get(i, .05), 0); boule(0, 0, 0, .125, w, 1.05, 1, .95, 3, parent=t); segments([(.06, 0, -.02), (.2, 0, -.055), (.27, 0, -.06)], [.085, .045, .025], w, t); boule(.29, 0, -.05, .02, mat("#1c1a20", .3), parent=t); pelage(t, [(-.03, 0, -.01, .125, 1.0, 1.1, 1)], p, 130, .045, .018)
    for s in (-1, 1):
        cylindre((-.02, s * .07, .08), (-.05, s * .11, .28), .05, w, .004, 10, t); cylindre((.0, s * .072, .1), (-.03, s * .107, .25), .032, o, .003, 8, t); segments([(.1, s * .055, .03), (.05, s * .09, .055)], [.014, .004], o, t); boule(.095, s * .058, .025, .015, lu, parent=t)
        segments([(.1, s * .03, .09), (.02, s * .05, .12)], [.012, .004], o, t)
    segments([(.36, 0, .7), (.4, .12, .6), (.4, 0, .47), (.4, -.12, .6), (.36, 0, .7)], [.03] * 5, e, c); boule(.43, 0, .46, .045, d, parent=c)
    for k in range(4 if i < 5 else 7):
        a = 2 * math.pi * k / (4 if i < 5 else 7) + i * .5; q = (.1 + .62 * math.cos(a), .5 * math.sin(a), .78 + .12 * math.sin(a * 2 + i)); boule(*q, .035, lu, 1, 1, 1.4, parent=r)


P = {"tortue": ((200, 170, 100, 116), .95), "aigle": ((250, 190, 122, 118), 1.05), "ours": ((200, 176, 90, 126), 1.12), "dragon": ((276, 180, 138, 124), 1.15), "tigre": ((200, 160, 94, 114), 1.2), "renard": ((220, 190, 122, 124), 1.15)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        c, k = P[g]; planche(g, globals()[g], *c, ech=k, images=(0, 6) if "essai" in sys.argv else range(7), ombre=g != "aigle")
