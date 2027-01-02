#!/usr/bin/env python3
"""Faune des époques et des régions, et les moutons de l'enclos. Mêmes poses que faune.py."""
import sys
from base import *
from unites import *
from champions import pelage
from faune import quatre, tete, yeux

BOIS = ("#d9c6a0", .7, .1, 20, .3); CORNE = ("#cdbd9c", .5); IVOIRE = ("#f2ead6", .4)
f_ = lambda c, d=.25, e=18, r=.35: mat(c, .92, d, e, r)


def corps_(c, L, m, p=None, n=260, l=.03, ep=.014, bas=-.02, bosse=.025):
    for x, y, z, q, sx, sy, sz in L: boule(x, y, z, q, m, sx, sy, sz, 3, bosse, parent=c)
    if p: pelage(c, L, p, n, l, ep, bas)


def graine(k): random.seed(k); np.random.seed(k)


# ------------------------------------------------------------ cervidés et chèvres
def ruminant(r, i, K, robe, poil, ventre, bois, cou_clair=None, face=None, trapu=1.0, h=.46):
    graine(4); m, p, b, g = f_(robe), f_(poil, .2, 22, .2), mat(ventre, .95), mat("#241c16", .5)
    c = vide(0, 0, 0, r); c.scale = (K,) * 3; quatre(c, i, m, g, (.2, -.22), .075 * trapu, h, .05 * trapu, .15); z = h + .07
    corps_(c, [(-.17, 0, z, .15, 1.15, .8 * trapu, .95), (.02, 0, z, .14, 1.35, .8 * trapu, .92), (.18, 0, z + .03, .145, 1.0, .82 * trapu, 1.08)], m, p)
    boule(0, 0, z - .075, .1, b, 1.7, .6, .5, 3, parent=c); boule(-.33, 0, z + .03, .055, b, .7, 1, 1.3, 2, parent=c)
    cou = [(.24, 0, z + .07), (.36, 0, z - .01), (.42, 0, .3)] if i == 5 else [(.24, 0, z + .09), (.33, 0, z + .22), (.39, 0, z + (.35 if i != 6 else .28))]
    k = mat(cou_clair, .95, .2, 20, .3) if cou_clair else m; segments(cou, [.10 * trapu, .078 * trapu, .058], k, c)
    if cou_clair and i != 5: brins([((.31 + random.gauss(0, .035), random.gauss(0, .05), z + .12 + random.gauss(0, .06)), (.34 + random.gauss(0, .03), random.gauss(0, .05), z - .06), .018) for _ in range(80)], k, c)
    t = tete(c, cou[-1], i, .75 if i == 5 else .12); w = mat(face, .9) if face else m
    boule(.02, 0, 0, .068, w, 1.15, .9, .95, 3, parent=t); segments([(.05, 0, -.005), (.18, 0, -.035)], [.052, .031], w, t); boule(.195, 0, -.035, .022, g, parent=t); yeux(t, .055, .052, .022)
    if face: [segments([(-.02, s * .048, .015), (.08, s * .05, .008), (.17, s * .026, -.028)], [.014, .013, .008], g, t) for s in (-1, 1)]
    for s in (-1, 1): segments([(-.03, s * .045, .05), (-.06, s * .12, .10), (-.07, s * .155, .115)], [.024, .031, .006], m, t)
    bois(t, mat(*BOIS), mat(*CORNE))


def bois_megaceros(t, co, cn):
    for s in (-1, 1):
        a = np.array((-.02, s * .03, .06)); q = [tuple(a), (-.05, s * .13, .15), (-.07, s * .24, .25)]; segments(q, [.024, .022, .024], co, t); segments([(0, s * .04, .09), (.11, s * .07, .15)], [.014, .005], co, t)
        n = 7; pal = []  # la palme : une lame large d'où partent les pointes
        for e in (0, .02):
            for k in range(n): u = k / (n - 1); pal += [V(-.07 + e - .05 * u, s * (.22 + .30 * u), .235 + .26 * u - .07 * math.sin(u * 3.1)), V(-.06 + e - .11 * u, s * (.20 + .23 * u), .27 + .33 * u + .07 * math.sin(u * 3.1))]
        fa = []
        for k in range(n - 1):
            for o in (0, 2 * n): fa.append((o + 2 * k, o + 2 * k + 1, o + 2 * k + 3, o + 2 * k + 2))
        objet(pal, fa, co, True, parent=t)
        for k in range(6): u = k / 5; p = np.array((-.06 - .11 * u, s * (.20 + .23 * u), .27 + .33 * u + .07 * math.sin(u * 3.1))); segments([tuple(p), tuple(p + np.array((.03, s * (-.05 + .11 * u), .12)))], [.017, .004], co, t)
        for k in range(3): u = .3 + k * .33; p = np.array((-.06 - .05 * u, s * (.22 + .30 * u), .235 + .26 * u - .07 * math.sin(u * 3.1))); segments([tuple(p), tuple(p + np.array((.09, s * .07, .02)))], [.015, .004], co, t)


def bois_renne(t, co, cn):
    for s in (-1, 1):
        q = [(0, s * .03, .06), (-.10, s * .09, .16), (-.13, s * .17, .31), (-.03, s * .22, .46), (.05, s * .20, .53)]; segments(q, [.017, .016, .014, .010, .004], co, t)
        segments([(.01, s * .035, .08), (.12, s * .03, .11), (.17, s * .02, .17)], [.014, .016, .006], co, t)
        for a, d in ((q[2], (-.07, s * .03, .06)), (q[3], (-.05, s * .05, .09)), (q[3], (.07, s * .04, .02)), (q[1], (.08, s * .05, .05))): segments([a, tuple(np.array(a) + d)], [.012, .004], co, t)


def cornes_chamois(t, co, cn):
    for s in (-1, 1): segments([(-.005, s * .022, .055), (.0, s * .032, .14), (-.015, s * .04, .185), (-.05, s * .045, .19), (-.065, s * .046, .165)], [.013, .011, .009, .007, .003], mat("#2a231d", .4), t)


megaceros = lambda r, i: ruminant(r, i, 1.38, "#7d5535", "#8e6542", "#d9c7a8", bois_megaceros, trapu=1.12)
renne = lambda r, i: ruminant(r, i, 1.02, "#75675a", "#8c7e70", "#e9e2d6", bois_renne, "#e4ddd0", trapu=1.15, h=.42)
chamois = lambda r, i: ruminant(r, i, .84, "#9b6d42", "#ad7f52", "#e8d8bb", cornes_chamois, face="#efe3cb", h=.42)


# ------------------------------------------------------------ gros animaux
def rhinolaineux(r, i):
    graine(11); m, n, p, g = f_("#5f4029", .3, 14, .5), f_("#432b1a", .35, 18, .4), f_("#7a5535", .4, 22, .2), mat("#1b1511", .5)
    c = vide(.07 if i == 6 else 0, 0, 0, r); quatre(c, i, n, g, (.32, -.36), .17, .38, .12, .13)
    L = [(-.33, 0, .58, .25, 1.12, .92, .98), (-.02, 0, .60, .28, 1.2, .92, 1.0), (.27, 0, .67, .28, 1.0, .9, 1.08)]
    corps_(c, L, m, p, 900, .09, .024, -.09, .04); brins([((random.uniform(-.45, .4), s * random.uniform(.17, .24), .5), (random.uniform(-.45, .4), s * .22, .24), .024) for s in (-1, 1) for _ in range(150)], n, c)
    t = tete(c, (.56, 0, .56 if i not in (5, 6) else .43), i, {5: .5, 6: .1}.get(i, .32)); boule(0, 0, 0, .17, m, 1.2, .85, 1.0, 3, .04, parent=t); segments([(.05, 0, -.02), (.22, 0, -.06), (.33, 0, -.075)], [.14, .115, .085], n, t); yeux(t, .13, .115, .035, .015)
    k = mat("#c2ad86", .5, .15, 12, .2); segments([(.32, 0, 0), (.42, 0, .13), (.44, 0, .29), (.40, 0, .43)], [.062, .048, .030, .004], k, t); segments([(.16, 0, .06), (.21, 0, .16), (.21, 0, .23)], [.046, .030, .004], k, t)
    for s in (-1, 1): segments([(-.07, s * .10, .11), (-.09, s * .14, .19)], [.035, .012], m, t)
    segments([(-.58, 0, .64), (-.65, 0, .5), (-.64, .02, .38)], [.024, .018, .018], n, c)


def aurochs(r, i):
    graine(12); m, p, g, raie = f_("#2c1f18", .3, 14, .3), f_("#3d2b20", .3, 24, .2), mat("#15110e", .5), mat("#a98a5c", .9)
    c = vide(.06 if i == 6 else 0, 0, 0, r); quatre(c, i, m, g, (.30, -.34), .13, .46, .078, .14)
    L = [(-.29, 0, .62, .21, 1.18, .85, .98), (.0, 0, .64, .22, 1.3, .85, .98), (.27, 0, .69, .24, 1.0, .85, 1.12)]; corps_(c, L, m, p, 420, .03, .014, -.02)
    segments([(-.46, 0, .765), (-.28, 0, .812), (-.1, 0, .832), (.1, 0, .868), (.24, 0, .945)], [.012, .016, .018, .018, .012], raie, c); segments([(.36, 0, .72), (.50, 0, .72 if i != 5 else .55)], [.19, .13], m, c)
    t = tete(c, (.58, 0, .74 if i not in (5, 6) else .48), i, {5: .6, 6: .75}.get(i, .42)); boule(0, 0, 0, .12, m, 1.15, .9, 1, 3, .03, parent=t); segments([(.05, 0, -.01), (.21, 0, -.04)], [.098, .066], m, t); boule(.245, 0, -.045, .062, mat("#dfd3bd", .8), .8, 1.05, .9, parent=t); boule(.285, 0, -.04, .038, g, .7, 1.2, .8, parent=t); yeux(t, .09, .092, .03, .016)
    brins([((random.gauss(.0, .04), random.gauss(0, .05), .11), (random.gauss(.07, .03), random.gauss(0, .05), .08), .024) for _ in range(60)], p, t); co = mat(*CORNE)
    for s in (-1, 1): segments([(-.02, s * .09, .07), (.02, s * .24, .10), (.15, s * .31, .15), (.27, s * .27, .27)], [.040, .036, .025, .004], co, t); boule(.27, s * .27, .27, .010, g, parent=t); segments([(-.05, s * .10, .02), (-.07, s * .20, .0)], [.03, .014], m, t)
    segments([(-.54, 0, .70), (-.61, 0, .5), (-.60, .02, .26)], [.020, .014, .012], m, c); brins([((-.60, .02, .28), (-.61 + random.gauss(0, .02), .02 + random.gauss(0, .02), .15), .016) for _ in range(24)], g, c)


def ursin(r, i, K, robe, poil, museau, noir=None, trapu=1.0):
    """Ours et panda. noir : pattes, épaules, oreilles et tour des yeux."""
    graine(13); m, p, g, mu = f_(robe, .25, 16, .4), f_(poil, .3, 22, .2), mat("#17120f", .5), f_(museau, .15); n = f_(noir, .2) if noir else m
    c = vide(.05 if i == 6 else 0, 0, .0, r); c.scale = (K,) * 3; quatre(c, i, n, g, (.20, -.24), .12, .27, .088 * trapu, .1)
    L = [(-.20, 0, .40, .19, 1.05, .95 * trapu, 1.0), (.0, 0, .41, .19, 1.2, .95 * trapu, .98)]; corps_(c, L, m, p, *((420, .045, .017, -.03) if not noir else (500, .024, .012, -.02)))
    corps_(c, [(.19, 0, .43, .175, .85, .95 * trapu, 1.1)], n, p if not noir else f_("#2b2825", .2), *((200, .045, .017, -.03) if not noir else (260, .022, .012, -.02)))
    t = tete(c, (.40, 0, .46 if i not in (5, 6) else (.30 if i == 5 else .40)), i, {5: .45, 6: -.12}.get(i, .10)); segments([(-.14, 0, .0), (0, 0, 0)], [.14, .11], m, t); boule(0, 0, 0, .118, m, 1.05, .98, .98, 3, .03, parent=t)
    segments([(.06, 0, -.025), (.165, 0, -.045)], [.066, .044], mu, t); boule(.20, 0, -.03, .024, g, .8, 1.2, .9, parent=t)
    if noir: [boule(.075, s * .062, .022, .034, n, .8, .9, 1.25, 2, parent=t) for s in (-1, 1)]
    yeux(t, .098, .056, .026, .012); [boule(-.03, s * .088, .092, .040, n, .6, 1, 1, 2, parent=t) for s in (-1, 1)]; boule(-.40, 0, .43, .035, m, parent=c)
    if i == 6: boite(.17, 0, -.095, .05, .05, .02, mat("#a33a34", .5), .006, 0, t)


ours_brun = lambda r, i: ursin(r, i, 1.16, "#5e3d25", "#78512f", "#8d6a49")
ours_cavernes = lambda r, i: ursin(r, i, 1.48, "#4b3626", "#6b4f38", "#84684e", trapu=1.08)
panda = lambda r, i: ursin(r, i, 1.0, "#f1eee6", "#fbf9f3", "#f4f1ea", "#1c1a1a", 1.08)


# ------------------------------------------------------------ canidés, félins, raton
def canide(r, i, K, robe, poil, clair, bout, patte=None, queue=.30, masque=False, h=.27, anneaux=False, trapu=1.0):
    graine(14); m, p, b, g = f_(robe, .25, 18, .3), f_(poil, .3, 24, .2), f_(clair, .1, 18, .2), mat("#14100e", .5); q = f_(patte, .15) if patte else m
    c = vide(.04 if i == 6 else 0, 0, 0, r); c.scale = (K,) * 3; quatre(c, i, q, q, (.16, -.18), .06 * trapu, h, .038, .13); z = h + .05
    corps_(c, [(-.13, 0, z, .092, 1.25, .82 * trapu, 1.0), (.03, 0, z, .098, 1.3, .82 * trapu, 1.0), (.15, 0, z + .015, .105, 1.0, .85 * trapu, 1.1)], m, p, 340, .034, .012, -.018); boule(.05, 0, z - .055, .07, b, 1.9, .75, .55, 3, parent=c)
    bas = i == 5; a = (.31, 0, z + (.12 if not bas else -.05)); segments([(.18, 0, z + .03), a], [.085, .062], m, c); boule(.24, 0, z + (.0 if not bas else -.06), .055, b, 1, .9, 1, 2, parent=c)
    t = tete(c, a, i, {5: .4, 6: -.12}.get(i, .06)); boule(.01, 0, 0, .066, m, 1.1, 1.0, .95, 3, .02, parent=t); segments([(.04, 0, -.012), (.145, 0, -.026)], [.043, .021], m, t); segments([(.04, 0, -.03), (.135, 0, -.038)], [.034, .016], b, t); boule(.155, 0, -.022, .015, g, parent=t)
    if masque: [boule(.05, s * .040, .012, .026, g, 1.0, .75, .75, 2, parent=t) for s in (-1, 1)]; [segments([(.02, s * .05, .034), (.08, s * .03, .03)], [.012, .007], b, t) for s in (-1, 1)]
    yeux(t, .058, .043, .018, .0085)
    for s in (-1, 1):
        if masque: boule(-.02, s * .052, .055, .022, m, .6, 1, 1.1, 2, parent=t)
        else: segments([(-.015, s * .036, .045), (-.02, s * .046, .085), (-.018, s * .05, .118)], [.027, .018, .003], m, t)
    if i == 6: boite(.105, 0, -.062, .06, .028, .012, mat("#b04a42", .5), .003, 0, t)
    Q = [(-.24, 0, z + .03), (-.24 - queue * .45, 0, z - .01), (-.24 - queue, 0, z - .09 if i not in (1, 2, 3, 4) else z - .02)]; segments(Q, [.026, .052, .030], m, c)
    pelage(c, [(-.24 - queue * .5, 0, z - .02, .048, 2.1, .9, .9)], p, 130, .04, .012, -.01); boule(-.24 - queue, 0, Q[2][2], .034, f_(bout, .1), 1.5, .85, .85, 2, .03, parent=c)
    if anneaux:
        for k in range(4): u = .2 + k * .22; w = tuple(np.array(Q[0]) * (1 - u) + np.array(Q[2]) * u); boule(w[0], 0, w[2] + .012, .052, g, .36, 1.0, 1.0, 2, .03, parent=c)


loup = lambda r, i: canide(r, i, 1.28, "#6e6a66", "#8b8681", "#cfc8bd", "#3b3836")
goupil = lambda r, i: canide(r, i, .92, "#c1602a", "#d2743a", "#f3eadd", "#f6f0e6", "#33241c", .33, h=.21)
raton = lambda r, i: canide(r, i, .90, "#77706a", "#938b83", "#c9c2b8", "#1d1a19", None, .28, True, .15, True, 1.25)


def tigre_bengale(r, i):
    graine(15); m, p, b, n, g = f_("#d17a26", .15, 16, .2), f_("#dc8b38", .2, 24, .1), f_("#f6efe2", .08), mat("#17110d", .8), mat("#d98c86", .5)
    c = vide(.06 if i == 6 else 0, 0, 0, r); c.scale = (1.22,) * 3; quatre(c, i, m, b, (.22, -.24), .085, .32, .064, .15); z = .385
    L = [(-.19, 0, z, .125, 1.25, .85, 1.0), (.02, 0, z - .005, .122, 1.4, .85, 1.0), (.20, 0, z + .015, .135, 1.0, .9, 1.08)]; corps_(c, L, m, p, 200, .014, .010, -.01, .012); boule(.02, 0, z - .075, .085, b, 2.5, .8, .55, 3, parent=c)
    for k in range(11):  # rayures : des arcs qui épousent le dos
        x = -.31 + k * .056; R = .118 + (.012 if x > .12 else 0); w = .13 + (.012 if x > .12 else 0)
        for s in (-1, 1): segments([(x + .012 * math.sin(k * 2.1) * j, s * R * .93 * math.sin(a), z + .006 + w * math.cos(a)) for j, a in enumerate((.12, .6, 1.05, 1.5))], [.013, .0145, .011, .003], n, c)
    segments([(.24, 0, z + .04), (.34, 0, z + (.09 if i != 5 else -.03))], [.115, .09], m, c); t = tete(c, (.38, 0, z + (.11 if i != 5 else -.04)), i, {5: .4, 6: -.15}.get(i, .06))
    boule(0, 0, 0, .098, m, 1.0, 1.02, .95, 3, .015, parent=t); [boule(.045, s * .058, -.035, .045, b, 1, .9, .9, 2, parent=t) for s in (-1, 1)]; boule(.095, 0, -.028, .040, b, 1.2, 1.1, .8, 2, parent=t); boule(.14, 0, -.012, .016, g, .8, 1.3, .8, parent=t); yeux(t, .083, .046, .025, .0115)
    [boule(.072, s * .05, .055, .02, b, .8, 1, .6, 2, parent=t) for s in (-1, 1)]; [segments([(.03 - .025 * k, 0, .093), (.02 - .025 * k, s * .05, .083), (.0 - .02 * k, s * .085, .05)], [.007, .008, .002], n, t) for s in (-1, 1) for k in range(3)]; [boule(-.03, s * .075, .075, .030, n, .5, 1, 1, 2, parent=t) for s in (-1, 1)]
    if i == 6: boite(.10, 0, -.085, .06, .05, .028, mat("#a33a34", .5), .008, 0, t); [segments([(.12, s * .016, -.045), (.125, s * .016, -.08)], [.006, .002], b, t) for s in (-1, 1)]
    Q = [(-.34, 0, z + .05), (-.47, 0, z - .06), (-.60, 0, z - .06), (-.68, .02, z + .05)]; segments(Q, [.030, .026, .024, .022], m, c); [boule(*[(Q[k][q] * (1 - u) + Q[k + 1][q] * u) for q in range(3)], .031, n, .4, 1, 1, 2, parent=c) for k in range(3) for u in (.3, .75)]; boule(*Q[3], .026, n, parent=c)


# ------------------------------------------------------------ oiseaux
def pattes_oiseau(c, i, o, h, e=.035, r_=.010):
    ph = {1: 1, 3: -1}.get(i, 0)
    for s in (-1, 1): segments([(0, s * e, h), (ph * s * .045, s * e, .012)], [r_ * 1.3, r_], o, c); boite(ph * s * .045 + .015, s * e, 0, .055, .030, .008, o, 0, 0, c)


def ailes_ouvertes(c, m, s_, z, k=1.):
    for s in (-1, 1):
        for q in range(9): a = .35 + q * .17; w = (.05 - q * .012, s * (.06 + q * .035) * k, z + q * .012); objet([V(*w), V(w[0] - .035, w[1] + s * .01, w[2]), V(w[0] - .2 * k * math.cos(a * .5), w[1] + s * .17 * k * math.sin(a), w[2] + .06), V(w[0] - .16 * k * math.cos(a * .5), w[1] + s * .2 * k * math.sin(a), w[2] + .06)], [(0, 1, 2, 3)], s_ if q > 4 else m, parent=c)


def cygne(r, i):
    graine(16); b, d, o, n = f_("#f7f5f0", .05, 24, .3), f_("#e4e0d8", .08, 24, .3), mat("#e8792a", .5), mat("#151313", .5); c = vide(0, 0, .02 if i in (2, 4) else 0, r); c.scale = (1.5,) * 3; pattes_oiseau(c, i, n, .1)
    boule(0, 0, .16, .095, b, 1.65, 1.0, .85, 3, .02, parent=c); segments([(-.13, 0, .18), (-.21, 0, .205)], [.045, .008], b, c)
    if i == 6: ailes_ouvertes(c, b, d, .2, 1.15)
    else: [(boule(-.03, s * .075, .185, .075, d, 1.7, .36, .8, 3, .03, parent=c), segments([(-.09, s * .07, .20), (-.2, s * .035, .235)], [.036, .006], d, c)) for s in (-1, 1)]
    cou = [(.11, 0, .19), (.20, 0, .17), (.25, 0, .06)] if i == 5 else [(.11, 0, .19), (.185, 0, .24), (.165, 0, .33), (.135, 0, .41), (.16, 0, .47)] if i != 6 else [(.11, 0, .19), (.20, 0, .26), (.29, 0, .30)]
    segments(cou, [.045, .030, .024, .022, .022][:len(cou)], b, c); h = cou[-1]; boule(h[0] + .015, 0, h[2] + .010, .032, b, 1.3, .85, .9, 3, parent=c); segments([(h[0] + .045, 0, h[2] + .004), (h[0] + .11, 0, h[2] - .018)], [.017, .008], o, c); boule(h[0] + .05, 0, h[2] + .014, .011, n, parent=c); [boule(h[0] + .03, s * .025, h[2] + .016, .006, n, parent=c) for s in (-1, 1)]


def gallinace(r, i, K, corps, poitr, aile, cou_, tete_, bec, queue, haut=.13):
    c = vide(0, 0, .015 if i in (2, 4) else 0, r); c.scale = (K,) * 3; pattes_oiseau(c, i, mat("#8d7a5a", .6), haut); z = haut + .065
    boule(0, 0, z, .085, corps, 1.4, .95, .95, 3, .03, parent=c); boule(.06, 0, z, .072, poitr, 1.0, 1.0, 1.0, 3, .03, parent=c)
    if i == 6: ailes_ouvertes(c, aile, corps, z + .04, .9)
    else: [boule(-.02, s * .068, z + .012, .066, aile, 1.45, .36, .78, 3, .05, parent=c) for s in (-1, 1)]
    q = [(.09, 0, z + .03), (.16, 0, z - .02), (.20, 0, .06)] if i == 5 else [(.09, 0, z + .03), (.125, 0, z + .10), (.13, 0, z + .17)]; segments(q, [.046, .030, .025], cou_, c); h = q[-1]
    boule(h[0] + .012, 0, h[2] + .012, .031, tete_, 1.1, .9, .95, 3, parent=c); segments([(h[0] + .04, 0, h[2] + .010), (h[0] + .078, 0, h[2] - .004)], [.012, .003], bec, c); [boule(h[0] + .025, s * .026, h[2] + .018, .006, mat("#0d0a08", .1), parent=c) for s in (-1, 1)]; queue(c, z, h)


def faisan(r, i):
    graine(17); cu, ro, d, v, ba = mat("#a8541f", .6, .35, 30, .3, .15), mat("#c06a24", .5, .3, 28, .3, .2), f_("#8a6238", .5, 34), mat("#1c5a44", .3, .2, 14, .1, .3), mat("#d9c78c", .6)
    def queue(c, z, h):
        for k in range(5): y = (k - 2) * .014; segments([(-.09, y, z + .02), (-.25, y * 1.8, z + .05), (-.44 + abs(y) * 4, y * 2.2, z + .035)], [.018, .014, .003], d, c)
        for k in range(5): boule(-.16 - k * .05, 0, z + .042, .017, mat("#2c1e14", .8), .35, 1.3, .7, 2, parent=c)
        [boule(h[0] + .022, s * .024, h[2] + .012, .015, mat("#c4271d", .5), 1, .5, 1.1, 2, parent=c) for s in (-1, 1)]; boule(h[0] - .012, 0, h[2] - .045, .030, mat("#f2eee4", .7), 1, 1.05, .35, 2, parent=c)
    gallinace(r, i, 1.18, cu, ro, d, v, v, ba, queue, .11)


def paon(r, i):
    graine(18); bl, ve, d, o = mat("#1c47a8", .3, .2, 16, .15, .35), mat("#1d7a5c", .35, .3, 24, .3, .3), f_("#9c8f7c", .4, 30), mat("#cda43a", .4, .1, 20, 0, .3)
    def queue(c, z, h):
        for k in range(23):  # la traîne et ses ocelles ; dressée en roue quand il fait face
            u = (k - 11) / 11
            if i in (0, 6): a = u * 1.35; L = .44; p = (-.10 - .05 * abs(u), L * math.sin(a), z + .02 + L * math.cos(a)); b0 = (-.09, .03 * u, z + .03)
            else: L = .56 - .16 * abs(u) + .05 * (k % 3); p = (-.10 - L, u * .13, .05 + .05 * (1 - abs(u))); b0 = (-.08, .04 * u, z + .03)
            segments([b0, tuple((np.array(b0) + np.array(p)) / 2 + np.array((0, 0, .02 if i not in (0, 6) else 0))), p], [.010, .013, .016], ve, c); e = (.35, 1, 1) if i in (0, 6) else (1.2, 1, .4)
            boule(*p, .026, o, *e, 2, parent=c); boule(p[0] + (.008 if i in (0, 6) else 0), p[1], p[2] + (0 if i in (0, 6) else .008), .016, bl, *e, 2, parent=c)
        for k in range(5): y = (k - 2) * .009; cylindre((h[0], y, h[2] + .035), (h[0] - .01, y * 2.6, h[2] + .085), .002, bl, n=4, parent=c); boule(h[0] - .01, y * 2.6, h[2] + .088, .006, bl, parent=c)
    gallinace(r, i, 1.38, bl, bl, d, bl, bl, mat("#cfc7b4", .5), queue, .14)


def dindon(r, i):
    graine(19); d, k, ro, bl = mat("#3a2b20", .5, .4, 28, .4, .25), f_("#6a4c30", .5, 30), mat("#c0322a", .5, .2, 16, .2), mat("#7fa3bd", .6)
    def queue(c, z, h):
        for q in range(15):
            u = (q - 7) / 7; a = u * 1.25; L = .24; b0 = (-.085, .02 * u, z + .02); p = (-.13, L * math.sin(a), z + .03 + L * math.cos(a)); segments([b0, p], [.012, .026], k if q % 2 else d, c); boule(*p, .027, mat("#e2cfa6", .8), .4, 1, .8, 2, parent=c)
        segments([(h[0] + .04, 0, h[2]), (h[0] + .045, 0, h[2] - .05)], [.010, .006], ro, c); boule(h[0] + .0, 0, h[2] - .045, .022, ro, 1, .9, 1.2, 2, .1, parent=c)
    gallinace(r, i, 1.5, d, d, k, ro, bl, mat("#d9c68e", .5), queue, .12)


# ------------------------------------------------------------ macaque et mouton
def macaque(r, i):
    graine(20); m, p, v, g = f_("#8c7a66", .25, 20, .4), f_("#a6947f", .3, 26, .2), mat("#c9705f", .6, .1, 14, .1), mat("#3a2c25", .7); c = vide(0, 0, 0, r); c.scale = (1.22,) * 3
    if i in (0, 5, 6):  # assis
        corps_(c, [(-.03, 0, .13, .105, 1.0, 1.0, 1.05), (.0, 0, .235, .088, .95, 1.0, 1.15)], m, p, 420, .035, .012, -.02); a = {0: (.10, .02, .16), 5: (.13, .02, .10), 6: (.17, .10, .33)}[i]
        for s in (-1, 1): segments([(-.02, s * .07, .10), (.09, s * .10, .14), (.13, s * .075, .02)], [.050, .036, .020], m, c); boule(.15, s * .075, .015, .02, g, 1.5, .9, .6, 2, parent=c); segments([(.02, s * .085, .28), (.07, s * .12, .20), (a[0], s * a[1] if i != 6 or s > 0 else -.05, a[2])], [.036, .028, .018], m, c)
        t = tete(c, (.055, 0, .375 if i != 5 else .345), i, .3 if i == 5 else 0)
    else:
        quatre(c, i, m, g, (.11, -.12), .055, .20, .032, .10); corps_(c, [(-.09, 0, .23, .082, 1.2, .9, 1.0), (.06, 0, .245, .082, 1.15, .9, 1.02)], m, p, 380, .032, .012, -.02); t = tete(c, (.185, 0, .325), i, .05)
    boule(0, 0, 0, .072, m, 1.0, 1.05, 1.05, 3, .03, parent=t); pelage(t, [(-.012, 0, .0, .07, 1.0, 1.1, 1.05)], p, 130, .028, .011, 0); boule(.045, 0, -.008, .047, v, .75, .92, 1.0, 3, parent=t); boule(.072, 0, -.032, .026, v, 1, 1.1, .8, 2, parent=t); yeux(t, .078, .020, .010, .0075); [boule(.0, s * .076, -.004, .017, v, .5, .8, 1, 2, parent=t) for s in (-1, 1)]; boule(-.13 if i not in (0, 5, 6) else -.115, 0, .22 if i not in (0, 5, 6) else .08, .028, v, .7, 1.3, 1, 2, parent=c)


def mouton(r, i):
    graine(21); la, l2, n, g = f_("#ece5d6", .10, 11, .9), f_("#f6f1e6", .1, 14, .8), mat("#2c2623", .8, .15, 16, .2), mat("#17120f", .6); c = vide(0, 0, 0, r); c.scale = (1.0,) * 3; quatre(c, i, n, g, (.13, -.14), .065, .21, .030, .08)
    boule(0, 0, .31, .150, la, 1.35, .92, .92, 3, .12, parent=c)
    for _ in range(90): a, b = random.uniform(0, 6.28), random.uniform(-.55, 1.45); boule(.195 * math.cos(b) * math.cos(a), .132 * math.cos(b) * math.sin(a), .31 + .135 * math.sin(b), random.uniform(.030, .046), l2 if random.random() < .5 else la, n=2, bosse=.15, parent=c)
    t = tete(c, (.235, 0, .38 if i != 5 else .19), i, .75 if i == 5 else .25); segments([(-.09, 0, .0), (0, 0, 0)], [.085, .062], la, t); boule(.01, 0, 0, .055, n, 1.15, .88, 1, 3, parent=t); segments([(.03, 0, -.008), (.12, 0, -.03)], [.043, .028], n, t); boule(-.01, 0, .048, .045, l2, 1, 1, .7, 2, .2, parent=t); yeux(t, .05, .042, .014, .008); [segments([(-.01, s * .045, .02), (-.02, s * .11, .005)], [.021, .009], n, t) for s in (-1, 1)]; boule(-.21, 0, .30, .035, l2, .9, .8, 1.4, 2, .15, parent=c)


P = {"rhinolaineux": ((184, 140, 80, 104), 1.12), "aurochs": ((164, 138, 74, 106), 1.1), "megaceros": ((184, 212, 82, 178), 1.05), "ours_cavernes": ((150, 122, 68, 92), 1.05), "ours_brun": ((124, 102, 56, 76), 1.05),
     "loup": ((116, 92, 60, 68), 1.05), "goupil": ((92, 70, 48, 52), 1.05), "raton": ((84, 62, 44, 46), 1.05), "tigre_bengale": ((150, 104, 80, 78), 1.05), "panda": ((108, 90, 50, 68), 1.05), "macaque": ((74, 84, 36, 64), 1.05),
     "renne": ((116, 140, 54, 112), 1.05), "chamois": ((96, 104, 44, 82), 1.05), "cygne": ((96, 108, 44, 82), 1.05), "faisan": ((100, 74, 58, 54), 1.05), "paon": ((150, 132, 78, 98), 1.05), "dindon": ((92, 88, 46, 66), 1.05), "mouton": ((82, 76, 38, 56), 1.05)}
if __name__ == "__main__":
    for g in (sys.argv[1].split(",") if len(sys.argv) > 1 else P):
        c, k = P[g]; planche(g, globals()[g], *c, ech=k)
