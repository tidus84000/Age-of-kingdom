#!/usr/bin/env python3
"""Les âges d'après la fusée : colonie, ascenseur orbital, terraformeur, titan, vaisseau-monde, porte galactique, fusée en vol."""
import math, random, sys
import numpy as np
from base import *
import batiments as B
from batiments import terre, sphere_dome, parabole, fer, etendard, porte_flamme
from unites import planche, vide, feu, segments


def _m(c="#e9ecef"): return mat(c, .3, .05, 6, .05, .15, motif="panneau")
def _lu(c="#4fd2ff", f=6): return mat(c, lueur=f)
def _anneau(x, y, z, R, r, m, axe="z", n=48, parent=None):
    """Tore : vertical si axe vaut x ou y."""
    k = 12; V_ = []
    for i in range(n):
        a = 2 * math.pi * i / n
        for j in range(k):
            b = 2 * math.pi * j / k; q = R + r * math.cos(b); u, v, w = q * math.cos(a), q * math.sin(a), r * math.sin(b)
            V_.append(V(x + u, y + v, z + w) if axe == "z" else V(x + u, y + w, z + v) if axe == "y" else V(x + w, y + u, z + v))
    return objet(V_, [(i * k + j, i * k + (j + 1) % k, (i + 1) % n * k + (j + 1) % k, (i + 1) % n * k + j) for i in range(n) for j in range(k)], m, True, parent=parent)
def _verre(c="#9fe8d8"): return mat(c, .08, .02, 3, 0, .1, .35)
def _arbre(x, y, z, k=1.):
    cylindre((x, y, z), (x, y, z + .16 * k), .02 * k, mat("#6a4a30", .9), n=8)
    for i in range(3): boule(x + random.uniform(-.04, .04) * k, y + random.uniform(-.04, .04) * k, z + (.2 + .05 * i) * k, .09 * k, mat(random.choice(("#4f9a4a", "#6fb84f", "#3f7f52")), .9, .3, 14, .4), 1, 1, .9, 2, .4, i)


def foyer_10(_):
    terre(3); b, l = _m(), _lu(); g = mat("#8d959d", .5, .1); e = equipe(.8, .35)
    tour_de([(1.38, 0), (1.34, .16), (1.18, .2)], g, 0, 0, 0, 44); tour_de([(1.35, .1), (1.35, .13)], l, 0, 0, .02, 44)
    for t in range(6):
        a = math.pi / 3 * t + .26; x, y = .92 * math.cos(a), .92 * math.sin(a); tour_de([(.27, 0), (.27, .22)], b, x, y, .18, 22); sphere_dome(x, y, .4, .27, e if t % 2 else b, .8, 22); tour_de([(.275, 0), (.275, .03)], l, x, y, .36, 22); cylindre((x * .9, y * .9, .32), (0, 0, .42), .07, g, n=12)
    tour_de([(.5, 0), (.46, .5), (.3, .8), (.22, 1.5), (.3, 1.6), (.3, 1.72), (.12, 1.9), (.03, 2.5)], b, 0, 0, .18, 34); tour_de([(.47, 0), (.465, .08)], e, 0, 0, .55, 34); tour_de([(.305, 0), (.305, .06)], l, 0, 0, 1.8, 34)
    _anneau(0, 0, 1.45, .72, .055, b); _anneau(0, 0, 1.45, .72, .06, l, n=6) if False else None
    for t in range(4): a = math.pi / 2 * t + .4; cylindre((.24 * math.cos(a), .24 * math.sin(a), 1.45), (.72 * math.cos(a), .72 * math.sin(a), 1.45), .025, g, n=8); boule(.72 * math.cos(a), .72 * math.sin(a), 1.45, .1, e, n=3)


def foyer_12(_):
    terre(3); b, l = _m("#f1ead9"), _lu("#ffc35a", 9); g = mat("#4a4f5e", .4, .1, 6, .1, .5, motif="panneau"); e = equipe(.8, .35); o = mat("#d9b45a", .3, .1, 8, .05, .8)
    tour_de([(1.4, 0), (1.36, .2), (1.0, .34), (.98, .4)], g, 0, 0, 0, 8, lisse=False); _anneau(0, 0, .35, 1.0, .025, l)
    for t in range(4):
        a = math.pi / 2 * t + math.pi / 4; c, s = math.cos(a), math.sin(a); segments([(1.12 * c, 1.12 * s, .1), (1.05 * c, 1.05 * s, .9), (.72 * c, .72 * s, 1.55), (.28 * c, .28 * s, 1.95)], [.13, .11, .085, .06], b, None); boite(1.08 * c, 1.08 * s, .4, .16, .16, .3, e, .02, a)
    boule(0, 0, 1.02, .5, _lu("#ffb23c", 7), n=4); boule(0, 0, 1.02, .53, mat("#ffe2a0", .2, .3, 5, .1, 0, 1.5), 1, 1, .3, 4)
    for ax, r in (("z", .72), ("x", .66), ("y", .66)): _anneau(0, 0, 1.02, r, .035, o, ax)
    tour_de([(.3, 0), (.34, .06), (.16, .16), (.05, .7), (.01, .9)], b, 0, 0, 1.92, 28); boule(0, 0, 2.86, .05, l)
    for s in (-1, 1): etendard(s * .5, 1.06, .1, "y", .18, .4)


def foyer_14(_):
    terre(3); n = mat("#262a3f", .25, .08, 6, .08, .5, motif="panneau"); l = _lu("#8a45ff", 2.6); w = _lu("#c9a8ff", 3); o = mat("#d9b45a", .3, .1, 8, .05, .8); e = equipe(.8, .35)
    tour_de([(1.42, 0), (1.38, .14), (1.1, .2)], n, 0, 0, 0, 6, lisse=False); _anneau(0, 0, .2, 1.18, .025, l)
    for t in range(6):
        a = math.pi / 3 * t; c, s = math.cos(a), math.sin(a); h = 1.0 + .5 * (t % 2); tour_de([(.17, 0), (.13, h * .8), (.005, h)], n, .98 * c, .98 * s, .15, 4, lisse=False); boite(.98 * c, .98 * s, .15 + h * .25, .27, .27, .05, e if t % 2 else o, 0, a + math.pi / 4)
    tour_de([(.42, 0), (.3, 1.3), (.2, 1.9), (.005, 2.5)], n, 0, 0, .18, 4, lisse=False); tour_de([(.36, 0), (.34, .1)], e, 0, 0, .7, 4, lisse=False)
    for z, r in ((1.0, .62), (1.55, .5), (2.05, .36)): _anneau(0, 0, z, r, .028, l)
    boule(0, 0, 2.92, .15, w, n=3); _anneau(0, 0, 2.92, .27, .02, o, "y")


def station_0(_):
    """Ascenseur orbital : le câble file hors de l'image."""
    terre(2); b, l = _m(), _lu(); g = mat("#6b7680", .4, .1, 6, .1, .5, motif="panneau"); e = equipe(.8, .35)
    tour_de([(.9, 0), (.86, .14), (.6, .22)], g, 0, 0, 0, 34); tour_de([(.87, .08), (.87, .11)], l, 0, 0, .01, 34); tour_de([(.42, 0), (.3, .5), (.14, .9), (.1, 1.1)], b, 0, 0, .2, 28); tour_de([(.4, 0), (.38, .09)], e, 0, 0, .3, 28)
    for t in range(3): a = 2.094 * t + .5; segments([(.75 * math.cos(a), .75 * math.sin(a), .15), (.5 * math.cos(a), .5 * math.sin(a), .8), (.1 * math.cos(a), .1 * math.sin(a), 1.25)], [.07, .05, .03], b, None)
    cylindre((0, 0, 1.2), (0, 0, 3.55), .022, l, n=8)
    for d in (-.05, .05): cylindre((d, d, 1.2), (d, d, 3.55), .008, g, n=6)
    tour_de([(.02, 0), (.17, .06), (.19, .2), (.17, .34), (.02, .42)], b, 0, 0, 2.2, 24); tour_de([(.195, 0), (.195, .07)], e, 0, 0, 2.38, 24); tour_de([(.08, 0), (.08, .02)], l, 0, 0, 2.18, 20)
    for x, y, c in ((.62, .62, "#e8b93c"), (.35, .78, "#aab0b5"), (.78, .3, "#aab0b5")): boite(x, y, 0, .22, .22, .18, mat(c, .4, .15, 8, .1, .7), .02, .3)
    parabole(-.62, .55, .22, .16)


def terraformeur_0(_):
    terre(2); random.seed(5); b, l = _m(), _lu("#8dffb0", 6); e = equipe(.8, .35); v = _verre()
    for x, y, r in ((.32, .3, .52), (-.5, .52, .32), (.5, -.52, .32)):
        tour_de([(r * 1.06, 0), (r * 1.04, .1), (r, .12)], b, x, y, 0, 36); tour_de([(r * 1.07, .05), (r * 1.07, .075)], l, x, y, 0, 36); tour_de([(0, 0), (r * .97, 0)], mat("#5d8a45", .95, .4, 14, .4), x, y, .115, 30)
        for k in range(7 if r > .4 else 3): a = random.uniform(0, 6.28); q = random.uniform(.1, .62) * r; _arbre(x + q * math.cos(a), y + q * math.sin(a), .11, r * 1.7)
        for t in range(6):  # nervures du dôme : le verre reste invisible, son reflet suffit
            a = math.pi / 3 * t; segments([(x + r * math.cos(a) * math.cos(u), y + r * math.sin(a) * math.cos(u), .12 + r * .85 * math.sin(u)) for u in np.linspace(0, math.pi / 2, 7)], [.012] * 7, b, None)
        _anneau(x, y, .12 + r * .5, r * .81, .01, b)
    tour_de([(.3, 0), (.2, .6), (.17, 1.3), (.3, 1.5), (.34, 1.6), (.2, 1.62)], b, -.42, -.42, 0, 28); tour_de([(.21, 0), (.2, .1)], e, -.42, -.42, .6, 28); tour_de([(.31, 0), (.33, .04)], l, -.42, -.42, 1.5, 28)
    for k in range(6): a = k * 1.1; boule(-.42 + .1 * k * math.cos(a) * .5, -.42 + .1 * k * math.sin(a) * .5, 1.7 + k * .11, .1 + .03 * k, mat("#eef6f2", 1, .05, 4, .1), 1.2, 1.1, .7, 2, .3, k)


def portail_0(_):
    terre(4); random.seed(2); n = mat("#2a2f47", .25, .08, 6, .08, .5, motif="panneau"); l = _lu("#8a45ff", 2.6); o = mat("#d9b45a", .3, .1, 8, .05, .8); e = equipe(.8, .35); b = _m()
    tour_de([(1.75, 0), (1.7, .12), (1.45, .16)], n, 0, 0, 0, 8, lisse=False); _anneau(0, 0, .16, 1.45, .03, l)
    d = np.array((1, -1, 0)) / 2 ** .5; f = np.array((1, 1, 0)) / 2 ** .5; Z = 1.72; R = 1.32  # l'anneau fait face à l'écran
    def P(a, r, k=0): return tuple(d * r * math.cos(a) + f * k + np.array((0, 0, Z + r * math.sin(a))))
    for r, ep, m in ((R, .15, n), (R - .15, .045, l), (R + .15, .04, o)): segments([P(2 * math.pi * i / 64, r) for i in range(65)], [ep] * 65, m, None)
    for i in range(12):
        a = 2 * math.pi * i / 12; q = vide(); q.location = V(*P(a, R, .02)); q.rotation_euler = (0, 0, math.pi / 4); boite(0, 0, -.11, .22, .4, .22, e if i % 3 == 0 else o, .03, 0, q)
    # le voile d'énergie, en spirale
    for k in range(5):
        c = ("#5a2fb0", "#7b4fe0", "#4f7fe8", "#9fd0ff", "#efe4ff")[k]; r0 = 1.12 - k * .2
        for s in range(5): segments([P(s * 1.2566 + k * .5 + u * 2.2, r0 * (1 - u * .8)) for u in np.linspace(0, 1, 14)], [.085 * (1 - u * .75) for u in np.linspace(0, 1, 14)], _lu(c, 1.2 + k * .5), None)
    boule(*P(0, 0), .2, _lu("#e6d8ff", 4), n=3)
    for s in (-1, 1):
        p = d * s * 1.05; boite(p[0], p[1], .1, .6, .6, .62, n, .05, -math.pi / 4); boite(p[0], p[1], .72, .42, .42, .06, o, .02, -math.pi / 4); q = d * s * 1.62; tour_de([(.13, 0), (.08, .9), (.005, 1.25)], b, q[0], q[1], .1, 6, lisse=False); boule(q[0], q[1], 1.4, .06, l)
    for i in range(4): u = f * (.55 + i * .28); boite(u[0], u[1], .16 - i * .045, 1.0, .3, .06, b, .01, -math.pi / 4)


def fusee_envol(_):
    b = _m("#eceff1"); e = equipe(.8, .4)
    tour_de([(.3, 0), (.36, .1), (.36, 2.3), (.33, 2.7), (.2, 3.2), (.07, 3.5), (.005, 3.6)], b, 0, 0, .1, 34); tour_de([(.365, 0), (.365, .5)], e, 0, 0, 1.2, 34); tour_de([(.337, 0), (.33, .06)], mat("#23282d"), 0, 0, 2.78, 34)
    for i in range(4): t = math.pi / 4 + math.pi / 2 * i; x, y = .52 * math.cos(t), .52 * math.sin(t); tour_de([(.14, 0), (.15, .08), (.15, 1.3), (.08, 1.55), (.005, 1.65)], b, x, y, .05, 20); tour_de([(.155, 0), (.155, .12)], e, x, y, .8, 20)


def fusee_pas(_): B.AGE = 0; B.fusee(9, False)


def titan(r, i):
    n = mat("#3a3f55", .3, .08, 7, .08, .5, motif="panneau"); g = mat("#6d7484", .4, .1, 6, .05, .7); o = mat("#d9b45a", .3, .1, 8, .05, .8); e = equipe(.72, .4); l = _lu("#ffb23c", 9); ph = {1: 1, 3: -1}.get(i, 0); lv = {2: 1, 4: -1}.get(i, 0)
    c = vide(-.05 if i == 6 else 0, 0, .03 * abs(lv), r)
    for s in (-1, 1):
        a = ph * s * .24; z = .13 if lv * s > 0 else 0
        segments([(0, s * .24, .86), (-.16 + a * .4, s * .3, .5 + z), (.04 + a, s * .3, .14 + z)], [.12, .1, .08], g, c); boite(.08 + a, s * .3, z, .42, .25, .13, n, .03, 0, c); boite(-.1 + a * .4, s * .33, .42 + z, .2, .17, .34, e, .04, 0, c); boite(.06 + a, s * .3, .13 + z, .2, .2, .05, o, .01, 0, c)
    boite(0, 0, .8, .34, .44, .15, g, .04, 0, c); boite(0, 0, .92, .56, .62, .46, n, .11, 0, c); boite(-.3, 0, .96, .2, .5, .4, g, .05, 0, c); boule(.27, 0, 1.13, .12, l, .5, 1, 1, 3, parent=c); tour_de([(.13, 0), (.17, .03), (.13, .06)], o, .285, 0, 1.10, 24, parent=c) if False else None
    boite(.08, 0, 1.36, .3, .26, .17, e, .06, 0, c); boite(.23, 0, 1.42, .03, .2, .05, l, 0, 0, c)
    for s in (-1, 1):
        boite(-.02, s * .46, 1.1, .4, .26, .3, e, .08, 0, c); boite(-.02, s * .46, 1.4, .26, .16, .04, o, .01, 0, c); segments([(0, s * .5, 1.1), (.1, s * .54, .84)], [.08, .07], g, c)
        cylindre((-.05, s * .54, .82), (.6, s * .54, .82), .085, n, .07, 16, c); cylindre((.58, s * .54, .82), (.66, s * .54, .82), .09, o, n=16, parent=c); cylindre((.655, s * .54, .82), (.665, s * .54, .82), .05, l, n=14, parent=c); cylindre((-.3, s * .2, 1.36), (-.32, s * .2, 1.62), .04, g, n=10, parent=c)
        if i == 6: feu(c, (.68, s * .54, .82), np.array((1, 0, 0)), "#ffb23c", 2.2)


def vaisseau(r, i):
    n = mat("#dfe4ee", .3, .06, 6, .06, .3, motif="panneau"); g = mat("#3a3f55", .35, .1, 7, .08, .5, motif="panneau"); e = equipe(.7, .45); l = _lu("#8a45ff", 2.6); w = _lu("#ffe6a8", 6); o = mat("#d9b45a", .3, .1, 8, .05, .8); z = .4
    def coque(xs, zc, k, m): objet([V(x, s * y * k, zc + t * h) for x, y, h in xs for s, t in ((1, 0), (.7, 1), (-.7, 1), (-1, 0), (-.7, -1), (.7, -1))], [tuple(range(6))[::-1], tuple(range((len(xs) - 1) * 6, len(xs) * 6))] + [(a * 6 + b, a * 6 + (b + 1) % 6, (a + 1) * 6 + (b + 1) % 6, (a + 1) * 6 + b) for a in range(len(xs) - 1) for b in range(6)], m, False, parent=r)
    coque([(-1.0, .3, .1), (-.75, .44, .17), (.1, .4, .16), (.75, .2, .1), (1.12, .04, .03)], z, 1, n); coque([(-.9, .2, .07), (-.5, .27, .1), (.3, .2, .08), (.6, .07, .03)], z + .2, 1, g)
    boite(-.42, 0, z + .28, .34, .2, .17, n, .04, 0, r); boite(-.3, 0, z + .37, .12, .16, .04, w, 0, 0, r); boite(-.45, 0, z + .45, .22, .07, .12, e, .02, 0, r); cylindre((-.5, 0, z + .55), (-.5, 0, z + .78), .012, g, n=6, parent=r)
    q = vide(-.1, 0, z, r); q.rotation_euler = (0, math.pi / 2 - .0, 0); _anneau(0, 0, 0, .62, .045, g, "z", parent=q); _anneau(0, 0, 0, .575, .015, l, "z", parent=q)
    for s in (-1, 1):
        cylindre((-.1, s * .38, z), (-.1, s * .62, z), .035, g, n=8, parent=r); boite(.05, s * .395, z - .02, 1.1, .02, .06, e, 0, 0, r); boite(-.72, s * .5, z - .07, .5, .15, .15, g, .04, 0, r); cylindre((-.98, s * .5, z), (-1.0, s * .5, z), .06, l, n=16, parent=r); boite(-.72, s * .5, z + .08, .3, .08, .03, o, .005, 0, r)
        for x in (-.15, .25): boite(x, s * .2, z + .16, .14, .1, .06, g, .02, 0, r); cylindre((x + .05, s * .2, z + .2), (x + .25, s * .2, z + .2), .018, o, n=8, parent=r)
        for k in range(7): boite(-.6 + k * .17, s * .425, z + .03, .05, .01, .015, w, 0, 0, r)
        if i == 6: feu(r, (.52, s * .2, z + .2), np.array((1, 0, 0)), "#c08bff", 1.6)
    for y in (-.14, 0, .14): cylindre((-.98, y, z), (-1.02, y, z), .055, l, n=14, parent=r)


FIXES = {"foyer_10": (364, 380, 164, 288), "foyer_12": (364, 420, 164, 328), "foyer_14": (364, 430, 164, 338), "station_0": (240, 440, 104, 382), "terraformeur_0": (250, 330, 109, 272), "portail_0": (420, 440, 206, 330), "fusee_envol": (170, 400, 85, 380), "fusee_pas": (420, 400, 206, 290)}
MOBILES = {"titan_0": (titan, (190, 196, 88, 150)), "vaisseau_0": (vaisseau, (300, 230, 150, 150))}

if __name__ == "__main__":
    for t in (sys.argv[1].split(",") if len(sys.argv) > 1 else [*FIXES, *MOBILES]):
        if t in FIXES:
            random.seed(3); neuf(); bpy.context.scene.cycles.samples = 26; B.AGE = 9
            if t != "fusee_envol": ombre_sol()
            globals()[t](0)
            if t.startswith("foyer"): porte_flamme(9)
            w = FIXES[t]; cadrer(*w); im, e = separer(*rendre()); ecrire(t, im)
            if e is not None: ecrire(t + "_e", e)
            fiche(t, [*w, 1, 1])
        else: planche(t, MOBILES[t][0], *MOBILES[t][1], ombre=t.startswith("titan"), ech=1.0 if t.startswith("titan") else 1.75, images=range(7) if t.startswith("titan") else (5, 6))
